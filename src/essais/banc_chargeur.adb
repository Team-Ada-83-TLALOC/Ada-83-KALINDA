--        BANC_CHARGEUR                 BANC DE SEGMENT_LOADER (LOT 6K), SANS BUREAU (PROGRAMME PRINCIPAL : ESSAI_CHARGEUR)
--
--        LANCE PAR scripts/essai_chargeur.sh, UNE SCENE PAR EXECUTION, SUR UNE COPIE NEUVE D'UN VOLUME OU LE SCRIPT A POSE
--        LES APPLICATIONS D'ESSAI. L'ENTREE STANDARD DONNE "I FA" (INSERTION DU VOLUME) ; LE FICHIER ESSAI_CHARGEUR.PARAM
--        DU REPERTOIRE COURANT DONNE LE NUMERO DE LA SCENE (0 : TOUTES A LA SUITE).
--
--        LE BANC TIENT LA PLACE DU BUREAU : COMME LUI IL PREND SA ZONE ET DEMARRE LE NOYAU SUR SA PROCEDURE (NOYAU.GO, QUI
--        L'APPELLE PAR SON ADRESSE : D'OU CE PAQUETAGE), IL EST LA TACHE DU BUREAU (GLOBALES.FINDER_TSK), DETIENT LE JETON,
--        LANCE LES PROGRAMMES (SET_APP_FILES, LAUNCH), LEUR LAISSE LA MAIN PAR GET_NEXT_EVENT ET LES RELEVE (GET_EXITED).
--        LES PROGRAMMES SONT LES EPROUVETTES (src/essais/eprouvette_corps.adb) : CE QU'ELLES FONT EST DIT PAR LEURS
--        DOCUMENTS. SUR LE VOLUME : Eprouvette A .. Eprouvette I (256 KO), Enorme (UN GIGA-OCTET DEMANDE), Minuscule (1 KO),
--        Fantome (BIBLIOTHEQUE ABSENTE DE L'HOTE), Tordue (LE BANC ABIME SA PARTIE RESSOURCES), Nue (SANS PARTIE RESSOURCES).
--
--        APRES CHAQUE SCENE, L'ETAT DU BUREAU DOIT ETRE CELUI D'AVANT : SA ZONE COURANTE, SON FICHIER DE RESSOURCES
--        COURANT, LA PLACE LIBRE DE LA ZONE ORIGINE, LE PREMIER PLAN, LA CHAINE DES PROGRAMMES, PLUS RIEN A RELEVER. CE
--        QU'UN PROGRAMME A LAISSE OUVERT DOIT ETRE FERME : LE BANC LE CONSTATE EN SUPPRIMANT LE FICHIER (UN FICHIER OUVERT
--        NE SE SUPPRIME PAS), APRES AVOIR RELU CE QUI DEVAIT Y ETRE ECRIT. LES FENETRES : UN BLOC DE TACHE RENDU EST REPRIS PAR
--        LE PROGRAMME SUIVANT, QUI VERRAIT COMME SIENNE UNE FENETRE RESTEE (L'EPROUVETTE CREE ALORS LE FICHIER HERITE).
--
--        SORTIE : "SCENE N TITRE", DES LIGNES "  ECHEC ..." S'IL Y EN A, PUIS "BILAN N ECHEC(S)".

with TEXT_IO, IO_EXCEPTIONS, SYSTEM, UNCHECKED_CONVERSION;
with ASM_CODE, TYPES, MEMORY, KALINDA, FLOPPY_DRVR, GLOBALES;
use  TYPES, KALINDA;

          package body	BANC_CHARGEUR	is

  use FILES, RESOURCES, MEMORY, SEGMENT_LOADER, NOYAU, EVENTS;

NB_SCENES : constant := 20;
  MOI			  : TSK;
  MES_GLOBALES		  : GLOBALES.PROG_TASK_GLOBS	  := (
                                  CUR_ZONE	    => NO_ZONE,
                                  MEM_SIZE	    => 1024 * 1024,
                                  STK_SIZE	    => 128 * 1024,
                                  STK_LIMIT	    => SYSTEM.NULL_ADDRESS,
                                  CUR_FOLDER	    => FILES.NO_FOLDER,
                                  THE_PORT	    => null,
                                  RAND_SEED	    => 1,
                                  ACTIVE_TE_HDL	    => null,
                                  RES_GLOBS	    => RESOURCES.DEFAULT_RES_GLOBS,
                                  INFOAPPLITACHE	    => 0,
                                  NEXT_INTERACTABLE   => NOYAU.NO_TSK,
                                  VERS_ARRIERE_PLAN   => FALSE,
                                  VERS_AVANT_PLAN	    => FALSE,
                                  ARRET_DEMANDE	    => FALSE,
                                  FIN_FORCEE	    => FALSE,
                                  DOCUMENTS_DONNES    => FALSE,
                                  BARRE		    => MENUS.NO_MBAR,
                                  VOL_PROGRAMME	    => FILES.NO_VOLUME,
                                  EN_DIALOGUE	    => 0,
                                  DIALOGUES		    => null,					--| LOT 6Q
                                  MASQUE_EVENEMENTS => KALINDA.EVENTS."-"( KALINDA.EVENTS.EVERY_EVENT, KALINDA.EVENTS.KEY_UP )	--| LOT 6M
                                  );
  VOL			  : VOLUME;
  RACINE			  : FOLDER;
  ECHECS			  : NATURAL		  := 0;
  SCENE_VOULUE		  : NATURAL		  := 0;

  DOCS			  : APP_FILE_LIST( 1 .. 16 );							--| LES DOCUMENTS DU PROCHAIN LANCEMENT
  ND			  : NATURAL		  := 0;

  ZONE_AVANT		  : ZONE;									--| L'ETAT DU BUREAU AVANT LA SCENE
  RES_AVANT		  : FILE_TYPE;
  LIBRE_AVANT		  : SBYTES;

  type CENT		  is array ( 1 .. 100 ) of UBYTE;
  procedure ECRIT		  is new FILES.OUTPUT( CENT );
  procedure ECRIT		  is new FILES.OUTPUT( UBYTE );
  package	  TAILLES		  is new MEMORY.HANDLES( SIZE_RES );
  type DEMI_SIZE_RES	  is record								--| UNE RESSOURCE DE TAILLE TRONQUEE (SCENE 10)
                                    FLAGS		  : SHORT;
                                    PREFERRED_SIZE	  : LONG;
                                  end record;
  package	  DEMIS		  is new MEMORY.HANDLES( DEMI_SIZE_RES );
  EPRV			  : constant RES_TYPE	  := ( 'E', 'P', 'R', 'V' );
  function  EN_FENETRE	  is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOWS.WINDOW );
  function  EN_POIGNEE	  is new UNCHECKED_CONVERSION( FONTS.FONT_HDL, MEMORY.HDL );			--| LOT 6L
  ATTENTE_MAX		  : constant		  := 600;						--| TOURS DE GET_NEXT_EVENT AVANT DE RENONCER

