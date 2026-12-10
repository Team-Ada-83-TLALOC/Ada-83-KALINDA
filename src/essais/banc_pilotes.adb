--        BANC_PILOTES                  BANC DE DEVICES (LOT 6S), SANS BUREAU
--
--  LANCE PAR scripts/essai_pilotes.sh, UNE GRAINE PAR EXECUTION. L'ENTREE STANDARD DONNE "I FA" ; LE FICHIER
--  ESSAI_PILOTES.PARAM DU REPERTOIRE COURANT DONNE LA GRAINE, LE NOMBRE D'OPERATIONS DE LA SCENE AU HASARD ET LA SCENE
--  A JOUER (0 : TOUTES). LE BANC TIENT LA PLACE DU BUREAU : IL OUVRE LES PILOTES DE LA "ROM" COMME LUI, PUIS POSE DANS
--  UN FICHIER DE RESSOURCES VINGT PILOTES D'ESSAI (RESSOURCES 'DRVR' 100 A 119) DONT LES ROUTINES SONT LES SIENNES.
--  IL TIENT UN MODELE DE CES PILOTES ET DE LEURS PERIPHERIQUES, ET CONTROLE APRES CHAQUE OPERATION : LA LISTE DES
--  PILOTES (TOUS LA, UNE FOIS), LES INDICATEURS, LA LISTE DES PERIPHERIQUES DE CHAQUE PILOTE (LE DERNIER CREE EN TETE),
--  LEURS NOMS ET LEURS DONNEES, QU'AUCUN NUMERO N'EST DONNE DEUX FOIS, ET LE COMPTE DES APPELS RECUS PAR LES ROUTINES.
--
--  LES PILOTES D'ESSAI :   LE NUMERO N (1 A 20) EST CELUI DE LA RESSOURCE 99 + N
--        N MULTIPLE DE 5     SANS ROUTINE DE CONTROLE, DE LECTURE NI D'ECRITURE (ADRESSES NULLES)
--        N = 7               SA ROUTINE D'OUVERTURE LEVE UNE EXCEPTION, APRES AVOIR CREE SES PERIPHERIQUES
--        N = 9               SA ROUTINE D'OUVERTURE NE POSE PAS L'INDICATEUR OPEN : LE PILOTE RESTE FERME
--        N = 11              SANS ROUTINE D'OUVERTURE
--
--  LES SCENES :            1  OUVRIR, FERMER, ROUVRIR
--                          2  LES REFUS : RESSOURCE ABSENTE, ARGUMENTS NULS OU PERIMES, TABLES PLEINES
--                          3  ROUTINE ABSENTE, PILOTE FERME, OUVERTURE QUI ECHOUE, LECTURE ET ECRITURE
--                          4  LES NOMS, LES DONNEES, LES INDICATEURS
--                          5  AU HASARD CONTRE LE MODELE
--                          6  LES PILOTES DE LA "ROM"
--
--  LA SORTIE : UNE LIGNE PAR SCENE, "  ECHEC ..." POUR CHAQUE ECART (40 AU PLUS PAR SCENE), "BILAN N ECHEC(S)".

with TEXT_IO, SYSTEM, UNCHECKED_CONVERSION, IO_EXCEPTIONS;
with ASM_CODE, TYPES, MEMORY, KALINDA, GLOBALES, FLOPPY_DRVR, MOUSE_DRVR, KEYBOARD_DRVR;
use  TYPES, KALINDA;

