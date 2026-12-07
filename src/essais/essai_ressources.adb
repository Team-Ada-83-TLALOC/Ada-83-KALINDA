--        ESSAI_RESSOURCES              BANC DE RESOURCES (LOT 6J), SANS BUREAU
--
--        LANCE PAR scripts/essai_ressources.sh, UNE GRAINE PAR EXECUTION, SUR UNE COPIE NEUVE DU VOLUME FA. L'ENTREE
--        STANDARD DONNE "I FA" (INSERTION DU VOLUME) ; LE FICHIER ESSAI_RESSOURCES.PARAM DU REPERTOIRE COURANT DONNE LA
--        GRAINE, LE NOMBRE D'OPERATIONS ET, S'IL VAUT 1, UN TROISIEME NOMBRE QUI FAIT TRACER CHAQUE OPERATION.
--
--        TROIS FICHIERS DE RESSOURCES (R1, R2, R3) A LA RACINE DU VOLUME, QUATRE TYPES ('AAAA', 'BBBB', 'CCCC' ET 'ICON',
--        QUE LA "ROM" A AUSSI), DES ID QUI SE HEURTENT. OPERATIONS TIREES AU HASARD : CREATE_RES_FILE, OPEN_RES_FILE (AUSSI
--        D'UN FICHIER DEJA OUVERT), CLOSE_RES_FILE, USE_RES_FILE, ADD_RESOURCE, RMVE_RESOURCE, GET_RESOURCE,
--        GET_IND_RESOURCE, GET_NAMED_RESOURCE, MODIFICATION D'UNE RESSOURCE EN MEMOIRE (AVEC OU SANS CHANGED_RESOURCE, EN CHANGEANT SA TAILLE),
--        WRITE_RESOURCE, UPDATE_RES_FILE, RELEASE_RESOURCE, DETACH_RESOURCE, SET_RES_ATTRS, SET_RES_INFO, HPURGE PAR LE
--        PROGRAMME ET PURGE DE LA ZONE, SET_RES_LOAD ET LOAD_RESOURCE, MAP_READ_ONLY, ET DES APPELS QUI DOIVENT ETRE REFUSES.
--        LE PROGRAMME TRAVAILLE DANS UNE ZONE A LUI ; UNE GRAINE SUR QUATRE LA PREND PETITE (STORAGE_ERROR, PURGES ET
--        COMPACTIONS SPONTANEES), UNE SUR CINQ REMPLIT D'ABORD LE VOLUME D'UN LEST (USE_ERROR).
--
--        LE MODELE : POUR CHAQUE FICHIER, S'IL EXISTE, S'IL EST OUVERT, SON RANG D'OUVERTURE, LA LISTE DE SES TYPES DANS
--        L'ORDRE DE SA CARTE ; POUR CHAQUE RESSOURCE SON FICHIER, SON TYPE, SON ID, SON NOM, SES ATTRIBUTS, SON CONTENU SUR LE DISQUE
--        ET EN MEMOIRE, SA POIGNEE SI LE PROGRAMME LA DETIENT, ET L'ETAT ATTENDU DE CETTE POIGNEE (VIDE, MODIFIEE,
--        PURGEABLE, VERROUILLEE). LES REGLES ATTENDUES SONT CELLES DU LOT 6J :
--          - GET_RESOURCE CHERCHE DU FICHIER COURANT VERS LA "ROM" ; LES COMPTES ET LES RANGS PORTENT SUR TOUS LES
--            FICHIERS OUVERTS, DU PLUS RECENT A LA "ROM" ; DANS UN FICHIER, LES RESSOURCES D'UN TYPE SONT DANS L'ORDRE DE
--            LEUR AJOUT ET LES TYPES DANS L'ORDRE DE LEUR PREMIERE RESSOURCE ;
--          - UNE ROUTINE QUI RECOIT UNE POIGNEE QUI N'EST PAS UNE RESSOURCE, OU UN FICHIER QUI N'EST PAS UN FICHIER DE
--            RESSOURCES OUVERT, NE FAIT RIEN ET LEVE UNE EXCEPTION DE RESOURCES (RES_NOT_FOUND, RES_F_NOT_FOUND) ; LA "ROM",
--            UN FICHIER EN LECTURE SEULE ET UNE RESSOURCE PROTEGEE NE SE MODIFIENT PAS (ADD_RES_FAILED, RMV_RES_FAILED,
--            RES_ATTR_ERR) ; SEULES LES RECHERCHES RENDENT NULL POUR UNE RESSOURCE QUI N'EXISTE PAS ;
--          - LES NOMS : UN NOM EST TENU SANS SES BLANCS DE FIN, 255 CARACTERES AU PLUS (CONSTRAINT_ERROR AU-DELA) ; VIDE OU
--            A BLANC, C'EST "PAS DE NOM" ; GET_NAMED_RESOURCE CHERCHE COMME GET_RESOURCE, SANS LA CASSE, ET REND LA PREMIERE
--            RESSOURCE DU TYPE QUI PORTE LE NOM DANS L'ORDRE DE LA CARTE ; GET_RES_INFO REND LE NOM COMPLETE A BLANC, COUPE
--            S'IL NE TIENT PAS ; LA "ROM" N'A PAS DE NOMS ;
--          - UNE RESSOURCE MODIFIEE N'EST PAS PURGEABLE AVANT D'ETRE ECRITE ; CE QUI N'A PAS ETE DECLARE PAR
--            CHANGED_RESOURCE EST PERDU A LA LIBERATION ; UNE RESSOURCE PURGEE EST RELUE DANS LA MEME POIGNEE ;
--          - UNE OPERATION REFUSEE FAUTE DE PLACE (USE_ERROR, STORAGE_ERROR) NE CHANGE RIEN ; SI C'EST LA MISE A JOUR D'UNE
--            FERMETURE, LE FICHIER EST FERME ET RESTE UN FICHIER DE RESSOURCES LISIBLE : LE MODELE EST ALORS REFAIT D'APRES
--            LUI (LIGNE "RESYNCHRONISATIONS" DU BILAN).
--
--        APRES CHAQUE OPERATION, LES PURGES SONT CONSTATEES (SEULE UNE POIGNEE PURGEABLE, NI VERROUILLEE NI MODIFIEE, PEUT
--        ETRE VIDE). DE TEMPS EN TEMPS ET A LA FIN, TOUT EST COMPARE : LE FICHIER COURANT, POUR CHAQUE RESSOURCE DETENUE SES
--        INFORMATIONS, SES ATTRIBUTS, SON FICHIER, SA TAILLE, L'ETAT DE SA POIGNEE, SON CONTENU ; PUIS LES TYPES ET LEUR
--        ORDRE, ET CHAQUE RESSOURCE PAR SON RANG (POIGNEE, CONTENU). A LA FIN LES
--        FICHIERS SONT FERMES, ROUVERTS ET COMPARES ENCORE, PUIS LE BANC ECRIT UNE LIGNE "ATTENDU" PAR RESSOURCE (FICHIER,
--        TYPE, ID, TAILLE, SOMME DU CONTENU, NOM EN HEXADECIMAL OU "-") : LE SCRIPT
--        LES DONNE A scripts/verifie_ressources.py, QUI LIT L'IMAGE DU VOLUME SANS PASSER PAR KALINDA. UNE LIGNE "LACHE"
--        DIT QU'UN FICHIER N'A PAS PU ETRE MIS A JOUR DEPUIS UNE FERMETURE REFUSEE : IL PEUT GARDER DES TROUS.

