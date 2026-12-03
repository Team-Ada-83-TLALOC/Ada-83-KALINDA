--	1	2	3	4	5	6	7	8	9	10	11	12
--
--	ESSAI_CATALOGUE		ESSAI DU CATALOGUE (B-ARBRE) ET DE LA DESTRUCTION D'ELEMENTS, SANS FINDER.
--
--	LANCE PAR scripts/essai_catalogue.sh SUR UNE COPIE DU VOLUME FA. L'ENTREE STANDARD DONNE "I FA" (INSERTION
--	DU VOLUME), PUIS LA SESSION A JOUER : "PREMIERE" OU "SECONDE" (SUR LE MEME VOLUME, APRES ARRET).
--	CHAQUE CONTROLE ECRIT UNE LIGNE "OK ..." OU "ECHEC ..." ; LA DERNIERE LIGNE DONNE LE NOMBRE D'ECHECS.

with TEXT_IO, IO_EXCEPTIONS;
with ASM_CODE, TYPES, MEMORY, KALINDA, FLOPPY_DRVR, COPIE_FICHIERS;
use  TYPES, KALINDA;


				procedure		ESSAI_CATALOGUE
is
  use FILES, EVENTS;

  VOL			: VOLUME;
  RACINE		: FOLDER;
  NOM_VOLUME		: FILNAM;
  ECHECS		: NATURAL		:= 0;

  type ENSEMBLE		is array ( 1 .. 200 ) of BOOLEAN;					--| ELEMENTS Xnnn ATTENDUS (OU VUS)


  procedure CONTROLE ( VRAI :BOOLEAN; LIBELLE :STRING ) is
  begin
    if VRAI then
      TEXT_IO.PUT_LINE( "OK     " & LIBELLE );
    else
      TEXT_IO.PUT_LINE( "ECHEC  " & LIBELLE );
      ECHECS := ECHECS + 1;
    end if;
  end CONTROLE;


  function NOM ( LETTRE :CHARACTER; N :NATURAL ) return STRING is				--| Dnnn, Ennn
    C			: STRING( 1 .. 3 )	:= "000";
    V			: NATURAL		:= N;
  begin
    for I in reverse C'RANGE loop
      C( I ) := CHARACTER'VAL( CHARACTER'POS( '0' ) + V mod 10 );
      V      := V / 10;
    end loop;
    return LETTRE & C;
  end NOM;


  function TEXTE ( F :FILNAM ) return STRING is
  begin
    return F.S( 1 .. NATURAL( F.LEN ) );
  end TEXTE;


  procedure VERIFIE ( LETTRE :CHARACTER; ATTENDUS :ENSEMBLE; LIBELLE :STRING ) is		--| ENUMERER LA RACINE PAR INDICE : ORDRE
    PRECEDENT		: FILNAM		:= ( 0, ( others=> ' ' ) );		--| CROISSANT, NI ABSENT NI EN TROP PARMI
    VUS			: ENSEMBLE		:= ( others=> FALSE );			--| LES NOMS DE LA LETTRE ; PUIS CHAQUE
    EN_ORDRE		: BOOLEAN		:= TRUE;				--| ATTENDU TROUVE PAR SON NOM ET CHAQUE
    PAR_NOM		: BOOLEAN		:= TRUE;				--| ABSENT REFUSE (NAME_ERROR)
    I			: POSITIVE		:= 1;
  begin
    begin
      loop
        declare
          CI		: CATINFO		:= GET_CAT_INFO( ":", RACINE, I );
          N		: constant STRING	:= TEXTE( CI.NAME );
        begin
          if I > 1 and then not ( TEXTE( PRECEDENT ) < N ) then
            EN_ORDRE := FALSE;
          end if;
          PRECEDENT := CI.NAME;
          if N'LENGTH = 4 and then N( 1 ) = LETTRE then
            VUS( NATURAL'VALUE( N( 2 .. 4 ) ) ) := TRUE;
          end if;
        end;
        I := I + 1;
      end loop;
    exception
      when IO_EXCEPTIONS.END_ERROR => null;							--| FIN DE L'ENUMERATION
    end;
    for K in ATTENDUS'RANGE loop
      begin
        declare
          CI		: CATINFO		:= GET_CAT_INFO( ":" & NOM( LETTRE, K ), RACINE );
        begin
          if not ATTENDUS( K ) then PAR_NOM := FALSE; end if;
        end;
      exception
        when IO_EXCEPTIONS.NAME_ERROR =>
          if ATTENDUS( K ) then PAR_NOM := FALSE; end if;
      end;
    end loop;
    CONTROLE( EN_ORDRE,       LIBELLE & " : enumeration en ordre croissant" );
    CONTROLE( VUS = ATTENDUS, LIBELLE & " : enumeration conforme" );
    CONTROLE( PAR_NOM,        LIBELLE & " : recherche par nom conforme" );
  end VERIFIE;


  procedure CREE ( LETTRE :CHARACTER; K :NATURAL ) is
  begin
    CREATE( ":" & NOM( LETTRE, K ) & ":", RACINE );
  end CREE;


  procedure DETRUIT ( CHEMIN :STRING ) is
    F			: FOLDER		:= RACINE;
  begin
    CAT_DELETE( CHEMIN, F );
  end DETRUIT;


  procedure DETRUIT ( LETTRE :CHARACTER; K :NATURAL ) is
  begin
    DETRUIT( ":" & NOM( LETTRE, K ) );
  end DETRUIT;


  procedure REFUS ( CHEMIN :STRING; ATTENDUE :STRING; LIBELLE :STRING ) is			--| LA DESTRUCTION DOIT ETRE REFUSEE
  begin
    DETRUIT( CHEMIN );
    CONTROLE( FALSE, LIBELLE & " : acceptee" );
  exception
    when IO_EXCEPTIONS.USE_ERROR  => CONTROLE( ATTENDUE = "USE",  LIBELLE & " : USE_ERROR" );
    when IO_EXCEPTIONS.NAME_ERROR => CONTROLE( ATTENDUE = "NAME", LIBELLE & " : NAME_ERROR" );
  end REFUS;


  function VALENCE ( CHEMIN :STRING ) return NATURAL is
    CI			: CATINFO		:= GET_CAT_INFO( CHEMIN, RACINE );
  begin
    return NATURAL( CI.VALENCE );
  end VALENCE;


  function LIBRES return LONG is								--| BLOCS D'ALLOCATION LIBRES DU VOLUME
  begin
    return LONG( GET_VOL_INFO( VOL ).NBOFFREEALB );
  end LIBRES;


  function PREMIER_BLOC ( CHEMIN :STRING ) return LONG is
    CI			: CATINFO		:= GET_CAT_INFO( CHEMIN, RACINE );
  begin
    return LONG( CI.DAT_ALB1 );
  end PREMIER_BLOC;


  function CORBEILLE return FOLDER is									--| LE DOSSIER CORBEILLE DU VOLUME : L'ELEMENT DE LA RACINE
    I	: POSITIVE := 1;										--| QUI PORTE L'IDENTIFICATEUR 2 (VOIR FORMAT)
  begin
    loop
      declare
        CI	: CATINFO := GET_CAT_INFO( ":", RACINE, I );
      begin
        if CI.ELTTYPE = FOLDER_ELT and then CI.IFOL = 2 then
          return ACCESS_FOLDER( ":" & TEXTE( CI.NAME ), RACINE );
        end if;
      end;
      I := I + 1;
    end loop;
  end CORBEILLE;


  procedure DEPLACE ( CHEMIN :STRING; VERS :STRING ) is							--| DEPLACER UN ELEMENT DE LA RACINE DANS LE DOSSIER VERS
  begin
    CAT_MOVE( CHEMIN, RACINE, ACCESS_FOLDER( VERS, RACINE ) );
  end DEPLACE;


  procedure REFUS_DEPL ( CHEMIN, VERS :STRING; ATTENDUE :STRING; LIBELLE :STRING ) is				--| LE DEPLACEMENT DOIT ETRE REFUSE
  begin
    DEPLACE( CHEMIN, VERS );
    CONTROLE( FALSE, LIBELLE & " : accepte" );
  exception
    when IO_EXCEPTIONS.USE_ERROR  => CONTROLE( ATTENDUE = "USE",  LIBELLE & " : USE_ERROR" );
    when IO_EXCEPTIONS.NAME_ERROR => CONTROLE( ATTENDUE = "NAME", LIBELLE & " : NAME_ERROR" );
  end REFUS_DEPL;


  procedure VIDE ( F :FOLDER ) is									--| DETRUIRE TOUT LE CONTENU D'UN DOSSIER, EN PROFONDEUR
  begin												--| (COMME LE FINDER VIDE LA CORBEILLE) : LE PREMIER ELEMENT,
    loop												--| TANT QU'IL Y EN A UN
      declare
        CI	: CATINFO;
        D	: FOLDER := F;
      begin
        begin
          CI := GET_CAT_INFO( ":", F, 1 );
        exception
          when IO_EXCEPTIONS.END_ERROR => exit;
        end;
        if CI.ELTTYPE = FOLDER_ELT then
          VIDE( ACCESS_FOLDER( ":" & TEXTE( CI.NAME ), F ) );
        end if;
        CAT_DELETE( ":" & TEXTE( CI.NAME ), D );
      end;
    end loop;
  end VIDE;


				----------------------------------------------------------
				--  PREMIERE SESSION : CREER, DETRUIRE, RECREER, FICHIERS --
				----------------------------------------------------------

  procedure PREMIERE is
    N_DOSSIERS		: constant		:= 150;
    D			: ENSEMBLE		:= ( others=> FALSE );
    L1, L5		: LONG;
  begin
    TEXT_IO.PUT_LINE( "PHASE 1 : CREATION DE 150 DOSSIERS" );
    for K in 1 .. N_DOSSIERS loop
      CREE( 'D', K ); D( K ) := TRUE;
    end loop;
    VERIFIE( 'D', D, "150 dossiers crees" );
    L1 := LIBRES;
    TEXT_IO.PUT_LINE( "BLOCS LIBRES APRES LA PHASE 1 :" & LONG'IMAGE( L1 ) );

    TEXT_IO.PUT_LINE( "PHASE 2 : DESTRUCTION DE 130 DOSSIERS DANS LE DESORDRE" );
    for J in 1 .. 130 loop
      declare
        K		: constant NATURAL	:= ( J * 67 ) mod N_DOSSIERS + 1;		--| 67 PREMIER AVEC 150 : PERMUTATION
      begin
        DETRUIT( 'D', K ); D( K ) := FALSE;
      end;
      if J mod 26 = 0 then
        VERIFIE( 'D', D, "apres" & NATURAL'IMAGE( J ) & " destructions" );
      end if;
    end loop;

    TEXT_IO.PUT_LINE( "PHASE 3 : RECREATION DES 130 DOSSIERS" );
    for K in 1 .. N_DOSSIERS loop
      if not D( K ) then CREE( 'D', K ); D( K ) := TRUE; end if;
    end loop;
    VERIFIE( 'D', D, "130 dossiers recrees" );
    TEXT_IO.PUT_LINE( "BLOCS LIBRES APRES LA PHASE 3 :" & LONG'IMAGE( LIBRES ) );
    CONTROLE( LIBRES = L1, "recreation sans allocation au catalogue (noeuds recycles)" );

    TEXT_IO.PUT_LINE( "PHASE 4 : DESTRUCTION DE TOUS LES DOSSIERS" );
    for K in reverse 1 .. N_DOSSIERS loop
      DETRUIT( 'D', K ); D( K ) := FALSE;
    end loop;
    VERIFIE( 'D', D, "tous detruits" );

    TEXT_IO.PUT_LINE( "PHASE 5 : FICHIERS FRAGMENTES, EXTENSIONS AU-DELA DU TRIPLET" );
    L5 := LIBRES;
    CREATE( ":F1", RACINE );
    CREATE( ":F2", RACINE );
    declare
      F1, F2		: FILE_TYPE;
      ALB1		: LONG;
    begin
      OPEN( F1, INOUT_FILE, ":F1", "", RACINE );
      OPEN( F2, INOUT_FILE, ":F2", "", RACINE );
      for PAS in 1 .. 12 loop									--| CROISSANCES ALTERNEES : EXTENSIONS DISJOINTES
        SET_SIZE( F1, PAS * 4 * 512 );
        SET_SIZE( F2, PAS * 4 * 512 );
      end loop;
      CLOSE( F1 );
      ALB1 := PREMIER_BLOC( ":F1" );
      TEXT_IO.PUT_LINE( "F1 COMMENCE AU BLOC" & LONG'IMAGE( ALB1 ) );
      REFUS( ":F2", "USE", "destruction d'un fichier ouvert" );
      DETRUIT( ":F1" );										--| PAR NOM
      DELETE( F2 );										--| PAR FICHIER OUVERT
      TEXT_IO.PUT_LINE( "BLOCS LIBRES AVANT F1 ET F2, APRES LEUR DESTRUCTION :" & LONG'IMAGE( L5 ) & LONG'IMAGE( LIBRES ) );
      CONTROLE( LIBRES = L5, "les 96 blocs de F1 et F2 rendus au volume (12 extensions chacun)" );
      REFUS( ":F1", "NAME", "destruction d'un fichier deja detruit" );
      REFUS( ":F2", "NAME", "destruction d'un fichier detruit ouvert" );
      CREATE( ":F3", RACINE );
      OPEN( F1, INOUT_FILE, ":F3", "", RACINE );
      SET_SIZE( F1, 4 * 512 );
      CLOSE( F1 );
      TEXT_IO.PUT_LINE( "F3 COMMENCE AU BLOC" & LONG'IMAGE( PREMIER_BLOC( ":F3" ) ) );
      CONTROLE( PREMIER_BLOC( ":F3" ) = ALB1, "blocs de F1 rendus au volume et repris par F3" );
    end;

    TEXT_IO.PUT_LINE( "PHASE 6 : REFUS ET VALENCE" );
    CREATE( ":P:", RACINE );
    CREATE( ":P:Q:", RACINE );
    CONTROLE( VALENCE( ":P" ) = 1, "valence de P apres creation de Q" );
    REFUS( ":P", "USE", "destruction d'un dossier non vide" );
    REFUS( TEXTE( NOM_VOLUME ) & ":", "USE", "destruction de la racine" );
    REFUS( ":R", "NAME", "destruction d'un element absent" );
    DETRUIT( ":P:Q" );
    CONTROLE( VALENCE( ":P" ) = 0, "valence de P apres destruction de Q" );
    DETRUIT( ":P" );

    TEXT_IO.PUT_LINE( "PHASE 6B : DEPLACEMENTS (CAT_MOVE)" );
    CREATE( ":M:", RACINE );
    CREATE( ":N:", RACINE );
    CREATE( ":G",  RACINE );
    DEPLACE( ":N", ":M" );
    CONTROLE( VALENCE( ":M" ) = 1, "dossier N deplace dans M : valence de M" );
    CONTROLE( VALENCE( ":M:N" ) = 0, "dossier N retrouve sous M" );
    REFUS( ":N", "NAME", "N n'est plus a la racine" );
    DEPLACE( ":G", ":M:N" );
    CONTROLE( VALENCE( ":M:N" ) = 1, "fichier G deplace dans M:N : valence de N" );
    CONTROLE( PREMIER_BLOC( ":M:N:G" ) >= 0, "fichier G retrouve sous M:N" );
    REFUS_DEPL( ":M", ":M:N", "USE", "deplacement de M dans sa descendance" );
    REFUS_DEPL( ":M", ":M", "USE", "deplacement de M dans lui-meme" );
    REFUS_DEPL( ":Z", ":M", "NAME", "deplacement d'un element absent" );
    CREATE( ":H:", RACINE );
    CREATE( ":M:H:", RACINE );
    REFUS_DEPL( ":H", ":M", "USE", "deplacement sur un nom deja pris" );
    DETRUIT( ":M:H" );
    DETRUIT( ":H" );
    CREATE( ":K", RACINE );
    declare
      FK	: FILE_TYPE;
    begin
      OPEN( FK, INOUT_FILE, ":K", "", RACINE );
      REFUS_DEPL( ":K", ":M", "USE", "deplacement d'un fichier ouvert" );
      CLOSE( FK );
    end;
    DETRUIT( ":K" );
    declare
      T	: constant FOLDER	:= CORBEILLE;
      V	: NATURAL;
    begin
      V := NATURAL( GET_CAT_INFO( ":", T ).VALENCE );
      CAT_MOVE( ":M", RACINE, T );
      CONTROLE( NATURAL( GET_CAT_INFO( ":", T ).VALENCE ) = V + 1, "M jete a la Corbeille : valence de la Corbeille" );
      CONTROLE( NATURAL( GET_CAT_INFO( ":M:N", T ).VALENCE ) = 1, "M:N:G retrouve dans la Corbeille" );
      CREATE( ":X:", RACINE );
      begin
        CAT_MOVE( ":", T, ACCESS_FOLDER( ":X", RACINE ) );
        CONTROLE( FALSE, "deplacement de la Corbeille : accepte" );
      exception
        when IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.NAME_ERROR => CONTROLE( TRUE, "deplacement de la Corbeille refuse" );
      end;
      DETRUIT( ":X" );
    end;

    TEXT_IO.PUT_LINE( "PHASE 6C : COPIE (COPIE_FICHIERS)" );
    declare
      procedure ECRIT is new FILES.OUTPUT( UBYTE );
      procedure LIT   is new FILES.INPUT ( UBYTE );
      F		: FILE_TYPE;
      O		: UBYTE;
      BON		: BOOLEAN;
      FI		: FINFO;
      C, K	: FOLDER;
      L6		: constant LONG	:= LIBRES;

      procedure RELIT ( NOM :STRING; DANS :FOLDER; TAILLE, PAS, DEPART :NATURAL; LIBELLE :STRING ) is		--| RELIRE UNE PARTIE OCTET PAR OCTET (LA MARQUE DOIT AVANCER)
      begin
        OPEN( F, IN_FILE, NOM, "", DANS );
        CONTROLE( SIZE( F ) = TAILLE, LIBELLE & " : taille" );
        BON := TRUE;
        for I in 0 .. TAILLE - 1 loop
          LIT( F, O );
          if O /= UBYTE( ( I * PAS + DEPART ) mod 256 ) then BON := FALSE; end if;
        end loop;
        CLOSE( F );
        CONTROLE( BON, LIBELLE & " : contenu" );
      end RELIT;

    begin
      CREATE( ":C:", RACINE );
      CREATE( ":C:F", RACINE );
      CREATE( ":C:#F", RACINE );
      CREATE( ":C:D:", RACINE );
      C := ACCESS_FOLDER( ":C", RACINE );
      OPEN( F, INOUT_FILE, ":F", "", C );								--| 1300 OCTETS DE DONNEES : DEUX BLOCS ET UNE FIN
      for I in 0 .. 1299 loop ECRIT( F, UBYTE( ( I * 7 ) mod 256 ) ); end loop;
      CLOSE( F );
      OPEN( F, INOUT_FILE, ":#F", "", C );								--| 100 OCTETS DE RESSOURCES (ELEMENT "#F")
      for I in 0 .. 99 loop ECRIT( F, UBYTE( ( I * 3 + 1 ) mod 256 ) ); end loop;
      CLOSE( F );
      GET_F_INFO( ":F", C, FI );
      FI.FILETYPE := ('T','E','X','T');
      FI.CREATOR  := ('K','A','L','I');
      SET_F_INFO( ":F", C, FI );
      RELIT( ":F", C, 1300, 7, 0, "donnees de F relues" );

      COPIE_FICHIERS.COPIE( "C", RACINE, "Copie de C", RACINE );
      K := ACCESS_FOLDER( ":Copie de C", RACINE );
      CONTROLE( VALENCE( ":Copie de C" ) = 3, "copie de C : trois elements (F, #F, D)" );
      CONTROLE( VALENCE( ":Copie de C:D" ) = 0, "sous-dossier D copie" );
      RELIT( ":F", K, 1300, 7, 0, "donnees de F copiees" );
      RELIT( ":#F", K, 100, 3, 1, "ressources de F copiees" );
      GET_F_INFO( ":F", K, FI );
      CONTROLE( FI.FILETYPE = ('T','E','X','T') and FI.CREATOR = ('K','A','L','I'), "type et createur copies" );
      CONTROLE( VALENCE( ":C" ) = 3, "original intact" );
      COPIE_FICHIERS.COPIE( "F", C, "Copie de F", C );
      RELIT( ":Copie de F", C, 1300, 7, 0, "fichier F duplique dans C : donnees" );
      RELIT( ":#Copie de F", C, 100, 3, 1, "fichier F duplique dans C : ressources" );
      begin
        COPIE_FICHIERS.COPIE( "C", RACINE, "Copie de C", RACINE );
        CONTROLE( FALSE, "copie sur un nom pris : acceptee" );
      exception
        when IO_EXCEPTIONS.USE_ERROR => CONTROLE( TRUE, "copie sur un nom pris : USE_ERROR" );
      end;
      VIDE( C );
      DETRUIT( ":C" );
      VIDE( K );
      DETRUIT( ":Copie de C" );
      CONTROLE( LIBRES = L6, "blocs de l'original et de la copie rendus" );
    end;

    TEXT_IO.PUT_LINE( "PHASE 7 : ETAT LAISSE A LA SECONDE SESSION" );
    for K in 1 .. 20 loop
      CREE( 'E', K );
    end loop;
  end PREMIERE;


				---------------------------------------------------------
				--  SECONDE SESSION : RELIRE APRES ARRET, PUIS NETTOYER --
				---------------------------------------------------------

  procedure SECONDE is
    E			: ENSEMBLE		:= ( others=> FALSE );
  begin
    TEXT_IO.PUT_LINE( "PHASE 8 : RELECTURE APRES ARRET ET RELANCE" );
    E( 1 .. 20 ) := ( others=> TRUE );
    VERIFIE( 'E', E, "20 dossiers relus" );
    CONTROLE( PREMIER_BLOC( ":F3" ) > 0, "fichier F3 relu" );
    for K in 1 .. 20 loop
      DETRUIT( 'E', K ); E( K ) := FALSE;
    end loop;
    DETRUIT( ":F3" );
    CONTROLE( VALENCE( ":" ) >= 0, "racine relue" );							--| LA CORBEILLE LAISSEE PAR LA PREMIERE SESSION, RELUE
    declare
      T	: FOLDER	:= CORBEILLE;
    begin
      CONTROLE( NATURAL( GET_CAT_INFO( ":M:N", T ).VALENCE ) = 1, "Corbeille relue apres relance : M:N:G" );
      VIDE( T );											--| LA VIDER COMME LE FINDER
      begin
        declare
          CI	: CATINFO := GET_CAT_INFO( ":", T, 1 );
        begin
          CONTROLE( FALSE, "Corbeille videe : il reste " & TEXTE( CI.NAME ) );
        end;
      exception
        when IO_EXCEPTIONS.END_ERROR => CONTROLE( TRUE, "Corbeille videe" );
      end;
    end;
    VERIFIE( 'E', E, "tout nettoye" );
    REFUS( ":F3", "NAME", "F3 detruit" );
  end SECONDE;


begin
  ASM_CODE.ALIT;

  declare										--| OUVRIR LES PILOTES, COMME LE FINDER
    NB_DRIVERS		: SHORT			:= RESOURCES.COUNT_RESOURCES( ('D','R','V','R') );
    DRVR		: DEVICES.DRIVER;
    RES_H		: MEMORY.HDL;
    ID			: SHORT;
    RTYP		: TYPES.RES_TYPE;
    NAME		: STRING( 1 .. 32 );
  begin
    for I in 1 .. NB_DRIVERS loop
      RES_H := RESOURCES.GET_IND_RESOURCE( ('D','R','V','R'), I );
      RESOURCES.GET_RES_INFO( RES_H, ID, RTYP, NAME );
      DEVICES.OPEN_DRIVER( DRVR, ID );
    end loop;
  end;

  declare										--| ATTENDRE L'INSERTION DU VOLUME
    E			: EVENTS.EVENT_RECORD;
  begin
    loop
      EVENTS.GET_OS_EVENT( EVENTS.EVERY_EVENT, E );
      exit when E.WHAT = EVENTS.DISK_EVENT;
      delay 0.1;
    end loop;
  end;

  VOL    := MOUNT( FLOPPY_DRVR.FLOPPY_A );
  RACINE := ROOT_FOLDER( VOL );
  NAME_OF_VOL( VOL, NOM_VOLUME );
  TEXT_IO.PUT_LINE( "VOLUME " & TEXTE( NOM_VOLUME ) & " MONTE" );

  declare										--| LA SESSION A JOUER
    LIGNE		: STRING( 1 .. 32 );
    L			: NATURAL;
  begin
    TEXT_IO.GET_LINE( LIGNE, L );
    if L >= 7 and then LIGNE( 1 .. 7 ) = "SECONDE" then
      SECONDE;
    else
      PREMIERE;
    end if;
  end;

  TEXT_IO.PUT_LINE( "BILAN" & NATURAL'IMAGE( ECHECS ) & " ECHEC(S)" );
  ASM_CODE.SLIT;
  ASM_CODE.HALTED := TRUE;

exception
  when others =>
    TEXT_IO.PUT_LINE( "ECHEC  EXCEPTION INATTENDUE (VOIR LE MESSAGE QUI SUIT)" );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;
    raise;
end ESSAI_CATALOGUE;