package body BANC_PILOTES is

  use SYSTEM, MEMORY, NOYAU, EVENTS, DEVICES;

  NB_TYPES	: constant		:= 20;
  MAX_P		: constant		:= 40;
  LEVE		: constant		:= 7;
  RESTE_FERME	: constant		:= 9;
  SANS_OUVERTURE	: constant		:= 11;

  subtype NUM	is INTEGER range 1 .. NB_TYPES;
  subtype NUM_0	is INTEGER range 0 .. NB_TYPES;
  subtype NOM_31	is STRING( 1 .. 31 );

  type PERIPHS	is array ( 1 .. MAX_P ) of PERIPHERAL;
  type LONGUEURS	is array ( 1 .. MAX_P ) of NATURAL;
  type NOMS	is array ( 1 .. MAX_P ) of NOM_31;
  type ADRESSES	is array ( 1 .. MAX_P ) of ADDRESS;
  type COMPTES	is array ( NUM ) of NATURAL;
  type PILOTES	is array ( 1 .. 40 ) of DRIVER;

  type M_PILOTE	is record										--| LE MODELE D'UN PILOTE D'ESSAI
                      OUVERT		: BOOLEAN		:= FALSE;						--| IL EST DANS LA LISTE DU SYSTEME
                      D		: DRIVER;								--| SON NUMERO (LE DERNIER CONNU, MEME FERME)
                      EST		: DRVR_FLAGS;
                      NB		: NATURAL		:= 0;						--| SES PERIPHERIQUES, DANS L'ORDRE DE CREATION
                      P		: PERIPHS;
                      LG		: LONGUEURS;
                      NOM		: NOMS;
                      SPEC		: ADRESSES;
                    end record;
  type MODELE	is array ( NUM ) of M_PILOTE;

  subtype BLOC_64	is UBYTE_ARRAY( 1 .. 64 );
  subtype BLOC_5	is UBYTE_ARRAY( 1 .. 5 );

  MES_GLOBALES	: GLOBALES.PROG_TASK_GLOBS;
  MOI		: TSK;
  ECHECS, ECHECS_SCENE		: NATURAL		:= 0;
  GRAINE, NB_OPS	: INTEGER		:= 1;
  SEULE		: INTEGER		:= 0;
  GERME		: LONG		:= 1;
  FICHIER_RES	: FILES.FILE_TYPE;
  POSES		: BOOLEAN		:= FALSE;								--| LES PILOTES D'ESSAI SONT DANS LE FICHIER

  M		: MODELE;
  ROM		: PILOTES;									--| LES PILOTES OUVERTS AU DEPART
  NB_ROM		: NATURAL		:= 0;
  ANCIEN_D	: DRIVER;										--| UN NUMERO DE PILOTE RENDU
  A_UN_ANCIEN_D	: BOOLEAN		:= FALSE;
  ANCIEN_P	: PERIPHERAL;									--| UN NUMERO DE PERIPHERIQUE RENDU
  A_UN_ANCIEN_P	: BOOLEAN		:= FALSE;

  OUVRE		: NUM		:= 1;								--| LE PILOTE QUE LE BANC EST EN TRAIN D'OUVRIR
  A_CREER		: NATURAL		:= 0;								--| LES PERIPHERIQUES QUE SON OUVERTURE DOIT CREER
  TEMP		: PERIPHS;									--| CEUX QU'ELLE A CREES
  NB_TEMP		: NATURAL		:= 0;
  RECU		: DRIVER;										--| LE NUMERO RECU PAR LA ROUTINE D'OUVERTURE
  N_OPEN, N_CLOSE, N_CONTROL, N_STATUS, N_READ, N_WRITE	: COMPTES := ( others => 0 );
  N_PERDUS	: NATURAL		:= 0;								--| APPELS RECUS POUR UN PERIPHERIQUE INCONNU
  D_CMD		: LONG		:= 0;								--| LES DERNIERS ARGUMENTS RECUS
  D_PARAM		: ADDRESS;
  D_POS, D_COUNT	: INTEGER		:= 0;
  D_SOMME		: NATURAL		:= 0;

  function  LIT_64	is new INPUT( BLOC_64 );
  procedure ECRIT_64 is new OUTPUT( BLOC_64 );
  function  LIT_5	is new INPUT( BLOC_5 );
  function  EN_ENTIER is new UNCHECKED_CONVERSION( ADDRESS, LONG_LONG );
  function  EN_ADRESSE is new UNCHECKED_CONVERSION( LONG_LONG, ADDRESS );

  procedure DIT ( S :STRING ) is
  begin
    TEXT_IO.PUT_LINE( S );
    TEXT_IO.FLUSH;
  end DIT;

  procedure ECHEC ( S :STRING ) is
  begin
    ECHECS := ECHECS + 1;
    ECHECS_SCENE := ECHECS_SCENE + 1;
    if ECHECS_SCENE <= 40 then
      DIT( "  ECHEC " & S );
    end if;
  end ECHEC;

  procedure VERIFIE ( C :BOOLEAN; S :STRING ) is
  begin
    if not C then ECHEC( S ); end if;
  end VERIFIE;

  function  IMG ( N :INTEGER ) return STRING is
    S		: constant STRING	:= INTEGER'IMAGE( N );
  begin
    if N < 0 then return S; end if;
    return S( S'FIRST + 1 .. S'LAST );
  end IMG;

  procedure SCENE ( N :INTEGER; S :STRING ) is
  begin
    if ECHECS_SCENE > 0 then DIT( "  " & IMG( ECHECS_SCENE ) & " ECHEC(S)" ); end if;
    ECHECS_SCENE := 0;
    DIT( "SCENE " & IMG( N ) & " : " & S );
  end SCENE;

  function  HASARD ( N :POSITIVE ) return NATURAL is							--| 0 .. N - 1 (LEHMER, METHODE DE SCHRAGE)
  begin
    GERME := 16807 * ( GERME mod 127773 ) - 2836 * ( GERME / 127773 );
    if GERME <= 0 then GERME := GERME + 2147483647; end if;
    return NATURAL( GERME mod LONG( N ) );
  end HASARD;

  function  ID_DE ( N :NUM ) return SHORT is
  begin
    return SHORT( 99 + N );
  end ID_DE;

  function  NOM_DE ( N :NUM; K :NATURAL ) return STRING is							--| LE NOM QUE L'OUVERTURE DONNE AU K-IEME PERIPHERIQUE
  begin
    return "P" & IMG( N ) & "_" & IMG( K );
  end NOM_DE;

  function  QUI ( P :PERIPHERAL ) return NUM_0 is								--| LE PILOTE D'ESSAI D'UN PERIPHERIQUE (0 : INCONNU)
  begin
    for N in NUM loop
      if M( N ).OUVERT then
        for K in 1 .. M( N ).NB loop
          if M( N ).P( K ) = P then return N; end if;
        end loop;
      end if;
    end loop;
    if M( OUVRE ).OUVERT then return 0; end if;								--| PENDANT UNE OUVERTURE : CEUX QU'ELLE VIENT DE CREER
    for K in 1 .. NB_TEMP loop
      if TEMP( K ) = P then return OUVRE; end if;
    end loop;
    return 0;
  end QUI;

  function  QUEL ( D :DRIVER ) return NUM_0 is								--| LE PILOTE D'ESSAI D'UN NUMERO DE PILOTE
  begin
    for N in NUM loop
      if M( N ).OUVERT and then M( N ).D = D then return N; end if;
    end loop;
    return 0;
  end QUEL;

  function  OCTET ( N :NUM; POS, K :INTEGER ) return UBYTE is						--| CE QUE LA LECTURE REND A L'OCTET K DU BLOC POS
  begin
    return UBYTE( ( POS * 7 + K * 3 + N ) mod 256 );
  end OCTET;

												--|     LES ROUTINES DES PILOTES D'ESSAI (APPELEES PAR LEUR ADRESSE : AU NIVEAU DU PAQUETAGE)

  procedure P_OPEN ( PIL :DRIVER ) is
    F		: DRVR_FLAGS	:= GET_FLAGS( PIL );
    P		: PERIPHERAL;
  begin
    N_OPEN( OUVRE ) := N_OPEN( OUVRE ) + 1;
    RECU := PIL;
    if OUVRE /= RESTE_FERME then
      F( OPEN ) := TRUE;
      SET_FLAGS( PIL, F );
    end if;
    for K in 1 .. A_CREER loop
      P := NEW_PERIPHERAL( PIL );
      if P /= NO_PERIPHERAL and NB_TEMP < MAX_P then
        NB_TEMP := NB_TEMP + 1;
        TEMP( NB_TEMP ) := P;
        SET_NAME( P, NOM_DE( OUVRE, NB_TEMP ) );
      end if;
    end loop;
    if OUVRE = LEVE then raise PROGRAM_ERROR; end if;
  end P_OPEN;

  procedure P_CLOSE ( PIL :DRIVER ) is
    N		: constant NUM_0	:= QUEL( PIL );
    F		: DRVR_FLAGS	:= GET_FLAGS( PIL );
  begin
    if N = 0 then N_PERDUS := N_PERDUS + 1; return; end if;
    N_CLOSE( N ) := N_CLOSE( N ) + 1;
    F( OPEN ) := FALSE;
    SET_FLAGS( PIL, F );
  end P_CLOSE;

  procedure P_CONTROL ( P :PERIPHERAL; CMD :LONG; PARAM :ADDRESS ) is
    N		: constant NUM_0	:= QUI( P );
  begin
    if N = 0 then N_PERDUS := N_PERDUS + 1; return; end if;
    N_CONTROL( N ) := N_CONTROL( N ) + 1;
    D_CMD := CMD;
    D_PARAM := PARAM;
  end P_CONTROL;

  procedure P_STATUS ( P :PERIPHERAL; STAT :ADDRESS ) is
    N		: constant NUM_0	:= QUI( P );
    V		: LONG;		for V use at STAT;
  begin
    if N = 0 then N_PERDUS := N_PERDUS + 1; return; end if;
    N_STATUS( N ) := N_STATUS( N ) + 1;
    V := LONG( 1000 + N );
  end P_STATUS;

  procedure P_READ ( P :PERIPHERAL; DATA :ADDRESS; POS, COUNT :POSITIVE ) is					--| POS EN BLOCS, COUNT EN OCTETS
    N		: constant NUM_0	:= QUI( P );
    subtype OCTETS	is UBYTE_ARRAY( 1 .. COUNT );
    B		: OCTETS;		for B use at DATA;
  begin
    if N = 0 then N_PERDUS := N_PERDUS + 1; return; end if;
    N_READ( N ) := N_READ( N ) + 1;
    D_POS := POS;
    D_COUNT := COUNT;
    for K in 1 .. COUNT loop
      B( K ) := OCTET( N, POS, K );
    end loop;
  end P_READ;

  procedure P_WRITE ( P :PERIPHERAL; DATA :ADDRESS; POS, COUNT :POSITIVE ) is
    N		: constant NUM_0	:= QUI( P );
    subtype OCTETS	is UBYTE_ARRAY( 1 .. COUNT );
    B		: OCTETS;		for B use at DATA;
  begin
    if N = 0 then N_PERDUS := N_PERDUS + 1; return; end if;
    N_WRITE( N ) := N_WRITE( N ) + 1;
    D_POS := POS;
    D_COUNT := COUNT;
    D_SOMME := 0;
    for K in 1 .. COUNT loop
      D_SOMME := D_SOMME + NATURAL( B( K ) );
    end loop;
  end P_WRITE;

												--|     LE MODELE

  function  NB_OUVERTS return NATURAL is
    R		: NATURAL		:= 0;
  begin
    for N in NUM loop
      if M( N ).OUVERT then R := R + 1; end if;
    end loop;
    return R;
  end NB_OUVERTS;

  function  P_LIBRES return INTEGER is									--| LES FICHES DE PERIPHERIQUE LIBRES : 32, MOINS LES
    R		: INTEGER		:= 28;								--| QUATRE DE LA "ROM", MOINS CELLES DU MODELE
  begin
    for N in NUM loop
      if M( N ).OUVERT then R := R - M( N ).NB; end if;
    end loop;
    return R;
  end P_LIBRES;

  function  A_ROUTINES ( N :NUM ) return BOOLEAN is
  begin
    return N mod 5 /= 0;
  end A_ROUTINES;

  function  EST_OUVERT ( N :NUM ) return BOOLEAN is
  begin
    return M( N ).OUVERT and then M( N ).EST( OPEN );
  end EST_OUVERT;

  function  MEME ( A, B :DRVR_FLAGS ) return BOOLEAN is
  begin
    for F in DRVR_FLAG loop
      if A( F ) /= B( F ) then return FALSE; end if;
    end loop;
    return TRUE;
  end MEME;

  procedure CONTROLE ( OU :STRING ) is									--| LE SYSTEME COMPARE AU MODELE
    VUS		: PILOTES;
    NV, NP	: NATURAL		:= 0;
    D		: DRIVER;
    P		: PERIPHERAL;
    TOUS		: array ( 1 .. 80 ) of PERIPHERAL;
    NT		: NATURAL		:= 0;
    TAMPON	: STRING( 1 .. 40 );
    LG		: NATURAL;
    TROUVE	: NATURAL;
  begin
    D := FIRST_DRIVER;
    while D /= NO_DRIVER and NV < VUS'LAST loop
      NV := NV + 1;
      VUS( NV ) := D;
      D := NEXT_DRIVER( D );
    end loop;
    VERIFIE( NV = NB_ROM + NB_OUVERTS, OU & " : " & IMG( NV ) & " PILOTES DANS LA LISTE, ATTENDU " & IMG( NB_ROM + NB_OUVERTS ) );
    TROUVE := 0;
    for I in 1 .. NV loop
      for J in I + 1 .. NV loop
        if VUS( I ) = VUS( J ) then TROUVE := TROUVE + 1; end if;
      end loop;
    end loop;
    VERIFIE( TROUVE = 0, OU & " : UN PILOTE EST PLUSIEURS FOIS DANS LA LISTE (ELLE BOUCLE PEUT-ETRE)" );
    for I in 1 .. NB_ROM loop
      TROUVE := 0;
      for J in 1 .. NV loop
        if VUS( J ) = ROM( I ) then TROUVE := TROUVE + 1; end if;
      end loop;
      VERIFIE( TROUVE = 1, OU & " : UN PILOTE DE LA ROM N'EST PLUS DANS LA LISTE" );
    end loop;
    NT := 4;
    TOUS( 1 ) := MOUSE_DRVR.MOUSE_PERIPHERAL;	  TOUS( 2 ) := KEYBOARD_DRVR.KEYBOARD_PERIPHERAL;
    TOUS( 3 ) := FLOPPY_DRVR.FLOPPY_A;		  TOUS( 4 ) := FLOPPY_DRVR.FLOPPY_B;
    for N in NUM loop
      if M( N ).OUVERT then
        TROUVE := 0;
        for J in 1 .. NV loop
          if VUS( J ) = M( N ).D then TROUVE := TROUVE + 1; end if;
        end loop;
        VERIFIE( TROUVE = 1, OU & " : LE PILOTE " & IMG( N ) & " EST " & IMG( TROUVE ) & " FOIS DANS LA LISTE" );
        VERIFIE( MEME( GET_FLAGS( M( N ).D ), M( N ).EST ), OU & " : LES INDICATEURS DU PILOTE " & IMG( N ) & " NE SONT PAS CEUX ATTENDUS" );
        NP := 0;
        P := FIRST_PERIPHERAL( M( N ).D );
        while P /= NO_PERIPHERAL and NP < MAX_P loop
          NP := NP + 1;
          if NP <= M( N ).NB then
            VERIFIE( P = M( N ).P( M( N ).NB + 1 - NP ), OU & " : LE PERIPHERIQUE " & IMG( NP ) & " DU PILOTE " & IMG( N ) & " N'EST PAS CELUI ATTENDU" );
          end if;
          P := NEXT_PERIPHERAL( P );
        end loop;
        VERIFIE( NP = M( N ).NB, OU & " : LE PILOTE " & IMG( N ) & " A " & IMG( NP ) & " PERIPHERIQUES, ATTENDU " & IMG( M( N ).NB ) );
        for K in 1 .. M( N ).NB loop
          TAMPON := ( others => '*' );
          GET_NAME( M( N ).P( K ), TAMPON, LG );
          VERIFIE( LG = M( N ).LG( K ) and then TAMPON( 1 .. LG ) = M( N ).NOM( K )( 1 .. LG ),
                   OU & " : LE NOM DU PERIPHERIQUE " & IMG( K ) & " DU PILOTE " & IMG( N ) & " EST """ & TAMPON( 1 .. LG ) & """" );
          VERIFIE( GET_SPECIFICS( M( N ).P( K ) ) = M( N ).SPEC( K ), OU & " : LES DONNEES DU PERIPHERIQUE " & IMG( K ) & " DU PILOTE " & IMG( N ) & " ONT CHANGE" );
          if NT < TOUS'LAST then NT := NT + 1; TOUS( NT ) := M( N ).P( K ); end if;
        end loop;
      end if;
    end loop;
    TROUVE := 0;
    for I in 1 .. NT loop
      VERIFIE( TOUS( I ) /= NO_PERIPHERAL, OU & " : UN PERIPHERIQUE EN SERVICE A LE NUMERO NUL" );
      for J in I + 1 .. NT loop
        if TOUS( I ) = TOUS( J ) then TROUVE := TROUVE + 1; end if;
      end loop;
    end loop;
    VERIFIE( TROUVE = 0, OU & " : UN NUMERO DE PERIPHERIQUE EST DONNE DEUX FOIS" );
    VERIFIE( N_PERDUS = 0, OU & " : UNE ROUTINE DE PILOTE A ETE APPELEE POUR UN PERIPHERIQUE OU UN PILOTE QUI N'EST PAS EN SERVICE" );
    N_PERDUS := 0;
  exception
    when others => ECHEC( OU & " : LE CONTROLE LEVE UNE EXCEPTION" );
  end CONTROLE;

  procedure OUVRIR ( N :NUM; CREER :NATURAL ) is								--| OPEN_DRIVER ET CE QU'ON EN ATTEND
    D		: DRIVER		:= NO_DRIVER;
    C0		: constant NATURAL	:= N_OPEN( N );
    LIBRES	: constant INTEGER	:= P_LIBRES;
    PLACE		: constant BOOLEAN	:= NB_ROM + NB_OUVERTS < 16;
    ATTENDUS	: NATURAL		:= CREER;
    OU		: constant STRING	:= "OPEN_DRIVER(" & IMG( N ) & ")";
  begin
    if ATTENDUS > LIBRES then ATTENDUS := LIBRES; end if;
    OUVRE := N; A_CREER := CREER; NB_TEMP := 0;
    begin
      OPEN_DRIVER( D, ID_DE( N ) );
    exception
      when others => ECHEC( OU & " LEVE UNE EXCEPTION" ); D := NO_DRIVER;
    end;
    A_CREER := 0;
    if M( N ).OUVERT then
      VERIFIE( D = M( N ).D, OU & " D'UN PILOTE DEJA OUVERT NE REND PAS LE MEME PILOTE" );
      VERIFIE( N_OPEN( N ) = C0, OU & " D'UN PILOTE DEJA OUVERT RAPPELLE SA ROUTINE D'OUVERTURE" );
    elsif not PLACE then
      VERIFIE( D = NO_DRIVER, OU & " REND UN PILOTE ALORS QUE LA TABLE EST PLEINE" );
      VERIFIE( N_OPEN( N ) = C0, OU & " APPELLE LA ROUTINE D'OUVERTURE ALORS QUE LA TABLE EST PLEINE" );
    elsif N = LEVE then
      VERIFIE( D = NO_DRIVER, OU & " REND UN PILOTE ALORS QUE L'OUVERTURE A ECHOUE" );
      VERIFIE( N_OPEN( N ) = C0 + 1, OU & " N'APPELLE PAS LA ROUTINE D'OUVERTURE UNE FOIS" );
      if NB_TEMP > 0 then ANCIEN_P := TEMP( 1 ); A_UN_ANCIEN_P := TRUE; end if;
      if D /= NO_DRIVER then										--| LE BANC SUIT CE QUE LE SYSTEME A FAIT
        M( N ).OUVERT := TRUE; M( N ).D := D; M( N ).EST := GET_FLAGS( D ); M( N ).NB := 0;
      end if;
    else
      VERIFIE( D /= NO_DRIVER, OU & " NE REND PAS DE PILOTE" );
      if D /= NO_DRIVER then
        if N = SANS_OUVERTURE then
          VERIFIE( N_OPEN( N ) = C0, OU & " APPELLE UNE ROUTINE D'OUVERTURE QUI N'EXISTE PAS" );
          ATTENDUS := 0;
        else
          VERIFIE( N_OPEN( N ) = C0 + 1, OU & " N'APPELLE PAS LA ROUTINE D'OUVERTURE UNE FOIS" );
          VERIFIE( RECU = D, OU & " : LA ROUTINE D'OUVERTURE N'A PAS RECU LE NUMERO RENDU" );
        end if;
        VERIFIE( NB_TEMP = ATTENDUS, OU & " : " & IMG( NB_TEMP ) & " PERIPHERIQUES CREES, ATTENDU " & IMG( ATTENDUS ) );
        M( N ).OUVERT := TRUE;
        M( N ).D := D;
        M( N ).EST := DRVR_FLAGS'( CHARGE => TRUE, OPEN => N /= RESTE_FERME and N /= SANS_OUVERTURE, others => FALSE );
        M( N ).NB := NB_TEMP;
        for K in 1 .. NB_TEMP loop
          M( N ).P( K ) := TEMP( K );
          M( N ).NOM( K ) := ( others => ' ' );
          M( N ).LG( K ) := NOM_DE( N, K )'LENGTH;
          M( N ).NOM( K )( 1 .. M( N ).LG( K ) ) := NOM_DE( N, K );
          M( N ).SPEC( K ) := NULL_ADDRESS;
        end loop;
      end if;
    end if;
    NB_TEMP := 0;
    CONTROLE( OU );
  end OUVRIR;

  procedure FERMER ( N :NUM ) is									--| CLOSE_DRIVER ET CE QU'ON EN ATTEND
    D		: DRIVER		:= M( N ).D;
    C0		: constant NATURAL	:= N_CLOSE( N );
    OU		: constant STRING	:= "CLOSE_DRIVER(" & IMG( N ) & ")";
  begin
    if not M( N ).OUVERT then return; end if;
    begin
      CLOSE_DRIVER( D );
    exception
      when others => ECHEC( OU & " LEVE UNE EXCEPTION" );
    end;
    VERIFIE( D = NO_DRIVER, OU & " NE REMET PAS LA VARIABLE A NO_DRIVER" );
    if M( N ).EST( OPEN ) then
      VERIFIE( N_CLOSE( N ) = C0 + 1, OU & " N'APPELLE PAS LA ROUTINE DE FERMETURE UNE FOIS" );
    else
      VERIFIE( N_CLOSE( N ) = C0, OU & " APPELLE LA ROUTINE DE FERMETURE D'UN PILOTE QUI N'EST PAS OUVERT" );
    end if;
    ANCIEN_D := M( N ).D; A_UN_ANCIEN_D := TRUE;
    if M( N ).NB > 0 then ANCIEN_P := M( N ).P( 1 ); A_UN_ANCIEN_P := TRUE; end if;
    M( N ).OUVERT := FALSE;
    M( N ).NB := 0;
    N_PERDUS := 0;											--| (LA ROUTINE DE FERMETURE EST APPELEE PILOTE EN SERVICE)
    CONTROLE( OU );
  end FERMER;

  procedure AJOUTER ( N :NUM ) is									--| NEW_PERIPHERAL PAR LE BANC
    P		: PERIPHERAL;
    LIBRES	: constant INTEGER	:= P_LIBRES;
    OU		: constant STRING	:= "NEW_PERIPHERAL(" & IMG( N ) & ")";
  begin
    if not M( N ).OUVERT or M( N ).NB >= MAX_P then return; end if;
    P := NEW_PERIPHERAL( M( N ).D );
    if LIBRES <= 0 then
      VERIFIE( P = NO_PERIPHERAL, OU & " REND UN PERIPHERIQUE ALORS QUE LA TABLE EST PLEINE" );
    else
      VERIFIE( P /= NO_PERIPHERAL, OU & " NE REND PAS DE PERIPHERIQUE" );
    end if;
    if P /= NO_PERIPHERAL then
      M( N ).NB := M( N ).NB + 1;
      M( N ).P( M( N ).NB ) := P;
      M( N ).LG( M( N ).NB ) := 0;
      M( N ).NOM( M( N ).NB ) := ( others => ' ' );
      M( N ).SPEC( M( N ).NB ) := NULL_ADDRESS;
    end if;
    CONTROLE( OU );
  exception
    when others => ECHEC( OU & " LEVE UNE EXCEPTION" );
  end AJOUTER;

  procedure NOMMER ( N :NUM; K :POSITIVE; NOM :STRING ) is							--| SET_NAME, PUIS GET_NAME DANS DES TAMPONS DE TOUTES TAILLES
    LG		: NATURAL		:= NOM'LENGTH;
    OU		: constant STRING	:= "SET_NAME(" & IMG( N ) & "," & IMG( K ) & ")";
    L		: NATURAL;
  begin
    if LG > 31 then LG := 31; end if;
    SET_NAME( M( N ).P( K ), NOM );
    M( N ).LG( K ) := LG;
    M( N ).NOM( K ) := ( others => ' ' );
    M( N ).NOM( K )( 1 .. LG ) := NOM( NOM'FIRST .. NOM'FIRST + LG - 1 );
    for T in 0 .. 3 loop
      declare
        TAMPON	: STRING( 5 .. 4 + T * 12 )	:= ( others => '*' );
        VOULU	: NATURAL		:= LG;
      begin
        if VOULU > TAMPON'LENGTH then VOULU := TAMPON'LENGTH; end if;
        L := 999;
        GET_NAME( M( N ).P( K ), TAMPON, L );
        VERIFIE( L = VOULU, OU & " : GET_NAME DANS " & IMG( TAMPON'LENGTH ) & " CARACTERES REND LA LONGUEUR " & IMG( L ) );
        if L = VOULU then
          VERIFIE( TAMPON( 5 .. 4 + L ) = NOM( NOM'FIRST .. NOM'FIRST + L - 1 ), OU & " : GET_NAME NE REND PAS LE NOM" );
          for I in 5 + L .. TAMPON'LAST loop
            VERIFIE( TAMPON( I ) = '*', OU & " : GET_NAME ECRIT AU-DELA DU NOM" );
          end loop;
        end if;
      end;
    end loop;
    CONTROLE( OU );
  exception
    when others => ECHEC( OU & " LEVE UNE EXCEPTION" );
  end NOMMER;

  procedure APPELER ( P :PERIPHERAL; N :NUM_0; QUOI :INTEGER; OU :STRING ) is					--| UNE ROUTINE DE PILOTE PAR UN PERIPHERIQUE : N EST
    BON		: constant BOOLEAN	:= N /= 0 and then EST_OUVERT( N );					--| SON PILOTE DANS LE MODELE (0 : NUL OU PERIME)
    C0		: NATURAL		:= 0;
    V		: LONG		:= -1;
    B		: BLOC_64		:= ( others => 16#EE# );
    B5		: BLOC_5;
    POS		: constant POSITIVE := 1 + HASARD( 2000 );
    CMD		: constant LONG	:= LONG( HASARD( 1000 ) );
    SOMME		: NATURAL		:= 0;
  begin
    case QUOI is
    when 0 =>											--| CONTROL_DRIVER
      if N /= 0 then C0 := N_CONTROL( N ); end if;
      CONTROL_DRIVER( P, CMD, V'ADDRESS );
      if BON and then A_ROUTINES( N ) then
        VERIFIE( N_CONTROL( N ) = C0 + 1, OU & " : CONTROL_DRIVER N'APPELLE PAS LE PILOTE UNE FOIS" );
        VERIFIE( D_CMD = CMD and D_PARAM = V'ADDRESS, OU & " : CONTROL_DRIVER NE PASSE PAS SES ARGUMENTS" );
      elsif N /= 0 then
        VERIFIE( N_CONTROL( N ) = C0, OU & " : CONTROL_DRIVER APPELLE UN PILOTE FERME" );
      end if;
    when 1 =>											--| STATUS_DRIVER
      if N /= 0 then C0 := N_STATUS( N ); end if;
      STATUS_DRIVER( P, V'ADDRESS );
      if BON then
        VERIFIE( N_STATUS( N ) = C0 + 1 and V = LONG( 1000 + N ), OU & " : STATUS_DRIVER NE REND PAS L'ETAT DU PILOTE" );
      else
        VERIFIE( V = -1, OU & " : STATUS_DRIVER ECRIT UN ETAT SANS PILOTE OUVERT" );
      end if;
    when 2 =>											--| INPUT
      if N /= 0 then C0 := N_READ( N ); end if;
      begin
        B := LIT_64( P, POS );
        if BON and then A_ROUTINES( N ) then
          VERIFIE( N_READ( N ) = C0 + 1 and D_POS = POS and D_COUNT = 64, OU & " : INPUT NE PASSE PAS LA POSITION ET LA TAILLE" );
          for K in B'RANGE loop
            if B( K ) /= OCTET( N, POS, K ) then ECHEC( OU & " : INPUT NE REND PAS LE BLOC LU" ); exit; end if;
          end loop;
        else
          ECHEC( OU & " : INPUT REND UN BLOC SANS LECTURE POSSIBLE (DEVICE_ERROR ATTENDUE)" );
        end if;
      exception
        when IO_EXCEPTIONS.DEVICE_ERROR =>
          VERIFIE( not ( BON and then A_ROUTINES( N ) ), OU & " : INPUT LEVE DEVICE_ERROR POUR UNE LECTURE POSSIBLE" );
          if N /= 0 then VERIFIE( N_READ( N ) = C0, OU & " : INPUT REFUSE APRES AVOIR APPELE LE PILOTE" ); end if;
      end;
    when 3 =>											--| OUTPUT
      if N /= 0 then C0 := N_WRITE( N ); end if;
      for K in B'RANGE loop
        B( K ) := UBYTE( ( K * 5 + POS ) mod 256 );
        SOMME := SOMME + NATURAL( B( K ) );
      end loop;
      begin
        ECRIT_64( P, POS, B );
        if BON and then A_ROUTINES( N ) then
          VERIFIE( N_WRITE( N ) = C0 + 1 and D_POS = POS and D_COUNT = 64 and D_SOMME = SOMME, OU & " : OUTPUT NE PASSE PAS LE BLOC, LA POSITION ET LA TAILLE" );
        else
          ECHEC( OU & " : OUTPUT REVIENT SANS ECRITURE POSSIBLE (DEVICE_ERROR ATTENDUE)" );
        end if;
      exception
        when IO_EXCEPTIONS.DEVICE_ERROR =>
          VERIFIE( not ( BON and then A_ROUTINES( N ) ), OU & " : OUTPUT LEVE DEVICE_ERROR POUR UNE ECRITURE POSSIBLE" );
          if N /= 0 then VERIFIE( N_WRITE( N ) = C0, OU & " : OUTPUT REFUSE APRES AVOIR APPELE LE PILOTE" ); end if;
      end;
    when others =>											--| INPUT D'UN BLOC DE TAILLE IMPAIRE
      if BON and then A_ROUTINES( N ) then
        B5 := LIT_5( P, POS );
        VERIFIE( D_COUNT = 5 and B5( 5 ) = OCTET( N, POS, 5 ), OU & " : INPUT D'UN BLOC DE 5 OCTETS NE REND PAS LE BLOC LU" );
      end if;
    end case;
  exception
    when others => ECHEC( OU & " : EXCEPTION (ROUTINE " & IMG( QUOI ) & ")" );
  end APPELER;

  procedure NEUTRES ( D :DRIVER; P :PERIPHERAL; OU :STRING ) is						--| UN PILOTE ET UN PERIPHERIQUE QUI NE DESIGNENT RIEN :
    V		: DRIVER		:= D;								--| AUCUNE ROUTINE NE FAIT RIEN NI NE LEVE D'EXCEPTION
    F		: DRVR_FLAGS;
    TAMPON	: STRING( 1 .. 10 ) := ( others => '*' );
    LG		: NATURAL		:= 99;
  begin
    begin VERIFIE( NEXT_DRIVER( D ) = NO_DRIVER, OU & " : NEXT_DRIVER REND UN PILOTE" );
    exception when others => ECHEC( OU & " : NEXT_DRIVER LEVE UNE EXCEPTION" ); end;
    begin F := GET_FLAGS( D ); VERIFIE( MEME( F, ( others => FALSE ) ), OU & " : GET_FLAGS REND UN INDICATEUR" );
    exception when others => ECHEC( OU & " : GET_FLAGS LEVE UNE EXCEPTION" ); end;
    begin SET_FLAGS( D, ( others => TRUE ) );
    exception when others => ECHEC( OU & " : SET_FLAGS LEVE UNE EXCEPTION" ); end;
    begin VERIFIE( NEW_PERIPHERAL( D ) = NO_PERIPHERAL, OU & " : NEW_PERIPHERAL REND UN PERIPHERIQUE" );
    exception when others => ECHEC( OU & " : NEW_PERIPHERAL LEVE UNE EXCEPTION" ); end;
    begin VERIFIE( FIRST_PERIPHERAL( D ) = NO_PERIPHERAL, OU & " : FIRST_PERIPHERAL REND UN PERIPHERIQUE" );
    exception when others => ECHEC( OU & " : FIRST_PERIPHERAL LEVE UNE EXCEPTION" ); end;
    begin CLOSE_DRIVER( V ); VERIFIE( V = NO_DRIVER, OU & " : CLOSE_DRIVER NE REMET PAS LA VARIABLE A NO_DRIVER" );
    exception when others => ECHEC( OU & " : CLOSE_DRIVER LEVE UNE EXCEPTION" ); end;
    begin VERIFIE( NEXT_PERIPHERAL( P ) = NO_PERIPHERAL, OU & " : NEXT_PERIPHERAL REND UN PERIPHERIQUE" );
    exception when others => ECHEC( OU & " : NEXT_PERIPHERAL LEVE UNE EXCEPTION" ); end;
    begin SET_NAME( P, "PERDU" );
    exception when others => ECHEC( OU & " : SET_NAME LEVE UNE EXCEPTION" ); end;
    begin GET_NAME( P, TAMPON, LG ); VERIFIE( LG = 0 and TAMPON = "**********", OU & " : GET_NAME REND UN NOM" );
    exception when others => ECHEC( OU & " : GET_NAME LEVE UNE EXCEPTION" ); end;
    begin SET_SPECIFICS( P, TAMPON'ADDRESS );
    exception when others => ECHEC( OU & " : SET_SPECIFICS LEVE UNE EXCEPTION" ); end;
    begin VERIFIE( GET_SPECIFICS( P ) = NULL_ADDRESS, OU & " : GET_SPECIFICS REND UNE ADRESSE" );
    exception when others => ECHEC( OU & " : GET_SPECIFICS LEVE UNE EXCEPTION" ); end;
    for Q in 0 .. 3 loop
      APPELER( P, 0, Q, OU );
    end loop;
    CONTROLE( OU );
  end NEUTRES;

  function  PERIME_P return BOOLEAN is									--| LE NUMERO RENDU N'A PAS ETE REDONNE DEPUIS
  begin
    return A_UN_ANCIEN_P and then QUI( ANCIEN_P ) = 0;
  end PERIME_P;

  function  PERIME_D return BOOLEAN is
  begin
    return A_UN_ANCIEN_D and then QUEL( ANCIEN_D ) = 0;
  end PERIME_D;

  procedure TOUT_FERMER is
  begin
    for N in NUM loop
      FERMER( N );
    end loop;
  end TOUT_FERMER;

												--|     LES SCENES

  procedure SIMPLE is
  begin
    SCENE( 1, "OUVRIR, FERMER, ROUVRIR" );
    CONTROLE( "AU DEPART" );
    OUVRIR( 1, 2 );
    OUVRIR( 1, 5 );											--| DEJA OUVERT : LE MEME, SANS NOUVELLE OUVERTURE
    OUVRIR( 2, 0 );
    OUVRIR( 3, 1 );
    FERMER( 2 );											--| CELUI DU MILIEU DE LA LISTE
    OUVRIR( 4, 3 );
    OUVRIR( 2, 2 );
    FERMER( 1 );											--| LE DERNIER DE LA LISTE
    FERMER( 2 );											--| LE PREMIER
    OUVRIR( 6, 4 );
    OUVRIR( 1, 1 );
    OUVRIR( 8, 2 );
    FERMER( 4 ); FERMER( 6 ); FERMER( 3 );
    OUVRIR( 12, 3 ); OUVRIR( 13, 3 ); OUVRIR( 14, 3 );
    TOUT_FERMER;
    for T in 1 .. 40 loop										--| LES FICHES SONT RENDUES : QUARANTE TOURS
      OUVRIR( 1 + T mod 4, 3 ); OUVRIR( 12 + T mod 3, 2 );
      FERMER( 1 + ( T + 1 ) mod 4 ); FERMER( 12 + ( T + 2 ) mod 3 );
    end loop;
    TOUT_FERMER;
  end SIMPLE;

  procedure REFUS is
    D		: DRIVER		:= NO_DRIVER;
    OUVERTS	: NATURAL		:= 0;
  begin
    SCENE( 2, "LES REFUS : RESSOURCE ABSENTE, ARGUMENTS NULS OU PERIMES, TABLES PLEINES" );
    begin
      OPEN_DRIVER( D, 777 );
      VERIFIE( D = NO_DRIVER, "OPEN_DRIVER D'UNE RESSOURCE ABSENTE REND UN PILOTE" );
    exception
      when others => ECHEC( "OPEN_DRIVER D'UNE RESSOURCE ABSENTE LEVE UNE EXCEPTION" );
    end;
    CONTROLE( "RESSOURCE ABSENTE" );
    for T in 1 .. 20 loop										--| LA PLACE PRISE PAR UN REFUS EST RENDUE
      begin OPEN_DRIVER( D, 777 ); exception when others => null; end;
    end loop;
    NEUTRES( NO_DRIVER, NO_PERIPHERAL, "PILOTE ET PERIPHERIQUE NULS" );
    OUVRIR( 1, 2 ); OUVRIR( 2, 3 );
    FERMER( 2 ); FERMER( 1 );
    if PERIME_D and PERIME_P then
      NEUTRES( ANCIEN_D, ANCIEN_P, "PILOTE ET PERIPHERIQUE RENDUS" );
    end if;
    for N in NUM loop										--| VINGT PILOTES POUR SEIZE FICHES, DONT TROIS A LA "ROM"
      if N /= LEVE then OUVRIR( N, 1 ); end if;
      if M( N ).OUVERT then OUVERTS := OUVERTS + 1; end if;
    end loop;
    VERIFIE( OUVERTS = 16 - NB_ROM, IMG( OUVERTS ) & " PILOTES OUVERTS QUAND LA TABLE EST PLEINE, ATTENDU " & IMG( 16 - NB_ROM ) );
    OUVRIR( LEVE, 1 );
    TOUT_FERMER;
    OUVRIR( 1, 20 );										--| LES TRENTE-DEUX PERIPHERIQUES, DONT QUATRE A LA "ROM"
    OUVRIR( 2, 20 );
    VERIFIE( M( 1 ).NB + M( 2 ).NB = 28, IMG( M( 1 ).NB + M( 2 ).NB ) & " PERIPHERIQUES CREES QUAND LA TABLE EST PLEINE, ATTENDU 28" );
    AJOUTER( 1 );
    AJOUTER( 2 );
    FERMER( 1 );
    OUVRIR( 3, 30 );
    VERIFIE( M( 3 ).NB = 28 - M( 2 ).NB, "LES PERIPHERIQUES D'UN PILOTE FERME NE SONT PAS TOUS RENDUS" );
    TOUT_FERMER;
    for T in 1 .. 6 loop										--| TABLE PLEINE PUIS VIDEE, SIX FOIS
      OUVRIR( 4, 28 );
      VERIFIE( M( 4 ).NB = 28, "TOUR " & IMG( T ) & " : " & IMG( M( 4 ).NB ) & " PERIPHERIQUES LIBRES, ATTENDU 28" );
      FERMER( 4 );
    end loop;
  end REFUS;

  procedure ABSENCES is
  begin
    SCENE( 3, "ROUTINE ABSENTE, PILOTE FERME, OUVERTURE QUI ECHOUE, LECTURE ET ECRITURE" );
    OUVRIR( 1, 2 );											--| UN PILOTE COMPLET
    for Q in 0 .. 4 loop
      APPELER( M( 1 ).P( 1 ), 1, Q, "PILOTE COMPLET" );
      APPELER( M( 1 ).P( 2 ), 1, Q, "PILOTE COMPLET" );
    end loop;
    CONTROLE( "PILOTE COMPLET" );
    for T in 1 .. 12 loop										--| L'OUVERTURE QUI LEVE UNE EXCEPTION : RIEN NE RESTE
      OUVRIR( LEVE, 3 );
    end loop;
    OUVRIR( 2, 30 );
    VERIFIE( M( 2 ).NB = 26, "APRES DOUZE OUVERTURES EN ECHEC, " & IMG( M( 2 ).NB ) & " PERIPHERIQUES LIBRES, ATTENDU 26" );
    FERMER( 2 );
    if PERIME_P then
      for Q in 0 .. 3 loop
        APPELER( ANCIEN_P, 0, Q, "PERIPHERIQUE D'UN PILOTE FERME" );
      end loop;
    end if;
    OUVRIR( SANS_OUVERTURE, 0 );									--| SANS ROUTINE D'OUVERTURE : CHARGE, PAS OUVERT
    AJOUTER( SANS_OUVERTURE );
    OUVRIR( RESTE_FERME, 2 );										--| L'OUVERTURE NE POSE PAS OPEN : IL RESTE FERME
    if M( RESTE_FERME ).OUVERT and then M( RESTE_FERME ).NB > 0 then
      for Q in 0 .. 3 loop
        APPELER( M( RESTE_FERME ).P( 1 ), RESTE_FERME, Q, "PILOTE RESTE FERME" );
      end loop;
    end if;
    if M( SANS_OUVERTURE ).OUVERT and then M( SANS_OUVERTURE ).NB > 0 then
      for Q in 0 .. 3 loop
        APPELER( M( SANS_OUVERTURE ).P( 1 ), SANS_OUVERTURE, Q, "PILOTE SANS ROUTINE D'OUVERTURE" );
      end loop;
    end if;
    FERMER( RESTE_FERME ); FERMER( SANS_OUVERTURE );
    OUVRIR( 5, 1 );											--| SANS CONTROLE, LECTURE NI ECRITURE : EN DERNIER (LE
    if M( 5 ).OUVERT and then M( 5 ).NB > 0 then								--| SYSTEME D'AVANT LE LOT S'Y ARRETE)
      APPELER( M( 5 ).P( 1 ), 5, 1, "ROUTINE ABSENTE" );
      APPELER( M( 5 ).P( 1 ), 5, 0, "ROUTINE ABSENTE" );
      APPELER( M( 5 ).P( 1 ), 5, 2, "ROUTINE ABSENTE" );
      APPELER( M( 5 ).P( 1 ), 5, 3, "ROUTINE ABSENTE" );
    end if;
    CONTROLE( "ROUTINE ABSENTE" );
    TOUT_FERMER;
  end ABSENCES;

  procedure CHANGER_INDICATEURS ( N :NUM; F :DRVR_FLAGS ) is
  begin
    SET_FLAGS( M( N ).D, F );
    M( N ).EST := F;
    M( N ).EST( CHARGE ) := TRUE;									--| CHARGE EST TENU PAR DEVICES
    CONTROLE( "SET_FLAGS(" & IMG( N ) & ")" );
  exception
    when others => ECHEC( "SET_FLAGS(" & IMG( N ) & ") LEVE UNE EXCEPTION" );
  end CHANGER_INDICATEURS;

  procedure DONNER ( N :NUM; K :POSITIVE; A :ADDRESS ) is
  begin
    SET_SPECIFICS( M( N ).P( K ), A );
    M( N ).SPEC( K ) := A;
    CONTROLE( "SET_SPECIFICS(" & IMG( N ) & "," & IMG( K ) & ")" );
  exception
    when others => ECHEC( "SET_SPECIFICS(" & IMG( N ) & ") LEVE UNE EXCEPTION" );
  end DONNER;

  procedure ETATS is
    LONG_NOM	: constant STRING	:= "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefgh";
  begin
    SCENE( 4, "LES NOMS, LES DONNEES, LES INDICATEURS" );
    OUVRIR( 1, 3 ); OUVRIR( 2, 2 );
    if M( 1 ).NB = 3 and M( 2 ).NB = 2 then
      NOMMER( 1, 1, "" );
      NOMMER( 1, 2, "X" );
      NOMMER( 1, 3, LONG_NOM( 1 .. 31 ) );
      NOMMER( 2, 1, LONG_NOM( 1 .. 32 ) );
      NOMMER( 2, 2, LONG_NOM );
      NOMMER( 1, 3, LONG_NOM( 10 .. 20 ) );								--| UNE TRANCHE, PLUS COURTE QUE LE NOM D'AVANT
      NOMMER( 2, 2, "" );
      DONNER( 1, 2, M'ADDRESS );
      DONNER( 2, 1, ROM'ADDRESS );
      DONNER( 1, 2, NULL_ADDRESS );
    end if;
    CHANGER_INDICATEURS( 1, ( others => FALSE ) );							--| CHARGE NE S'EFFACE PAS : LE PILOTE RESTE EN SERVICE
    OUVRIR( 1, 0 );
    CHANGER_INDICATEURS( 1, ( others => TRUE ) );
    CHANGER_INDICATEURS( 2, ( CHARGE => FALSE, OPEN => TRUE, IN_RAM => TRUE, ACTIF => FALSE ) );
    FERMER( 1 );
    OUVRIR( 3, 2 );											--| LES FICHES REPRISES SONT NEUVES
    if M( 3 ).NB = 2 then
      VERIFIE( GET_SPECIFICS( M( 3 ).P( 1 ) ) = NULL_ADDRESS and GET_SPECIFICS( M( 3 ).P( 2 ) ) = NULL_ADDRESS,
               "UN PERIPHERIQUE NEUF GARDE LES DONNEES D'UN ANCIEN" );
    end if;
    TOUT_FERMER;
  end ETATS;

  procedure AU_HASARD is
    N		: NUM;
    K		: NATURAL;
    NOM		: STRING( 1 .. 40 );
  begin
    SCENE( 5, "AU HASARD CONTRE LE MODELE (" & IMG( NB_OPS ) & " OPERATIONS)" );
    for OP in 1 .. NB_OPS loop
      N := 1 + HASARD( NB_TYPES );
      if N mod 5 = 0 then N := N - 1; end if;								--| LES ROUTINES ABSENTES ONT LEUR SCENE
      case HASARD( 20 ) is
      when 0 .. 4 => OUVRIR( N, HASARD( 5 ) );
      when 5 .. 7 => FERMER( N );
      when 8 => AJOUTER( N );
      when 9 .. 10 =>
        if M( N ).OUVERT and then M( N ).NB > 0 then
          K := HASARD( 41 );
          for I in 1 .. K loop
            NOM( I ) := CHARACTER'VAL( 65 + HASARD( 26 ) );
          end loop;
          NOMMER( N, 1 + HASARD( M( N ).NB ), NOM( 1 .. K ) );
        end if;
      when 11 =>
        if M( N ).OUVERT and then M( N ).NB > 0 then
          DONNER( N, 1 + HASARD( M( N ).NB ), EN_ADRESSE( LONG_LONG( HASARD( 100000 ) ) ) );
        end if;
      when 12 =>
        if M( N ).OUVERT and N /= LEVE then
          CHANGER_INDICATEURS( N, ( CHARGE => HASARD( 2 ) = 0, OPEN => HASARD( 3 ) /= 0, IN_RAM => HASARD( 2 ) = 0, ACTIF => HASARD( 2 ) = 0 ) );
        end if;
      when 13 .. 17 =>
        if M( N ).OUVERT and then M( N ).NB > 0 then
          APPELER( M( N ).P( 1 + HASARD( M( N ).NB ) ), N, HASARD( 5 ), "OPERATION " & IMG( OP ) );
          CONTROLE( "OPERATION " & IMG( OP ) );
        end if;
      when 18 =>
        if PERIME_P then
          APPELER( ANCIEN_P, 0, HASARD( 4 ), "OPERATION " & IMG( OP ) & " (PERIPHERIQUE RENDU)" );
          CONTROLE( "OPERATION " & IMG( OP ) );
        end if;
      when others =>
        if PERIME_D and PERIME_P then
          NEUTRES( ANCIEN_D, ANCIEN_P, "OPERATION " & IMG( OP ) & " (NUMEROS RENDUS)" );
        end if;
      end case;
    end loop;
    TOUT_FERMER;
  end AU_HASARD;

  procedure LA_ROM is
    use RESOURCES;
    function EN_PILOTE is new UNCHECKED_CONVERSION( MEMORY.HDL, DRVRS.HDL );
    NB		: constant SHORT	:= COUNT_RESOURCES( "DRVR" );
    H		: MEMORY.HDL;
    E		: DRIVER_HEADER;
    ID, ID_CLAVIER	: SHORT		:= 0;
    RTYP		: RES_TYPE;
    NOM		: STRING( 1 .. 32 );
    D, D2		: DRIVER;
    P		: PERIPHERAL;
    NP		: NATURAL		:= 0;
    VU		: array ( 1 .. 4 ) of BOOLEAN := ( others => FALSE );
    TAMPON	: STRING( 1 .. 20 ) := ( others => '*' );
    LG		: NATURAL;
    PT		: DRAW.POINT	:= ( H => -99, V => -99 );
    CARTE		: KEY_MAP;
    B		: BLOC_64;
  begin
    SCENE( 6, "LES PILOTES DE LA ""ROM""" );
    VERIFIE( NB_ROM = 3, IMG( NB_ROM ) & " PILOTES OUVERTS AU DEPART, ATTENDU 3" );
    for I in 1 .. NB_ROM loop										--| LEURS QUATRE PERIPHERIQUES, PAR LE PARCOURS
      P := FIRST_PERIPHERAL( ROM( I ) );
      while P /= NO_PERIPHERAL and NP < 10 loop
        NP := NP + 1;
        if P = MOUSE_DRVR.MOUSE_PERIPHERAL then VU( 1 ) := TRUE; end if;
        if P = KEYBOARD_DRVR.KEYBOARD_PERIPHERAL then VU( 2 ) := TRUE; end if;
        if P = FLOPPY_DRVR.FLOPPY_A then VU( 3 ) := TRUE; end if;
        if P = FLOPPY_DRVR.FLOPPY_B then VU( 4 ) := TRUE; end if;
        P := NEXT_PERIPHERAL( P );
      end loop;
      VERIFIE( GET_FLAGS( ROM( I ) )( CHARGE ) and GET_FLAGS( ROM( I ) )( OPEN ), "UN PILOTE DE LA ROM N'EST PAS CHARGE ET OUVERT" );
    end loop;
    VERIFIE( NP = 4 and VU( 1 ) and VU( 2 ) and VU( 3 ) and VU( 4 ), "LE PARCOURS DES PERIPHERIQUES DE LA ROM EN TROUVE " & IMG( NP ) & ", ATTENDU LES 4" );
    GET_NAME( FLOPPY_DRVR.FLOPPY_A, TAMPON, LG );
    VERIFIE( LG = 8 and then TAMPON( 1 .. 8 ) = "FLOPPY_A", "LE PREMIER LECTEUR NE S'APPELLE PAS FLOPPY_A" );
    for I in SHORT range 1 .. NB loop									--| LES PROPRIETES DISENT LES ROUTINES PRESENTES ; UN PILOTE
      H := GET_IND_RESOURCE( "DRVR", I );								--| DEJA OUVERT EST RENDU TEL QUEL
      if H /= null then
        GET_RES_INFO( H, ID, RTYP, NOM );
        E := EN_PILOTE( H ).all.all.E;
        VERIFIE( E.CAN( READ ) = ( E.DO_READ /= NULL_ADDRESS ) and E.CAN( WRITE ) = ( E.DO_WRITE /= NULL_ADDRESS )
                 and E.CAN( CTRL ) = ( E.DO_CONTROL /= NULL_ADDRESS ) and E.CAN( STATE ) = ( E.DO_STATUS /= NULL_ADDRESS ),
                 "LES PROPRIETES DU PILOTE " & IMG( INTEGER( ID ) ) & " NE DISENT PAS SES ROUTINES" );
        if E.NAME( 2 .. 10 ) = "#KEYBOARD" then ID_CLAVIER := ID; end if;
        if ID < 100 then
          OPEN_DRIVER( D, ID );
          VERIFIE( D /= NO_DRIVER, "OPEN_DRIVER D'UN PILOTE DE LA ROM DEJA OUVERT NE LE REND PAS" );
        end if;
      end if;
    end loop;
    CONTROLE( "PILOTES DE LA ROM ROUVERTS" );
    OUVRE := 1;											--| LOT 6S : RAPPELEE, ELLE NE ROUVRE RIEN DE CE QUI
    OPEN_ALL_DRIVERS;										--| EST OUVERT, ET OUVRE LES PILOTES D'ESSAI
    NP := 0;
    D := FIRST_DRIVER;
    while D /= NO_DRIVER and NP < 30 loop NP := NP + 1; D := NEXT_DRIVER( D ); end loop;
    VERIFIE( NP = 16, "OPEN_ALL_DRIVERS LAISSE " & IMG( NP ) & " PILOTES OUVERTS, ATTENDU LES 16 DE LA TABLE" );
    D := FIRST_DRIVER;										--| CEUX QU'ELLE A OUVERTS SONT REFERMES (LES PREMIERS
    while NP > NB_ROM and D /= NO_DRIVER loop								--| DE LA LISTE)
      D2 := NEXT_DRIVER( D );
      CLOSE_DRIVER( D );
      D := D2;
      NP := NP - 1;
    end loop;
    N_OPEN := ( others => 0 ); N_PERDUS := 0;
    CONTROLE( "LES PILOTES D'ESSAI REFERMES" );
    NP := 0;
    STATUS_DRIVER( MOUSE_DRVR.MOUSE_PERIPHERAL, PT'ADDRESS );
    VERIFIE( PT.H /= -99 or PT.V /= -99, "STATUS_DRIVER DE LA SOURIS NE REND PAS SA POSITION" );
    if ID_CLAVIER /= 0 then										--| LE PILOTE DU CLAVIER FERME ET ROUVERT
      OPEN_DRIVER( D, ID_CLAVIER );
      D2 := D;
      CLOSE_DRIVER( D2 );
      NP := 0;
      D2 := FIRST_DRIVER;
      while D2 /= NO_DRIVER and NP < 20 loop NP := NP + 1; D2 := NEXT_DRIVER( D2 ); end loop;
      VERIFIE( NP = 2, "LE PILOTE DU CLAVIER FERME, IL RESTE " & IMG( NP ) & " PILOTES, ATTENDU 2" );
      OPEN_DRIVER( D2, ID_CLAVIER );
      VERIFIE( D2 /= NO_DRIVER and then GET_FLAGS( D2 )( OPEN ), "LE PILOTE DU CLAVIER NE SE ROUVRE PAS" );
      for I in 1 .. NB_ROM loop
        if ROM( I ) = D then ROM( I ) := D2; end if;
      end loop;
      CARTE := ( others => FALSE );
      STATUS_DRIVER( KEYBOARD_DRVR.KEYBOARD_PERIPHERAL, CARTE'ADDRESS );
      CONTROLE( "PILOTE DU CLAVIER ROUVERT" );
    else
      ECHEC( "LE PILOTE DU CLAVIER N'EST PAS DANS LES RESSOURCES" );
    end if;
    CONTROL_DRIVER( MOUSE_DRVR.MOUSE_PERIPHERAL, 1, NULL_ADDRESS );						--| LA SOURIS N'A NI CONTROLE NI LECTURE : EN DERNIER
    begin
      B := LIT_64( KEYBOARD_DRVR.KEYBOARD_PERIPHERAL, 1 );
      ECHEC( "INPUT DU CLAVIER REND UN BLOC (DEVICE_ERROR ATTENDUE)" );
    exception
      when IO_EXCEPTIONS.DEVICE_ERROR => null;
    end;
    CONTROLE( "ROUTINES ABSENTES DE LA ROM" );
  exception
    when others => ECHEC( "EXCEPTION DANS LA SCENE" );
  end LA_ROM;

  procedure POSE_PILOTES is										--| LES VINGT PILOTES D'ESSAI, DANS UN FICHIER DE RESSOURCES
    use FILES, RESOURCES;
    VOL		: VOLUME;
    RACINE	: FOLDER;
    H		: DRVRS.HDL;
  begin
    VOL := MOUNT( FLOPPY_DRVR.FLOPPY_A );
    RACINE := ROOT_FOLDER( VOL );
    CREATE_RES_FILE( "BANC_PILOTES", RACINE );
    OPEN_RES_FILE( FICHIER_RES, "BANC_PILOTES", RACINE );
    for N in NUM loop
      H := DRVRS.NEW_HANDLE( 1 );
      H.all.all.E := ( DO_OPEN => P_OPEN'ADDRESS, DO_CLOSE => P_CLOSE'ADDRESS, DO_READ => P_READ'ADDRESS, DO_WRITE => P_WRITE'ADDRESS,
                       DO_CONTROL => P_CONTROL'ADDRESS, DO_STATUS => P_STATUS'ADDRESS, CAN => DRVR_CAPS'( READ .. STATE => TRUE, others => FALSE ),
                       NAME => CHAR'VAL( 6 ) & "#ESSAI                         " );
      if N mod 5 = 0 then
        H.all.all.E.DO_READ := NULL_ADDRESS; H.all.all.E.DO_WRITE := NULL_ADDRESS; H.all.all.E.DO_CONTROL := NULL_ADDRESS;
        H.all.all.E.CAN := DRVR_CAPS'( STATE => TRUE, others => FALSE );
      end if;
      if N = SANS_OUVERTURE then H.all.all.E.DO_OPEN := NULL_ADDRESS; end if;
      ADD_RESOURCE( DRVRS.TO_HDL( H ), "DRVR", ID_DE( N ), "" );
    end loop;
    UPDATE_RES_FILE( FICHIER_RES );
    POSES := GET_RESOURCE( "DRVR", ID_DE( 1 ) ) /= null and GET_RESOURCE( "DRVR", ID_DE( NB_TYPES ) ) /= null;
  exception
    when others => POSES := FALSE;
  end POSE_PILOTES;

  function  JOUE ( N :INTEGER ) return BOOLEAN is
  begin
    return SEULE = 0 or SEULE = N or ( SEULE < 0 and SEULE /= -N );
  end JOUE;

  procedure BUREAU is
  begin
    MOI := CUR_TSK;											--| LE BANC EST LE BUREAU
    GLOBALES.FINDER_TSK := MOI;
    GLOBALES.INTERACTIVE_TSK := MOI;
    GLOBALES.INTERACTABLES := NO_TSK;

    declare											--| LES PILOTES DE LA "ROM", COMME LE BUREAU
      NB_DRIVERS	: constant SHORT	:= RESOURCES.COUNT_RESOURCES( ( 'D', 'R', 'V', 'R' ) );
      DRVR	: DEVICES.DRIVER;
      RES_H	: MEMORY.HDL;
      ID		: SHORT;
      RTYP	: TYPES.RES_TYPE;
      NAME	: STRING( 1 .. 32 );
    begin
      for I in 1 .. NB_DRIVERS loop
        RES_H := RESOURCES.GET_IND_RESOURCE( ( 'D', 'R', 'V', 'R' ), I );
        RESOURCES.GET_RES_INFO( RES_H, ID, RTYP, NAME );
        DEVICES.OPEN_DRIVER( DRVR, ID );
      end loop;
    end;
    SET_EVENT_MASK( EVERY_EVENT );
    DRAW.SET_PORT( WINDOWS.GET_W_MGR_PORT );

    declare											--| LE VOLUME INSERE : SON DISK_EVENT
      E		: EVENT_RECORD;
    begin
      for I in 1 .. 200 loop
        GET_OS_EVENT( NONE + DISK_EVENT, E );
        exit when E.WHAT = DISK_EVENT;
        delay 0.05;
      end loop;
    end;

    declare
      F		: TEXT_IO.FILE_TYPE;
      package ENTIERS is new TEXT_IO.INTEGER_IO( INTEGER );
    begin
      TEXT_IO.OPEN( F, TEXT_IO.IN_FILE, "ESSAI_PILOTES.PARAM" );
      ENTIERS.GET( F, GRAINE ); ENTIERS.GET( F, NB_OPS ); ENTIERS.GET( F, SEULE );
      TEXT_IO.CLOSE( F );
    exception
      when others => null;
    end;
    GERME := LONG( GRAINE );

    declare
      D		: DRIVER		:= FIRST_DRIVER;
    begin
      while D /= NO_DRIVER and NB_ROM < ROM'LAST loop
        NB_ROM := NB_ROM + 1;
        ROM( NB_ROM ) := D;
        D := NEXT_DRIVER( D );
      end loop;
    end;
    POSE_PILOTES;
    DIT( "BANC DE DEVICES, GRAINE " & IMG( GRAINE ) );
    VERIFIE( POSES, "LES PILOTES D'ESSAI N'ONT PAS PU ETRE POSES" );

    if JOUE( 1 ) then begin SIMPLE; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if JOUE( 2 ) then begin REFUS; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if JOUE( 3 ) then begin ABSENCES; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if JOUE( 4 ) then begin ETATS; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if JOUE( 5 ) then begin AU_HASARD; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if JOUE( 6 ) then LA_ROM; end if;
    if ECHECS_SCENE > 0 then DIT( "  " & IMG( ECHECS_SCENE ) & " ECHEC(S)" ); end if;

    DIT( "BILAN" & NATURAL'IMAGE( ECHECS ) & " ECHEC(S)" );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;

  exception
    when others =>
      DIT( "  ECHEC EXCEPTION NON RATTRAPEE (VOIR LE MESSAGE QUI SUIT)" );
      ASM_CODE.SLIT;
      ASM_CODE.HALTED := TRUE;
      raise;
  end BUREAU;

  procedure GO is											--| COMME FINDER_CODE.GO
    STK_SIZE	: constant SBYTES	:= 128 * 1024;
    HEAP_SIZE	: constant SBYTES	:= 1024 * 1024 - STK_SIZE;
  begin
    MES_GLOBALES.MEM_SIZE := 1024 * 1024;
    MES_GLOBALES.STK_SIZE := STK_SIZE;
    NEW_ZONE( HEAP_SIZE, STK_SIZE );
    NOYAU.GO( BUREAU'ADDRESS, MES_GLOBALES'ADDRESS );
  end GO;

end	BANC_PILOTES;