--______________________________________________________________________________________________________________________

  procedure ECHEC ( S :STRING ) is
  begin
    TEXT_IO.PUT_LINE( "  ECHEC " & S );
    ECHECS := ECHECS + 1;
  end ECHEC;


  procedure VERIFIE ( B :BOOLEAN; S :STRING ) is
  begin
    if not B then ECHEC( S ); end if;
  end VERIFIE;


  procedure TOURNE ( N :POSITIVE ) is									--| LAISSE LA MAIN AUX PROGRAMMES, N FOIS
    E			  : EVENT_RECORD;
  begin
    for I in 1 .. N loop
      GET_NEXT_EVENT( EVERY_EVENT, E );
      if E.WHAT = UPDATE_EVENT then									--| SANS QUOI LA MISE A JOUR REVIENT SANS FIN ET LE
        WINDOWS.BEGIN_UPDATE( EN_FENETRE( E.MESSAGE ) );							--| JETON N'EST JAMAIS RENDU (LE FOND DU BUREAU
        WINDOWS.END_UPDATE( EN_FENETRE( E.MESSAGE ) );							--| DECOUVERT PAR LA FENETRE D'UN PROGRAMME)
      end if;
    end loop;
  end TOURNE;


  function  EXISTE ( NOM :STRING ) return BOOLEAN is
    FI			  : FINFO;
  begin
    GET_F_INFO( ":" & NOM, RACINE, FI );
    return TRUE;
  exception
    when IO_EXCEPTIONS.NAME_ERROR => return FALSE;
  end EXISTE;


  function  TAILLE ( NOM :STRING ) return INTEGER is							--| -1 S'IL NE S'OUVRE PAS
    F			  : FILE_TYPE;
    N			  : INTEGER;
  begin
    OPEN( F, IN_FILE, ":" & NOM, "", RACINE );
    N := SIZE( F );
    CLOSE( F );
    return N;
  exception
    when others => return -1;
  end TAILLE;


  procedure SUPPRIME ( NOM :STRING ) is									--| UN FICHIER RESTE OUVERT NE SE SUPPRIME PAS
    R			  : FOLDER		  := RACINE;
  begin
    CAT_DELETE( ":" & NOM, R );
  exception
    when IO_EXCEPTIONS.NAME_ERROR   => ECHEC( NOM & " N'EXISTE PAS" );
    when IO_EXCEPTIONS.USE_ERROR    => ECHEC( NOM & " NE SE SUPPRIME PAS : IL EST RESTE OUVERT" );
    when others		      => ECHEC( NOM & " NE SE SUPPRIME PAS (AUTRE EXCEPTION)" );
  end SUPPRIME;


  function  EPROUVETTE ( C :CHARACTER ) return STRING is
  begin
    return "Eprouvette " & C;
  end EPROUVETTE;


  procedure DOC ( COMMANDE :STRING; ARGUMENT :STRING := "" ) is						--| UN DOCUMENT DE PLUS POUR LE PROCHAIN LANCEMENT
    D			  : APP_FILE;
  begin
    D.F_FOLDER := RACINE;
    for I in 1 .. 4 loop D.F_TYPE( I ) := COMMANDE( COMMANDE'FIRST + I - 1 ); end loop;
    D.F_NAME.LEN := UBYTE( ARGUMENT'LENGTH );
    D.F_NAME.S   := ( others => ' ' );
    D.F_NAME.S( 1 .. ARGUMENT'LENGTH ) := ARGUMENT;
    ND := ND + 1;
    DOCS( ND ) := D;
  end DOC;


  function  LANCE ( APPLI :STRING ) return LAUNCH_RESULT is							--| COMME LE BUREAU : LES DOCUMENTS, PUIS LAUNCH
    N			  : constant NATURAL	  := ND;
  begin
    ND := 0;
    if N > 0 then
      SET_APP_FILES( APP_OPEN, DOCS( 1 .. N ) );
    end if;
    return LAUNCH( APPLI, RACINE );
  end LANCE;


  procedure LANCE ( APPLI :STRING ) is									--| LE LANCEMENT DOIT REUSSIR
    R			  : LAUNCH_RESULT;
  begin
    R := LANCE( APPLI );
    VERIFIE( R = NORMAL_EXIT, "LAUNCH( " & APPLI & " ) REND " & LAUNCH_RESULT'IMAGE( R ) );
  exception
    when CONSTRAINT_ERROR => ECHEC( "LAUNCH( " & APPLI & " ) LEVE CONSTRAINT_ERROR" );
    when STORAGE_ERROR    => ECHEC( "LAUNCH( " & APPLI & " ) LEVE STORAGE_ERROR" );
    when others	      => ECHEC( "LAUNCH( " & APPLI & " ) LEVE UNE EXCEPTION" );
  end LANCE;


  procedure RELEVE ( APPLI :STRING; ATTENDU :LAUNCH_RESULT ) is						--| ATTEND LA FIN DU PROGRAMME, CONTROLE SON RESULTAT
    NOM			  : FILNAM;
    R			  : LAUNCH_RESULT;
    VU			  : BOOLEAN;
  begin
    for I in 1 .. ATTENTE_MAX loop
      TOURNE( 1 );
      GET_EXITED( NOM, R, VU );
      if VU then
        VERIFIE( NOM.S( 1 .. NATURAL( NOM.LEN ) ) = APPLI,
                 "ON ATTENDAIT LA FIN DE " & APPLI & ", C'EST " & NOM.S( 1 .. NATURAL( NOM.LEN ) ) & " QUI FINIT" );
        VERIFIE( R = ATTENDU, APPLI & " FINIT PAR " & LAUNCH_RESULT'IMAGE( R )
                              & " AU LIEU DE " & LAUNCH_RESULT'IMAGE( ATTENDU ) );
        return;
      end if;
    end loop;
    ECHEC( APPLI & " NE FINIT PAS" );
  end RELEVE;


  function  EN_COURS return NATURAL is									--| LES PROGRAMMES QUE LE MENU DES PROGRAMMES MONTRE
    N			  : NATURAL		  := 0;
  begin
    for I in GLOBALES.PROGRAMMES'RANGE loop
      if GLOBALES.PROGRAMMES( I ).T /= NO_TSK then N := N + 1; end if;
    end loop;
    return N;
  end EN_COURS;


  function  TACHE_DE ( APPLI :STRING ) return TSK is
  begin
    for I in GLOBALES.PROGRAMMES'RANGE loop
      if GLOBALES.PROGRAMMES( I ).T /= NO_TSK
         and then GLOBALES.PROGRAMMES( I ).NOM.S( 1 .. NATURAL( GLOBALES.PROGRAMMES( I ).NOM.LEN ) ) = APPLI then
        return GLOBALES.PROGRAMMES( I ).T;
      end if;
    end loop;
    return NO_TSK;
  end TACHE_DE;


  procedure NOTE_ETAT is
  begin
    ZONE_AVANT  := GET_ZONE;
    RES_AVANT   := CUR_RES_FILE;
    LIBRE_AVANT := FREE_MEM( ORIG_ZONE );
  end NOTE_ETAT;


  procedure CONTROLE_ETAT is										--| LE BUREAU RETROUVE SON ETAT D'AVANT LA SCENE
    NOM			  : FILNAM;
    R			  : LAUNCH_RESULT;
    VU			  : BOOLEAN;
  begin
    if GET_ZONE /= ZONE_AVANT then
      ECHEC( "LA ZONE COURANTE DU BUREAU A CHANGE" );
      SET_ZONE( ZONE_AVANT );
    end if;
    if CUR_RES_FILE /= RES_AVANT then
      ECHEC( "LE FICHIER DE RESSOURCES COURANT DU BUREAU A CHANGE" );
      USE_RES_FILE( RES_AVANT );
    end if;
    VERIFIE( FREE_MEM( ORIG_ZONE ) >= LIBRE_AVANT,							--| (PLUS : DES BLOCS LIBRES VOISINS ONT ETE REUNIS)
             "ZONE ORIGINE :" & SBYTES'IMAGE( LIBRE_AVANT ) & " OCTETS LIBRES AVANT," & SBYTES'IMAGE( FREE_MEM( ORIG_ZONE ) ) & " APRES" );
    VERIFIE( GLOBALES.INTERACTIVE_TSK = MOI, "LE BUREAU N'EST PAS REVENU AU PREMIER PLAN" );
    VERIFIE( GLOBALES.INTERACTABLES = NO_TSK, "LA CHAINE DES PROGRAMMES N'EST PAS VIDE" );
    VERIFIE( EN_COURS = 0, "IL RESTE" & NATURAL'IMAGE( EN_COURS ) & " PROGRAMME(S) AU MENU DES PROGRAMMES" );
    GET_EXITED( NOM, R, VU );
    if VU then
      ECHEC( "IL RESTAIT UN PROGRAMME A RELEVER : " & NOM.S( 1 .. NATURAL( NOM.LEN ) ) );
    end if;
    VERIFIE( not EXISTE( "RATE" ), "UN PROGRAMME A CONTINUE APRES EXIT_TO_SHELL (FICHIER RATE)" );
    VERIFIE( not EXISTE( "INTRUS" ), "UN PROGRAMME A RECU LES DOCUMENTS D'UN AUTRE LANCEMENT (FICHIER INTRUS)" );
    VERIFIE( not EXISTE( "HERITE" ), "UN PROGRAMME A TROUVE A SON DEPART LA FENETRE D'UN PROGRAMME FINI (FICHIER HERITE)" );
  end CONTROLE_ETAT;


  procedure CONTROLE_RESSOURCES ( NOM :STRING; NB :NATURAL ) is						--| LE FICHIER DE RESSOURCES LAISSE PAR UN PROGRAMME
    F			  : FILE_TYPE;								--| A SES NB RESSOURCES 'EPRV', ET SE FERME
    AVANT			  : constant FILE_TYPE	  := CUR_RES_FILE;
    N			  : NATURAL		  := 0;
    H			  : MEMORY.HDL;
  begin
    OPEN_RES_FILE( F, NOM, RACINE );
    for I in 1 .. COUNT_RESOURCES( EPRV ) loop
      H := GET_IND_RESOURCE( EPRV, I );
      if H /= null and then HOME_RES_FILE( H ) = F then N := N + 1; end if;
    end loop;
    CLOSE_RES_FILE( F );
    USE_RES_FILE( AVANT );
    VERIFIE( N = NB, NOM & " :" & NATURAL'IMAGE( N ) & " RESSOURCE(S) ECRITE(S) AU LIEU DE" & NATURAL'IMAGE( NB ) );
  exception
    when others => ECHEC( NOM & " : LE FICHIER DE RESSOURCES NE SE RELIT PAS" );
  end CONTROLE_RESSOURCES;


  function  POLICE ( F, S :SHORT ) return INTEGER is							--| LOT 6L : L'ID DE LA POLICE QUE LE BUREAU
    O			  : FONTS.FM_OUTPUT;							--| OBTIENT POUR (F, S) ; -1 SI CE N'EST PAS
    ID			  : SHORT;								--| UNE RESSOURCE, -2 SI FM_SWAP_FONT LEVE
    T			  : RES_TYPE;
    NOM			  : STRING( 1 .. 1 );
  begin
    begin
      O := FONTS.FM_SWAP_FONT( ( FAMILY => F, SIZE => S, FACE => ( others => FALSE ), NEED_BITS => TRUE,
                                 DEVICE => 0, NUMER => ( 1, 1 ), DENOM => ( 1, 1 ) ) ).all;
    exception
      when others => return -2;
    end;
    GET_RES_INFO( EN_POIGNEE( O.FNT_HDL ), ID, T, NOM );
    return INTEGER( ID );
  exception
    when others => return -1;
  end POLICE;


  function  MEMOIRE ( APPLI :STRING ) return LONG is							--| APP_MEMORY_SIZE, -1 SUR EXCEPTION
  begin
    return APP_MEMORY_SIZE( APPLI, RACINE );
  exception
    when others => return -1;
  end MEMOIRE;


  procedure ABIME ( NOM :STRING; MANIERE :POSITIVE ) is							--| GATE UNE PARTIE RESSOURCES
    F			  : FILE_TYPE;
    N			  : NATURAL;
  begin
    OPEN( F, INOUT_FILE, ":#" & NOM, "", RACINE );
    N := SIZE( F );
    case MANIERE is
      when 1 =>											--| TOUT A 16#FF#
        SET_INDEX( F, 0 );
        for I in 1 .. N loop ECRIT( F, UBYTE'( 255 ) ); end loop;
      when 2 =>											--| LE POINTEUR DE CARTE ET LA SUITE
        SET_INDEX( F, 261 );
        for I in 262 .. N loop ECRIT( F, UBYTE'( 255 ) ); end loop;
      when 3 =>											--| LA CARTE COUPEE
        SET_SIZE( F, N - 40 );
      when others =>										--| LA CARTE A 16#7F#
        SET_INDEX( F, 269 );
        for I in 270 .. N loop ECRIT( F, UBYTE'( 127 ) ); end loop;
    end case;
    CLOSE( F );
  end ABIME;

--______________________________________________________________________________________________________________________

  procedure SCENE ( N :POSITIVE; TITRE :STRING ) is
  begin
    TEXT_IO.PUT_LINE( "SCENE" & POSITIVE'IMAGE( N ) & " " & TITRE );
    NOTE_ETAT;
  end SCENE;


  procedure JOUE ( N :POSITIVE ) is
    A			  : constant STRING		  := EPROUVETTE( 'A' );
    B			  : constant STRING		  := EPROUVETTE( 'B' );
  begin
    case N is

      when 1 =>
        SCENE( N, "UN PROGRAMME QUI NE LAISSE RIEN" );
        DOC( "ALLO", "64" ); DOC( "TOUR", "5" ); DOC( "FINI", "N" );
        LANCE( A );
        VERIFIE( EN_COURS = 1, "LE PROGRAMME N'EST PAS AU MENU DES PROGRAMMES" );
        RELEVE( A, NORMAL_EXIT );

      when 2 =>
        SCENE( N, "DEUX FICHIERS DE DONNEES LAISSES OUVERTS" );
        DOC( "OUVR", "F1" ); DOC( "OUVR", "F2" ); DOC( "OUVR", "F2" ); DOC( "TOUR", "3" ); DOC( "FINI", "N" );
        LANCE( A );
        RELEVE( A, NORMAL_EXIT );
        VERIFIE( TAILLE( "F1" ) = 100, "F1 A" & INTEGER'IMAGE( TAILLE( "F1" ) ) & " OCTETS AU LIEU DE 100" );
        VERIFIE( TAILLE( "F2" ) = 200, "F2 A" & INTEGER'IMAGE( TAILLE( "F2" ) ) & " OCTETS AU LIEU DE 200" );
        SUPPRIME( "F1" ); SUPPRIME( "F2" );

      when 3 =>
        SCENE( N, "DEUX FICHIERS DE RESSOURCES LAISSES OUVERTS, MODIFIES ET NON MIS A JOUR" );
        DOC( "RESS", "R1" ); DOC( "RESS", "R2" ); DOC( "RESS", "R1" ); DOC( "FINI", "N" );
        LANCE( A );
        RELEVE( A, NORMAL_EXIT );
        CONTROLE_RESSOURCES( "R1", 2 ); CONTROLE_RESSOURCES( "R2", 1 );
        SUPPRIME( "#R1" ); SUPPRIME( "#R2" );

      when 4 =>
        SCENE( N, "FIN SUR EXCEPTION, AVEC UNE FENETRE ET DES FICHIERS LAISSES" );
        DOC( "FENE" ); DOC( "OUVR", "F1" ); DOC( "RESS", "R1" ); DOC( "TOUR", "3" ); DOC( "FINI", "C" );
        LANCE( A );
        RELEVE( A, CONSTRAINT_ERROR_RAISED );
        DOC( "FENE" ); DOC( "OUVR", "F1" ); DOC( "RESS", "R1" ); DOC( "FINI", "S" );
        LANCE( B );
        RELEVE( B, STORAGE_ERROR_RAISED );
        DOC( "OUVR", "F1" ); DOC( "RESS", "R1" ); DOC( "FENE" ); DOC( "TOUR", "2" ); DOC( "FINI", "E" );
        LANCE( A );
        RELEVE( A, OTHER_EXCEPTION_RAISED );
        VERIFIE( TAILLE( "F1" ) = 300, "F1 A" & INTEGER'IMAGE( TAILLE( "F1" ) ) & " OCTETS AU LIEU DE 300" );
        CONTROLE_RESSOURCES( "R1", 3 );
        SUPPRIME( "F1" ); SUPPRIME( "#R1" );

      when 5 =>
        SCENE( N, "FIN PAR EXIT_TO_SHELL, FICHIERS LAISSES" );
        DOC( "OUVR", "F1" ); DOC( "RESS", "R1" ); DOC( "FINI", "X" );
        LANCE( A );
        RELEVE( A, NORMAL_EXIT );
        VERIFIE( TAILLE( "F1" ) = 100, "F1 A" & INTEGER'IMAGE( TAILLE( "F1" ) ) & " OCTETS AU LIEU DE 100" );
        CONTROLE_RESSOURCES( "R1", 1 );
        SUPPRIME( "F1" ); SUPPRIME( "#R1" );

      when 6 =>
        SCENE( N, "EXIT_TO_SHELL DONT L'EXCEPTION EST AVALEE PAR LE PROGRAMME" );
        DOC( "OUVR", "F1" ); DOC( "FINI", "A" );
        LANCE( A );
        RELEVE( A, NORMAL_EXIT );
        SUPPRIME( "F1" );

      when 7 =>
        SCENE( N, "LANCEMENTS IMPOSSIBLES : LES DOCUMENTS NE VONT PAS AU PROGRAMME SUIVANT" );
        declare
          R		  : LAUNCH_RESULT;
        begin
          DOC( "OUVR", "INTRUS" );
          begin
            R := LANCE( "Fantome" );
            VERIFIE( R = LOAD_FAILED, "Fantome (BIBLIOTHEQUE ABSENTE) : " & LAUNCH_RESULT'IMAGE( R ) );
          exception
            when others => ECHEC( "Fantome : LAUNCH LEVE UNE EXCEPTION" );
          end;
          DOC( "FINI", "N" );
          LANCE( A );
          RELEVE( A, NORMAL_EXIT );
          VERIFIE( not EXISTE( "INTRUS" ), "LES DOCUMENTS DE Fantome SONT ALLES A " & A );

          DOC( "OUVR", "INTRUS" );
          begin
            R := LANCE( "Absente" );
            VERIFIE( R = LOAD_FAILED, "Absente (PAS DE FICHIER) : " & LAUNCH_RESULT'IMAGE( R ) );
          exception
            when IO_EXCEPTIONS.NAME_ERROR => ECHEC( "Absente : LAUNCH LEVE NAME_ERROR AU LIEU DE RENDRE LOAD_FAILED" );
            when others		  => ECHEC( "Absente : LAUNCH LEVE UNE EXCEPTION" );
          end;
          LANCE( B );										--| SANS DOCUMENT : IL FINIT AUSSITOT
          RELEVE( B, NORMAL_EXIT );
          VERIFIE( not EXISTE( "INTRUS" ), "LES DOCUMENTS DE Absente SONT ALLES A " & B );
          if EXISTE( "INTRUS" ) then SUPPRIME( "INTRUS" ); end if;
        end;

      when 8 =>
        SCENE( N, "ZONE IMPOSSIBLE A PRENDRE (Enorme, UN GIGA-OCTET)" );
        declare
          R		  : LAUNCH_RESULT;
        begin
          DOC( "OUVR", "INTRUS" );
          R := LANCE( "Enorme" );
          VERIFIE( R = NOT_ENOUGH_MEMORY, "Enorme : " & LAUNCH_RESULT'IMAGE( R ) );
        exception
          when others => ECHEC( "Enorme : LAUNCH LEVE UNE EXCEPTION" );
        end;
        CONTROLE_ETAT;
        DOC( "FINI", "N" );
        LANCE( A );
        RELEVE( A, NORMAL_EXIT );

      when 9 =>
        SCENE( N, "ZONE TROP PETITE POUR LA BARRE DES MENUS (Minuscule, 1 KO)" );
        declare
          R		  : LAUNCH_RESULT;
        begin
          DOC( "FINI", "N" );
          R := LANCE( "Minuscule" );
          if R = NORMAL_EXIT then
            RELEVE( "Minuscule", NORMAL_EXIT );
          else
            VERIFIE( R = NOT_ENOUGH_MEMORY, "Minuscule : " & LAUNCH_RESULT'IMAGE( R ) );
          end if;
        exception
          when STORAGE_ERROR => ECHEC( "Minuscule : LAUNCH LEVE STORAGE_ERROR" );
          when others        => ECHEC( "Minuscule : LAUNCH LEVE UNE EXCEPTION" );
        end;
        CONTROLE_ETAT;
        DOC( "FINI", "N" );										--| LA BIBLIOTHEQUE (CELLE DE A) SE RELANCE
        LANCE( A );
        RELEVE( A, NORMAL_EXIT );

      when 10 =>
        SCENE( N, "PARTIE RESSOURCES ABIMEE (Tordue, QUATRE MANIERES), RESSOURCE DE TAILLE TRONQUEE" );
        for MANIERE in 1 .. 4 loop
          begin
            SET_APP_MEMORY_SIZE( "Tordue", RACINE, 256 * 1024 );						--| REFAITE ENTIERE
          exception
            when others => ECHEC( "Tordue" & INTEGER'IMAGE( MANIERE ) & " : LA PARTIE RESSOURCES NE SE REFAIT PAS" );
          end;
          ABIME( "Tordue", MANIERE );
          declare
            R		  : LAUNCH_RESULT;
            T		  : LONG;
          begin
            T := APP_MEMORY_SIZE( "Tordue", RACINE );
            DOC( "TOUR", "2" ); DOC( "FINI", "N" );
            R := LANCE( "Tordue" );
            if R = NORMAL_EXIT then
              RELEVE( "Tordue", NORMAL_EXIT );
            else
              VERIFIE( R = LOAD_FAILED, "Tordue" & INTEGER'IMAGE( MANIERE ) & " : " & LAUNCH_RESULT'IMAGE( R ) );
            end if;
          exception
            when others => ECHEC( "Tordue" & INTEGER'IMAGE( MANIERE ) & " : UNE EXCEPTION SORT DE APP_MEMORY_SIZE OU DE LAUNCH" );
          end;
          CONTROLE_ETAT;
          declare
            R		  : FOLDER		  := RACINE;
          begin
            CAT_DELETE( ":#Tordue", R );
          exception
            when others => ECHEC( "Tordue" & INTEGER'IMAGE( MANIERE ) & " : SA PARTIE RESSOURCES EST RESTEE OUVERTE" );
          end;
        end loop;

        declare											--| UNE RESSOURCE DE TAILLE TROP COURTE : ELLE N'EST PAS LUE
          F		  : FILE_TYPE;								--| AU-DELA DE SA FIN, ET SE REMPLACE
          H		  : MEMORY.HDL;
        begin
          SET_APP_MEMORY_SIZE( "Tordue", RACINE, 256 * 1024 );
          OPEN_RES_FILE( F, "Tordue", RACINE );
          H := GET_RESOURCE( SIZE_RES_TYPE, SIZE_RES_ID );
          RMVE_RESOURCE( H );
          declare											--| ELLE S'ARRETE APRES LA TAILLE PREFEREE (500 KO)
            D		  : constant DEMIS.HDL	  := DEMIS.NEW_HANDLE;
          begin
            D.all.all.O := ( FLAGS => 0, PREFERRED_SIZE => 500 * 1024 );
            ADD_RESOURCE( DEMIS.TO_HDL( D ), SIZE_RES_TYPE, SIZE_RES_ID, "" );
          end;
          CLOSE_RES_FILE( F );
          USE_RES_FILE( RES_AVANT );
          VERIFIE( MEMOIRE( "Tordue" ) = DEFAULT_APP_MEMORY, "RESSOURCE DE TAILLE TRONQUEE LUE :" & LONG'IMAGE( MEMOIRE( "Tordue" ) ) );
          SET_APP_MEMORY_SIZE( "Tordue", RACINE, 200 * 1024 );
          VERIFIE( MEMOIRE( "Tordue" ) = 200 * 1024, "RESSOURCE DE TAILLE TRONQUEE NON REMPLACEE :" & LONG'IMAGE( MEMOIRE( "Tordue" ) ) );
          DOC( "ALLO", "150" ); DOC( "FINI", "N" );
          LANCE( "Tordue" );
          RELEVE( "Tordue", NORMAL_EXIT );
        exception
          when others => ECHEC( "Tordue (RESSOURCE DE TAILLE TRONQUEE) : EXCEPTION" );
        end;

      when 11 =>
        SCENE( N, "TAILLE MEMOIRE LUE ET CHANGEE : LE BUREAU GARDE SON FICHIER COURANT ET SES FICHIERS OUVERTS" );
        declare
          F, G		  : FILE_TYPE;
          H		  : MEMORY.HDL;
        begin
          declare
            R		  : FOLDER		  := RACINE;
          begin
            CAT_DELETE( ":#Nue", R );									--| Nue N'A PAS DE PARTIE RESSOURCES
          exception
            when IO_EXCEPTIONS.NAME_ERROR => null;
          end;
          VERIFIE( MEMOIRE( A ) = 256 * 1024, "TAILLE DE " & A & " :" & LONG'IMAGE( MEMOIRE( A ) ) );
          VERIFIE( CUR_RES_FILE = RES_AVANT, "APP_MEMORY_SIZE CHANGE LE FICHIER DE RESSOURCES COURANT" );
          USE_RES_FILE( RES_AVANT );
          VERIFIE( MEMOIRE( "Nue" ) = DEFAULT_APP_MEMORY, "TAILLE DE Nue :" & LONG'IMAGE( MEMOIRE( "Nue" ) ) );
          SET_APP_MEMORY_SIZE( A, RACINE, 300 * 1024 );
          VERIFIE( CUR_RES_FILE = RES_AVANT, "SET_APP_MEMORY_SIZE CHANGE LE FICHIER DE RESSOURCES COURANT" );
          USE_RES_FILE( RES_AVANT );
          VERIFIE( MEMOIRE( A ) = 300 * 1024, "TAILLE DE " & A & " APRES CHANGEMENT :" & LONG'IMAGE( MEMOIRE( A ) ) );
          SET_APP_MEMORY_SIZE( "Nue", RACINE, 200 * 1024 );							--| LA PARTIE RESSOURCES EST CREEE
          USE_RES_FILE( RES_AVANT );
          VERIFIE( MEMOIRE( "Nue" ) = 200 * 1024, "TAILLE DE Nue APRES CHANGEMENT :" & LONG'IMAGE( MEMOIRE( "Nue" ) ) );

          OPEN_RES_FILE( F, B, RACINE );								--| LE BUREAU A OUVERT LA PARTIE RESSOURCES DE B
          G := CUR_RES_FILE;
          VERIFIE( MEMOIRE( B ) = 256 * 1024, "TAILLE DE " & B & " (OUVERTE PAR LE BUREAU) :" & LONG'IMAGE( MEMOIRE( B ) ) );
          VERIFIE( IS_OPEN( F ), "APP_MEMORY_SIZE A FERME UN FICHIER DE RESSOURCES OUVERT PAR LE BUREAU" );
          VERIFIE( CUR_RES_FILE = G, "APP_MEMORY_SIZE CHANGE LE FICHIER COURANT (FICHIER DEJA OUVERT)" );
          if IS_OPEN( F ) then
            SET_APP_MEMORY_SIZE( B, RACINE, 320 * 1024 );
            VERIFIE( IS_OPEN( F ), "SET_APP_MEMORY_SIZE A FERME UN FICHIER DE RESSOURCES OUVERT PAR LE BUREAU" );
          end if;
          if IS_OPEN( F ) then
            H := GET_RESOURCE( SIZE_RES_TYPE, SIZE_RES_ID );
            VERIFIE( H /= null and then TAILLES.TO_HDL( H ).all.all.O.PREFERRED_SIZE = 320 * 1024,
                     "LE BUREAU NE VOIT PAS LA NOUVELLE TAILLE DANS LE FICHIER QU'IL A OUVERT" );
            VERIFIE( H /= null and then not GET_RES_ATTRS( H )( RES_CHANGED ),
                     "LA NOUVELLE TAILLE N'EST PAS ECRITE DANS LE FICHIER QUE LE BUREAU A OUVERT" );
            CLOSE_RES_FILE( F );
          end if;
          USE_RES_FILE( RES_AVANT );
          VERIFIE( MEMOIRE( B ) = 320 * 1024, "TAILLE DE " & B & " APRES CHANGEMENT :" & LONG'IMAGE( MEMOIRE( B ) ) );
          declare											--| DEUX FICHIERS DU BUREAU, LE COURANT N'EST PAS LE PLUS RECENT
            X, Y, Z		    : FILE_TYPE;
          begin
            CREATE_RES_FILE( "G1", RACINE ); OPEN_RES_FILE( X, "G1", RACINE );
            CREATE_RES_FILE( "G2", RACINE ); OPEN_RES_FILE( Y, "G2", RACINE );
            USE_RES_FILE( X );
            VERIFIE( MEMOIRE( A ) = 300 * 1024, "TAILLE DE " & A & " (DEUX FICHIERS OUVERTS) :" & LONG'IMAGE( MEMOIRE( A ) ) );
            VERIFIE( CUR_RES_FILE = X, "APP_MEMORY_SIZE NE REND PAS AU BUREAU SON FICHIER COURANT" );
            USE_RES_FILE( X );
            SET_APP_MEMORY_SIZE( A, RACINE, 310 * 1024 );
            VERIFIE( CUR_RES_FILE = X, "SET_APP_MEMORY_SIZE NE REND PAS AU BUREAU SON FICHIER COURANT" );
            OPEN_RES_FILE( Z, B, RACINE );								--| LA PARTIE RESSOURCES DE B, OUVERTE PAR LE BUREAU,
            USE_RES_FILE( X );									--| N'EST PAS SON FICHIER COURANT
            VERIFIE( MEMOIRE( B ) = 320 * 1024, "TAILLE DE " & B & " (OUVERTE, PAS COURANTE) :" & LONG'IMAGE( MEMOIRE( B ) ) );
            SET_APP_MEMORY_SIZE( B, RACINE, 330 * 1024 );
            VERIFIE( MEMOIRE( B ) = 330 * 1024, "TAILLE DE " & B & " CHANGEE (OUVERTE, PAS COURANTE) :" & LONG'IMAGE( MEMOIRE( B ) ) );
            VERIFIE( IS_OPEN( Z ) and IS_OPEN( X ) and IS_OPEN( Y ), "UN FICHIER DE RESSOURCES DU BUREAU A ETE FERME" );
            VERIFIE( CUR_RES_FILE = X, "LE FICHIER COURANT DU BUREAU A CHANGE (PARTIE OUVERTE, PAS COURANTE)" );
            CLOSE_RES_FILE( Z ); CLOSE_RES_FILE( Y ); CLOSE_RES_FILE( X );
            USE_RES_FILE( RES_AVANT );
            SUPPRIME( "#G1" ); SUPPRIME( "#G2" );
          end;
          begin											--| PAS DE PARTIE RESSOURCES POUR UN FICHIER QUI N'EXISTE PAS
            SET_APP_MEMORY_SIZE( "Absente", RACINE, 200 * 1024 );
            ECHEC( "SET_APP_MEMORY_SIZE ACCEPTE UN FICHIER QUI N'EXISTE PAS" );
          exception
            when IO_EXCEPTIONS.NAME_ERROR => null;
          end;
          VERIFIE( not EXISTE( "#Absente" ), "UNE PARTIE RESSOURCES A ETE CREEE POUR UN FICHIER QUI N'EXISTE PAS" );
          USE_RES_FILE( RES_AVANT );
          DOC( "ALLO", "300" ); DOC( "FINI", "N" );							--| LA NOUVELLE TAILLE SERT AU LANCEMENT
          LANCE( B );
          RELEVE( B, NORMAL_EXIT );
        exception
          when others => ECHEC( "EXCEPTION DANS LA SCENE" );
        end;

      when 12 =>
        SCENE( N, "LA TAILLE MEMOIRE D'UN PROGRAMME EN COURS NE CHANGE PAS" );
        DOC( "ATTE" );
        LANCE( A );
        TOURNE( 5 );
        VERIFIE( MEMOIRE( A ) = 256 * 1024, "TAILLE DE " & A & " EN COURS :" & LONG'IMAGE( MEMOIRE( A ) ) );
        begin
          SET_APP_MEMORY_SIZE( A, RACINE, 400 * 1024 );
          ECHEC( "SET_APP_MEMORY_SIZE ACCEPTE POUR UN PROGRAMME EN COURS" );
        exception
          when IO_EXCEPTIONS.USE_ERROR => null;
          when others	         => ECHEC( "SET_APP_MEMORY_SIZE D'UN PROGRAMME EN COURS : AUTRE EXCEPTION QUE USE_ERROR" );
        end;
        begin											--| LE MEME FICHIER, NOMME DANS UNE AUTRE CASSE
          SET_APP_MEMORY_SIZE( "EPROUVETTE a", RACINE, 400 * 1024 );
          ECHEC( "SET_APP_MEMORY_SIZE ACCEPTE POUR UN PROGRAMME EN COURS NOMME DANS UNE AUTRE CASSE" );
        exception
          when IO_EXCEPTIONS.USE_ERROR => null;
          when others	         => ECHEC( "SET_APP_MEMORY_SIZE (AUTRE CASSE) : AUTRE EXCEPTION QUE USE_ERROR" );
        end;
        begin											--| UN AUTRE PROGRAMME N'EST PAS CONCERNE
          SET_APP_MEMORY_SIZE( B, RACINE, 260 * 1024 );
          VERIFIE( MEMOIRE( B ) = 260 * 1024, "TAILLE DE " & B & " :" & LONG'IMAGE( MEMOIRE( B ) ) );
        exception
          when others => ECHEC( "SET_APP_MEMORY_SIZE REFUSE POUR UN PROGRAMME QUI N'EST PAS EN COURS" );
        end;
        VERIFIE( CUR_RES_FILE = RES_AVANT, "LE FICHIER DE RESSOURCES COURANT A CHANGE" );
        USE_RES_FILE( RES_AVANT );
        DOC( "RESS", "R1" ); DOC( "FINI", "N" );
        LANCE( A );
        RELEVE( A, NORMAL_EXIT );
        VERIFIE( MEMOIRE( A ) = 256 * 1024, "TAILLE DE " & A & " APRES SA FIN :" & LONG'IMAGE( MEMOIRE( A ) ) );
        CONTROLE_RESSOURCES( A, 0 );									--| SA PARTIE RESSOURCES N'A PAS RECU CELLE DE R1
        CONTROLE_RESSOURCES( "R1", 1 );
        SUPPRIME( "#R1" );
        begin
          SET_APP_MEMORY_SIZE( A, RACINE, 400 * 1024 );
          VERIFIE( MEMOIRE( A ) = 400 * 1024, "TAILLE DE " & A & " CHANGEE APRES SA FIN :" & LONG'IMAGE( MEMOIRE( A ) ) );
        exception
          when others => ECHEC( "SET_APP_MEMORY_SIZE REFUSE APRES LA FIN DU PROGRAMME" );
        end;
        USE_RES_FILE( RES_AVANT );

      when 13 =>
        SCENE( N, "DEUX PROGRAMMES, DOCUMENTS A UN PROGRAMME DEJA LANCE, FIN FORCEE" );
        DOC( "ATTE" );
        LANCE( A );
        DOC( "ATTE" ); DOC( "OUVR", "F2" );
        LANCE( B );
        TOURNE( 5 );
        VERIFIE( EN_COURS = 2, NATURAL'IMAGE( EN_COURS ) & " PROGRAMME(S) AU LIEU DE 2" );
        VERIFIE( GLOBALES.INTERACTIVE_TSK = TACHE_DE( B ), "LE DERNIER LANCE N'EST PAS AU PREMIER PLAN" );
        DOC( "OUVR", "F1" );
        LANCE( A );
        TOURNE( 10 );
        VERIFIE( GLOBALES.INTERACTIVE_TSK = TACHE_DE( A ), "LE PROGRAMME RELANCE N'EST PAS PASSE DEVANT" );
        VERIFIE( EXISTE( "F1" ), "LE PROGRAMME DEJA LANCE N'A PAS RECU SON DOCUMENT" );
        if TACHE_DE( B ) /= NO_TSK then
          GLOBALES.GLOBS( GADR( TACHE_DE( B ) ) ).all.FIN_FORCEE := TRUE;					--| COMME LE BUREAU A L'ARRET
        end if;
        RELEVE( B, NORMAL_EXIT );
        VERIFIE( EN_COURS = 1, NATURAL'IMAGE( EN_COURS ) & " PROGRAMME(S) AU LIEU DE 1" );
        SUPPRIME( "F2" );
        DOC( "FINI", "X" );
        LANCE( A );
        RELEVE( A, NORMAL_EXIT );
        SUPPRIME( "F1" );

      when 14 =>
        SCENE( N, "PROGRAMME RELANCE AVANT D'AVOIR ETE RELEVE" );
        DOC( "FINI", "N" );
        LANCE( A );
        for I in 1 .. ATTENTE_MAX loop
          exit when EN_COURS = 0;
          TOURNE( 1 );
        end loop;
        VERIFIE( EN_COURS = 0, A & " NE FINIT PAS" );
        DOC( "OUVR", "F1" ); DOC( "FINI", "N" );
        LANCE( A );
        RELEVE( A, NORMAL_EXIT );
        RELEVE( A, NORMAL_EXIT );
        VERIFIE( TAILLE( "F1" ) = 100, "LE SECOND LANCEMENT N'A PAS EU LIEU" );
        if EXISTE( "F1" ) then SUPPRIME( "F1" ); end if;

      when 15 =>
        SCENE( N, "LES FICHIERS DU BUREAU RESTENT OUVERTS QUAND UN PROGRAMME FINIT" );
        declare
          F, G		  : FILE_TYPE;
          H		  : MEMORY.HDL;
        begin
          CREATE( ":G1", RACINE );
          OPEN( F, INOUT_FILE, ":G1", "", RACINE );
          CREATE_RES_FILE( "G2", RACINE );
          OPEN_RES_FILE( G, "G2", RACINE );
          DOC( "OUVR", "F1" ); DOC( "RESS", "R1" ); DOC( "OUVR", "G1" ); DOC( "FINI", "N" );			--| G1 A DEUX CHEMINS D'ACCES : CELUI DU PROGRAMME EST FERME,
          LANCE( A );										--| CELUI DU BUREAU RESTE
          RELEVE( A, NORMAL_EXIT );
          VERIFIE( IS_OPEN( F ), "LE FICHIER DE DONNEES DU BUREAU A ETE FERME" );
          VERIFIE( IS_OPEN( G ), "LE FICHIER DE RESSOURCES DU BUREAU A ETE FERME" );
          VERIFIE( CUR_RES_FILE = G, "LE FICHIER DE RESSOURCES COURANT DU BUREAU A CHANGE" );
          if IS_OPEN( F ) then
            VERIFIE( SIZE( F ) = 100, "G1 :" & INTEGER'IMAGE( SIZE( F ) ) & " OCTETS AU LIEU DE 100" );
            ECRIT( F, CENT'( others => 1 ) );
            CLOSE( F );
          end if;
          if IS_OPEN( G ) then
            H := NEW_HANDLE( 80 );
            ADD_RESOURCE( H, EPRV, 1, "" );
            CLOSE_RES_FILE( G );
          end if;
          USE_RES_FILE( RES_AVANT );
          CONTROLE_RESSOURCES( "G2", 1 ); CONTROLE_RESSOURCES( "R1", 1 );
          SUPPRIME( "G1" ); SUPPRIME( "#G2" ); SUPPRIME( "F1" ); SUPPRIME( "#R1" );
        exception
          when others => ECHEC( "EXCEPTION DANS LA SCENE" );
        end;

      when 16 =>
        SCENE( N, "QUARANTE LANCEMENTS : NI ZONE, NI CHEMIN D'ACCES, NI MEMOIRE DU SYSTEME PERDUS" );
        declare
          LIBRE_SYSTEME	  : SBYTES;
          LIBRE_ORIGINE	  : SBYTES;
          C		  : CHARACTER;
        begin
          for I in 1 .. 40 loop
            C := CHARACTER'VAL( CHARACTER'POS( 'A' ) + I mod 9 );
            DOC( "ALLO", "100" ); DOC( "FENE" ); DOC( "OUVR", "F1" ); DOC( "OUVR", "F2" ); DOC( "RESS", "R1" );
            if I mod 4 = 0 then DOC( "FINI", "C" ); elsif I mod 4 = 1 then DOC( "FINI", "X" ); else DOC( "FINI", "N" ); end if;
            LANCE( EPROUVETTE( C ) );
            if I mod 4 = 0 then RELEVE( EPROUVETTE( C ), CONSTRAINT_ERROR_RAISED ); else RELEVE( EPROUVETTE( C ), NORMAL_EXIT ); end if;
            if I = 4 then LIBRE_SYSTEME := FREE_MEM( SYSTEM_ZONE ); LIBRE_ORIGINE := FREE_MEM( ORIG_ZONE ); end if;
            if I = 20 then SUPPRIME( "F1" ); SUPPRIME( "#R1" ); end if;					--| ILS SONT RECREES AU TOUR SUIVANT
          end loop;
          VERIFIE( FREE_MEM( SYSTEM_ZONE ) >= LIBRE_SYSTEME,
                   "ZONE DU SYSTEME :" & SBYTES'IMAGE( LIBRE_SYSTEME ) & " OCTETS LIBRES AU QUATRIEME LANCEMENT,"
                   & SBYTES'IMAGE( FREE_MEM( SYSTEM_ZONE ) ) & " AU QUARANTIEME" );
          VERIFIE( FREE_MEM( ORIG_ZONE ) = LIBRE_ORIGINE,
                   "ZONE ORIGINE :" & SBYTES'IMAGE( LIBRE_ORIGINE ) & " OCTETS LIBRES AU QUATRIEME LANCEMENT,"
                   & SBYTES'IMAGE( FREE_MEM( ORIG_ZONE ) ) & " AU QUARANTIEME" );
          VERIFIE( TAILLE( "F1" ) = 2000, "F1 :" & INTEGER'IMAGE( TAILLE( "F1" ) ) & " OCTETS AU LIEU DE 2000" );
          VERIFIE( TAILLE( "F2" ) = 4000, "F2 :" & INTEGER'IMAGE( TAILLE( "F2" ) ) & " OCTETS AU LIEU DE 4000" );
          CONTROLE_RESSOURCES( "R1", 20 );
          SUPPRIME( "F1" ); SUPPRIME( "F2" ); SUPPRIME( "#R1" );
        end;

      when 17 =>
        SCENE( N, "HUIT PROGRAMMES A LA FOIS, LE NEUVIEME REFUSE" );
        declare
          R		  : LAUNCH_RESULT;
        begin
          for C in CHARACTER range 'A' .. 'H' loop
            DOC( "ATTE" ); DOC( "OUVR", "F" & C ); DOC( "RESS", "R" & C );
            LANCE( EPROUVETTE( C ) );
            TOURNE( 2 );
          end loop;
          VERIFIE( EN_COURS = 8, NATURAL'IMAGE( EN_COURS ) & " PROGRAMME(S) AU LIEU DE 8" );
          DOC( "OUVR", "INTRUS" );
          R := LANCE( EPROUVETTE( 'I' ) );
          VERIFIE( R = NOT_ENOUGH_MEMORY, "LE NEUVIEME PROGRAMME : " & LAUNCH_RESULT'IMAGE( R ) );
          TOURNE( 5 );
          for C in CHARACTER range 'A' .. 'H' loop
            if C = 'C' or C = 'F' then
              if TACHE_DE( EPROUVETTE( C ) ) /= NO_TSK then
                GLOBALES.GLOBS( GADR( TACHE_DE( EPROUVETTE( C ) ) ) ).all.FIN_FORCEE := TRUE;
              end if;
            else
              if C = 'D' then DOC( "FINI", "E" ); else DOC( "FINI", "N" ); end if;
              LANCE( EPROUVETTE( C ) );
            end if;
            if C = 'D' then RELEVE( EPROUVETTE( C ), OTHER_EXCEPTION_RAISED ); else RELEVE( EPROUVETTE( C ), NORMAL_EXIT ); end if;
            VERIFIE( TAILLE( "F" & C ) = 100, "F" & C & " :" & INTEGER'IMAGE( TAILLE( "F" & C ) ) & " OCTETS AU LIEU DE 100" );
            CONTROLE_RESSOURCES( "R" & C, 1 );
            SUPPRIME( "F" & C ); SUPPRIME( "#R" & C );
          end loop;
          DOC( "FINI", "N" );										--| IL Y A DE NOUVEAU DE LA PLACE
          LANCE( EPROUVETTE( 'I' ) );
          RELEVE( EPROUVETTE( 'I' ), NORMAL_EXIT );
        exception
          when others => ECHEC( "EXCEPTION DANS LA SCENE" );
        end;

      when 18 =>
        SCENE( N, "LA POLICE DU FICHIER DE RESSOURCES D'UN PROGRAMME : NI VUE DES AUTRES, NI GARDEE APRES LUI (LOT 6L)" );
        declare
          P		  : FILE_TYPE;
        begin
          DOC( "ATTE" ); DOC( "POLI", "P1" );								--| LE PROGRAMME A GENEVA 10 DANS SON FICHIER
          LANCE( A );
          TOURNE( 5 );
          VERIFIE( EXISTE( "#P1" ), "LE FICHIER DE POLICES N'A PAS ETE CREE" );
          VERIFIE( not EXISTE( "POLI_RATE" ), "LE PROGRAMME N'A PAS EU LA POLICE DE SON FICHIER (GENEVA 10)" );
          VERIFIE( POLICE( 3, 10 ) = 3 * 128 + 9,								--| LE CACHE ETAIT COMMUN : LE BUREAU AVAIT LA
                   "PENDANT LE PROGRAMME, LE BUREAU A L'ID" & INTEGER'IMAGE( POLICE( 3, 10 ) ) & " POUR GENEVA 10 AU LIEU DE"	--| POLICE DU PROGRAMME
                   & INTEGER'IMAGE( 3 * 128 + 9 ) & " (GENEVA 9 DE LA ROM)" );
          VERIFIE( not FONTS.REAL_FONT( 3, 10 ), "PENDANT LE PROGRAMME, REAL_FONT( 3, 10 ) EST VRAI POUR LE BUREAU" );
          DOC( "FINI", "N" );
          LANCE( A );
          RELEVE( A, NORMAL_EXIT );
          VERIFIE( POLICE( 3, 10 ) = 3 * 128 + 9,								--| PUIS SA POIGNEE, DETRUITE A LA FERMETURE
                   "APRES LE PROGRAMME, LE BUREAU A L'ID" & INTEGER'IMAGE( POLICE( 3, 10 ) ) & " POUR GENEVA 10" );
          DRAW.TEXT_FONT( 3 ); DRAW.TEXT_SIZE( 10 );
          DRAW.MOVE_TO( ( H => 10, V => 30 ) );
          DRAW.DRAW_STRING( "Geneva 10" );
          DRAW.TEXT_FONT( 0 ); DRAW.TEXT_SIZE( 0 );
          OPEN_RES_FILE( P, "P1", RACINE );								--| LE BUREAU OUVRE LE FICHIER : IL VOIT LA
          VERIFIE( POLICE( 3, 10 ) = 3 * 128 + 10,							--| POLICE (LE CACHE EST INVALIDE A
                   "LE FICHIER OUVERT PAR LE BUREAU, L'ID" & INTEGER'IMAGE( POLICE( 3, 10 ) ) & " POUR GENEVA 10" );	--| L'OUVERTURE), PUIS NE LA VOIT PLUS A LA
          VERIFIE( FONTS.REAL_FONT( 3, 10 ), "LE FICHIER OUVERT PAR LE BUREAU, REAL_FONT( 3, 10 ) EST FAUX" );	--| FERMETURE
          CLOSE_RES_FILE( P );
          USE_RES_FILE( RES_AVANT );
          VERIFIE( POLICE( 3, 10 ) = 3 * 128 + 9,
                   "LE FICHIER FERME PAR LE BUREAU, L'ID" & INTEGER'IMAGE( POLICE( 3, 10 ) ) & " POUR GENEVA 10" );
          if EXISTE( "POLI_RATE" ) then SUPPRIME( "POLI_RATE" ); end if;
          SUPPRIME( "#P1" );
        exception
          when others => ECHEC( "EXCEPTION DANS LA SCENE" );
        end;

      when 19 =>
        SCENE( N, "LE MASQUE DES EVENEMENTS EST PROPRE A CHAQUE PROGRAMME (LOT 6M)" );
        declare
          E		  : EVENT_RECORD;
          procedure FRAPPE ( V :LONG; POSTEE :BOOLEAN; OU :STRING ) is					--| POSTER UNE FRAPPE ET VOIR SI ELLE EST
          begin											--| DANS LA FILE
            FLUSH_EVENTS( EVERY_EVENT, NONE );
            POST_EVENT( KEY_DOWN, V, null );
            OS_EVENT_AVAIL( NONE + KEY_DOWN, E );
            if POSTEE then
              VERIFIE( E.WHAT = KEY_DOWN and then E.VALUE = V, OU & " : LA FRAPPE N'EST PAS POSTEE" );
            else
              VERIFIE( E.WHAT = NULL_EVENT, OU & " : LA FRAPPE EST POSTEE" );
            end if;
            FLUSH_EVENTS( EVERY_EVENT, NONE );
          end FRAPPE;
        begin
          DOC( "ATTE" ); DOC( "MASQ" );									--| L'EPROUVETTE MASQUE LE CLAVIER, PUIS
          LANCE( A );										--| ATTEND, AU PREMIER PLAN
          TOURNE( 5 );
          VERIFIE( GLOBALES.INTERACTIVE_TSK /= MOI, "L'EPROUVETTE N'EST PAS AU PREMIER PLAN" );
          FRAPPE( 1, FALSE, "L'EPROUVETTE DEVANT, SON MASQUE SANS LE CLAVIER" );
          SET_EVENT_MASK( EVERY_EVENT );								--| LE MASQUE DU BUREAU NE CHANGE PAS CELUI
          FRAPPE( 2, FALSE, "L'EPROUVETTE DEVANT, APRES SET_EVENT_MASK( EVERY_EVENT ) DU BUREAU" );			--| DE L'EPROUVETTE
          SET_FRONT_PROGRAM( MOI );
          FRAPPE( 3, TRUE, "LE BUREAU DEVANT, SON MASQUE AVEC LE CLAVIER" );					--| NI CELUI DE L'EPROUVETTE LE SIEN
          SET_EVENT_MASK( EVERY_EVENT - KEY_UP );
          DOC( "FINI", "N" );
          LANCE( A );
          RELEVE( A, NORMAL_EXIT );
          FRAPPE( 4, TRUE, "APRES LA FIN DE L'EPROUVETTE" );
        exception
          when others => ECHEC( "EXCEPTION DANS LA SCENE" );
        end;

      when 20 =>
        SCENE( N, "LES FENETRES CACHEES D'UN PROGRAMME SONT RENDUES A SA FIN (LOT 6N)" );
        declare
          W		  : WINDOWS.WINDOW;
        begin
          W := WINDOWS.NEW_WINDOW( ( ( 300, 400 ), ( 400, 600 ) ), "Bureau" );					--| UNE FENETRE DU BUREAU
          DOC( "CACH" ); DOC( "FINI", "N" );								--| LE PROGRAMME LAISSE DEUX FENETRES CACHEES
          LANCE( A );
          RELEVE( A, NORMAL_EXIT );
          WINDOWS.BRING_TO_FRONT( W );									--| EN TETE DE LA LISTE : DERRIERE ELLE, CE QUI
          VERIFIE( WINDOWS."="( WINDOWS.NEXT_OF( W ), WINDOWS.NO_WINDOW ),					--| ETAIT DEVANT (LES FENETRES DU PROGRAMME)
                   "UNE FENETRE CACHEE DU PROGRAMME EST RESTEE DANS LA LISTE (SA ZONE EST RENDUE)" );
          WINDOWS.DISPOSE_WINDOW( W );
          DRAW.SET_PORT( WINDOWS.GET_W_MGR_PORT );
        exception
          when others => ECHEC( "EXCEPTION DANS LA SCENE" );
        end;

      when others =>
        null;
    end case;
    CONTROLE_ETAT;
  exception
    when others =>
      ECHEC( "UNE EXCEPTION SORT DE LA SCENE" );
      CONTROLE_ETAT;
  end JOUE;

--______________________________________________________________________________________________________________________

  procedure BUREAU is
  begin
  MOI := CUR_TSK;											--| LE BANC EST LE BUREAU
  GLOBALES.FINDER_TSK      := MOI;
  GLOBALES.INTERACTIVE_TSK := MOI;
  GLOBALES.INTERACTABLES   := NO_TSK;
  SET_GADR( MOI, MES_GLOBALES'ADDRESS );
  MENUS.SET_MENU_BAR( MENUS.NO_MBAR );

  declare
    NB_DRIVERS		  : SHORT			  := COUNT_RESOURCES( ('D','R','V','R') );
    DRVR			  : DEVICES.DRIVER;
    RES_H			  : MEMORY.HDL;
    ID			  : SHORT;
    RTYP			  : TYPES.RES_TYPE;
    NAME			  : STRING( 1 .. 32 );
  begin
    for I in 1 .. NB_DRIVERS loop
      RES_H := GET_IND_RESOURCE( ('D','R','V','R'), I );
      GET_RES_INFO( RES_H, ID, RTYP, NAME );
      DEVICES.OPEN_DRIVER( DRVR, ID );
    end loop;
  end;
  SET_EVENT_MASK( EVERY_EVENT - KEY_UP );
  DRAW.SET_PORT( WINDOWS.GET_W_MGR_PORT );

  declare
    E			  : EVENT_RECORD;
  begin
    loop
      GET_OS_EVENT( EVERY_EVENT, E );
      exit when E.WHAT = DISK_EVENT;
      delay 0.1;
    end loop;
  end;
  VOL    := MOUNT( FLOPPY_DRVR.FLOPPY_A );
  RACINE := ROOT_FOLDER( VOL );

  declare
    P			  : TEXT_IO.FILE_TYPE;
    package ENTIERS		  is new TEXT_IO.INTEGER_IO( INTEGER );
  begin
    TEXT_IO.OPEN( P, TEXT_IO.IN_FILE, "ESSAI_CHARGEUR.PARAM" );
    ENTIERS.GET( P, SCENE_VOULUE );
    TEXT_IO.CLOSE( P );
  exception
    when others => SCENE_VOULUE := 0;
  end;

  for N in 1 .. NB_SCENES loop
    if SCENE_VOULUE = 0 or SCENE_VOULUE = N then
      JOUE( N );
    end if;
  end loop;

  FLUSH_VOL( VOL );
  TEXT_IO.PUT_LINE( "BILAN" & NATURAL'IMAGE( ECHECS ) & " ECHEC(S)" );
  ASM_CODE.SLIT;
  ASM_CODE.HALTED := TRUE;

exception
  when others =>
    TEXT_IO.PUT_LINE( "  ECHEC EXCEPTION NON RATTRAPEE (VOIR LE MESSAGE QUI SUIT)" );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;
    raise;
  end BUREAU;


  procedure GO is											--| COMME FINDER_CODE.GO
    use SYSTEM;
    STK_SIZE		  : constant SBYTES		  := MES_GLOBALES.STK_SIZE;
    HEAP_SIZE		  : constant SBYTES		  := MES_GLOBALES.MEM_SIZE - STK_SIZE;
    function TO_ADDRESS	  is new UNCHECKED_CONVERSION( ZONE, ADDRESS );
  begin
    NEW_ZONE( HEAP_SIZE, STK_SIZE );
    NOYAU.GO( "Finder", HEAP_SIZE, STK_SIZE, OFFSET_ADDRESS( TO_ADDRESS( GET_ZONE ), INT( MES_GLOBALES.MEM_SIZE ) ),
              BUREAU'ADDRESS );
  end GO;

end	BANC_CHARGEUR;