with TEXT_IO, IO_EXCEPTIONS, SYSTEM;
with ASM_CODE, TYPES, MEMORY, KALINDA, FLOPPY_DRVR;
use  TYPES, KALINDA;

          procedure		ESSAI_RESSOURCES	is

  use FILES, RESOURCES, MEMORY, SYSTEM;

  MAXR			  : constant		  := 96;						--| RESSOURCES DU MODELE (UNE RESYNCHRONISATION PEUT EN
  MAX_AJOUTS		  : constant		  := 48;						--| RAMENER PLUS QUE LE BANC N'EN AJOUTE)
  MAXO			  : constant		  := 2400;					--| OCTETS D'UNE RESSOURCE
  NF			  : constant		  := 3;						--| FICHIERS DE RESSOURCES
  NTYP			  : constant		  := 4;
  NB_SORTES		  : constant		  := 18;
  ICONE			  : constant		  := 4;						--| LE TYPE QUE LA "ROM" A AUSSI
  MAXN			  : constant		  := 255;						--| CARACTERES D'UN NOM
  LTAMPON			  : constant		  := 300;						--| UN TAMPON OU TIRER UN NOM, MEME TROP LONG

  type OCTETS		  is array ( INTEGER range 1 .. MAXO ) of UBYTE;
  type RESSOURCE		  is record
                                    PRIS	: BOOLEAN	  := FALSE;
                                    F		: INTEGER	  := 0;
                                    TYP		: INTEGER	  := 0;
                                    ID		: SHORT	  := 0;
                                    NOM		: STRING( 1 .. MAXN ) := ( others => ' ' );			--| SANS BLANCS DE FIN ; LN = 0 : PAS DE NOM
                                    LN		: INTEGER	  := 0;
                                    SEQ		: INTEGER	  := 0;						--| ORDRE D'AJOUT
                                    ATTRS	: RES_ATTRS := ( others => FALSE );				--| SANS RES_CHANGED
                                    H		: MEMORY.HDL := null;					--| NULL : LE PROGRAMME NE LA DETIENT PAS
                                    VIDE	: BOOLEAN	  := FALSE;
                                    MODIF	: BOOLEAN	  := FALSE;					--| RES_CHANGED
                                    PURG, VERR	: BOOLEAN	  := FALSE;					--| L'ETAT ATTENDU DE LA POIGNEE
                                    LM, LD	: INTEGER	  := 0;
                                    M, D	: OCTETS;							--| EN MEMOIRE, SUR LE DISQUE
                                  end record;
  type LISTE_TYPES		  is array ( 1 .. NTYP ) of INTEGER;
  type FICHIER		  is record
                                    EXISTE, OUVERT, RO : BOOLEAN := FALSE;
                                    LACHE	: BOOLEAN	  := FALSE;					--| SA DERNIERE MISE A JOUR A ECHOUE : PAS TASSE
                                    RF		: FILE_TYPE;
                                    RANG	: INTEGER	  := 0;
                                    NT		: INTEGER	  := 0;
                                    T		: LISTE_TYPES := ( others => 0 );
                                  end record;
  type ISSUE		  is ( BIEN, NOM_E, USAGE_E, FIN_E, MEMOIRE_E,
                                     PAS_RES_E, PAS_FIC_E, AJOUT_E, RETRAIT_E, ATTR_E, CONTRAINTE_E );		--| LES EXCEPTIONS DE RESOURCES, ET CONSTRAINT_ERROR
  subtype TAMPON_NOM	  is STRING( 1 .. LTAMPON );

  LES_TYPES		  : constant array ( 1 .. NTYP ) of RES_TYPE := ( "AAAA", "BBBB", "CCCC", "ICON" );
  TYPES_ROM		  : constant array ( 1 .. 8 ) of RES_TYPE
                                := ( "PAT#", "CURS", "ICON", "FONT", "DRVR", "DLOG", "STR#", "STR " );
  NOMS			  : constant array ( 1 .. NF ) of STRING( 1 .. 2 ) := ( "R1", "R2", "R3" );
  SANS_TYPE		  : constant RES_TYPE	  := ( others => CHARACTER'VAL( 0 ) );
  MOTS			  : constant array ( 1 .. 6 ) of STRING( 1 .. 8 )					--| DES NOMS COURTS, POUR QU'IL Y AIT DES DOUBLES
                                := ( "Alpha   ", "beta    ", "GAMMA 12", "Un nom  ", "x       ", "Delta   " );
  TAILLES_TAMPON		  : constant array ( 1 .. 5 ) of INTEGER := ( 0, 4, 40, 255, 300 );			--| POUR GET_RES_INFO

  E			  : array ( 1 .. MAXR ) of RESSOURCE;
  F			  : array ( 1 .. NF ) of FICHIER;
  COURANT			  : INTEGER		  := 0;						--| 0 : LA "ROM"
  RANGS, SEQS		  : INTEGER		  := 0;
  ROM_NB			  : array ( 1 .. NTYP ) of SHORT := ( others => 0 );				--| RESSOURCES DE LA "ROM" PAR TYPE
  ROM_ICONES		  : array ( 1 .. 40 ) of MEMORY.HDL;						--| PAR RANG
  ROM_PAR_ID		  : array ( SHORT range 0 .. 7 ) of MEMORY.HDL;
  LEURRE			  : FILE_TYPE;								--| UN FICHIER OUVERT QUI N'EST PAS DE RESSOURCES
  FERME			  : FILE_TYPE;								--| UN FICHIER FERME
  VOL			  : VOLUME;
  RACINE			  : FOLDER;
  GERME			  : LONG			  := 1;
  GRAINE, NB_OPS, TRACE	  : INTEGER		  := 1;
  SERRE, LESTE		  : BOOLEAN		  := FALSE;
  ECHEC			  : exception;
  RAISON			  : STRING( 1 .. 300 );
  LR			  : NATURAL		  := 0;
  DERNIERE		  : STRING( 1 .. 300 );
  LD			  : NATURAL		  := 0;
  VUE			  : ISSUE			  := BIEN;
  COMPTES			  : array ( INTEGER range 0 .. NB_SORTES - 1 ) of NATURAL := ( others => 0 );
  REFUS, PLEINS, SATURES	  : NATURAL		  := 0;						--| REFUS ATTENDUS ; VOLUME PLEIN ; ZONE PLEINE
  PURGEES, RESYNC, VERIFS	  : NATURAL		  := 0;
  OCTETS_AJOUTES		  : LONG			  := 0;
  MAX_RESSOURCES		  : NATURAL		  := 0;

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

  function  TXT		  ( T :RES_TYPE ) return STRING is
    S			  : STRING( 1 .. 4 );
  begin
    for I in 1 .. 4 loop
      S( I ) := T( I );
      if S( I ) < ' ' or S( I ) > '~' then S( I ) := '~'; end if;
    end loop;
    return S;
  end TXT;

  procedure NOTE		  ( S :STRING ) is
    L			  : NATURAL		  := S'LENGTH;
  begin
    if L > DERNIERE'LENGTH then L := DERNIERE'LENGTH; end if;
    DERNIERE( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 ); LD := L;
    if TRACE = 1 then TEXT_IO.PUT_LINE( "    " & S ); end if;
  end NOTE;

  procedure ECHOUE		  ( S :STRING ) is
    L			  : NATURAL		  := S'LENGTH;
  begin
    if L > RAISON'LENGTH then L := RAISON'LENGTH; end if;
    RAISON( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 ); LR := L;
    raise ECHEC;
  end ECHOUE;

  procedure CONFRONTE	  ( ATTENDU :ISSUE; QUI :STRING ) is						--| APRES UN TENTER : L'ISSUE DOIT ETRE CELLE ATTENDUE
  begin
    if VUE /= ATTENDU then
      ECHOUE( QUI & " : " & ISSUE'IMAGE( VUE ) & ", ATTENDU " & ISSUE'IMAGE( ATTENDU ) );
    end if;
    if ATTENDU /= BIEN then REFUS := REFUS + 1; end if;
  end CONFRONTE;

  function  MAJ		  ( C :CHARACTER ) return CHARACTER is						--| LA REGLE DES NOMS : LETTRES ET LETTRES ACCENTUEES
    K			  : constant INTEGER	  := CHARACTER'POS( C );
  begin
    if K in 97 .. 122 or ( K in 224 .. 254 and K /= 247 ) then return CHARACTER'VAL( K - 32 ); end if;
    return C;
  end MAJ;

  function  BASCULE		  ( C :CHARACTER ) return CHARACTER is						--| L'AUTRE CASSE D'UNE LETTRE
    K			  : constant INTEGER	  := CHARACTER'POS( C );
  begin
    if MAJ( C ) /= C then return MAJ( C ); end if;
    if K in 65 .. 90 or ( K in 192 .. 222 and K /= 215 ) then return CHARACTER'VAL( K + 32 ); end if;
    return C;
  end BASCULE;

  procedure TIRE_NOM	  ( S :in out TAMPON_NOM; L :out INTEGER ) is					--| UN NOM AU HASARD, SANS BLANC DE FIN, LE RESTE A BLANC :
    K			  : constant INTEGER	  := INTEGER( HASARD( 20 ) );				--| VIDE, UN MOT DE LA RESERVE DANS UNE CASSE AU HASARD, OU
    N			  : INTEGER;								--| DES CARACTERES QUELCONQUES JUSQU'A 255
  begin
    S := ( others => ' ' );
    if K < 7 then
      L := 0;
    elsif K < 17 then
      S( 1 .. 8 ) := MOTS( ENTRE( 1, MOTS'LAST ) );
      N := 8;
      while S( N ) = ' ' loop N := N - 1; end loop;
      for I in 1 .. N loop
        if HASARD( 3 ) = 0 then S( I ) := BASCULE( S( I ) ); end if;
      end loop;
      L := N;
    else
      if K = 19 then N := MAXN; else N := ENTRE( 1, MAXN ); end if;
      for I in 1 .. N loop
        S( I ) := CHARACTER'VAL( ENTRE( 32, 255 ) );
      end loop;
      if S( N ) = ' ' then S( N ) := '!'; end if;
      L := N;
    end if;
  end TIRE_NOM;

  procedure TROP_LONG	  ( S :in out TAMPON_NOM; L :out INTEGER ) is					--| UN NOM DE PLUS DE 255 CARACTERES
  begin
    L := ENTRE( MAXN + 1, LTAMPON );
    S := ( others => ' ' );
    for I in 1 .. L loop
      S( I ) := CHARACTER'VAL( ENTRE( 33, 126 ) );
    end loop;
  end TROP_LONG;

  function  PASSE		  ( L :INTEGER ) return INTEGER is						--| LA LONGUEUR DONNEE A L'APPEL : LE NOM ET QUELQUES
    N			  : INTEGER		  := L + ENTRE( 0, 3 );				--| BLANCS DE FIN, QUI NE DOIVENT PAS COMPTER
  begin
    if N > LTAMPON then N := LTAMPON; end if;
    return N;
  end PASSE;

  function  HEXA		  ( S :STRING; L :INTEGER ) return STRING is					--| LE NOM POUR LE VERIFICATEUR
    C			  : constant STRING		  := "0123456789ABCDEF";
    R			  : STRING( 1 .. 2 * L );
  begin
    if L = 0 then return "-"; end if;
    for I in 1 .. L loop
      R( 2 * I - 1 ) := C( CHARACTER'POS( S( S'FIRST + I - 1 ) ) / 16 + 1 );
      R( 2 * I )	 := C( CHARACTER'POS( S( S'FIRST + I - 1 ) ) mod 16 + 1 );
    end loop;
    return R;
  end HEXA;

  function  TOLERE		  return BOOLEAN is								--| L'APPEL A-T-IL ETE REFUSE FAUTE DE PLACE
  begin
    if VUE = BIEN then return FALSE; end if;
    if VUE = USAGE_E and LESTE then PLEINS := PLEINS + 1; return TRUE; end if;
    if VUE = MEMOIRE_E and SERRE then SATURES := SATURES + 1; return TRUE; end if;
    ECHOUE( "EXCEPTION INATTENDUE : " & ISSUE'IMAGE( VUE ) );						--| Y COMPRIS UNE EXCEPTION DE RESOURCES
    return TRUE;
  end TOLERE;

  function  LIBRE		  return INTEGER is								--| UNE PLACE DU MODELE, OU 0
  begin
    for I in E'RANGE loop
      if not E( I ).PRIS then return I; end if;
    end loop;
    return 0;
  end LIBRE;

  function  NB_RESSOURCES	  return NATURAL is
    N			  : NATURAL		  := 0;
  begin
    for I in E'RANGE loop
      if E( I ).PRIS then N := N + 1; end if;
    end loop;
    return N;
  end NB_RESSOURCES;

  function  UNE_RESSOURCE	  ( DETENUE :BOOLEAN ) return INTEGER is					--| UNE RESSOURCE D'UN FICHIER OUVERT, AU HASARD, OU 0
    N			  : NATURAL		  := 0;
    K			  : INTEGER;
  begin
    for I in E'RANGE loop
      if E( I ).PRIS and then F( E( I ).F ).OUVERT and then ( E( I ).H /= null or not DETENUE ) then N := N + 1; end if;
    end loop;
    if N = 0 then return 0; end if;
    K := ENTRE( 1, N );
    for I in E'RANGE loop
      if E( I ).PRIS and then F( E( I ).F ).OUVERT and then ( E( I ).H /= null or not DETENUE ) then
        K := K - 1;
        if K = 0 then return I; end if;
      end if;
    end loop;
    return 0;
  end UNE_RESSOURCE;

  function  SUIVANT		  ( APRES :INTEGER ) return INTEGER is						--| LE FICHIER OUVERT JUSTE AVANT (RANG PLUS PETIT), OU 0 ;
    M			  : INTEGER		  := 0;						--| APRES = INTEGER'LAST : LE PLUS RECENT
  begin
    for I in F'RANGE loop
      if F( I ).OUVERT and then F( I ).RANG < APRES and then ( M = 0 or else F( I ).RANG > F( M ).RANG ) then
        M := I;
      end if;
    end loop;
    return M;
  end SUIVANT;

  function  RANG_DE		  ( I :INTEGER ) return INTEGER is
  begin
    if I = 0 then return INTEGER'LAST; end if;
    return F( I ).RANG;
  end RANG_DE;

  function  PREMIERE	  ( FI, TY :INTEGER; APRES :INTEGER; ID :SHORT; PAR_ID :BOOLEAN ) return INTEGER is	--| LA RESSOURCE DU FICHIER ET DU TYPE DE PLUS PETIT
    M			  : INTEGER		  := 0;						--| ORDRE D'AJOUT AU-DELA DE APRES (ET DE CET ID), OU 0
  begin
    for I in E'RANGE loop
      if E( I ).PRIS and then E( I ).F = FI and then E( I ).TYP = TY and then E( I ).SEQ > APRES
         and then ( not PAR_ID or else E( I ).ID = ID ) and then ( M = 0 or else E( I ).SEQ < E( M ).SEQ ) then
        M := I;
      end if;
    end loop;
    return M;
  end PREMIERE;

  function  NB_DU_TYPE	  ( FI, TY :INTEGER ) return INTEGER is
    N			  : INTEGER		  := 0;
  begin
    for I in E'RANGE loop
      if E( I ).PRIS and then E( I ).F = FI and then E( I ).TYP = TY then N := N + 1; end if;
    end loop;
    return N;
  end NB_DU_TYPE;

  function  EGAL		  ( H :MEMORY.HDL; M :OCTETS; L :INTEGER ) return BOOLEAN is			--| LE BLOC DE H A-T-IL CE CONTENU
  begin
    if INTEGER( GET_HANDLE_SIZE( H ) ) /= L then return FALSE; end if;
    if L = 0 then return TRUE; end if;
    declare
      B			  : UBYTE_ARRAY( 1 .. L );
                                  for B use at H.all;
    begin
      for I in 1 .. L loop
        if B( I ) /= M( I ) then return FALSE; end if;
      end loop;
    end;
    return TRUE;
  end EGAL;

  procedure COPIE		  ( H :MEMORY.HDL; M :in out OCTETS; L :INTEGER; VERS_BLOC :BOOLEAN ) is
  begin
    if L = 0 then return; end if;
    declare
      B			  : UBYTE_ARRAY( 1 .. L );
                                  for B use at H.all;
    begin
      for I in 1 .. L loop
        if VERS_BLOC then B( I ) := M( I ); else M( I ) := B( I ); end if;
      end loop;
    end;
  end COPIE;

  procedure TIRE		  ( M :in out OCTETS; L :INTEGER ) is
  begin
    for I in 1 .. L loop
      M( I ) := UBYTE( HASARD( 256 ) );
    end loop;
  end TIRE;

  procedure RETIRE_TYPE	  ( FI, TY :INTEGER ) is							--| LE TYPE QUITTE LA CARTE S'IL N'A PLUS DE RESSOURCE
  begin
    if NB_DU_TYPE( FI, TY ) > 0 then return; end if;
    for K in 1 .. F( FI ).NT loop
      if F( FI ).T( K ) = TY then
        for J in K .. F( FI ).NT - 1 loop
          F( FI ).T( J ) := F( FI ).T( J + 1 );
        end loop;
        F( FI ).NT := F( FI ).NT - 1;
        return;
      end if;
    end loop;
  end RETIRE_TYPE;

  procedure POSE_TYPE	  ( FI, TY :INTEGER ) is
  begin
    for K in 1 .. F( FI ).NT loop
      if F( FI ).T( K ) = TY then return; end if;
    end loop;
    F( FI ).NT := F( FI ).NT + 1;
    F( FI ).T( F( FI ).NT ) := TY;
  end POSE_TYPE;

  procedure CONSTATE_PURGES is									--| APRES CHAQUE OPERATION
  begin
    for I in E'RANGE loop
      if E( I ).PRIS and then E( I ).H /= null and then not E( I ).VIDE and then E( I ).H.all = NULL_ADDRESS then
        if not E( I ).PURG or E( I ).VERR or E( I ).MODIF then
          ECHOUE( "RESSOURCE " & TXT( LES_TYPES( E( I ).TYP ) ) & SHORT'IMAGE( E( I ).ID ) & " DE " & NOMS( E( I ).F )
                  & " PURGEE ALORS QU'ELLE N'ETAIT PAS PURGEABLE (MODIFIEE : " & BOOLEAN'IMAGE( E( I ).MODIF ) & ")" );
        end if;
        E( I ).VIDE := TRUE; PURGEES := PURGEES + 1;
      end if;
    end loop;
  end CONSTATE_PURGES;

  procedure RECOIT		  ( I :INTEGER; H :MEMORY.HDL; CHARGEE :BOOLEAN; QUI :STRING ) is			--| LA POIGNEE RENDUE POUR LA RESSOURCE I DU MODELE
    R			  : RESSOURCE renames E( I );
    QUOI			  : constant STRING		  := QUI & " " & TXT( LES_TYPES( R.TYP ) ) & SHORT'IMAGE( R.ID )
                                                                 & " DE " & NOMS( R.F );
  begin
    if H = null then ECHOUE( QUOI & " : POIGNEE NULLE" ); end if;
    if R.H /= null then
      if H /= R.H then ECHOUE( QUOI & " : CE N'EST PAS LA POIGNEE QUE LE PROGRAMME DETIENT" ); end if;
    else
      for J in E'RANGE loop
        if E( J ).PRIS and then E( J ).H = H then ECHOUE( QUOI & " : LA POIGNEE D'UNE AUTRE RESSOURCE" ); end if;
      end loop;
      R.H := H; R.VIDE := TRUE; R.PURG := FALSE; R.VERR := FALSE; R.MODIF := FALSE;
    end if;
    if not IS_RESOURCE( H ) then ECHOUE( QUOI & " : IS_RESOURCE FAUX" ); end if;
    if H.all /= NULL_ADDRESS then
      if R.VIDE then										--| ELLE VIENT D'ETRE LUE
        if not CHARGEE and not R.ATTRS( RES_PRELOAD ) then ECHOUE( QUOI & " : CHARGEE MALGRE SET_RES_LOAD( FALSE )" ); end if;
        R.VIDE := FALSE; R.M := R.D; R.LM := R.LD;
        R.PURG := R.PURG or R.ATTRS( RES_PURGEABLE ); R.VERR := R.VERR or R.ATTRS( RES_LOCKED );
      end if;
      if not EGAL( H, R.M, R.LM ) then
        ECHOUE( QUOI & " : CONTENU DIFFERENT (TAILLE" & INTEGER'IMAGE( INTEGER( GET_HANDLE_SIZE( H ) ) ) & ", ATTENDUE"
                & INTEGER'IMAGE( R.LM ) & ")" );
      end if;
    else
      if CHARGEE then ECHOUE( QUOI & " : POIGNEE VIDE" ); end if;
      if not R.VIDE then CONSTATE_PURGES; end if;
    end if;
  end RECOIT;

  generic
    with procedure APPEL;
  procedure TENTER;
  procedure TENTER is										--| FAIT L'APPEL ET NOTE SON ISSUE DANS VUE
  begin
    VUE := BIEN;
    APPEL;
  exception
    when IO_EXCEPTIONS.NAME_ERROR => VUE := NOM_E;
    when IO_EXCEPTIONS.USE_ERROR  => VUE := USAGE_E;
    when IO_EXCEPTIONS.END_ERROR  => VUE := FIN_E;
    when STORAGE_ERROR	    => VUE := MEMOIRE_E;
    when RES_NOT_FOUND	    => VUE := PAS_RES_E;
    when RES_F_NOT_FOUND	    => VUE := PAS_FIC_E;
    when ADD_RES_FAILED	    => VUE := AJOUT_E;
    when RMV_RES_FAILED	    => VUE := RETRAIT_E;
    when RES_ATTR_ERR	    => VUE := ATTR_E;
    when CONSTRAINT_ERROR	    => VUE := CONTRAINTE_E;
  end TENTER;

  function  ATTENDUE	  ( TY :INTEGER; ID :SHORT ) return INTEGER is					--| CE QUE GET_RESOURCE DOIT TROUVER : UN INDICE DU MODELE,
    FI			  : INTEGER		  := COURANT;					--| 0 SI C'EST A LA "ROM" DE REPONDRE
    I			  : INTEGER;
  begin
    while FI /= 0 loop
      I := PREMIERE( FI, TY, 0, ID, TRUE );
      if I /= 0 then return I; end if;
      FI := SUIVANT( F( FI ).RANG );
    end loop;
    return 0;
  end ATTENDUE;

  procedure OBTIENT		  ( TY :INTEGER; ID :SHORT; CHARGEE :BOOLEAN ) is					--| GET_RESOURCE CONTRE LE MODELE
    H			  : MEMORY.HDL;
    I			  : constant INTEGER	  := ATTENDUE( TY, ID );
    procedure APPEL is begin H := GET_RESOURCE( LES_TYPES( TY ), ID ); end APPEL;
    procedure ESSAI		  is new TENTER( APPEL );
  begin
    ESSAI;
    if TOLERE then return; end if;
    if I /= 0 then
      RECOIT( I, H, CHARGEE, "GET_RESOURCE" );
    elsif TY = ICONE and then ID in ROM_PAR_ID'RANGE and then ROM_PAR_ID( ID ) /= null then
      if H /= ROM_PAR_ID( ID ) then ECHOUE( "GET_RESOURCE ICON" & SHORT'IMAGE( ID ) & " : PAS LA RESSOURCE DE LA ROM" ); end if;
    else
      if H /= null then ECHOUE( "GET_RESOURCE " & TXT( LES_TYPES( TY ) ) & SHORT'IMAGE( ID ) & " : TROUVEE, ELLE N'EXISTE PAS" ); end if;
    end if;
  end OBTIENT;

  function  ATTENDUE_NOM	  ( TY :INTEGER; S :TAMPON_NOM; L :INTEGER ) return INTEGER is			--| CE QUE GET_NAMED_RESOURCE DOIT TROUVER : LA PREMIERE
    FI			  : INTEGER		  := COURANT;					--| RESSOURCE DU TYPE, DANS L'ORDRE DE LA CARTE, QUI PORTE
    I			  : INTEGER;								--| CE NOM A LA CASSE PRES, DU FICHIER COURANT AUX SUIVANTS ;
    MEME			  : BOOLEAN;								--| 0 SINON (LA "ROM" N'A PAS DE NOMS)
  begin
    if L = 0 or L > MAXN then return 0; end if;
    while FI /= 0 loop
      I := PREMIERE( FI, TY, 0, 0, FALSE );
      while I /= 0 loop
        MEME := E( I ).LN = L;
        if MEME then
          for K in 1 .. L loop
            if MAJ( E( I ).NOM( K ) ) /= MAJ( S( K ) ) then MEME := FALSE; end if;
          end loop;
        end if;
        if MEME then return I; end if;
        I := PREMIERE( FI, TY, E( I ).SEQ, 0, FALSE );
      end loop;
      FI := SUIVANT( F( FI ).RANG );
    end loop;
    return 0;
  end ATTENDUE_NOM;

  procedure TOUT_VERIFIER	  ( CHARGEE :BOOLEAN ) is							--| TOUT CONTRE LE MODELE
    VUS			  : array ( 1 .. NTYP ) of BOOLEAN := ( others => FALSE );
    K			  : SHORT			  := 0;
    T			  : RES_TYPE;
    FI			  : INTEGER;
    H			  : MEMORY.HDL;
    N			  : SHORT;
    function  ROM_COMPTE	  ( RT :RES_TYPE ) return BOOLEAN is						--| UN TYPE DE LA "ROM" PAS ENCORE VU DANS UN FICHIER
    begin
      for J in 1 .. NTYP loop
        if LES_TYPES( J ) = RT and then VUS( J ) then return FALSE; end if;
      end loop;
      return TRUE;
    end ROM_COMPTE;
  begin
    VERIFS := VERIFS + 1;
    if COURANT = 0 then
      if IS_OPEN( CUR_RES_FILE ) then ECHOUE( "CUR_RES_FILE : UN FICHIER OUVERT, ATTENDU LA ROM" ); end if;
    elsif CUR_RES_FILE /= F( COURANT ).RF then
      ECHOUE( "CUR_RES_FILE : PAS " & NOMS( COURANT ) );
    end if;
    CONSTATE_PURGES;
    for I in E'RANGE loop										--| CE QUE LE PROGRAMME DETIENT, AVANT QUE LES RANGS NE RECHARGENT LES POIGNEES VIDES
      if E( I ).PRIS and then E( I ).H /= null then
        declare
          R		  : RESSOURCE renames E( I );
          QUOI		  : constant STRING		  := TXT( LES_TYPES( R.TYP ) ) & SHORT'IMAGE( R.ID ) & " DE " & NOMS( R.F );
          ID		  : SHORT;
          NOM		  : STRING( 1 .. TAILLES_TAMPON( ENTRE( 1, 5 ) ) );				--| TROP COURT, JUSTE OU TROP LONG POUR LE NOM
          A		  : RES_ATTRS		  := R.ATTRS;
          ETAT		  : HDL_ATTRS;
          L		  : INTEGER		  := R.LM;
        begin
          GET_RES_INFO( R.H, ID, T, NOM );
          if ID /= R.ID or T /= LES_TYPES( R.TYP ) then
            ECHOUE( "GET_RES_INFO " & QUOI & " : " & TXT( T ) & SHORT'IMAGE( ID ) );
          end if;
          for K in NOM'RANGE loop									--| LE NOM, COUPE OU COMPLETE A BLANC
            if ( K <= R.LN and then NOM( K ) /= R.NOM( K ) ) or ( K > R.LN and then NOM( K ) /= ' ' ) then
              ECHOUE( "GET_RES_INFO " & QUOI & " : LE NOM DIFFERE AU CARACTERE" & INTEGER'IMAGE( K ) & " (NOM DE" & INTEGER'IMAGE( R.LN )
                      & " CARACTERES, TAMPON DE" & INTEGER'IMAGE( NOM'LENGTH ) & ")" );
            end if;
          end loop;
          A( RES_CHANGED ) := R.MODIF;
          if GET_RES_ATTRS( R.H ) /= A then ECHOUE( "GET_RES_ATTRS " & QUOI ); end if;
          if HOME_RES_FILE( R.H ) /= F( R.F ).RF then ECHOUE( "HOME_RES_FILE " & QUOI ); end if;
          if R.VIDE then L := R.LD; end if;
          if INTEGER( SIZE_RESOURCE( R.H ) ) /= L then
            ECHOUE( "SIZE_RESOURCE " & QUOI & " :" & INTEGER'IMAGE( INTEGER( SIZE_RESOURCE( R.H ) ) ) & ", ATTENDU" & INTEGER'IMAGE( L ) );
          end if;
          if not IS_RESOURCE( R.H ) then ECHOUE( "IS_RESOURCE FAUX : " & QUOI ); end if;
          if not R.VIDE then
            ETAT := H_GET_STATE( R.H );
            if ETAT( PURGEABLE ) /= R.PURG or ETAT( LOCKED ) /= R.VERR then
              ECHOUE( "ETAT DE LA POIGNEE DE " & QUOI & " : PURGEABLE " & BOOLEAN'IMAGE( ETAT( PURGEABLE ) ) & ", VERROUILLEE "
                      & BOOLEAN'IMAGE( ETAT( LOCKED ) ) & " ; ATTENDU " & BOOLEAN'IMAGE( R.PURG ) & ", " & BOOLEAN'IMAGE( R.VERR ) );
            end if;
            if not EGAL( R.H, R.M, R.LM ) then ECHOUE( "CONTENU DE " & QUOI ); end if;
          end if;
        end;
      end if;
    end loop;
    FI := SUIVANT( INTEGER'LAST );									--| LES TYPES
    while FI /= 0 loop
      for J in 1 .. F( FI ).NT loop
        if not VUS( F( FI ).T( J ) ) then
          VUS( F( FI ).T( J ) ) := TRUE; K := K + 1;
          GET_IND_TYPE( T, K );
          if T /= LES_TYPES( F( FI ).T( J ) ) then
            ECHOUE( "GET_IND_TYPE" & SHORT'IMAGE( K ) & " : " & TXT( T ) & ", ATTENDU " & TXT( LES_TYPES( F( FI ).T( J ) ) ) );
          end if;
        end if;
      end loop;
      FI := SUIVANT( F( FI ).RANG );
    end loop;
    for J in TYPES_ROM'RANGE loop
      if ROM_COMPTE( TYPES_ROM( J ) ) then
        K := K + 1;
        GET_IND_TYPE( T, K );
        if T /= TYPES_ROM( J ) then
          ECHOUE( "GET_IND_TYPE" & SHORT'IMAGE( K ) & " : " & TXT( T ) & ", ATTENDU " & TXT( TYPES_ROM( J ) ) & " (ROM)" );
        end if;
      end if;
    end loop;
    if COUNT_TYPES /= K then ECHOUE( "COUNT_TYPES" & SHORT'IMAGE( COUNT_TYPES ) & ", ATTENDU" & SHORT'IMAGE( K ) ); end if;
    GET_IND_TYPE( T, K + 1 );
    if T /= SANS_TYPE then ECHOUE( "GET_IND_TYPE AU-DELA DU DERNIER : " & TXT( T ) ); end if;
    GET_IND_TYPE( T, 0 );
    if T /= SANS_TYPE then ECHOUE( "GET_IND_TYPE( 0 ) : " & TXT( T ) ); end if;
    for TY in 1 .. NTYP loop										--| LES RESSOURCES, PAR RANG
      N := 0;
      FI := SUIVANT( INTEGER'LAST );
      while FI /= 0 loop
        declare
          I		  : INTEGER		  := PREMIERE( FI, TY, 0, 0, FALSE );
          DETENUE		  : BOOLEAN;
          procedure APPEL is begin H := GET_IND_RESOURCE( LES_TYPES( TY ), N ); end APPEL;
          procedure ESSAI	  is new TENTER( APPEL );
        begin
          while I /= 0 loop
            N := N + 1;
            CONSTATE_PURGES;										--| UN CHARGEMENT A PU PURGER UNE AUTRE RESSOURCE
            DETENUE := E( I ).H /= null;
            ESSAI;
            if not TOLERE then
              RECOIT( I, H, CHARGEE, "GET_IND_RESOURCE" & SHORT'IMAGE( N ) );
              if not DETENUE and then SERRE and then HASARD( 2 ) = 0 then					--| NE PAS TOUT GARDER DANS UNE PETITE ZONE
                RELEASE_RESOURCE( H );
                E( I ).H := null; E( I ).VIDE := FALSE; E( I ).PURG := FALSE; E( I ).VERR := FALSE;
              end if;
            end if;
            I := PREMIERE( FI, TY, E( I ).SEQ, 0, FALSE );
          end loop;
        end;
        FI := SUIVANT( F( FI ).RANG );
      end loop;
      for J in 1 .. ROM_NB( TY ) loop
        N := N + 1;
        H := GET_IND_RESOURCE( LES_TYPES( TY ), N );
        if H /= ROM_ICONES( INTEGER( J ) ) then
          ECHOUE( "GET_IND_RESOURCE " & TXT( LES_TYPES( TY ) ) & SHORT'IMAGE( N ) & " : PAS LA RESSOURCE" & SHORT'IMAGE( J ) & " DE LA ROM" );
        end if;
      end loop;
      if COUNT_RESOURCES( LES_TYPES( TY ) ) /= N then
        ECHOUE( "COUNT_RESOURCES " & TXT( LES_TYPES( TY ) ) & SHORT'IMAGE( COUNT_RESOURCES( LES_TYPES( TY ) ) ) & ", ATTENDU" & SHORT'IMAGE( N ) );
      end if;
      if GET_IND_RESOURCE( LES_TYPES( TY ), N + 1 ) /= null then
        ECHOUE( "GET_IND_RESOURCE " & TXT( LES_TYPES( TY ) ) & " AU-DELA DE LA DERNIERE : TROUVEE" );
      end if;
    end loop;
    CONSTATE_PURGES;
  end TOUT_VERIFIER;

  procedure OUBLIE		  ( FI :INTEGER ) is							--| LE FICHIER FI EST FERME : SES POIGNEES SONT MORTES
  begin
    for I in E'RANGE loop
      if E( I ).PRIS and then E( I ).F = FI then
        E( I ).H := null; E( I ).VIDE := FALSE; E( I ).MODIF := FALSE; E( I ).PURG := FALSE; E( I ).VERR := FALSE;
        E( I ).M := E( I ).D; E( I ).LM := E( I ).LD;
      end if;
    end loop;
    if COURANT = FI then COURANT := SUIVANT( F( FI ).RANG ); end if;
    F( FI ).OUVERT := FALSE; F( FI ).RO := FALSE;
  end OUBLIE;

  procedure CONSTATE_ECRITURES  ( FI :INTEGER ) is							--| APRES UNE MISE A JOUR : CE QUI A ETE ECRIT
  begin
    for I in E'RANGE loop
      if E( I ).PRIS and then E( I ).F = FI and then E( I ).MODIF and then E( I ).H /= null
         and then not GET_RES_ATTRS( E( I ).H )( RES_CHANGED ) then
        E( I ).D := E( I ).M; E( I ).LD := E( I ).LM; E( I ).MODIF := FALSE;
        E( I ).PURG := E( I ).ATTRS( RES_PURGEABLE );
      end if;
    end loop;
  end CONSTATE_ECRITURES;

  procedure ECRITES		  ( FI :INTEGER ) is							--| UNE MISE A JOUR QUI A ABOUTI
  begin
    if F( FI ).RO then return; end if;
    for I in E'RANGE loop
      if E( I ).PRIS and then E( I ).F = FI and then E( I ).MODIF and then E( I ).H /= null
         and then not E( I ).VIDE and then not E( I ).ATTRS( RES_PROTECTED ) then
        E( I ).D := E( I ).M; E( I ).LD := E( I ).LM; E( I ).MODIF := FALSE;
        E( I ).PURG := E( I ).ATTRS( RES_PURGEABLE );
      end if;
    end loop;
  end ECRITES;

  procedure RESYNCHRONISE	  ( FI :INTEGER ) is							--| APRES UNE FERMETURE DONT LA MISE A JOUR A ECHOUE : LE
    T			  : RES_TYPE;								--| FICHIER DOIT S'OUVRIR, ET LE MODELE EST REFAIT D'APRES LUI
    H			  : MEMORY.HDL;
    I			  : INTEGER;
    A			  : RES_ATTRS;
    NOM			  : STRING( 1 .. MAXN );
  begin
    RESYNC := RESYNC + 1;
    F( FI ).LACHE := TRUE;
    for J in E'RANGE loop
      if E( J ).PRIS and then E( J ).F = FI then E( J ).PRIS := FALSE; end if;
    end loop;
    F( FI ).NT := 0;
    if SERRE then											--| DANS UNE PETITE ZONE, FAIRE DE LA PLACE POUR RELIRE
      for J in E'RANGE loop
        if E( J ).PRIS and then E( J ).H /= null and then not E( J ).MODIF then
          RELEASE_RESOURCE( E( J ).H );
          E( J ).H := null; E( J ).VIDE := FALSE; E( J ).PURG := FALSE; E( J ).VERR := FALSE;
          E( J ).M := E( J ).D; E( J ).LM := E( J ).LD;
        end if;
      end loop;
    end if;
    OPEN_RES_FILE( F( FI ).RF, NOMS( FI ), RACINE );
    RANGS := RANGS + 1;
    F( FI ).OUVERT := TRUE; F( FI ).RANG := RANGS; F( FI ).RO := FALSE; COURANT := FI;
    for K in 1 .. COUNT_TYPES loop
      GET_IND_TYPE( T, K );
      for TY in 1 .. NTYP loop
        if LES_TYPES( TY ) = T then
          for N in 1 .. COUNT_RESOURCES( T ) loop
            H := GET_IND_RESOURCE( T, N );
            exit when H = null;
            if HOME_RES_FILE( H ) /= F( FI ).RF then							--| LA PREMIERE RESSOURCE DU FICHIER SUIVANT : ELLE VIENT
              I := 0;										--| D'ETRE CHARGEE ; LE MODELE LA SUIT, OU ELLE EST LIBEREE
              for J in E'RANGE loop
                if E( J ).PRIS and then E( J ).H = H then I := J; end if;
              end loop;
              if I /= 0 then
                RECOIT( I, H, TRUE, "RESYNCHRONISATION" );
              else
                RELEASE_RESOURCE( H );
              end if;
              exit;
            end if;
            I := LIBRE;
            if I = 0 then ECHOUE( "RESYNCHRONISATION : PLUS DE RESSOURCES QUE LE MODELE N'EN A JAMAIS EU" ); end if;
            SEQS := SEQS + 1;
            A := GET_RES_ATTRS( H );
            A( RES_CHANGED ) := FALSE;
            E( I ).PRIS := TRUE; E( I ).F := FI; E( I ).TYP := TY; E( I ).SEQ := SEQS; E( I ).ATTRS := A; E( I ).H := H;
            E( I ).VIDE := FALSE; E( I ).MODIF := FALSE;
            E( I ).PURG := A( RES_PURGEABLE ); E( I ).VERR := A( RES_LOCKED );
            GET_RES_INFO( H, E( I ).ID, T, NOM );
            E( I ).NOM := NOM; E( I ).LN := MAXN;
            while E( I ).LN > 0 and then NOM( E( I ).LN ) = ' ' loop E( I ).LN := E( I ).LN - 1; end loop;
            E( I ).LM := INTEGER( GET_HANDLE_SIZE( H ) );
            if E( I ).LM > MAXO then ECHOUE( "RESYNCHRONISATION : RESSOURCE TROP GRANDE" ); end if;
            COPIE( H, E( I ).M, E( I ).LM, FALSE );
            E( I ).D := E( I ).M; E( I ).LD := E( I ).LM;
            POSE_TYPE( FI, TY );
            if SERRE then
              RELEASE_RESOURCE( H );
              E( I ).H := null; E( I ).PURG := FALSE; E( I ).VERR := FALSE;
            end if;
          end loop;
        end if;
      end loop;
    end loop;
  end RESYNCHRONISE;

  procedure FERME_FICHIER	  ( FI :INTEGER ) is							--| CLOSE_RES_FILE ET SES SUITES DANS LE MODELE
    A_ECRIRE		  : constant BOOLEAN	  := GET_RES_FILE_ATTRS( F( FI ).RF )( MAP_CHANGED ) and not F( FI ).RO;
    procedure APPEL is begin CLOSE_RES_FILE( F( FI ).RF ); end APPEL;
    procedure ESSAI		  is new TENTER( APPEL );
  begin
    ESSAI;
    if VUE = BIEN and A_ECRIRE then F( FI ).LACHE := FALSE; end if;
    if TOLERE then											--| LE FICHIER EST FERME, MAIS L'EXCEPTION A EMPECHE LA
      F( FI ).RF := FERME;										--| RECOPIE DU PARAMETRE : LA VARIABLE NE DESIGNE PLUS RIEN
      OUBLIE( FI );
      RESYNCHRONISE( FI );
      return;
    end if;
    if IS_OPEN( F( FI ).RF ) then ECHOUE( "CLOSE_RES_FILE : LE FICHIER EST RESTE OUVERT" ); end if;
    ECRITES( FI );
    OUBLIE( FI );
  end FERME_FICHIER;

  procedure OUVRE_FICHIER	  ( FI :INTEGER ) is							--| OPEN_RES_FILE D'UN FICHIER FERME QUI EXISTE
    procedure APPEL is begin OPEN_RES_FILE( F( FI ).RF, NOMS( FI ), RACINE ); end APPEL;
    procedure ESSAI		  is new TENTER( APPEL );
  begin
    ESSAI;
    if TOLERE then return; end if;
    RANGS := RANGS + 1;
    F( FI ).OUVERT := TRUE; F( FI ).RANG := RANGS; F( FI ).RO := FALSE; COURANT := FI;
  end OUVRE_FICHIER;

  procedure CREER is										--| 0
    FI			  : constant INTEGER	  := ENTRE( 1, NF );
    procedure APPEL is begin CREATE_RES_FILE( NOMS( FI ), RACINE ); end APPEL;
    procedure ESSAI		  is new TENTER( APPEL );
  begin
    NOTE( "CREATE_RES_FILE " & NOMS( FI ) );
    ESSAI;
    if F( FI ).EXISTE then
      if VUE /= USAGE_E then ECHOUE( "CREATE_RES_FILE D'UN FICHIER QUI EXISTE : " & ISSUE'IMAGE( VUE ) & ", ATTENDU USAGE_E" ); end if;
      REFUS := REFUS + 1;
    elsif not TOLERE then
      F( FI ).EXISTE := TRUE; F( FI ).NT := 0;
    end if;
  end CREER;

  procedure OUVRIR is										--| 1
    FI			  : constant INTEGER	  := ENTRE( 1, NF );
    AUTRE			  : FILE_TYPE;
    AVANT			  : constant INTEGER	  := COURANT;
    procedure APPEL is begin OPEN_RES_FILE( AUTRE, NOMS( FI ), RACINE ); end APPEL;
    procedure ESSAI		  is new TENTER( APPEL );
  begin
    NOTE( "OPEN_RES_FILE " & NOMS( FI ) );
    if not F( FI ).EXISTE then
      ESSAI;
      if VUE /= NOM_E then ECHOUE( "OPEN_RES_FILE D'UN FICHIER QUI N'EXISTE PAS : " & ISSUE'IMAGE( VUE ) ); end if;
      REFUS := REFUS + 1;
    elsif F( FI ).OUVERT then										--| DEJA OUVERT : LE MEME FILE_TYPE, LE COURANT INCHANGE
      ESSAI;
      if TOLERE then return; end if;
      if AUTRE /= F( FI ).RF then ECHOUE( "OPEN_RES_FILE D'UN FICHIER DEJA OUVERT : UN AUTRE FILE_TYPE" ); end if;
      if COURANT /= AVANT then ECHOUE( "MODELE" ); end if;
    else
      OUVRE_FICHIER( FI );
    end if;
  end OUVRIR;

  procedure FERMER is										--| 2
    FI			  : constant INTEGER	  := ENTRE( 1, NF );
  begin
    NOTE( "CLOSE_RES_FILE " & NOMS( FI ) );
    if F( FI ).OUVERT then FERME_FICHIER( FI ); end if;
  end FERMER;

  procedure UTILISER is										--| 3
    FI			  : constant INTEGER	  := ENTRE( 0, NF );
    procedure APPEL is begin USE_RES_FILE( LEURRE ); end APPEL;
    procedure ESSAI		  is new TENTER( APPEL );
  begin
    if FI = 0 then
      NOTE( "USE_RES_FILE D'UN FICHIER FERME (LA ROM)" );
      USE_RES_FILE( FERME );
      COURANT := 0;
    elsif F( FI ).OUVERT then
      NOTE( "USE_RES_FILE " & NOMS( FI ) );
      USE_RES_FILE( F( FI ).RF );
      COURANT := FI;
    else
      NOTE( "USE_RES_FILE D'UN FICHIER QUI N'EST PAS DE RESSOURCES" );
      ESSAI;
      CONFRONTE( PAS_FIC_E, "USE_RES_FILE D'UN FICHIER QUI N'EST PAS DE RESSOURCES" );
    end if;
  end UTILISER;

  procedure AJOUTER is										--| 4
    I			  : constant INTEGER	  := LIBRE;
    TY			  : constant INTEGER	  := ENTRE( 1, NTYP );
    L			  : INTEGER		  := ENTRE( 0, 600 );
    ID			  : SHORT			  := SHORT( ENTRE( 0, 5 ) );
    H			  : MEMORY.HDL;
    NOM			  : TAMPON_NOM;
    LN, LP		  : INTEGER;
    TROP			  : constant BOOLEAN	  := HASARD( 40 ) = 0;				--| UN NOM DE PLUS DE 255 CARACTERES
    procedure ALLOUE is begin H := NEW_HANDLE( LONG( L ) * 8 ); end ALLOUE;
    procedure ESSAI_ALLOUE	  is new TENTER( ALLOUE );
    procedure APPEL is begin ADD_RESOURCE( H, LES_TYPES( TY ), ID, NOM( 1 .. LP ) ); end APPEL;
    procedure ESSAI		  is new TENTER( APPEL );
    procedure ENCORE is begin ADD_RESOURCE( H, LES_TYPES( TY ), ID, "" ); end ENCORE;
    procedure ESSAI_ENCORE	  is new TENTER( ENCORE );
  begin
    if I = 0 or else NB_RESSOURCES >= MAX_AJOUTS then return; end if;
    if HASARD( 6 ) = 0 then L := ENTRE( 600, MAXO ); end if;
    if HASARD( 5 ) = 0 then
      ID := UNIQUE_ID( LES_TYPES( TY ) );
      if ID < 128 then ECHOUE( "UNIQUE_ID" & SHORT'IMAGE( ID ) ); end if;
      for J in E'RANGE loop
        if E( J ).PRIS and then F( E( J ).F ).OUVERT and then E( J ).TYP = TY and then E( J ).ID = ID then
          ECHOUE( "UNIQUE_ID" & SHORT'IMAGE( ID ) & " : DEJA PRIS" );
        end if;
      end loop;
    end if;
    if TROP then TROP_LONG( NOM, LN ); else TIRE_NOM( NOM, LN ); end if;
    LP := PASSE( LN );
    NOTE( "ADD_RESOURCE " & TXT( LES_TYPES( TY ) ) & SHORT'IMAGE( ID ) & " DE" & INTEGER'IMAGE( L ) & " OCTETS, NOM DE" & INTEGER'IMAGE( LN )
          & " CARACTERES, COURANT" & INTEGER'IMAGE( COURANT ) );
    ESSAI_ALLOUE;
    if TOLERE then return; end if;
    TIRE( E( I ).M, L );
    COPIE( H, E( I ).M, L, TRUE );
    ESSAI;
    if COURANT = 0 or else F( COURANT ).RO then
      CONFRONTE( AJOUT_E, "ADD_RESOURCE (ROM OU LECTURE SEULE)" );
      if IS_RESOURCE( H ) then ECHOUE( "ADD_RESOURCE REFUSE : LA POIGNEE EST DEVENUE UNE RESSOURCE" ); end if;
      DISPOS_HANDLE( H );
      return;
    end if;
    if TROP then
      CONFRONTE( CONTRAINTE_E, "ADD_RESOURCE AVEC UN NOM DE PLUS DE 255 CARACTERES" );
      if IS_RESOURCE( H ) then ECHOUE( "ADD_RESOURCE REFUSE POUR SON NOM : LA POIGNEE EST DEVENUE UNE RESSOURCE" ); end if;
      DISPOS_HANDLE( H );
      return;
    end if;
    if TOLERE then
      if IS_RESOURCE( H ) then ECHOUE( "ADD_RESOURCE REFUSE FAUTE DE PLACE : LA POIGNEE EST DEVENUE UNE RESSOURCE" ); end if;
      DISPOS_HANDLE( H );
      return;
    end if;
    SEQS := SEQS + 1;
    E( I ).PRIS := TRUE; E( I ).F := COURANT; E( I ).TYP := TY; E( I ).ID := ID; E( I ).SEQ := SEQS;
    E( I ).NOM := NOM( 1 .. MAXN ); E( I ).LN := LN;
    E( I ).ATTRS := ( others => FALSE ); E( I ).H := H; E( I ).VIDE := FALSE; E( I ).MODIF := FALSE;
    E( I ).PURG := FALSE; E( I ).VERR := FALSE; E( I ).LM := L; E( I ).LD := L; E( I ).D := E( I ).M;
    POSE_TYPE( COURANT, TY );
    OCTETS_AJOUTES := OCTETS_AJOUTES + LONG( L );
    ESSAI_ENCORE;											--| DEJA UNE RESSOURCE : REFUSE
    CONFRONTE( AJOUT_E, "ADD_RESOURCE D'UNE RESSOURCE" );
  end AJOUTER;

  procedure RETIRER is										--| 5
    I			  : constant INTEGER	  := UNE_RESSOURCE( TRUE );
    H			  : MEMORY.HDL;
    procedure APPEL is begin RMVE_RESOURCE( H ); end APPEL;
    procedure ESSAI		  is new TENTER( APPEL );
  begin
    if I = 0 then return; end if;
    NOTE( "RMVE_RESOURCE " & TXT( LES_TYPES( E( I ).TYP ) ) & SHORT'IMAGE( E( I ).ID ) & " DE " & NOMS( E( I ).F ) );
    H := E( I ).H;
    ESSAI;
    if F( E( I ).F ).RO or E( I ).ATTRS( RES_PROTECTED ) then
      CONFRONTE( RETRAIT_E, "RMVE_RESOURCE (LECTURE SEULE OU PROTEGEE)" );
      if not IS_RESOURCE( H ) then ECHOUE( "RMVE_RESOURCE REFUSE : LA POIGNEE N'EST PLUS UNE RESSOURCE" ); end if;
      return;
    end if;
    CONFRONTE( BIEN, "RMVE_RESOURCE" );
    if IS_RESOURCE( H ) then ECHOUE( "RMVE_RESOURCE : LA POIGNEE EST RESTEE UNE RESSOURCE" ); end if;
    E( I ).PRIS := FALSE; E( I ).H := null;
    RETIRE_TYPE( E( I ).F, E( I ).TYP );
    DISPOS_HANDLE( H );
  end RETIRER;

  procedure OBTENIR is										--| 6
    I			  : constant INTEGER	  := UNE_RESSOURCE( FALSE );
  begin
    if I /= 0 and then HASARD( 3 ) /= 0 then
      NOTE( "GET_RESOURCE " & TXT( LES_TYPES( E( I ).TYP ) ) & SHORT'IMAGE( E( I ).ID ) & ", COURANT" & INTEGER'IMAGE( COURANT ) );
      OBTIENT( E( I ).TYP, E( I ).ID, TRUE );
    else
      declare
        TY		  : constant INTEGER	  := ENTRE( 1, NTYP );
        ID		  : constant SHORT		  := SHORT( ENTRE( 0, 7 ) );
      begin
        NOTE( "GET_RESOURCE " & TXT( LES_TYPES( TY ) ) & SHORT'IMAGE( ID ) & ", COURANT" & INTEGER'IMAGE( COURANT ) );
        OBTIENT( TY, ID, TRUE );
      end;
    end if;
  end OBTENIR;

  procedure MODIFIER is										--| 7
    I			  : constant INTEGER	  := UNE_RESSOURCE( TRUE );
    L			  : INTEGER;
    procedure RETAILLE is begin SET_HANDLE_SIZE( E( I ).H, LONG( L ) * 8 ); end RETAILLE;
    procedure ESSAI		  is new TENTER( RETAILLE );
    procedure DECLARE_MODIFIEE is begin CHANGED_RESOURCE( E( I ).H ); end DECLARE_MODIFIEE;
    procedure ESSAI_MODIFIEE	  is new TENTER( DECLARE_MODIFIEE );
  begin
    if I = 0 or else E( I ).VIDE then return; end if;
    L := E( I ).LM;
    if not E( I ).VERR and then HASARD( 2 ) = 0 then
      L := ENTRE( 0, 2 * L + 40 );
      if L > MAXO then L := MAXO; end if;
    end if;
    NOTE( "MODIFICATION DE " & TXT( LES_TYPES( E( I ).TYP ) ) & SHORT'IMAGE( E( I ).ID ) & " DE " & NOMS( E( I ).F ) & " :"
          & INTEGER'IMAGE( E( I ).LM ) & " ->" & INTEGER'IMAGE( L ) & " OCTETS" );
    if L /= E( I ).LM then
      ESSAI;
      if TOLERE then return; end if;
      E( I ).LM := L;
    end if;
    TIRE( E( I ).M, L );
    COPIE( E( I ).H, E( I ).M, L, TRUE );
    if HASARD( 4 ) /= 0 then
      ESSAI_MODIFIEE;
      if F( E( I ).F ).RO or E( I ).ATTRS( RES_PROTECTED ) then
        CONFRONTE( ATTR_E, "CHANGED_RESOURCE (LECTURE SEULE OU PROTEGEE)" );
      else
        CONFRONTE( BIEN, "CHANGED_RESOURCE" );
        E( I ).MODIF := TRUE; E( I ).PURG := FALSE;
      end if;
    end if;
  end MODIFIER;

  procedure ECRIRE is										--| 8
    I			  : constant INTEGER	  := UNE_RESSOURCE( TRUE );
    procedure APPEL is begin WRITE_RESOURCE( E( I ).H ); end APPEL;
    procedure ESSAI		  is new TENTER( APPEL );
  begin
    if I = 0 then return; end if;
    NOTE( "WRITE_RESOURCE " & TXT( LES_TYPES( E( I ).TYP ) ) & SHORT'IMAGE( E( I ).ID ) & " DE " & NOMS( E( I ).F ) );
    ESSAI;
    if TOLERE then return; end if;
    if E( I ).MODIF and not E( I ).VIDE and not E( I ).ATTRS( RES_PROTECTED ) and not F( E( I ).F ).RO then
      E( I ).D := E( I ).M; E( I ).LD := E( I ).LM; E( I ).MODIF := FALSE; E( I ).PURG := E( I ).ATTRS( RES_PURGEABLE );
    end if;
  end ECRIRE;

  procedure METTRE_A_JOUR	  ( FI :INTEGER ) is							--| 9
    A_ECRIRE		  : BOOLEAN		  := FALSE;
    procedure APPEL is begin UPDATE_RES_FILE( F( FI ).RF ); end APPEL;
    procedure ESSAI		  is new TENTER( APPEL );
    procedure AUTRE is begin UPDATE_RES_FILE( LEURRE ); end AUTRE;
    procedure ESSAI_AUTRE	  is new TENTER( AUTRE );
  begin
    NOTE( "UPDATE_RES_FILE " & NOMS( FI ) );
    if not F( FI ).OUVERT then
      ESSAI_AUTRE;
      CONFRONTE( PAS_FIC_E, "UPDATE_RES_FILE D'UN FICHIER QUI N'EST PAS DE RESSOURCES" );
      return;
    end if;
    A_ECRIRE := GET_RES_FILE_ATTRS( F( FI ).RF )( MAP_CHANGED ) and not F( FI ).RO;
    ESSAI;
    if TOLERE then
      CONSTATE_ECRITURES( FI );
      return;
    end if;
    if A_ECRIRE then F( FI ).LACHE := FALSE; end if;
    ECRITES( FI );
  end METTRE_A_JOUR;

  procedure LIBERER is										--| 10 : RELEASE_RESOURCE, DETACH_RESOURCE
    I			  : constant INTEGER	  := UNE_RESSOURCE( TRUE );
    H			  : MEMORY.HDL;
    procedure APPEL is begin DETACH_RESOURCE( H ); end APPEL;
    procedure ESSAI		  is new TENTER( APPEL );
  begin
    if I = 0 then return; end if;
    H := E( I ).H;
    if HASARD( 3 ) /= 0 then
      NOTE( "RELEASE_RESOURCE " & TXT( LES_TYPES( E( I ).TYP ) ) & SHORT'IMAGE( E( I ).ID ) & " DE " & NOMS( E( I ).F ) );
      RELEASE_RESOURCE( H );
    else
      NOTE( "DETACH_RESOURCE " & TXT( LES_TYPES( E( I ).TYP ) ) & SHORT'IMAGE( E( I ).ID ) & " DE " & NOMS( E( I ).F ) );
      ESSAI;
      if E( I ).MODIF then
        CONFRONTE( ATTR_E, "DETACH_RESOURCE D'UNE RESSOURCE MODIFIEE" );
        if not IS_RESOURCE( H ) then ECHOUE( "DETACH_RESOURCE REFUSE : LA POIGNEE N'EST PLUS UNE RESSOURCE" ); end if;
        return;
      end if;
      CONFRONTE( BIEN, "DETACH_RESOURCE" );
      if IS_RESOURCE( H ) then ECHOUE( "DETACH_RESOURCE : LA POIGNEE EST RESTEE UNE RESSOURCE" ); end if;
      if not E( I ).VIDE and then not EGAL( H, E( I ).M, E( I ).LM ) then ECHOUE( "DETACH_RESOURCE : LE CONTENU A CHANGE" ); end if;
      DISPOS_HANDLE( H );
    end if;
    E( I ).H := null; E( I ).VIDE := FALSE; E( I ).MODIF := FALSE; E( I ).PURG := FALSE; E( I ).VERR := FALSE;
    E( I ).M := E( I ).D; E( I ).LM := E( I ).LD;
  end LIBERER;

  procedure ATTRIBUER is										--| 11 : SET_RES_ATTRS, SET_RES_INFO
    I			  : constant INTEGER	  := UNE_RESSOURCE( TRUE );
    A			  : RES_ATTRS		  := ( others => FALSE );
    ID			  : SHORT;
    NOM			  : TAMPON_NOM		  := ( others => ' ' );
    LN, LP		  : INTEGER		  := 0;
    TROP			  : constant BOOLEAN	  := HASARD( 30 ) = 0;				--| UN NOM DE PLUS DE 255 CARACTERES
    procedure ATTRIBUTS is begin SET_RES_ATTRS( E( I ).H, A ); end ATTRIBUTS;
    procedure ESSAI_ATTRIBUTS	  is new TENTER( ATTRIBUTS );
    procedure INFORMATIONS is begin SET_RES_INFO( E( I ).H, ID, NOM( 1 .. LP ) ); end INFORMATIONS;
    procedure ESSAI_INFORMATIONS is new TENTER( INFORMATIONS );
  begin
    if I = 0 then return; end if;
    if HASARD( 2 ) = 0 then
      A( RES_PURGEABLE ) := HASARD( 4 ) /= 0;
      A( RES_PRELOAD )   := HASARD( 4 ) = 0;
      A( RES_PROTECTED ) := HASARD( 5 ) = 0;
      A( RES_LOCKED )    := HASARD( 6 ) = 0;
      A( RES_SYS_HEAP )  := HASARD( 6 ) = 0;
      A( RES_CHANGED )   := HASARD( 2 ) = 0;								--| NE DOIT PAS ETRE PRIS
      NOTE( "SET_RES_ATTRS " & TXT( LES_TYPES( E( I ).TYP ) ) & SHORT'IMAGE( E( I ).ID ) & " DE " & NOMS( E( I ).F )
            & " : PURGEABLE " & BOOLEAN'IMAGE( A( RES_PURGEABLE ) ) & ", PROTEGEE " & BOOLEAN'IMAGE( A( RES_PROTECTED ) )
            & ", VERROUILLEE " & BOOLEAN'IMAGE( A( RES_LOCKED ) ) );
      ESSAI_ATTRIBUTS;
      if F( E( I ).F ).RO then
        CONFRONTE( ATTR_E, "SET_RES_ATTRS (LECTURE SEULE)" );
      else
        CONFRONTE( BIEN, "SET_RES_ATTRS" );
        A( RES_CHANGED ) := FALSE;
        E( I ).ATTRS := A;
      end if;
    else
      ID := SHORT( ENTRE( 0, 7 ) );
      if TROP then
        TROP_LONG( NOM, LN );
      elsif HASARD( 4 ) = 0 then									--| LE MEME NOM
        NOM( 1 .. MAXN ) := E( I ).NOM; LN := E( I ).LN;
      else
        TIRE_NOM( NOM, LN );
      end if;
      LP := PASSE( LN );
      NOTE( "SET_RES_INFO " & TXT( LES_TYPES( E( I ).TYP ) ) & SHORT'IMAGE( E( I ).ID ) & " DE " & NOMS( E( I ).F ) & " : ID" & SHORT'IMAGE( ID )
            & ", NOM DE" & INTEGER'IMAGE( LN ) & " CARACTERES (IL EN AVAIT" & INTEGER'IMAGE( E( I ).LN ) & ")" );
      ESSAI_INFORMATIONS;
      if F( E( I ).F ).RO or E( I ).ATTRS( RES_PROTECTED ) then
        CONFRONTE( ATTR_E, "SET_RES_INFO (LECTURE SEULE OU PROTEGEE)" );
      elsif TROP then
        CONFRONTE( CONTRAINTE_E, "SET_RES_INFO AVEC UN NOM DE PLUS DE 255 CARACTERES" );
      elsif not TOLERE then										--| FAUTE DE PLACE POUR LE NOM : RIEN N'A CHANGE
        E( I ).ID := ID; E( I ).NOM := NOM( 1 .. MAXN ); E( I ).LN := LN;
      end if;
    end if;
  end ATTRIBUER;

  procedure PURGER is										--| 12 : HPURGE PAR LE PROGRAMME, PURGE DE LA ZONE
    N			  : LONG;
    I			  : constant INTEGER	  := UNE_RESSOURCE( TRUE );
  begin
    if I /= 0 and then HASARD( 3 ) /= 0 and then not E( I ).VIDE and then not E( I ).MODIF then
      NOTE( "HPURGE DE " & TXT( LES_TYPES( E( I ).TYP ) ) & SHORT'IMAGE( E( I ).ID ) & " DE " & NOMS( E( I ).F ) );
      HPURGE( E( I ).H );
      E( I ).PURG := TRUE;
    else
      NOTE( "PURGE DE LA ZONE (MAX_MEM)" );
      MAX_MEM( N );
    end if;
  end PURGER;

  procedure SANS_CHARGER is										--| 13 : SET_RES_LOAD, LOAD_RESOURCE
    I			  : INTEGER		  := UNE_RESSOURCE( FALSE );
    procedure APPEL is begin LOAD_RESOURCE( E( I ).H ); end APPEL;
    procedure ESSAI		  is new TENTER( APPEL );
  begin
    if I = 0 then return; end if;
    if HASARD( 2 ) = 0 then
      NOTE( "SET_RES_LOAD( FALSE ) ET GET_RESOURCE " & TXT( LES_TYPES( E( I ).TYP ) ) & SHORT'IMAGE( E( I ).ID ) );
      SET_RES_LOAD( FALSE );
      begin
        OBTIENT( E( I ).TYP, E( I ).ID, FALSE );
      exception
        when others => SET_RES_LOAD( TRUE ); raise;
      end;
      SET_RES_LOAD( TRUE );
    else
      I := UNE_RESSOURCE( TRUE );
      for J in E'RANGE loop										--| DE PREFERENCE UNE POIGNEE VIDE
        if E( J ).PRIS and then E( J ).H /= null and then E( J ).VIDE and then F( E( J ).F ).OUVERT then I := J; end if;
      end loop;
      if I = 0 then return; end if;
      NOTE( "LOAD_RESOURCE " & TXT( LES_TYPES( E( I ).TYP ) ) & SHORT'IMAGE( E( I ).ID ) & " DE " & NOMS( E( I ).F )
            & " (VIDE : " & BOOLEAN'IMAGE( E( I ).VIDE ) & ")" );
      ESSAI;
      if TOLERE then return; end if;
      RECOIT( I, E( I ).H, TRUE, "LOAD_RESOURCE" );
    end if;
  end SANS_CHARGER;

  procedure REOUVRIR is										--| 14 : FERMER, ROUVRIR, COMPARER
    FI			  : constant INTEGER	  := ENTRE( 1, NF );
  begin
    if not F( FI ).OUVERT then return; end if;
    NOTE( "CLOSE_RES_FILE PUIS OPEN_RES_FILE " & NOMS( FI ) );
    FERME_FICHIER( FI );
    if not F( FI ).OUVERT then OUVRE_FICHIER( FI ); end if;
    if F( FI ).OUVERT then
      NOTE( "COMPARAISON APRES REOUVERTURE DE " & NOMS( FI ) );
      TOUT_VERIFIER( TRUE );
    end if;
  end REOUVRIR;

  procedure REFUSER is										--| 15 : CE QUI DOIT ETRE REFUSE
    H			  : MEMORY.HDL;								--| UNE POIGNEE QUI N'EST PAS UNE RESSOURCE
    ID			  : SHORT;
    T			  : RES_TYPE;
    NOM			  : STRING( 1 .. 6 );
    A			  : constant RES_ATTRS	  := ( others => TRUE );
    AA			  : RES_ATTRS;
    R			  : MEMORY.HDL;
    AUCUN			  : constant RES_ATTRS	  := ( others => FALSE );
    TAILLE		  : NATURAL_LONG;
    RF			  : FILE_TYPE;
    AF			  : RES_FILE_ATTRS		  := ( others => FALSE );
    LONGS			  : constant TAMPON_NOM	  := ( others => 'N' );
    procedure ALLOUE is begin H := NEW_HANDLE( 64 ); end ALLOUE;
    procedure ESSAI		  is new TENTER( ALLOUE );
    procedure FAIT		  ( N :INTEGER ) is
    begin
      case N is
        when  1 => LOAD_RESOURCE( H );
        when  2 => CHANGED_RESOURCE( H );
        when  3 => WRITE_RESOURCE( H );
        when  4 => RMVE_RESOURCE( H );
        when  5 => DETACH_RESOURCE( H );
        when  6 => SET_RES_ATTRS( H, A );
        when  7 => SET_RES_INFO( H, 3, "X" );
        when  8 => RELEASE_RESOURCE( H );
        when  9 => GET_RES_INFO( H, ID, T, NOM );
        when 10 => TAILLE := SIZE_RESOURCE( H );
        when 11 => RF := HOME_RES_FILE( H );
        when 12 => AA := GET_RES_ATTRS( H );
        when 13 => ADD_RESOURCE( H, "AAAA", 1, "" );
        when 14 => CLOSE_RES_FILE( LEURRE );
        when 15 => CLOSE_RES_FILE( FERME );
        when 16 => UPDATE_RES_FILE( FERME );
        when 17 => AF := GET_RES_FILE_ATTRS( FERME );
        when 18 => SET_RES_FILE_ATTRS( LEURRE, AF );
        when 19 => RMVE_RESOURCE( R );
        when 20 => CHANGED_RESOURCE( R );
        when 21 => SET_RES_ATTRS( R, A );
        when 22 => SET_RES_INFO( R, 99, "X" );
        when 23 => RELEASE_RESOURCE( R );
        when 24 => AF := GET_RES_FILE_ATTRS( LEURRE );
        when others => null;
      end case;
    end FAIT;
    procedure EXIGE		  ( N :INTEGER; ATTENDU :ISSUE; QUI :STRING ) is					--| L'APPEL N DOIT AVOIR CETTE ISSUE
      procedure APPEL is begin FAIT( N ); end APPEL;
      procedure ESSAI	  is new TENTER( APPEL );
    begin
      ESSAI;
      CONFRONTE( ATTENDU, QUI );
    end EXIGE;
  begin
    NOTE( "APPELS A REFUSER : POIGNEE QUI N'EST PAS UNE RESSOURCE" );
    ESSAI;
    if TOLERE then return; end if;
    EXIGE(  1, PAS_RES_E, "LOAD_RESOURCE" );
    EXIGE(  2, PAS_RES_E, "CHANGED_RESOURCE" );
    EXIGE(  3, PAS_RES_E, "WRITE_RESOURCE" );
    EXIGE(  4, PAS_RES_E, "RMVE_RESOURCE" );
    EXIGE(  5, PAS_RES_E, "DETACH_RESOURCE" );
    EXIGE(  6, PAS_RES_E, "SET_RES_ATTRS" );
    EXIGE(  7, PAS_RES_E, "SET_RES_INFO" );
    EXIGE(  8, PAS_RES_E, "RELEASE_RESOURCE" );
    EXIGE(  9, PAS_RES_E, "GET_RES_INFO" );
    EXIGE( 10, PAS_RES_E, "SIZE_RESOURCE" );
    EXIGE( 11, PAS_RES_E, "HOME_RES_FILE" );
    EXIGE( 12, PAS_RES_E, "GET_RES_ATTRS" );
    if GET_HANDLE_SIZE( H ) /= 8 or IS_RESOURCE( H ) then ECHOUE( "LA POIGNEE A ETE TOUCHEE" ); end if;
    DISPOS_HANDLE( H );
    NOTE( "APPELS A REFUSER : POIGNEE NULLE" );
    H := null;
    EXIGE(  1, PAS_RES_E, "LOAD_RESOURCE( NULL )" );
    EXIGE(  2, PAS_RES_E, "CHANGED_RESOURCE( NULL )" );
    EXIGE(  8, PAS_RES_E, "RELEASE_RESOURCE( NULL )" );
    EXIGE(  4, PAS_RES_E, "RMVE_RESOURCE( NULL )" );
    EXIGE( 10, PAS_RES_E, "SIZE_RESOURCE( NULL )" );
    EXIGE( 13, AJOUT_E,   "ADD_RESOURCE( NULL )" );
    NOTE( "APPELS A REFUSER : FICHIER QUI N'EST PAS DE RESSOURCES, FICHIER FERME" );
    EXIGE( 14, PAS_FIC_E, "CLOSE_RES_FILE D'UN FICHIER DE DONNEES" );
    if not IS_OPEN( LEURRE ) then ECHOUE( "CLOSE_RES_FILE A FERME UN FICHIER QUI N'EST PAS DE RESSOURCES" ); end if;
    EXIGE( 15, PAS_FIC_E, "CLOSE_RES_FILE D'UN FICHIER FERME" );
    EXIGE( 16, PAS_FIC_E, "UPDATE_RES_FILE D'UN FICHIER FERME" );
    EXIGE( 17, PAS_FIC_E, "GET_RES_FILE_ATTRS D'UN FICHIER FERME" );
    EXIGE( 24, PAS_FIC_E, "GET_RES_FILE_ATTRS D'UN FICHIER DE DONNEES" );
    EXIGE( 18, PAS_FIC_E, "SET_RES_FILE_ATTRS D'UN FICHIER DE DONNEES" );
    NOTE( "RECHERCHES QUI NE TROUVENT RIEN : NOM VIDE, A BLANC, TROP LONG" );
    for TY in 1 .. NTYP loop
      if GET_NAMED_RESOURCE( LES_TYPES( TY ), "" ) /= null or else GET_NAMED_RESOURCE( LES_TYPES( TY ), "   " ) /= null
         or else GET_NAMED_RESOURCE( LES_TYPES( TY ), LONGS ) /= null then
        ECHOUE( "GET_NAMED_RESOURCE " & TXT( LES_TYPES( TY ) ) & " D'UN NOM VIDE, A BLANC OU TROP LONG : TROUVEE" );
      end if;
    end loop;
    if GET_NAMED_RESOURCE( "DRVR", "Alpha" ) /= null then ECHOUE( "GET_NAMED_RESOURCE : UNE RESSOURCE DE LA ROM A UN NOM" ); end if;
    NOTE( "APPELS A REFUSER : RESSOURCE DE LA ROM" );
    R := ROM_ICONES( 1 );
    EXIGE( 19, RETRAIT_E, "RMVE_RESOURCE (ROM)" );
    EXIGE( 20, ATTR_E,    "CHANGED_RESOURCE (ROM)" );
    EXIGE( 21, ATTR_E,    "SET_RES_ATTRS (ROM)" );
    EXIGE( 22, ATTR_E,    "SET_RES_INFO (ROM)" );
    EXIGE( 23, BIEN,      "RELEASE_RESOURCE (ROM)" );
    if not IS_RESOURCE( R ) or else R.all = NULL_ADDRESS or else SIZE_RESOURCE( R ) = 0 or else IS_OPEN( HOME_RES_FILE( R ) ) then
      ECHOUE( "LA RESSOURCE DE LA ROM A ETE TOUCHEE" );
    end if;
    if GET_RES_ATTRS( R ) /= AUCUN then ECHOUE( "LES ATTRIBUTS D'UNE RESSOURCE DE LA ROM ONT CHANGE" ); end if;
    GET_RES_INFO( R, ID, T, NOM );
    if NOM /= "      " then ECHOUE( "UNE RESSOURCE DE LA ROM A UN NOM" ); end if;
  end REFUSER;

  procedure PROTEGER is										--| 16 : MAP_READ_ONLY
    FI			  : constant INTEGER	  := ENTRE( 1, NF );
    A			  : RES_FILE_ATTRS;
  begin
    if not F( FI ).OUVERT then return; end if;
    if not F( FI ).RO then
      METTRE_A_JOUR( FI );										--| RIEN EN ATTENTE AVANT LA LECTURE SEULE
      if VUE /= BIEN then return; end if;
      for I in E'RANGE loop
        if E( I ).PRIS and then E( I ).F = FI and then E( I ).MODIF then return; end if;
      end loop;
    end if;
    A := GET_RES_FILE_ATTRS( F( FI ).RF );
    if ( A( MAP_READ_ONLY ) /= F( FI ).RO ) or A( ROM_FILE ) then ECHOUE( "GET_RES_FILE_ATTRS DE " & NOMS( FI ) ); end if;
    F( FI ).RO := not F( FI ).RO;
    NOTE( "SET_RES_FILE_ATTRS " & NOMS( FI ) & " : LECTURE SEULE " & BOOLEAN'IMAGE( F( FI ).RO ) );
    A( MAP_READ_ONLY ) := F( FI ).RO;
    A( ROM_FILE )	   := TRUE;									--| NE DOIT PAS ETRE PRIS
    SET_RES_FILE_ATTRS( F( FI ).RF, A );
  end PROTEGER;

  procedure NOMMER is										--| 17 : GET_NAMED_RESOURCE CONTRE LE MODELE
    I			  : constant INTEGER	  := UNE_RESSOURCE( FALSE );
    TY			  : INTEGER		  := ENTRE( 1, NTYP );
    NOM			  : TAMPON_NOM		  := ( others => ' ' );
    LN, LP		  : INTEGER		  := 0;
    H			  : MEMORY.HDL;
    J			  : INTEGER;
    procedure APPEL is begin H := GET_NAMED_RESOURCE( LES_TYPES( TY ), NOM( 1 .. LP ) ); end APPEL;
    procedure ESSAI		  is new TENTER( APPEL );
  begin
    if I /= 0 and then E( I ).LN > 0 and then HASARD( 4 ) /= 0 then						--| LE NOM D'UNE RESSOURCE, DANS UNE AUTRE CASSE
      if HASARD( 4 ) /= 0 then TY := E( I ).TYP; end if;
      LN := E( I ).LN;
      NOM( 1 .. LN ) := E( I ).NOM( 1 .. LN );
      for K in 1 .. LN loop
        if HASARD( 3 ) = 0 then NOM( K ) := BASCULE( NOM( K ) ); end if;
      end loop;
    else
      TIRE_NOM( NOM, LN );
    end if;
    LP := PASSE( LN );
    NOTE( "GET_NAMED_RESOURCE " & TXT( LES_TYPES( TY ) ) & ", NOM DE" & INTEGER'IMAGE( LN ) & " CARACTERES, COURANT" & INTEGER'IMAGE( COURANT ) );
    ESSAI;
    if TOLERE then return; end if;
    J := ATTENDUE_NOM( TY, NOM, LN );
    if J /= 0 then
      RECOIT( J, H, TRUE, "GET_NAMED_RESOURCE" );
    elsif H /= null then
      ECHOUE( "GET_NAMED_RESOURCE " & TXT( LES_TYPES( TY ) ) & " : TROUVEE, AUCUNE RESSOURCE NE PORTE CE NOM" );
    end if;
  end NOMMER;

  procedure UNE_OPERATION	  ( NUMERO :INTEGER ) is
    S			  : INTEGER		  := INTEGER( HASARD( 100 ) );
  begin
    if	S <  4 then S := 0;	 CREER;
    elsif S < 12 then S := 1;	 OUVRIR;
    elsif S < 16 then S := 2;	 FERMER;
    elsif S < 22 then S := 3;	 UTILISER;
    elsif S < 37 then S := 4;	 AJOUTER;
    elsif S < 42 then S := 5;	 RETIRER;
    elsif S < 48 then S := 6;	 OBTENIR;
    elsif S < 53 then S := 17; NOMMER;
    elsif S < 63 then S := 7;	 MODIFIER;
    elsif S < 67 then S := 8;	 ECRIRE;
    elsif S < 72 then S := 9;	 METTRE_A_JOUR( ENTRE( 1, NF ) );
    elsif S < 76 then S := 10; LIBERER;
    elsif S < 82 then S := 11; ATTRIBUER;
    elsif S < 90 then S := 12; PURGER;
    elsif S < 93 then S := 13; SANS_CHARGER;
    elsif S < 96 then S := 14; REOUVRIR;
    elsif S < 98 then S := 15; REFUSER;
    else		  S := 16; PROTEGER;
    end if;
    COMPTES( S ) := COMPTES( S ) + 1;
    CONSTATE_PURGES;
    if NB_RESSOURCES > MAX_RESSOURCES then MAX_RESSOURCES := NB_RESSOURCES; end if;
    if NUMERO mod 25 = 0 then
      NOTE( "TOUT VERIFIER" );
      TOUT_VERIFIER( TRUE );
    end if;
  end UNE_OPERATION;

  procedure BILAN		  ( ECHECS :NATURAL ) is
    use TEXT_IO;
  begin
    PUT( "OPERATIONS" );
    for I in COMPTES'RANGE loop PUT( NATURAL'IMAGE( COMPTES( I ) ) ); end loop;
    NEW_LINE;
    PUT_LINE( "REFUS" & NATURAL'IMAGE( REFUS ) & " VOLUME PLEIN" & NATURAL'IMAGE( PLEINS ) & " ZONE PLEINE" & NATURAL'IMAGE( SATURES )
              & " PURGEES" & NATURAL'IMAGE( PURGEES ) & " RESYNCHRONISATIONS" & NATURAL'IMAGE( RESYNC ) & " VERIFICATIONS" & NATURAL'IMAGE( VERIFS )
              & " OCTETS AJOUTES" & LONG'IMAGE( OCTETS_AJOUTES ) & " RESSOURCES AU PLUS" & NATURAL'IMAGE( MAX_RESSOURCES ) );
    PUT_LINE( "BILAN" & NATURAL'IMAGE( ECHECS ) & " ECHEC(S) GRAINE" & INTEGER'IMAGE( GRAINE ) & " DE" & INTEGER'IMAGE( NB_OPS ) & " OPERATIONS" );
  end BILAN;


begin
  ASM_CODE.ALIT;
  declare
    package ENTIERS		  is new TEXT_IO.INTEGER_IO( INTEGER );
    P			  : TEXT_IO.FILE_TYPE;
  begin
    TEXT_IO.OPEN( P, TEXT_IO.IN_FILE, "ESSAI_RESSOURCES.PARAM" );
    ENTIERS.GET( P, GRAINE ); ENTIERS.GET( P, NB_OPS );
    begin
      ENTIERS.GET( P, TRACE );
    exception
      when TEXT_IO.END_ERROR => TRACE := 0;
    end;
    TEXT_IO.CLOSE( P );
  end;

  declare												--| OUVRIR LES PILOTES, COMME LE BUREAU
    NB_DRIVERS		  : constant SHORT		  := COUNT_RESOURCES( "DRVR" );
    DRVR			  : DEVICES.DRIVER;
    RES_H			  : MEMORY.HDL;
    ID			  : SHORT;
    RTYP			  : TYPES.RES_TYPE;
    NAME			  : STRING( 1 .. 32 );
  begin
    for I in 1 .. NB_DRIVERS loop
      RES_H := GET_IND_RESOURCE( "DRVR", I );
      GET_RES_INFO( RES_H, ID, RTYP, NAME );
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
  GERME  := LONG( GRAINE );
  SERRE  := GRAINE mod 4 = 0;
  LESTE  := GRAINE mod 5 = 0;

  declare
    N			  : INTEGER		  := 0;
  begin
    NOTE( "LA ROM : SES ICONES PAR RANG ET PAR ID" );
    for TY in 1 .. NTYP loop
      ROM_NB( TY ) := COUNT_RESOURCES( LES_TYPES( TY ) );
    end loop;
    if ROM_NB( ICONE ) < 1 or ROM_NB( ICONE ) > 40 or ROM_NB( 1 ) /= 0 then ECHOUE( "LA ROM N'EST PAS CELLE ATTENDUE" ); end if;
    for J in 1 .. ROM_NB( ICONE ) loop
      ROM_ICONES( INTEGER( J ) ) := GET_IND_RESOURCE( "ICON", J );
    end loop;
    for ID in ROM_PAR_ID'RANGE loop
      ROM_PAR_ID( ID ) := GET_RESOURCE( "ICON", ID );
    end loop;

    NOTE( "UN FICHIER DE DONNEES, ET UN FICHIER QUI N'A PAS LA FORME D'UN FICHIER DE RESSOURCES OUVERT 300 FOIS" );
    CREATE( ":DONNEES", RACINE );
    OPEN( LEURRE, INOUT_FILE, ":DONNEES", "", RACINE );
    declare
      FAUX		  : FILE_TYPE;
      TAMPON		  : OCTETS;
      procedure ECRIT	  is new FILES.OUTPUT( OCTETS );
      procedure APPEL is begin OPEN_RES_FILE( FAUX, "FAUX", RACINE ); end APPEL;
      procedure ESSAI	  is new TENTER( APPEL );
    begin
      TIRE( TAMPON, MAXO );
      CREATE( ":#FAUX", RACINE );
      OPEN( FAUX, INOUT_FILE, ":#FAUX", "", RACINE );
      ECRIT( FAUX, TAMPON );
      CLOSE( FAUX );
      for I in 1 .. 300 loop										--| PLUS QUE LE VOLUME N'A DE BLOCS DE CONTROLE
        ESSAI;
        if VUE /= USAGE_E then ECHOUE( "OPEN_RES_FILE D'UN FICHIER QUI N'EST PAS DE RESSOURCES : " & ISSUE'IMAGE( VUE ) & " AU TOUR" & INTEGER'IMAGE( I ) ); end if;
        if IS_OPEN( FAUX ) then ECHOUE( "OPEN_RES_FILE REFUSE : LE FICHIER EST RESTE OUVERT" ); end if;
      end loop;
      CREATE( ":#COURT", RACINE );									--| UN FICHIER VIDE
      for I in 1 .. 300 loop
        declare
          procedure APPEL2 is begin OPEN_RES_FILE( FAUX, "COURT", RACINE ); end APPEL2;
          procedure ESSAI2	  is new TENTER( APPEL2 );
        begin
          ESSAI2;
        end;
        if VUE /= FIN_E then ECHOUE( "OPEN_RES_FILE D'UN FICHIER VIDE : " & ISSUE'IMAGE( VUE ) & " AU TOUR" & INTEGER'IMAGE( I ) ); end if;
      end loop;
    end;

    if LESTE then											--| NE LAISSER QUE QUELQUES BLOCS LIBRES
      NOTE( "LEST" );
      declare
        L			  : FILE_TYPE;
      begin
        CREATE( ":LEST", RACINE );
        OPEN( L, INOUT_FILE, ":LEST", "", RACINE );
        SET_SIZE( L, ( INTEGER( GET_VOL_INFO( VOL ).NBOFFREEALB ) - ENTRE( 6, 60 ) ) * TYPES.STD_BLK_SIZE );
        CLOSE( L );
      end;
    end if;

    SET_ZONE( ORIG_ZONE );										--| LA ZONE DU BANC : LES CARTES ET LES RESSOURCES Y SONT
    if SERRE then
      NEW_ZONE( SBYTES( 10_000 + 500 * ENTRE( 0, 24 ) ) );
    else
      NEW_ZONE( 600_000 );
    end if;

    for I in 1 .. NB_OPS loop
      N := I;
      UNE_OPERATION( I );
    end loop;
    N := NB_OPS + 1;
    NOTE( "FIN : TOUT VERIFIER, TOUT FERMER, TOUT ROUVRIR, TOUT VERIFIER" );
    TOUT_VERIFIER( TRUE );
    for FI in 1 .. NF loop
      if F( FI ).OUVERT then FERME_FICHIER( FI ); end if;
      if F( FI ).OUVERT then										--| RESYNCHRONISE : IL N'Y A PLUS RIEN A ECRIRE
        CLOSE_RES_FILE( F( FI ).RF );
        OUBLIE( FI );
      end if;
    end loop;
    for FI in 1 .. NF loop
      if F( FI ).EXISTE then
        OUVRE_FICHIER( FI );
        if not F( FI ).OUVERT then ECHOUE( "LE FICHIER " & NOMS( FI ) & " N'A PAS PU ETRE ROUVERT A LA FIN" ); end if;
      end if;
    end loop;
    TOUT_VERIFIER( TRUE );
    for I in E'RANGE loop										--| CE QUE LE VERIFICATEUR DOIT TROUVER SUR LE VOLUME
      if E( I ).PRIS then
        declare
          SOMME		  : LONG			  := 0;
        begin
          for K in 1 .. E( I ).LD loop
            SOMME := ( SOMME * 31 + LONG( E( I ).D( K ) ) ) mod 1_000_003;
          end loop;
          TEXT_IO.PUT_LINE( "ATTENDU " & NOMS( E( I ).F ) & " " & TXT( LES_TYPES( E( I ).TYP ) ) & SHORT'IMAGE( E( I ).ID )
                            & INTEGER'IMAGE( E( I ).LD ) & LONG'IMAGE( SOMME ) & " " & HEXA( E( I ).NOM, E( I ).LN ) );
        end;
      end if;
    end loop;
    for FI in 1 .. NF loop
      if F( FI ).EXISTE then
        TEXT_IO.PUT_LINE( "FICHIER " & NOMS( FI ) );
        if F( FI ).LACHE then TEXT_IO.PUT_LINE( "LACHE " & NOMS( FI ) ); end if;				--| IL PEUT GARDER DES TROUS
        CLOSE_RES_FILE( F( FI ).RF );
      end if;
    end loop;
    CLOSE( LEURRE );
    UNMOUNT( VOL );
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
    when RES_NOT_FOUND | RES_F_NOT_FOUND | ADD_RES_FAILED | RMV_RES_FAILED | RES_ATTR_ERR =>
      TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( N ) & " : " & DERNIERE( 1 .. LD ) );
      TEXT_IO.PUT_LINE( "  EXCEPTION DE RESOURCES INATTENDUE" );
      BILAN( 1 );
    when CONSTRAINT_ERROR =>
      TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( N ) & " : " & DERNIERE( 1 .. LD ) );
      TEXT_IO.PUT_LINE( "  CONSTRAINT_ERROR" );
      BILAN( 1 );
    when STORAGE_ERROR =>
      TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( N ) & " : " & DERNIERE( 1 .. LD ) );
      TEXT_IO.PUT_LINE( "  STORAGE_ERROR" );
      BILAN( 1 );
    when others =>
      TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( N ) & " : " & DERNIERE( 1 .. LD ) );
      TEXT_IO.PUT_LINE( "  AUTRE EXCEPTION" );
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
end	ESSAI_RESSOURCES;
