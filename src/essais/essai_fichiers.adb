--        ESSAI_FICHIERS                BANC DE FILES (LOT 6H), SANS BUREAU
--
--        LANCE PAR scripts/essai_fichiers.sh, UNE GRAINE PAR EXECUTION, SUR UNE COPIE NEUVE DU VOLUME FA. L'ENTREE STANDARD
--        DONNE "I FA" (INSERTION DU VOLUME) ; LE FICHIER ESSAI_FICHIERS.PARAM DU REPERTOIRE COURANT DONNE LA GRAINE, LE
--        NOMBRE D'OPERATIONS ET, S'IL VAUT 1, UN TROISIEME NOMBRE QUI FAIT TRACER CHAQUE OPERATION.
--
--        OPERATIONS TIREES AU HASARD : CREATE (FICHIERS ET DOSSIERS), CAT_DELETE, RENAME, CAT_MOVE, OPEN (PLUSIEURS CHEMINS
--        D'ACCES, PARFOIS SUR LE MEME FICHIER), CLOSE, ECRITURES ET LECTURES DE BLOCS DE TOUTES TAILLES, SET_INDEX, SET_SIZE
--        (ALLONGER ET RACCOURCIR), ALLOCATE, GET_F_INFO ET SET_F_INFO, GET_CAT_INFO ET SET_CAT_INFO, ACCESS_FOLDER,
--        FLUSH_FILE, FLUSH_VOL, DELETE D'UN FICHIER OUVERT, UNMOUNT PUIS MOUNT, ET DES APPELS QUI DOIVENT ETRE REFUSES.
--        LES ELEMENTS SONT DESIGNES DE PLUSIEURS FACONS : ":NOM" DEPUIS LEUR DOSSIER, CHEMIN DEPUIS LA RACINE, CHEMIN COMPLET
--        "VOLUME:...", REMONTEE "::NOM" DEPUIS UN SOUS-DOSSIER, ET LE NOM DANS UNE AUTRE CASSE. LES NOMS SONT TIRES D'UN
--        PETIT JEU (POUR SE HEURTER, A LA CASSE PRES) OU FABRIQUES. UNE GRAINE SUR CINQ REMPLIT D'ABORD LE VOLUME D'UN
--        LEST, POUR ESSAYER LE VOLUME PLEIN ; UNE SUR DIX CREE AVANT LUI 56 DOSSIERS, POUR QUE L'ARBRE DU CATALOGUE AIT A
--        GRANDIR SUR UN VOLUME PLEIN.
--
--        LE MODELE : UN ARBRE D'ELEMENTS (DOSSIER PARENT, NOM, GENRE) ; POUR UN FICHIER SA LONGUEUR ET SON CONTENU, OCTET
--        PAR OCTET (-1 : INDEFINI, APRES UN ALLONGEMENT SANS ECRITURE) ; POUR UN CHEMIN D'ACCES SON FICHIER, SON MODE ET SA
--        MARQUE. LES REGLES ATTENDUES SONT CELLES DU LOT 6H :
--          - DEUX NOMS D'UN MEME DOSSIER NE PEUVENT PAS ETRE EGAUX A LA CASSE PRES ; UN NOM EST TROUVE DANS TOUTE CASSE ET
--            RENDU COMME IL A ETE ECRIT ; RENAME PEUT CHANGER LA CASSE D'UN NOM ;
--          - NAME_ERROR POUR UN ELEMENT ABSENT, UN NOM INCORRECT, UN FICHIER RENOMME AVEC OU SANS LE "#" DE TETE QU'IL N'AVAIT
--            PAS OU QU'IL AVAIT (LE "#" DIT QUELLE PARTIE DU FICHIER PORTE LE CONTENU) ; USE_ERROR POUR UN NOM PRIS, UN DOSSIER NON VIDE, UN
--            FICHIER OUVERT QUE L'ON DETRUIT OU DEPLACE, LA CORBEILLE, UN DOSSIER DEPLACE DANS SA DESCENDANCE, UN VOLUME
--            PLEIN ; MODE_ERROR POUR UNE ECRITURE PAR UN CHEMIN IN_FILE ; END_ERROR POUR UNE LECTURE AU-DELA DE LA FIN ;
--            STATUS_ERROR POUR UN FICHIER QUI N'EST PAS OUVERT ;
--          - UNE OPERATION REFUSEE NE CHANGE RIEN ;
--          - TOUS LES CHEMINS D'ACCES D'UN FICHIER VOIENT LA MEME LONGUEUR ET LE MEME CONTENU ; RACCOURCIR RAMENE LES
--            MARQUES A LA FIN ET REND LES BLOCS AU VOLUME ; LA MARQUE VA DE 0 A LA FIN, ET PEUT ETRE POSEE AU-DELA ;
--          - SET_F_INFO NE CHANGE NI LA VALENCE NI LES IDENTIFICATEURS ; FLUSH_VOL MET LE CATALOGUE A JOUR, FICHIERS
--            OUVERTS COMPRIS.
--
--        APRES CHAQUE OPERATION, CHAQUE CHEMIN D'ACCES EST COMPARE AU MODELE (OUVERT, MODE, LONGUEUR, MARQUE). DE TEMPS EN
--        TEMPS, APRES UN REMONTAGE ET A LA FIN, TOUT LE VOLUME EST COMPARE : CHAQUE DOSSIER ENUMERE PAR INDICE (ORDRE
--        CROISSANT, NI ABSENT NI EN TROP, VALENCE), CHAQUE FICHIER RELU EN ENTIER, LES LONGUEURS DU CATALOGUE, LES NOMBRES
--        DE FICHIERS ET DE DOSSIERS DU VOLUME. A LA FIN LE VOLUME EST DEMONTE, OU BIEN, UNE GRAINE SUR TROIS, LAISSE MONTE
--        AVEC SES FICHIERS OUVERTS APRES UN FLUSH_VOL (COMME UNE COUPURE) ; LE SCRIPT PASSE ALORS SON IMAGE A
--        scripts/verifie_volume.py, QUI CONTROLE LES B-ARBRES, LES EXTENSIONS ET LA CARTE DES BLOCS.

with TEXT_IO, IO_EXCEPTIONS, UNCHECKED_DEALLOCATION;
with ASM_CODE, TYPES, MEMORY, KALINDA, FLOPPY_DRVR;
use  TYPES, KALINDA;

          procedure		ESSAI_FICHIERS	is

  use FILES, DRAW;

  MAXE			  : constant		  := 140;						--| ELEMENTS DU MODELE
  MAXO			  : constant		  := 40_000;					--| OCTETS D'UN FICHIER DU MODELE
  MAXH			  : constant		  := 8;						--| CHEMINS D'ACCES OUVERTS
  MARGE			  : constant		  := 12;						--| BLOCS LIBRES EN DECA DESQUELS LE VOLUME PEUT SE DIRE PLEIN
  NB_SORTES		  : constant		  := 18;

  type CONTENU		  is array ( INTEGER range 0 .. MAXO - 1 ) of SHORT;				--| -1 : OCTET INDEFINI
  type A_CONTENU		  is access CONTENU;
  procedure LIBERE		  is new UNCHECKED_DEALLOCATION( CONTENU, A_CONTENU );
  type ELEMENT		  is record
                                    PRIS	: BOOLEAN	  := FALSE;
                                    DOSSIER	: BOOLEAN	  := FALSE;
                                    PARENT	: NATURAL	  := 0;						--| 0 : C'EST LA RACINE
                                    NOM		: STRING( 1 .. 31 );
                                    LN		: NATURAL	  := 0;
                                    L		: NATURAL	  := 0;						--| FIN LOGIQUE D'UN FICHIER
                                    C		: A_CONTENU := null;					--| null : CONTENU NON SUIVI (LE LEST)
                                    INFO_CONNUE	: BOOLEAN	  := FALSE;					--| SET_F_INFO EST PASSE
                                    FTYPE, CREAT	: OS_TYPE;
                                    LIEU	: DRAW.POINT;
                                  end record;
  type ACCES		  is record
                                    PRIS	: BOOLEAN	  := FALSE;
                                    F		: FILE_TYPE;
                                    EL		: NATURAL	  := 0;
                                    MODE	: FILE_MODE := IN_FILE;
                                    MARQUE	: NATURAL	  := 0;
                                  end record;
  type ISSUE		  is ( BIEN, NOM_E, USAGE_E, MODE_E, FIN_E, ETAT_E );

  E			  : array ( 1 .. MAXE ) of ELEMENT;
  H			  : array ( 1 .. MAXH ) of ACCES;
  VOL			  : VOLUME;
  RACINE			  : FOLDER;
  NOM_VOLUME		  : FILNAM;
  GERME			  : LONG			  := 1;
  GRAINE, NB_OPS, TRACE	  : INTEGER		  := 1;
  ECHEC			  : exception;
  RAISON			  : STRING( 1 .. 300 );
  LR			  : NATURAL		  := 0;
  DERNIERE		  : STRING( 1 .. 300 );
  LD			  : NATURAL		  := 0;
  VUE			  : ISSUE			  := BIEN;					--| L'ISSUE DU DERNIER APPEL TENTE
  COMPTES			  : array ( INTEGER range 0 .. NB_SORTES - 1 ) of NATURAL := ( others => 0 );
  REFUS, PLEINS		  : NATURAL		  := 0;						--| APPELS REFUSES COMME ATTENDU ; VOLUME PLEIN
  OCTETS_ECRITS, OCTETS_LUS	  : LONG_LONG		  := 0;
  MAX_ELEMENTS		  : NATURAL		  := 0;
  LESTE			  : BOOLEAN		  := FALSE;
  CH			  : STRING( 1 .. 600 );							--| LE CHEMIN TIRE PAR DESIGNE
  LCH			  : NATURAL		  := 0;
  DCH			  : FOLDER;								--| ET SON DOSSIER DE DEPART

  JEU			  : constant array ( 1 .. 18 ) of STRING( 1 .. 8 ) :=
                                  ( "a       ", "A       ", "b       ", "B       ", "Lettre  ", "LETTRE  ", "lettre  ", "Zoo     ",
                                    "zoo     ", "ZOO     ", "abc     ", "Abc     ", "aBC     ", "ete     ", "x 1     ", "X 1     ",
                                    "Desktop ", "DESKTOP " );


  function  HASARD		  ( N :LONG ) return LONG is
    HI			  : constant LONG		  := GERME / 127_773;
    LO			  : constant LONG		  := GERME mod 127_773;
  begin
    GERME := 16_807 * LO - 2_836 * HI;
    if GERME <= 0 then GERME := GERME + 2_147_483_647; end if;
    return GERME mod N;
  end HASARD;

  function  ENTRE		  ( A, B :INTEGER ) return INTEGER is
  begin
    return A + INTEGER( HASARD( LONG( B - A + 1 ) ) );
  end ENTRE;

  function  IMG		  ( N :INTEGER ) return STRING is
    S			  : constant STRING		  := INTEGER'IMAGE( N );
  begin
    if N < 0 then return S; end if;
    return S( S'FIRST + 1 .. S'LAST );
  end IMG;

  function  LISIBLE		  ( S :STRING ) return STRING is						--| POUR LA TRACE : LES CODES HORS ASCII EN "~"
    R			  : STRING( 1 .. S'LENGTH )	  := S;
  begin
    for I in R'RANGE loop
      if R( I ) < ' ' or R( I ) > '~' then R( I ) := '~'; end if;
    end loop;
    return R;
  end LISIBLE;

  procedure NOTE		  ( S :STRING ) is
    L			  : NATURAL		  := S'LENGTH;
  begin
    if L > DERNIERE'LENGTH then L := DERNIERE'LENGTH; end if;
    DERNIERE( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 ); LD := L;
  end NOTE;

  procedure ECHOUE		  ( S :STRING ) is
    L			  : NATURAL		  := S'LENGTH;
  begin
    if L > RAISON'LENGTH then L := RAISON'LENGTH; end if;
    RAISON( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 ); LR := L;
    raise ECHEC;
  end ECHOUE;

  function  TEXTE		  ( F :FILNAM ) return STRING is
  begin
    return F.S( 1 .. NATURAL( F.LEN ) );
  end TEXTE;

  function  NOM_DE		  ( I :NATURAL ) return STRING is
  begin
    return E( I ).NOM( 1 .. E( I ).LN );
  end NOM_DE;

  function  MAJ		  ( C :CHARACTER ) return CHARACTER is						--| COMME FILES : LATIN-1, LETTRES ACCENTUEES COMPRISES
    K			  : constant NATURAL	  := CHARACTER'POS( C );
  begin
    if ( K >= 97 and K <= 122 ) or ( K >= 224 and K <= 254 and K /= 247 ) then return CHARACTER'VAL( K - 32 ); end if;
    return C;
  end MAJ;

  function  MEME_NOM	  ( A, B :STRING ) return BOOLEAN is						--| EGAUX A LA CASSE PRES
  begin
    if A'LENGTH /= B'LENGTH then return FALSE; end if;
    for I in INTEGER range 0 .. A'LENGTH - 1 loop
      if MAJ( A( A'FIRST + I ) ) /= MAJ( B( B'FIRST + I ) ) then return FALSE; end if;
    end loop;
    return TRUE;
  end MEME_NOM;

  function  CHERCHE		  ( PARENT :NATURAL; NOM :STRING ) return NATURAL is				--| L'ELEMENT DE CE NOM (A LA CASSE PRES), OU 0
  begin
    for I in E'RANGE loop
      if E( I ).PRIS and then E( I ).PARENT = PARENT and then MEME_NOM( NOM_DE( I ), NOM ) then return I; end if;
    end loop;
    return 0;
  end CHERCHE;

  function  NB_DANS		  ( PARENT :NATURAL ) return NATURAL is
    N			  : NATURAL		  := 0;
  begin
    for I in E'RANGE loop
      if E( I ).PRIS and then E( I ).PARENT = PARENT then N := N + 1; end if;
    end loop;
    return N;
  end NB_DANS;

  function  NB_ELEMENTS	  return NATURAL is
    N			  : NATURAL		  := 0;
  begin
    for I in E'RANGE loop
      if E( I ).PRIS then N := N + 1; end if;
    end loop;
    return N;
  end NB_ELEMENTS;

  function  PLACE_LIBRE	  return NATURAL is								--| UNE PLACE DU MODELE, OU 0
  begin
    for I in E'RANGE loop
      if not E( I ).PRIS then return I; end if;
    end loop;
    return 0;
  end PLACE_LIBRE;

  function  OUVERTS		  ( I :NATURAL ) return NATURAL is						--| CHEMINS D'ACCES OUVERTS SUR L'ELEMENT I
    N			  : NATURAL		  := 0;
  begin
    for K in H'RANGE loop
      if H( K ).PRIS and then H( K ).EL = I then N := N + 1; end if;
    end loop;
    return N;
  end OUVERTS;

  function  DESCEND_DE	  ( I, ANCETRE :NATURAL ) return BOOLEAN is					--| I EST ANCETRE OU DANS SA DESCENDANCE
    J			  : NATURAL		  := I;
  begin
    while J /= 0 loop
      if J = ANCETRE then return TRUE; end if;
      J := E( J ).PARENT;
    end loop;
    return FALSE;
  end DESCEND_DE;

  function  CHEMIN		  ( I :NATURAL ) return STRING is						--| DEPUIS LA RACINE : ":A:B" ; LA RACINE : ""
  begin
    if I = 1 then return ""; end if;
    return CHEMIN( E( I ).PARENT ) & ":" & NOM_DE( I );
  end CHEMIN;

  function  DOSSIER_DE	  ( I :NATURAL ) return FOLDER is
  begin
    if I = 1 then return RACINE; end if;
    return ACCESS_FOLDER( CHEMIN( I ), RACINE );
  end DOSSIER_DE;

  function  UN_ELEMENT	  ( DOSSIERS, FICHIERS :BOOLEAN; PREMIER :POSITIVE ) return NATURAL is		--| UN ELEMENT AU HASARD PARMI CEUX DU GENRE VOULU,
    N			  : NATURAL		  := 0;						--| A PARTIR DE LA PLACE PREMIER ; 0 S'IL N'Y EN A PAS
    K			  : NATURAL;
  begin
    for I in PREMIER .. MAXE loop
      if E( I ).PRIS and then ( ( E( I ).DOSSIER and DOSSIERS ) or ( not E( I ).DOSSIER and FICHIERS ) ) then N := N + 1; end if;
    end loop;
    if N = 0 then return 0; end if;
    K := NATURAL( HASARD( LONG( N ) ) ) + 1;
    for I in PREMIER .. MAXE loop
      if E( I ).PRIS and then ( ( E( I ).DOSSIER and DOSSIERS ) or ( not E( I ).DOSSIER and FICHIERS ) ) then
        K := K - 1;
        if K = 0 then return I; end if;
      end if;
    end loop;
    return 0;
  end UN_ELEMENT;

  function  UN_ACCES	  return NATURAL is								--| UN CHEMIN D'ACCES OUVERT AU HASARD, OU 0
    N			  : NATURAL		  := 0;
    K			  : NATURAL;
  begin
    for I in H'RANGE loop
      if H( I ).PRIS then N := N + 1; end if;
    end loop;
    if N = 0 then return 0; end if;
    K := NATURAL( HASARD( LONG( N ) ) ) + 1;
    for I in H'RANGE loop
      if H( I ).PRIS then
        K := K - 1;
        if K = 0 then return I; end if;
      end if;
    end loop;
    return 0;
  end UN_ACCES;

  function  ACCES_LIBRE	  return NATURAL is
  begin
    for I in H'RANGE loop
      if not H( I ).PRIS then return I; end if;
    end loop;
    return 0;
  end ACCES_LIBRE;

  function  VARIANTE	  ( S :STRING ) return STRING is						--| LE MEME NOM DANS UNE AUTRE CASSE
    R			  : STRING( 1 .. S'LENGTH )	  := S;
    K			  : NATURAL;
  begin
    for I in R'RANGE loop
      if HASARD( 2 ) = 0 then
        K := CHARACTER'POS( R( I ) );
        if MAJ( R( I ) ) /= R( I ) then
          R( I ) := MAJ( R( I ) );
        elsif ( K >= 65 and K <= 90 ) or ( K >= 192 and K <= 222 and K /= 215 ) then
          R( I ) := CHARACTER'VAL( K + 32 );
        end if;
      end if;
    end loop;
    return R;
  end VARIANTE;

  function  NOM_TIRE	  return STRING is
    K			  : constant LONG		  := HASARD( 10 );

    function BASE return STRING is
    begin
      if K < 4 then
        declare
          S		  : constant STRING		  := JEU( INTEGER( HASARD( JEU'LENGTH ) ) + 1 );
          L		  : NATURAL		  := S'LAST;
        begin
          while S( L ) = ' ' loop L := L - 1; end loop;
          if S( S'FIRST .. L ) = "ete" then								--| "ete" AVEC SES ACCENTS, DANS L'UNE OU L'AUTRE CASSE
            if HASARD( 2 ) = 0 then return CHARACTER'VAL( 233 ) & "t" & CHARACTER'VAL( 233 ); end if;
            return CHARACTER'VAL( 201 ) & "T" & CHARACTER'VAL( 201 );
          end if;
          return S( S'FIRST .. L );
        end;
      elsif K < 9 then
        declare
          T		  : constant array ( 0 .. 3 ) of CHARACTER := ( 'e', 'E', CHARACTER'VAL( 233 ), CHARACTER'VAL( 201 ) );
          N		  : constant INTEGER	  := ENTRE( 0, 79 );
        begin
          return T( INTEGER( HASARD( 4 ) ) ) & CHARACTER'VAL( 48 + N / 10 ) & CHARACTER'VAL( 48 + N mod 10 );
        end;
      else
        declare
          S		  : STRING( 1 .. ENTRE( 1, 30 ) );
        begin
          for I in S'RANGE loop
            loop
              if HASARD( 5 ) = 0 then
                S( I ) := CHARACTER'VAL( ENTRE( 192, 255 ) );
              else
                S( I ) := CHARACTER'VAL( ENTRE( 32, 126 ) );
              end if;
              exit when S( I ) /= ':' and not ( I = 1 and S( I ) = '#' );
            end loop;
          end loop;
          return S;
        end;
      end if;
    end BASE;

  begin
    if HASARD( 8 ) = 0 then return "#" & BASE; end if;							--| COMME UNE PARTIE RESSOURCES
    return BASE;
  end NOM_TIRE;

  function  NOM_ABSENT	  ( PARENT :NATURAL ) return STRING is						--| UN NOM QUE LE DOSSIER N'A PAS
  begin
    loop
      declare
        S			  : constant STRING		  := NOM_TIRE;
      begin
        if CHERCHE( PARENT, S ) = 0 then return S; end if;
      end;
    end loop;
  end NOM_ABSENT;

  function  LIBRES		  return INTEGER is								--| BLOCS D'ALLOCATION LIBRES DU VOLUME
  begin
    return INTEGER( GET_VOL_INFO( VOL ).NBOFFREEALB );
  end LIBRES;

  generic
    with procedure APPEL;
  procedure TENTE;											--| FAIT L'APPEL ET NOTE SON ISSUE DANS VUE

  procedure TENTE is
  begin
    VUE := BIEN;
    APPEL;
  exception
    when IO_EXCEPTIONS.NAME_ERROR   => VUE := NOM_E;
    when IO_EXCEPTIONS.USE_ERROR    => VUE := USAGE_E;
    when IO_EXCEPTIONS.MODE_ERROR   => VUE := MODE_E;
    when IO_EXCEPTIONS.END_ERROR    => VUE := FIN_E;
    when IO_EXCEPTIONS.STATUS_ERROR => VUE := ETAT_E;
  end TENTE;

  function  ACCEPTE		  ( ATTENDUE :ISSUE; BESOIN :INTEGER; LIBRES_AVANT :INTEGER ) return BOOLEAN is		--| TRUE : L'APPEL A REUSSI, LE MODELE SUIT ; FALSE : IL A ETE
  begin												--| REFUSE COMME ATTENDU, OU PARCE QUE LE VOLUME EST PLEIN
    if VUE = ATTENDUE then										--| (BESOIN < 0 : L'APPEL NE DEMANDE PAS DE PLACE)
      if VUE /= BIEN then REFUS := REFUS + 1; end if;
      return VUE = BIEN;
    end if;
    if ATTENDUE = BIEN and VUE = USAGE_E and BESOIN >= 0 and LIBRES_AVANT < BESOIN + MARGE then
      PLEINS := PLEINS + 1;
      if LIBRES /= LIBRES_AVANT then
        ECHOUE( "VOLUME PLEIN : L'APPEL REFUSE A PRIS OU RENDU DES BLOCS (" & IMG( LIBRES_AVANT ) & " LIBRES AVANT, " & IMG( LIBRES )
                & " APRES)" );
      end if;
      return FALSE;
    end if;
    ECHOUE( "ISSUE " & ISSUE'IMAGE( VUE ) & ", ATTENDUE " & ISSUE'IMAGE( ATTENDUE ) & " (" & IMG( LIBRES_AVANT ) & " BLOCS LIBRES)" );
    return FALSE;
  end ACCEPTE;

  procedure RETIRE		  ( I :NATURAL ) is								--| L'ELEMENT I QUITTE LE MODELE
  begin
    if E( I ).C /= null then LIBERE( E( I ).C ); end if;
    E( I ).PRIS := FALSE;
  end RETIRE;


                                        --------------------------------
                                        --  COMPARAISONS AU MODELE    --
                                        --------------------------------

  procedure VERIFIER_ACCES is										--| APRES CHAQUE OPERATION
  begin
    for K in H'RANGE loop
      if H( K ).PRIS then
        if not IS_OPEN( H( K ).F ) then ECHOUE( "CHEMIN" & INTEGER'IMAGE( K ) & " : PLUS OUVERT" ); end if;
        if MODE( H( K ).F ) /= H( K ).MODE then ECHOUE( "CHEMIN" & INTEGER'IMAGE( K ) & " : MODE CHANGE" ); end if;
        if SIZE( H( K ).F ) /= E( H( K ).EL ).L then
          ECHOUE( "CHEMIN" & INTEGER'IMAGE( K ) & " SUR " & LISIBLE( CHEMIN( H( K ).EL ) ) & " : LONGUEUR" & NATURAL'IMAGE( SIZE( H( K ).F ) )
                  & ", ATTENDUE" & NATURAL'IMAGE( E( H( K ).EL ).L ) );
        end if;
        declare
          M		  : INTEGER;
        begin
          begin
            M := INDEX( H( K ).F );
          exception
            when CONSTRAINT_ERROR => ECHOUE( "CHEMIN" & INTEGER'IMAGE( K ) & " : INDEX LEVE CONSTRAINT_ERROR (MARQUE ATTENDUE"
                                             & NATURAL'IMAGE( H( K ).MARQUE ) & ")" );
          end;
          if M /= H( K ).MARQUE then
            ECHOUE( "CHEMIN" & INTEGER'IMAGE( K ) & " SUR " & LISIBLE( CHEMIN( H( K ).EL ) ) & " : MARQUE" & INTEGER'IMAGE( M ) & ", ATTENDUE"
                    & NATURAL'IMAGE( H( K ).MARQUE ) );
          end if;
        end;
      end if;
    end loop;
  end VERIFIER_ACCES;

  procedure RELIRE		  ( I :NATURAL ) is								--| LE FICHIER I RELU EN ENTIER PAR UN CHEMIN A PART
    procedure LIT_BLOC	  is new FILES.INPUT( TYPES.DISK_BLOC );
    procedure LIT_OCTET	  is new FILES.INPUT( UBYTE );
    F			  : FILE_TYPE;
    B			  : TYPES.DISK_BLOC;
    O			  : UBYTE;
    P			  : NATURAL		  := 0;
  begin
    OPEN( F, IN_FILE, CHEMIN( I ), "", RACINE );
    if SIZE( F ) /= E( I ).L then
      ECHOUE( LISIBLE( CHEMIN( I ) ) & " : LONGUEUR RELUE" & NATURAL'IMAGE( SIZE( F ) ) & ", ATTENDUE" & NATURAL'IMAGE( E( I ).L ) );
    end if;
    for N in 1 .. E( I ).L / TYPES.STD_BLK_SIZE loop
      LIT_BLOC( F, B );
      for J in B'RANGE loop
        if E( I ).C( P ) >= 0 and then SHORT( B( J ) ) /= E( I ).C( P ) then
          ECHOUE( LISIBLE( CHEMIN( I ) ) & " : OCTET" & NATURAL'IMAGE( P ) & " RELU" & UBYTE'IMAGE( B( J ) ) & ", ATTENDU"
                  & SHORT'IMAGE( E( I ).C( P ) ) );
        end if;
        P := P + 1;
      end loop;
    end loop;
    for N in 1 .. E( I ).L mod TYPES.STD_BLK_SIZE loop
      LIT_OCTET( F, O );
      if E( I ).C( P ) >= 0 and then SHORT( O ) /= E( I ).C( P ) then
        ECHOUE( LISIBLE( CHEMIN( I ) ) & " : OCTET" & NATURAL'IMAGE( P ) & " RELU" & UBYTE'IMAGE( O ) & ", ATTENDU"
                & SHORT'IMAGE( E( I ).C( P ) ) );
      end if;
      P := P + 1;
    end loop;
    OCTETS_LUS := OCTETS_LUS + LONG_LONG( P );
    begin
      LIT_OCTET( F, O );
      ECHOUE( LISIBLE( CHEMIN( I ) ) & " : LECTURE ACCEPTEE AU-DELA DE LA FIN" );
    exception
      when IO_EXCEPTIONS.END_ERROR => null;
    end;
    CLOSE( F );
    if IS_OPEN( F ) then ECHOUE( LISIBLE( CHEMIN( I ) ) & " : ENCORE OUVERT APRES CLOSE" ); end if;
  end RELIRE;

  procedure TOUT_VERIFIER is										--| TOUT LE VOLUME CONTRE LE MODELE
    FICHIERS, DOSSIERS	  : NATURAL		  := 0;
  begin
    FLUSH_VOL( VOL );										--| LE CATALOGUE EST ALORS A JOUR, FICHIERS OUVERTS COMPRIS
    for I in E'RANGE loop
      if E( I ).PRIS and then E( I ).DOSSIER then
        DOSSIERS := DOSSIERS + 1;
        declare
          D		  : constant FOLDER		  := DOSSIER_DE( I );
          N		  : constant NATURAL	  := NB_DANS( I );
          K		  : NATURAL		  := 0;
          PRECEDENT		  : FILNAM		  := ( 0, ( others => ' ' ) );
        begin
          loop
            declare
              CI		  : CATINFO;
              J		  : NATURAL;
            begin
              begin
                CI := GET_CAT_INFO( ":", D, K + 1 );
              exception
                when IO_EXCEPTIONS.END_ERROR => exit;
              end;
              K := K + 1;
              if K > 1 and then not ( TEXTE( PRECEDENT ) < TEXTE( CI.NAME ) ) then
                ECHOUE( "DOSSIER " & LISIBLE( CHEMIN( I ) ) & " : ENUMERATION PAS CROISSANTE A L'INDICE" & NATURAL'IMAGE( K ) );
              end if;
              PRECEDENT := CI.NAME;
              J := CHERCHE( I, TEXTE( CI.NAME ) );
              if J = 0 or else NOM_DE( J ) /= TEXTE( CI.NAME ) then
                ECHOUE( "DOSSIER " & LISIBLE( CHEMIN( I ) ) & " : ELEMENT EN TROP [" & LISIBLE( TEXTE( CI.NAME ) ) & "]" );
              end if;
              if ( CI.ELTTYPE = FOLDER_ELT ) /= E( J ).DOSSIER then
                ECHOUE( LISIBLE( CHEMIN( J ) ) & " : GENRE CHANGE" );
              end if;
            end;
          end loop;
          if K /= N then
            ECHOUE( "DOSSIER " & LISIBLE( CHEMIN( I ) ) & " :" & NATURAL'IMAGE( K ) & " ELEMENT(S) ENUMERE(S), ATTENDU(S)" & NATURAL'IMAGE( N ) );
          end if;
          if NATURAL( GET_CAT_INFO( ":", D ).VALENCE ) /= N then
            ECHOUE( "DOSSIER " & LISIBLE( CHEMIN( I ) ) & " : VALENCE" & UBYTE'IMAGE( GET_CAT_INFO( ":", D ).VALENCE ) & ", ATTENDUE"
                    & NATURAL'IMAGE( N ) );
          end if;
        end;
      elsif E( I ).PRIS then
        FICHIERS := FICHIERS + 1;
        declare
          CI		  : constant CATINFO	  := GET_CAT_INFO( CHEMIN( I ), RACINE );
          LOG, PHY		  : LONG;
        begin
          if CI.ELTTYPE /= FILE_ELT then ECHOUE( LISIBLE( CHEMIN( I ) ) & " : DEVENU UN DOSSIER" ); end if;
          if NOM_DE( I )( 1 ) = '#' then
            LOG := CI.RES_LOGLEN; PHY := CI.RES_PHYLEN;
          else
            LOG := CI.DAT_LOGLEN; PHY := CI.DAT_PHYLEN;
          end if;
          if LOG /= LONG( E( I ).L ) then
            ECHOUE( LISIBLE( CHEMIN( I ) ) & " : LONGUEUR AU CATALOGUE" & LONG'IMAGE( LOG ) & ", ATTENDUE" & NATURAL'IMAGE( E( I ).L ) );
          end if;
          if PHY < LOG or PHY mod TYPES.STD_BLK_SIZE /= 0 then
            ECHOUE( LISIBLE( CHEMIN( I ) ) & " : LONGUEUR PHYSIQUE" & LONG'IMAGE( PHY ) & " POUR" & LONG'IMAGE( LOG ) );
          end if;
        end;
        if E( I ).C /= null then RELIRE( I ); end if;
      end if;
    end loop;
    if NATURAL( GET_VOL_INFO( VOL ).NBOFFILES ) /= FICHIERS then
      ECHOUE( "VOLUME :" & SHORT'IMAGE( GET_VOL_INFO( VOL ).NBOFFILES ) & " FICHIER(S) ANNONCE(S), ATTENDU(S)" & NATURAL'IMAGE( FICHIERS ) );
    end if;
    if NATURAL( GET_VOL_INFO( VOL ).NBOFFOLDERS ) + 2 /= DOSSIERS then
      ECHOUE( "VOLUME :" & SHORT'IMAGE( GET_VOL_INFO( VOL ).NBOFFOLDERS ) & " DOSSIER(S) ANNONCE(S), ATTENDU(S)" & INTEGER'IMAGE( DOSSIERS - 2 ) );
    end if;
  end TOUT_VERIFIER;


                                        --------------------------------
                                        --  DESIGNER UN ELEMENT       --
                                        --------------------------------

  procedure POSE		  ( S :STRING; D :FOLDER ) is
  begin
    CH( 1 .. S'LENGTH ) := S; LCH := S'LENGTH; DCH := D;
  end POSE;

  procedure DESIGNE		  ( I :NATURAL ) is								--| UNE FACON DE DESIGNER L'ELEMENT I
    P			  : constant NATURAL	  := E( I ).PARENT;
    FILS			  : NATURAL		  := 0;
  begin
    case HASARD( 8 ) is
      when 0 | 1  => POSE( ":" & NOM_DE( I ), DOSSIER_DE( P ) );
      when 2      => POSE( CHEMIN( I ), RACINE );
      when 3      => POSE( TEXTE( NOM_VOLUME ) & CHEMIN( I ), NO_FOLDER );
      when 4 | 5  => POSE( ":" & VARIANTE( NOM_DE( I ) ), DOSSIER_DE( P ) );
      when 6      => POSE( VARIANTE( TEXTE( NOM_VOLUME ) & CHEMIN( I ) ), NO_FOLDER );
      when others =>
        for J in E'RANGE loop										--| "::NOM" DEPUIS UN AUTRE SOUS-DOSSIER DU PARENT
          if E( J ).PRIS and then E( J ).DOSSIER and then E( J ).PARENT = P and then J /= I then FILS := J; exit; end if;
        end loop;
        if FILS = 0 then
          POSE( ":" & NOM_DE( I ), DOSSIER_DE( P ) );
        else
          POSE( "::" & NOM_DE( I ), DOSSIER_DE( FILS ) );
        end if;
    end case;
  end DESIGNE;

  procedure DESIGNE_NOUVEAU	  ( P :NATURAL; NOM :STRING ) is						--| UN ELEMENT DE CE NOM DANS LE DOSSIER P
  begin
    case HASARD( 4 ) is
      when 0      => POSE( CHEMIN( P ) & ":" & NOM, RACINE );
      when 1      => POSE( TEXTE( NOM_VOLUME ) & CHEMIN( P ) & ":" & NOM, NO_FOLDER );
      when others => POSE( ":" & NOM, DOSSIER_DE( P ) );
    end case;
  end DESIGNE_NOUVEAU;


                                        --------------------------------
                                        --  LES OPERATIONS            --
                                        --------------------------------

  procedure CREER is										--| 0
    P			  : constant NATURAL	  := UN_ELEMENT( TRUE, FALSE, 1 );
    NOM			  : constant STRING		  := NOM_TIRE;
    DOS			  : constant BOOLEAN	  := HASARD( 4 ) = 0;
    I			  : constant NATURAL	  := PLACE_LIBRE;
    ATT			  : ISSUE			  := BIEN;
    L0			  : constant INTEGER	  := LIBRES;

    procedure APPEL is
    begin
      if DOS then CREATE( CH( 1 .. LCH ) & ":", DCH ); else CREATE( CH( 1 .. LCH ), DCH ); end if;
    end APPEL;
    procedure ESSAI is new TENTE( APPEL );
  begin
    if I = 0 then return; end if;
    if CHERCHE( P, NOM ) /= 0 then ATT := USAGE_E; end if;
    DESIGNE_NOUVEAU( P, NOM );
    NOTE( "CREATE " & BOOLEAN'IMAGE( DOS ) & " [" & LISIBLE( CH( 1 .. LCH ) ) & "] DANS " & LISIBLE( CHEMIN( P ) ) & " ATTENDU " & ISSUE'IMAGE( ATT ) );
    ESSAI;
    if ACCEPTE( ATT, 0, L0 ) then
      E( I ) := ( PRIS => TRUE, DOSSIER => DOS, PARENT => P, NOM => ( others => ' ' ), LN => NOM'LENGTH, L => 0, C => null,
                  INFO_CONNUE => FALSE, FTYPE => "????", CREAT => "????", LIEU => ( 0, 0 ) );
      E( I ).NOM( 1 .. NOM'LENGTH ) := NOM;
      if not DOS then
        E( I ).C := new CONTENU;
      end if;
    end if;
  end CREER;

  procedure DETRUIRE is										--| 1
    I			  : NATURAL		  := UN_ELEMENT( TRUE, TRUE, 2 );
    ATT			  : ISSUE			  := BIEN;
    D			  : FOLDER;

    procedure APPEL is
    begin
      CAT_DELETE( CH( 1 .. LCH ), D );
    end APPEL;
    procedure ESSAI is new TENTE( APPEL );
  begin
    if HASARD( 7 ) = 0 or I = 0 then									--| UN ELEMENT ABSENT
      I := UN_ELEMENT( TRUE, FALSE, 1 );
      POSE( ":" & NOM_ABSENT( I ), DOSSIER_DE( I ) );
      ATT := NOM_E; I := 0;
    else
      if E( I ).C = null and not E( I ).DOSSIER and HASARD( 6 ) /= 0 then return; end if;				--| LE LEST EST RAREMENT DETRUIT
      if I = 2 then
        ATT := USAGE_E;										--| LA CORBEILLE
      elsif E( I ).DOSSIER and then NB_DANS( I ) > 0 then
        ATT := USAGE_E;
      elsif not E( I ).DOSSIER and then OUVERTS( I ) > 0 then
        ATT := USAGE_E;
      end if;
      DESIGNE( I );
    end if;
    D := DCH;
    NOTE( "CAT_DELETE [" & LISIBLE( CH( 1 .. LCH ) ) & "] ATTENDU " & ISSUE'IMAGE( ATT ) );
    ESSAI;
    if ACCEPTE( ATT, -1, 0 ) then RETIRE( I ); end if;
  end DETRUIRE;

  procedure RENOMMER is										--| 2
    I			  : constant NATURAL	  := UN_ELEMENT( TRUE, TRUE, 3 );
    ATT			  : ISSUE			  := BIEN;
    NN			  : STRING( 1 .. 40 );
    LN			  : NATURAL;
    L0			  : constant INTEGER	  := LIBRES;

    procedure APPEL is
    begin
      RENAME( CH( 1 .. LCH ), NN( 1 .. LN ), DCH );
    end APPEL;
    procedure ESSAI is new TENTE( APPEL );
  begin
    if I = 0 then return; end if;
    case HASARD( 12 ) is
      when 0      => LN := 0; ATT := NOM_E;								--| NOM VIDE
      when 1      => LN := 32; NN( 1 .. 32 ) := ( others => 'n' ); ATT := NOM_E;				--| TROP LONG
      when 2      => LN := 3; NN( 1 .. 3 ) := "a:b"; ATT := NOM_E;						--| AVEC LE SEPARATEUR
      when 3      =>										--| LE MEME DANS UNE AUTRE CASSE
        LN := E( I ).LN; NN( 1 .. LN ) := VARIANTE( NOM_DE( I ) );
      when others =>
        declare
          S		  : constant STRING		  := NOM_TIRE;
          J		  : constant NATURAL	  := CHERCHE( E( I ).PARENT, S );
        begin
          LN := S'LENGTH; NN( 1 .. LN ) := S;
          if J /= 0 and J /= I then ATT := USAGE_E; end if;
        end;
    end case;
    if LN in 1 .. 31 and then ATT /= NOM_E and then not E( I ).DOSSIER and then ( NOM_DE( I )( 1 ) = '#' ) /= ( NN( 1 ) = '#' ) then	--| LE "#" DE TETE D'UN FICHIER NE SE POSE NI NE S'OTE
      ATT := NOM_E;
    end if;
    DESIGNE( I );
    NOTE( "RENAME [" & LISIBLE( CH( 1 .. LCH ) ) & "] EN [" & LISIBLE( NN( 1 .. LN ) ) & "] ATTENDU " & ISSUE'IMAGE( ATT ) );
    ESSAI;
    if ACCEPTE( ATT, 0, L0 ) then
      E( I ).NOM := ( others => ' ' ); E( I ).NOM( 1 .. LN ) := NN( 1 .. LN ); E( I ).LN := LN;
    end if;
  end RENOMMER;

  procedure DEPLACER is										--| 3
    I			  : constant NATURAL	  := UN_ELEMENT( TRUE, TRUE, 3 );
    Q			  : constant NATURAL	  := UN_ELEMENT( TRUE, FALSE, 1 );
    ATT			  : ISSUE			  := BIEN;
    VERS			  : FOLDER;
    L0			  : constant INTEGER	  := LIBRES;

    procedure APPEL is
    begin
      CAT_MOVE( CH( 1 .. LCH ), DCH, VERS );
    end APPEL;
    procedure ESSAI is new TENTE( APPEL );
  begin
    if I = 0 then return; end if;
    if Q = E( I ).PARENT then
      ATT := BIEN;											--| DEJA LA : RIEN
    elsif E( I ).DOSSIER and then DESCEND_DE( Q, I ) then
      ATT := USAGE_E;
    elsif CHERCHE( Q, NOM_DE( I ) ) /= 0 then
      ATT := USAGE_E;
    elsif not E( I ).DOSSIER and then OUVERTS( I ) > 0 then
      ATT := USAGE_E;
    end if;
    VERS := DOSSIER_DE( Q );
    DESIGNE( I );
    NOTE( "CAT_MOVE [" & LISIBLE( CH( 1 .. LCH ) ) & "] VERS " & LISIBLE( CHEMIN( Q ) ) & " ATTENDU " & ISSUE'IMAGE( ATT ) );
    ESSAI;
    if ACCEPTE( ATT, 0, L0 ) then E( I ).PARENT := Q; end if;
  end DEPLACER;

  procedure OUVRIR is										--| 4
    K			  : constant NATURAL	  := ACCES_LIBRE;
    I			  : NATURAL		  := UN_ELEMENT( FALSE, TRUE, 2 );
    ATT			  : ISSUE			  := BIEN;
    M			  : FILE_MODE		  := INOUT_FILE;
    F			  : FILE_TYPE;

    procedure APPEL is
    begin
      OPEN( F, M, CH( 1 .. LCH ), "", DCH );
    end APPEL;
    procedure ESSAI is new TENTE( APPEL );
  begin
    if K = 0 then return; end if;
    case HASARD( 20 ) is
      when 0 .. 6	=> M := IN_FILE;
      when 7 .. 10	=> M := OUT_FILE;
      when others	=> null;
    end case;
    if I = 0 or else E( I ).C = null or else HASARD( 9 ) = 0 then						--| UN ELEMENT ABSENT, OU UN DOSSIER
      I := UN_ELEMENT( TRUE, FALSE, 1 );
      if HASARD( 2 ) = 0 and I > 1 then
        DESIGNE( I );
      else
        POSE( ":" & NOM_ABSENT( I ), DOSSIER_DE( I ) );
      end if;
      ATT := NOM_E;
    else
      DESIGNE( I );
    end if;
    NOTE( "OPEN " & FILE_MODE'IMAGE( M ) & " [" & LISIBLE( CH( 1 .. LCH ) ) & "] ATTENDU " & ISSUE'IMAGE( ATT ) );
    ESSAI;
    if ACCEPTE( ATT, -1, 0 ) then
      H( K ) := ( PRIS => TRUE, F => F, EL => I, MODE => M, MARQUE => 0 );
    elsif IS_OPEN( F ) then
      ECHOUE( "OPEN REFUSE, MAIS LE FICHIER SE DIT OUVERT" );
    end if;
  end OUVRIR;

  procedure FERMER is										--| 5
    K			  : constant NATURAL	  := UN_ACCES;
  begin
    if K = 0 then OUVRIR; return; end if;
    NOTE( "CLOSE CHEMIN" & INTEGER'IMAGE( K ) & " SUR " & LISIBLE( CHEMIN( H( K ).EL ) ) );
    CLOSE( H( K ).F );
    if IS_OPEN( H( K ).F ) then ECHOUE( "ENCORE OUVERT APRES CLOSE" ); end if;
    H( K ).PRIS := FALSE;
  end FERMER;

  procedure ECRIRE is										--| 6
    K			  : constant NATURAL	  := UN_ACCES;
    N			  : NATURAL;
    L0			  : constant INTEGER	  := LIBRES;
  begin
    if K = 0 then OUVRIR; return; end if;
    case HASARD( 10 ) is
      when 0      => N := ENTRE( 1, 6000 );
      when 1 | 2  => N := ENTRE( 500, 1100 );
      when 3      => N := TYPES.STD_BLK_SIZE * ENTRE( 1, 4 );
      when others => N := ENTRE( 1, 300 );
    end case;
    if H( K ).MARQUE + N > MAXO then return; end if;
    declare
      subtype OCTETS	  is UBYTE_ARRAY( 1 .. N );
      procedure ECRIT	  is new FILES.OUTPUT( OCTETS );
      B			  : OCTETS;
      ATT			  : ISSUE			  := BIEN;
      I			  : constant NATURAL	  := H( K ).EL;
      M			  : constant NATURAL	  := H( K ).MARQUE;
      BESOIN		  : INTEGER		  := 0;

      procedure APPEL is
      begin
        ECRIT( H( K ).F, B );
      end APPEL;
      procedure ESSAI is new TENTE( APPEL );
    begin
      for J in B'RANGE loop B( J ) := UBYTE( HASARD( 256 ) ); end loop;
      if H( K ).MODE = IN_FILE then ATT := MODE_E; end if;
      if M + N > E( I ).L then BESOIN := ( M + N - E( I ).L ) / TYPES.STD_BLK_SIZE + 5; end if;
      NOTE( "ECRITURE DE" & NATURAL'IMAGE( N ) & " OCTET(S) EN" & NATURAL'IMAGE( M ) & " PAR LE CHEMIN" & INTEGER'IMAGE( K ) & " ("
            & FILE_MODE'IMAGE( H( K ).MODE ) & ") SUR " & LISIBLE( CHEMIN( I ) ) & " DE" & NATURAL'IMAGE( E( I ).L ) & " ATTENDU " & ISSUE'IMAGE( ATT ) );
      ESSAI;
      if ACCEPTE( ATT, BESOIN, L0 ) then
        for J in E( I ).L .. M - 1 loop E( I ).C( J ) := -1; end loop;					--| LE TROU LAISSE PAR UNE MARQUE AU-DELA DE LA FIN
        for J in B'RANGE loop E( I ).C( M + J - 1 ) := SHORT( B( J ) ); end loop;
        if M + N > E( I ).L then E( I ).L := M + N; end if;
        H( K ).MARQUE := M + N;
        OCTETS_ECRITS := OCTETS_ECRITS + LONG_LONG( N );
      end if;
    end;
  end ECRIRE;

  procedure LIRE is											--| 7
    K			  : constant NATURAL	  := UN_ACCES;
    N			  : NATURAL;
  begin
    if K = 0 then OUVRIR; return; end if;
    case HASARD( 10 ) is
      when 0      => N := ENTRE( 1, 6000 );
      when 1 | 2  => N := ENTRE( 500, 1100 );
      when 3      => N := TYPES.STD_BLK_SIZE * ENTRE( 1, 4 );
      when others => N := ENTRE( 1, 300 );
    end case;
    declare
      subtype OCTETS	  is UBYTE_ARRAY( 1 .. N );
      procedure LIT		  is new FILES.INPUT( OCTETS );
      B			  : OCTETS;
      ATT			  : ISSUE			  := BIEN;
      I			  : constant NATURAL	  := H( K ).EL;
      M			  : constant NATURAL	  := H( K ).MARQUE;

      procedure APPEL is
      begin
        LIT( H( K ).F, B );
      end APPEL;
      procedure ESSAI is new TENTE( APPEL );
    begin
      if M + N > E( I ).L then ATT := FIN_E; end if;
      NOTE( "LECTURE DE" & NATURAL'IMAGE( N ) & " OCTET(S) EN" & NATURAL'IMAGE( M ) & " PAR LE CHEMIN" & INTEGER'IMAGE( K ) & " SUR "
            & LISIBLE( CHEMIN( I ) ) & " DE" & NATURAL'IMAGE( E( I ).L ) & " ATTENDU " & ISSUE'IMAGE( ATT ) );
      ESSAI;
      if ACCEPTE( ATT, -1, 0 ) then
        for J in B'RANGE loop
          if E( I ).C( M + J - 1 ) >= 0 and then SHORT( B( J ) ) /= E( I ).C( M + J - 1 ) then
            ECHOUE( "OCTET" & NATURAL'IMAGE( M + J - 1 ) & " LU" & UBYTE'IMAGE( B( J ) ) & ", ATTENDU" & SHORT'IMAGE( E( I ).C( M + J - 1 ) ) );
          end if;
        end loop;
        H( K ).MARQUE := M + N;
        OCTETS_LUS := OCTETS_LUS + LONG_LONG( N );
      end if;
    end;
  end LIRE;

  procedure PLACER is										--| 8
    K			  : constant NATURAL	  := UN_ACCES;
    M			  : NATURAL;
  begin
    if K = 0 then OUVRIR; return; end if;
    case HASARD( 12 ) is
      when 0      => M := 0;
      when 1      => M := E( H( K ).EL ).L;
      when 2      => M := E( H( K ).EL ).L + ENTRE( 1, 1500 );						--| AU-DELA DE LA FIN : PERMIS
      when others => M := ENTRE( 0, E( H( K ).EL ).L );
    end case;
    if M >= MAXO then return; end if;
    NOTE( "SET_INDEX" & NATURAL'IMAGE( M ) & " CHEMIN" & INTEGER'IMAGE( K ) & " SUR " & LISIBLE( CHEMIN( H( K ).EL ) ) & " DE"
          & NATURAL'IMAGE( E( H( K ).EL ).L ) );
    declare
      L0			  : constant INTEGER	  := LIBRES;
    begin
      SET_INDEX( H( K ).F, M );
      if LIBRES /= L0 then ECHOUE( "SET_INDEX A PRIS" & INTEGER'IMAGE( L0 - LIBRES ) & " BLOC(S) AU VOLUME" ); end if;
    exception
      when CONSTRAINT_ERROR => ECHOUE( "SET_INDEX LEVE CONSTRAINT_ERROR" );
    end;
    H( K ).MARQUE := M;
  end PLACER;

  procedure TAILLER is										--| 9
    K			  : constant NATURAL	  := UN_ACCES;
    I			  : NATURAL;
    NL			  : NATURAL;
    ATT			  : ISSUE			  := BIEN;
    BESOIN		  : INTEGER		  := -1;
    L0			  : INTEGER;
    PHY0			  : LONG			  := -1;
    COMPTER		  : BOOLEAN		  := FALSE;

    function PHYSIQUE return LONG is									--| LA FIN PHYSIQUE AU CATALOGUE
      CI			  : constant CATINFO	  := GET_CAT_INFO( CHEMIN( I ), RACINE );
    begin
      if NOM_DE( I )( 1 ) = '#' then return CI.RES_PHYLEN; end if;
      return CI.DAT_PHYLEN;
    end PHYSIQUE;

    procedure APPEL is
    begin
      SET_SIZE( H( K ).F, NL );
    end APPEL;
    procedure ESSAI is new TENTE( APPEL );
  begin
    if K = 0 then OUVRIR; return; end if;
    I := H( K ).EL;
    case HASARD( 8 ) is
      when 0      => NL := 0;
      when 1 .. 3 => NL := ENTRE( 0, E( I ).L );
      when 4      => NL := E( I ).L;
      when 5      => NL := E( I ).L + ENTRE( 1, 20_000 );
      when others => NL := E( I ).L + ENTRE( 1, 3000 );
    end case;
    if NL > MAXO then NL := MAXO; end if;
    if H( K ).MODE = IN_FILE then ATT := MODE_E; end if;
    if NL > E( I ).L then BESOIN := ( NL - E( I ).L ) / TYPES.STD_BLK_SIZE + 5; end if;
    if NL < E( I ).L and ATT = BIEN and HASARD( 2 ) = 0 then						--| RACCOURCIR : LES BLOCS RENDUS SONT COMPTES
      COMPTER := TRUE;
      FLUSH_VOL( VOL );
      PHY0 := PHYSIQUE;
    end if;
    L0 := LIBRES;
    NOTE( "SET_SIZE" & NATURAL'IMAGE( NL ) & " CHEMIN" & INTEGER'IMAGE( K ) & " (" & FILE_MODE'IMAGE( H( K ).MODE ) & ") SUR "
          & LISIBLE( CHEMIN( I ) ) & " DE" & NATURAL'IMAGE( E( I ).L ) & " ATTENDU " & ISSUE'IMAGE( ATT ) );
    ESSAI;
    if ACCEPTE( ATT, BESOIN, L0 ) then
      for J in E( I ).L .. NL - 1 loop E( I ).C( J ) := -1; end loop;
      E( I ).L := NL;
      for J in H'RANGE loop										--| LES MARQUES DE TOUS SES CHEMINS REVIENNENT A LA FIN
        if H( J ).PRIS and then H( J ).EL = I and then H( J ).MARQUE > NL then H( J ).MARQUE := NL; end if;
      end loop;
      if COMPTER then
        declare
          GROUPE		  : constant LONG		  := 4 * TYPES.STD_BLK_SIZE;				--| LE GROUPE D'ALLOCATION DU VOLUME
          GARDE		  : LONG			  := ( LONG( NL ) + GROUPE - 1 ) / GROUPE * GROUPE;
          PHY1		  : LONG;
        begin
          FLUSH_VOL( VOL );
          PHY1 := PHYSIQUE;
          if GARDE > PHY0 then GARDE := PHY0; end if;
          if PHY1 /= GARDE then
            ECHOUE( "RACCOURCI A" & NATURAL'IMAGE( NL ) & " : FIN PHYSIQUE" & LONG'IMAGE( PHY1 ) & " (AVANT" & LONG'IMAGE( PHY0 ) & "), ATTENDUE"
                    & LONG'IMAGE( GARDE ) );
          end if;
          if LONG( LIBRES - L0 ) /= ( PHY0 - PHY1 ) / TYPES.STD_BLK_SIZE then
            ECHOUE( "RACCOURCI A" & NATURAL'IMAGE( NL ) & " :" & INTEGER'IMAGE( LIBRES - L0 ) & " BLOC(S) RENDU(S), ATTENDU(S)"
                    & LONG'IMAGE( ( PHY0 - PHY1 ) / TYPES.STD_BLK_SIZE ) );
          end if;
        end;
      end if;
    end if;
  end TAILLER;

  procedure ALLOUER is										--| 10
    K			  : constant NATURAL	  := UN_ACCES;
    N			  : POSITIVE		  := ENTRE( 1, 5000 );
    N0			  : constant POSITIVE	  := N;
    ATT			  : ISSUE			  := BIEN;
    L0			  : constant INTEGER	  := LIBRES;

    procedure APPEL is
    begin
      ALLOCATE( H( K ).F, N );
    end APPEL;
    procedure ESSAI is new TENTE( APPEL );
  begin
    if K = 0 then OUVRIR; return; end if;
    if H( K ).MODE = IN_FILE then ATT := MODE_E; end if;
    NOTE( "ALLOCATE" & INTEGER'IMAGE( N ) & " CHEMIN" & INTEGER'IMAGE( K ) & " SUR " & LISIBLE( CHEMIN( H( K ).EL ) ) & " ATTENDU "
          & ISSUE'IMAGE( ATT ) );
    ESSAI;
    if ACCEPTE( ATT, N0 / TYPES.STD_BLK_SIZE + 5, L0 ) then
      if N < N0 or N mod TYPES.STD_BLK_SIZE /= 0 then ECHOUE( "ALLOCATE REND" & INTEGER'IMAGE( N ) & " OCTET(S) ALLOUE(S)" ); end if;
      if L0 - LIBRES /= N / TYPES.STD_BLK_SIZE then
        ECHOUE( "ALLOCATE REND" & INTEGER'IMAGE( N ) & " OCTET(S), LE VOLUME A PERDU" & INTEGER'IMAGE( L0 - LIBRES ) & " BLOC(S)" );
      end if;
    end if;
  end ALLOUER;

  procedure INFORMER is										--| 11 : GET_F_INFO, SET_F_INFO
    I			  : constant NATURAL	  := UN_ELEMENT( TRUE, TRUE, 2 );
    FI, FJ		  : FINFO;
    LETTRES		  : constant STRING		  := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij";

    function QUATRE return OS_TYPE is
      R			  : OS_TYPE;
    begin
      for J in R'RANGE loop R( J ) := LETTRES( ENTRE( 1, LETTRES'LENGTH ) ); end loop;
      return R;
    end QUATRE;
  begin
    if I = 0 then return; end if;
    DESIGNE( I );
    NOTE( "GET_F_INFO ET SET_F_INFO [" & LISIBLE( CH( 1 .. LCH ) ) & "]" );
    GET_F_INFO( CH( 1 .. LCH ), DCH, FI );
    if ( FI.ELTYP = FOLDER_ELT ) /= E( I ).DOSSIER then ECHOUE( "GET_F_INFO : GENRE" ); end if;
    if E( I ).DOSSIER and then NATURAL( FI.VALENCE ) /= NB_DANS( I ) then
      ECHOUE( "GET_F_INFO : VALENCE" & UBYTE'IMAGE( FI.VALENCE ) & ", ATTENDUE" & NATURAL'IMAGE( NB_DANS( I ) ) );
    end if;
    if E( I ).INFO_CONNUE then
      if FI.ICON_LOCUS /= E( I ).LIEU then ECHOUE( "GET_F_INFO : LIEU DE L'ICONE" ); end if;
      if not E( I ).DOSSIER and then ( FI.FILETYPE /= E( I ).FTYPE or FI.CREATOR /= E( I ).CREAT ) then
        ECHOUE( "GET_F_INFO : TYPE OU CREATEUR" );
      end if;
    end if;
    FJ := FI;
    FJ.ICON_LOCUS := ( H => SHORT( ENTRE( -200, 900 ) ), V => SHORT( ENTRE( -200, 700 ) ) );
    FJ.VALENCE    := UBYTE( HASARD( 256 ) );								--| TENUE PAR FILES : NE DOIT PAS ETRE ECRITE
    if E( I ).DOSSIER then
      FJ.IFOL := FJ.IFOL + FOL_ID( ENTRE( 1, 9 ) );							--| DE MEME L'IDENTIFICATEUR
    else
      FJ.IFIL     := FJ.IFIL + FIL_ID( ENTRE( 1, 9 ) );
      FJ.FILETYPE := QUATRE;
      FJ.CREATOR  := QUATRE;
    end if;
    DESIGNE( I );
    SET_F_INFO( CH( 1 .. LCH ), DCH, FJ );
    GET_F_INFO( ":" & NOM_DE( I ), DOSSIER_DE( E( I ).PARENT ), FI );
    if FI.ICON_LOCUS /= FJ.ICON_LOCUS then ECHOUE( "SET_F_INFO : LIEU DE L'ICONE PAS ECRIT" ); end if;
    if E( I ).DOSSIER then
      if NATURAL( FI.VALENCE ) /= NB_DANS( I ) then ECHOUE( "SET_F_INFO A CHANGE LA VALENCE" ); end if;
      if FI.IFOL = FJ.IFOL then ECHOUE( "SET_F_INFO A CHANGE L'IDENTIFICATEUR DU DOSSIER" ); end if;
    else
      if FI.IFIL = FJ.IFIL then ECHOUE( "SET_F_INFO A CHANGE L'IDENTIFICATEUR DU FICHIER" ); end if;
      if FI.FILETYPE /= FJ.FILETYPE or FI.CREATOR /= FJ.CREATOR then ECHOUE( "SET_F_INFO : TYPE OU CREATEUR PAS ECRIT" ); end if;
      E( I ).FTYPE := FJ.FILETYPE; E( I ).CREAT := FJ.CREATOR;
    end if;
    E( I ).LIEU := FJ.ICON_LOCUS; E( I ).INFO_CONNUE := TRUE;
  end INFORMER;

  procedure CATALOGUER is										--| 12 : GET_CAT_INFO, ACCESS_FOLDER
    I			  : NATURAL		  := UN_ELEMENT( TRUE, TRUE, 2 );
    CI			  : CATINFO;
    ATT			  : ISSUE			  := BIEN;
    D			  : FOLDER;

    procedure APPEL is
    begin
      CI := GET_CAT_INFO( CH( 1 .. LCH ), DCH );
    end APPEL;
    procedure ESSAI is new TENTE( APPEL );
    procedure APPEL_D is
    begin
      D := ACCESS_FOLDER( CH( 1 .. LCH ), DCH );
    end APPEL_D;
    procedure ESSAI_D is new TENTE( APPEL_D );
  begin
    if I = 0 or HASARD( 6 ) = 0 then
      I := UN_ELEMENT( TRUE, FALSE, 1 );
      POSE( ":" & NOM_ABSENT( I ), DOSSIER_DE( I ) );
      ATT := NOM_E;
    else
      DESIGNE( I );
    end if;
    NOTE( "GET_CAT_INFO [" & LISIBLE( CH( 1 .. LCH ) ) & "] ATTENDU " & ISSUE'IMAGE( ATT ) );
    ESSAI;
    if ACCEPTE( ATT, -1, 0 ) then
      if TEXTE( CI.NAME ) /= NOM_DE( I ) then
        ECHOUE( "GET_CAT_INFO REND LE NOM [" & LISIBLE( TEXTE( CI.NAME ) ) & "], ATTENDU [" & LISIBLE( NOM_DE( I ) ) & "]" );
      end if;
      if ( CI.ELTTYPE = FOLDER_ELT ) /= E( I ).DOSSIER then ECHOUE( "GET_CAT_INFO : GENRE" ); end if;
      if E( I ).DOSSIER and then NATURAL( CI.VALENCE ) /= NB_DANS( I ) then
        ECHOUE( "GET_CAT_INFO : VALENCE" & UBYTE'IMAGE( CI.VALENCE ) & ", ATTENDUE" & NATURAL'IMAGE( NB_DANS( I ) ) );
      end if;
      DESIGNE( I );
      if not E( I ).DOSSIER then ATT := NOM_E; end if;
      NOTE( "ACCESS_FOLDER [" & LISIBLE( CH( 1 .. LCH ) ) & "] ATTENDU " & ISSUE'IMAGE( ATT ) );
      ESSAI_D;
      if ACCEPTE( ATT, -1, 0 ) then
        if TEXTE( GET_CAT_INFO( ":", D ).NAME ) /= NOM_DE( I ) then ECHOUE( "ACCESS_FOLDER REND UN AUTRE DOSSIER" ); end if;
      end if;
    end if;
  end CATALOGUER;

  procedure VIDER is										--| 13 : FLUSH_FILE, FLUSH_VOL
    K			  : constant NATURAL	  := UN_ACCES;
  begin
    if K /= 0 and HASARD( 2 ) = 0 then
      NOTE( "FLUSH_FILE CHEMIN" & INTEGER'IMAGE( K ) );
      FLUSH_FILE( H( K ).F );
    else
      NOTE( "FLUSH_VOL" );
      FLUSH_VOL( VOL );
    end if;
  end VIDER;

  procedure DETRUIRE_OUVERT is									--| 14 : DELETE D'UN FICHIER OUVERT
    K			  : constant NATURAL	  := UN_ACCES;
    ATT			  : ISSUE			  := BIEN;

    procedure APPEL is
    begin
      DELETE( H( K ).F );
    end APPEL;
    procedure ESSAI is new TENTE( APPEL );
  begin
    if K = 0 then return; end if;
    if OUVERTS( H( K ).EL ) > 1 then ATT := USAGE_E; end if;						--| UN AUTRE CHEMIN L'OUVRE : REFUSE, ET IL RESTE OUVERT
    NOTE( "DELETE CHEMIN" & INTEGER'IMAGE( K ) & " SUR " & LISIBLE( CHEMIN( H( K ).EL ) ) & " ATTENDU " & ISSUE'IMAGE( ATT ) );
    ESSAI;
    if ACCEPTE( ATT, -1, 0 ) then
      if IS_OPEN( H( K ).F ) then ECHOUE( "ENCORE OUVERT APRES DELETE" ); end if;
      RETIRE( H( K ).EL );
      H( K ).PRIS := FALSE;
    end if;
  end DETRUIRE_OUVERT;

  procedure TOUT_FERMER is
  begin
    for K in H'RANGE loop
      if H( K ).PRIS then
        CLOSE( H( K ).F );
        H( K ).PRIS := FALSE;
      end if;
    end loop;
  end TOUT_FERMER;

  procedure REMONTER is										--| 15 : UNMOUNT PUIS MOUNT
  begin
    NOTE( "FERMETURES, UNMOUNT, MOUNT" );
    TOUT_FERMER;
    UNMOUNT( VOL );
    VOL	 := MOUNT( FLOPPY_DRVR.FLOPPY_A );
    if VOL = NO_VOLUME then ECHOUE( "LE VOLUME NE SE REMONTE PAS" ); end if;
    RACINE := ROOT_FOLDER( VOL );
    TOUT_VERIFIER;
  end REMONTER;

  procedure REFUSER is										--| 17 : CE QUI DOIT ETRE REFUSE, ET SET_CAT_INFO
    F			  : FILE_TYPE;								--| JAMAIS OUVERT
    N			  : NATURAL;
    P			  : POSITIVE		  := 1;
    I			  : constant NATURAL	  := UN_ELEMENT( TRUE, TRUE, 2 );
    SORTE			  : constant LONG		  := HASARD( 12 );
    D			  : FOLDER;								--| REFERENCE A UN DOSSIER DETRUIT

    procedure APPEL is
      procedure LIT		  is new FILES.INPUT( UBYTE );
      procedure ECRIT	  is new FILES.OUTPUT( UBYTE );
      O			  : UBYTE			  := 0;
    begin
      case SORTE is
        when 0	=> CLOSE( F );
        when 1	=> N := SIZE( F );
        when 2	=> N := INDEX( F );
        when 3	=> SET_SIZE( F, 100 );
        when 4	=> FLUSH_FILE( F );
        when 5	=> LIT( F, O );
        when 6	=> ECRIT( F, O );
        when 7	=> CREATE( "", DOSSIER_DE( 1 ) );
        when 8	=> N := SIZE( F );
        when 9	=> CREATE( ":x", D );
        when others => CAT_MOVE( CH( 1 .. LCH ), DCH, D );
      end case;
    end APPEL;
    procedure ESSAI is new TENTE( APPEL );
  begin
    if SORTE = 8 then										--| LA COPIE D'UN FICHIER FERME ENTRE-TEMPS
      declare
        J			  : constant NATURAL	  := UN_ELEMENT( FALSE, TRUE, 2 );
        G			  : FILE_TYPE;
      begin
        if J = 0 or else E( J ).C = null then return; end if;
        NOTE( "COPIE D'UN FICHIER FERME : " & LISIBLE( CHEMIN( J ) ) );
        OPEN( G, IN_FILE, CHEMIN( J ), "", RACINE );
        F := G;
        CLOSE( G );
        ESSAI;
        if not ACCEPTE( ETAT_E, -1, 0 ) then null; end if;
      end;
    elsif SORTE >= 9 and SORTE <= 10 then								--| LA REFERENCE A UN DOSSIER DETRUIT
      if PLACE_LIBRE = 0 or CHERCHE( 1, "~parti~" ) /= 0 or ( SORTE = 10 and I < 3 ) then return; end if;
      NOTE( "REFERENCE A UN DOSSIER DETRUIT, SORTE" & LONG'IMAGE( SORTE ) );
      declare
        L0		  : constant INTEGER	  := LIBRES;
        R			  : FOLDER		  := RACINE;
      begin
        begin
          CREATE( ":~parti~:", RACINE );
        exception
          when IO_EXCEPTIONS.USE_ERROR =>								--| VOLUME PLEIN
            if L0 >= MARGE then raise; end if;
            return;
        end;
        D := ACCESS_FOLDER( ":~parti~", RACINE );
        CAT_DELETE( ":~parti~", R );
        if SORTE = 10 then DESIGNE( I ); end if;
        ESSAI;
        if not ACCEPTE( NOM_E, -1, 0 ) then null; end if;
      end;
    elsif SORTE <= 7 then
      NOTE( "APPEL A REFUSER, SORTE" & LONG'IMAGE( SORTE ) );
      begin
        ESSAI;
      exception
        when CONSTRAINT_ERROR => ECHOUE( "CONSTRAINT_ERROR AU LIEU D'UN REFUS" );
      end;
      if SORTE = 7 then
        if not ACCEPTE( NOM_E, -1, 0 ) then null; end if;							--| NOM VIDE
      elsif not ACCEPTE( ETAT_E, -1, 0 ) then								--| FICHIER PAS OUVERT
        null;
      end if;
    elsif I /= 0 then										--| 11 : SET_CAT_INFO : LES INDICATEURS, RIEN D'AUTRE
      declare
        CI, CJ		  : CATINFO;
      begin
        DESIGNE( I );
        NOTE( "SET_CAT_INFO [" & LISIBLE( CH( 1 .. LCH ) ) & "]" );
        CI := GET_CAT_INFO( CH( 1 .. LCH ), DCH );
        begin
          if E( I ).DOSSIER then
            CI.FOL_ATTRIBS( INVISIBLE ) := not CI.FOL_ATTRIBS( INVISIBLE );
            CI.VALENCE := CI.VALENCE + 3;
            SET_CAT_INFO( CH( 1 .. LCH ), DCH, CI );
            CJ := GET_CAT_INFO( CH( 1 .. LCH ), DCH );
            if CJ.FOL_ATTRIBS /= CI.FOL_ATTRIBS then ECHOUE( "SET_CAT_INFO : INDICATEURS DU DOSSIER PAS ECRITS" ); end if;
            if NATURAL( CJ.VALENCE ) /= NB_DANS( I ) then ECHOUE( "SET_CAT_INFO A CHANGE LA VALENCE" ); end if;
          else
            CI.FIL_ATTRIBS( INVISIBLE ) := not CI.FIL_ATTRIBS( INVISIBLE );
            SET_CAT_INFO( CH( 1 .. LCH ), DCH, CI );
            CJ := GET_CAT_INFO( CH( 1 .. LCH ), DCH );
            if CJ.FIL_ATTRIBS /= CI.FIL_ATTRIBS then ECHOUE( "SET_CAT_INFO : INDICATEURS DU FICHIER PAS ECRITS" ); end if;
          end if;
        exception
          when CONSTRAINT_ERROR => ECHOUE( "SET_CAT_INFO LEVE CONSTRAINT_ERROR" );
        end;
      end;
    end if;
  end REFUSER;

  procedure UNE_OPERATION	  ( NUMERO :INTEGER ) is
    K			  : constant LONG		  := HASARD( 1000 );
    G			  : INTEGER;
  begin
    NOTE( "?" );
    case K is
      when   0 .. 129 => G := 0;  CREER;
      when 130 .. 189 => G := 1;  DETRUIRE;
      when 190 .. 239 => G := 2;  RENOMMER;
      when 240 .. 289 => G := 3;  DEPLACER;
      when 290 .. 389 => G := 4;  OUVRIR;
      when 390 .. 449 => G := 5;  FERMER;
      when 450 .. 609 => G := 6;  ECRIRE;
      when 610 .. 719 => G := 7;  LIRE;
      when 720 .. 769 => G := 8;  PLACER;
      when 770 .. 839 => G := 9;  TAILLER;
      when 840 .. 859 => G := 10; ALLOUER;
      when 860 .. 899 => G := 11; INFORMER;
      when 900 .. 939 => G := 12; CATALOGUER;
      when 940 .. 954 => G := 13; VIDER;
      when 955 .. 969 => G := 14; DETRUIRE_OUVERT;
      when 970 .. 977 => G := 15; REMONTER;
      when 978 .. 985 => G := 16; NOTE( "TOUT VERIFIER" ); TOUT_VERIFIER;
      when others	  => G := 17; REFUSER;
    end case;
    COMPTES( G ) := COMPTES( G ) + 1;
    if TRACE = 1 then TEXT_IO.PUT_LINE( INTEGER'IMAGE( NUMERO ) & " " & DERNIERE( 1 .. LD ) & " -> " & ISSUE'IMAGE( VUE ) ); end if;
    VERIFIER_ACCES;
    if NB_ELEMENTS > MAX_ELEMENTS then MAX_ELEMENTS := NB_ELEMENTS; end if;
  end UNE_OPERATION;

  procedure CHARGER is										--| LE MODELE PREND CE QUE LA RACINE DU VOLUME A DEJA
    K			  : POSITIVE		  := 1;
    I			  : NATURAL;
  begin
    E( 1 ) := ( PRIS => TRUE, DOSSIER => TRUE, PARENT => 0, NOM => ( others => ' ' ), LN => 0, L => 0, C => null,
                INFO_CONNUE => FALSE, FTYPE => "????", CREAT => "????", LIEU => ( 0, 0 ) );
    loop
      declare
        CI		  : CATINFO;
        procedure LIT_OCTET	  is new FILES.INPUT( UBYTE );
        F			  : FILE_TYPE;
        O			  : UBYTE;
      begin
        begin
          CI := GET_CAT_INFO( ":", RACINE, K );
        exception
          when IO_EXCEPTIONS.END_ERROR => exit;
        end;
        if CI.ELTTYPE = FOLDER_ELT and then CI.IFOL = 2 then I := 2; else I := 2 + K; end if;			--| LA CORBEILLE EST L'ELEMENT 2
        E( I ) := ( PRIS => TRUE, DOSSIER => CI.ELTTYPE = FOLDER_ELT, PARENT => 1, NOM => ( others => ' ' ), LN => NATURAL( CI.NAME.LEN ),
                    L => 0, C => null, INFO_CONNUE => FALSE, FTYPE => "????", CREAT => "????", LIEU => ( 0, 0 ) );
        E( I ).NOM( 1 .. E( I ).LN ) := TEXTE( CI.NAME );
        if not E( I ).DOSSIER then
          E( I ).C := new CONTENU;
          OPEN( F, IN_FILE, ":" & TEXTE( CI.NAME ), "", RACINE );
          E( I ).L := SIZE( F );
          for J in 0 .. E( I ).L - 1 loop
            LIT_OCTET( F, O );
            E( I ).C( J ) := SHORT( O );
          end loop;
          CLOSE( F );
        end if;
      end;
      K := K + 1;
    end loop;
    if not E( 2 ).PRIS then ECHOUE( "PAS DE CORBEILLE SUR LE VOLUME" ); end if;
  end CHARGER;

  procedure LESTER_FICHIER is										--| NE LAISSER QUE QUELQUES BLOCS LIBRES
    F			  : FILE_TYPE;
    I			  : constant NATURAL	  := PLACE_LIBRE;
    RESTE			  : constant INTEGER	  := ENTRE( 4, 160 );
  begin
    CREATE( ":LEST", RACINE );
    OPEN( F, INOUT_FILE, ":LEST", "", RACINE );
    SET_SIZE( F, ( LIBRES - RESTE ) * TYPES.STD_BLK_SIZE );
    E( I ) := ( PRIS => TRUE, DOSSIER => FALSE, PARENT => 1, NOM => ( others => ' ' ), LN => 4, L => SIZE( F ), C => null,
                INFO_CONNUE => FALSE, FTYPE => "????", CREAT => "????", LIEU => ( 0, 0 ) );
    E( I ).NOM( 1 .. 4 ) := "LEST";
    CLOSE( F );
    LESTE := TRUE;
  end LESTER_FICHIER;

  procedure LESTER is
    I			  : constant NATURAL	  := PLACE_LIBRE;
  begin
    if GRAINE mod 10 = 5 then										--| UN CATALOGUE DEJA GRAND : SON ARBRE DEVRA GRANDIR SUR UN
      CREATE( ":CHARGE:", RACINE );									--| VOLUME PLEIN
      E( I ) := ( PRIS => TRUE, DOSSIER => TRUE, PARENT => 1, NOM => ( others => ' ' ), LN => 6, L => 0, C => null,
                  INFO_CONNUE => FALSE, FTYPE => "????", CREAT => "????", LIEU => ( 0, 0 ) );
      E( I ).NOM( 1 .. 6 ) := "CHARGE";
      for K in 10 .. 64 loop
        declare
          J		  : constant NATURAL	  := PLACE_LIBRE;
          N		  : constant STRING		  := "c" & IMG( K );
        begin
          CREATE( ":CHARGE:" & N & ":", RACINE );
          E( J ) := ( PRIS => TRUE, DOSSIER => TRUE, PARENT => I, NOM => ( others => ' ' ), LN => 3, L => 0, C => null,
                      INFO_CONNUE => FALSE, FTYPE => "????", CREAT => "????", LIEU => ( 0, 0 ) );
          E( J ).NOM( 1 .. 3 ) := N;
        end;
      end loop;
    end if;
    LESTER_FICHIER;
  end LESTER;


  procedure BILAN		  ( ECHECS :NATURAL ) is
  begin
    TEXT_IO.PUT( "OPERATIONS :" );
    for G in COMPTES'RANGE loop TEXT_IO.PUT( NATURAL'IMAGE( COMPTES( G ) ) ); end loop;
    TEXT_IO.NEW_LINE;
    TEXT_IO.PUT_LINE( "REFUS ATTENDUS :" & NATURAL'IMAGE( REFUS ) & ", VOLUME PLEIN :" & NATURAL'IMAGE( PLEINS ) & ", OCTETS ECRITS :"
                      & LONG_LONG'IMAGE( OCTETS_ECRITS ) & ", RELUS :" & LONG_LONG'IMAGE( OCTETS_LUS ) & ", AU PLUS" & NATURAL'IMAGE( MAX_ELEMENTS )
                      & " ELEMENTS, LEST " & BOOLEAN'IMAGE( LESTE ) );
    TEXT_IO.PUT_LINE( "BILAN" & NATURAL'IMAGE( ECHECS ) & " ECHEC(S) GRAINE" & INTEGER'IMAGE( GRAINE ) & " DE" & INTEGER'IMAGE( NB_OPS )
                      & " OPERATIONS" );
  end BILAN;


begin
  ASM_CODE.ALIT;
  declare
    package ENTIERS		  is new TEXT_IO.INTEGER_IO( INTEGER );
    F			  : TEXT_IO.FILE_TYPE;
  begin
    TEXT_IO.OPEN( F, TEXT_IO.IN_FILE, "ESSAI_FICHIERS.PARAM" );
    ENTIERS.GET( F, GRAINE ); ENTIERS.GET( F, NB_OPS );
    begin
      ENTIERS.GET( F, TRACE );
    exception
      when TEXT_IO.END_ERROR => TRACE := 0;
    end;
    TEXT_IO.CLOSE( F );
  end;

  declare												--| OUVRIR LES PILOTES, COMME LE BUREAU
    NB_DRIVERS		  : constant SHORT		  := RESOURCES.COUNT_RESOURCES( ('D','R','V','R') );
    DRVR			  : DEVICES.DRIVER;
    RES_H			  : MEMORY.HDL;
    ID			  : SHORT;
    RTYP			  : TYPES.RES_TYPE;
    NAME			  : STRING( 1 .. 32 );
  begin
    for I in 1 .. NB_DRIVERS loop
      RES_H := RESOURCES.GET_IND_RESOURCE( ('D','R','V','R'), I );
      RESOURCES.GET_RES_INFO( RES_H, ID, RTYP, NAME );
      DEVICES.OPEN_DRIVER( DRVR, ID );
    end loop;
  end;

  declare												--| ATTENDRE L'INSERTION DU VOLUME
    EV			  : EVENTS.EVENT_RECORD;
    use EVENTS;
  begin
    loop
      EVENTS.GET_OS_EVENT( EVENTS.EVERY_EVENT, EV );
      exit when EV.WHAT = EVENTS.DISK_EVENT;
      delay 0.05;
    end loop;
  end;

  VOL    := MOUNT( FLOPPY_DRVR.FLOPPY_A );
  RACINE := ROOT_FOLDER( VOL );
  NAME_OF_VOL( VOL, NOM_VOLUME );
  GERME  := LONG( GRAINE );

  declare
    N			  : INTEGER		  := 0;
  begin
    NOTE( "CHARGEMENT DU MODELE" );
    CHARGER;
    NOTE( "300 OUVERTURES ET FERMETURES DE :#Desktop" );							--| PLUS QUE LE VOLUME N'A DE BLOCS DE CONTROLE : ILS DOIVENT
    declare											--| ETRE RENDUS A LA FERMETURE
      F			  : FILE_TYPE;
    begin
      for I in 1 .. 300 loop
        OPEN( F, IN_FILE, ":#Desktop", "", RACINE );
        CLOSE( F );
      end loop;
    end;
    if GRAINE mod 5 = 0 then NOTE( "LEST" ); LESTER; end if;
    for I in 1 .. NB_OPS loop
      N := I;
      UNE_OPERATION( I );
    end loop;
    N := NB_OPS + 1;
    if GRAINE mod 3 = 1 then										--| COMME UNE COUPURE APRES FLUSH_VOL : LES FICHIERS RESTENT
      NOTE( "FIN : TOUT VERIFIER, FLUSH_VOL, ARRET SANS FERMER NI DEMONTER" );					--| OUVERTS, LE VOLUME MONTE ; L'IMAGE DOIT ETRE COHERENTE
      TOUT_VERIFIER;
      FLUSH_VOL( VOL );
    else
      NOTE( "FIN : TOUT FERMER, TOUT VERIFIER, DEMONTER" );
      TOUT_FERMER;
      TOUT_VERIFIER;
      UNMOUNT( VOL );
    end if;
    BILAN( 0 );
  exception
    when ECHEC =>
      TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( N ) & " : " & DERNIERE( 1 .. LD ) );
      TEXT_IO.PUT_LINE( "  " & RAISON( 1 .. LR ) );
      BILAN( 1 );
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.STATUS_ERROR | IO_EXCEPTIONS.MODE_ERROR
       | IO_EXCEPTIONS.END_ERROR | IO_EXCEPTIONS.DEVICE_ERROR =>
      TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( N ) & " : " & DERNIERE( 1 .. LD ) );
      TEXT_IO.PUT_LINE( "  EXCEPTION D'ENTREE-SORTIE INATTENDUE" );
      BILAN( 1 );
    when CONSTRAINT_ERROR =>
      TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( N ) & " : " & DERNIERE( 1 .. LD ) );
      TEXT_IO.PUT_LINE( "  CONSTRAINT_ERROR" );
      BILAN( 1 );
    when STORAGE_ERROR =>
      TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( N ) & " : " & DERNIERE( 1 .. LD ) );
      TEXT_IO.PUT_LINE( "  STORAGE_ERROR" );
      BILAN( 1 );
    when PROGRAM_ERROR =>
      TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( N ) & " : " & DERNIERE( 1 .. LD ) );
      TEXT_IO.PUT_LINE( "  PROGRAM_ERROR" );
      BILAN( 1 );
    when others =>
      TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( N ) & " : " & DERNIERE( 1 .. LD ) );
      TEXT_IO.PUT_LINE( "  AUTRE EXCEPTION (CELLES DE FILES OU DU B-ARBRE)" );
      BILAN( 1 );
  end;
  ASM_CODE.SLIT;
  ASM_CODE.HALTED := TRUE;

exception
  when others =>
    TEXT_IO.PUT_LINE( "ECHEC  EXCEPTION INATTENDUE (VOIR LE MESSAGE QUI SUIT)" );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;
    raise;
end	ESSAI_FICHIERS;
