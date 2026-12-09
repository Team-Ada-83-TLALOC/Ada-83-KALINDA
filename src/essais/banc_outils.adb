--  BANC_OUTILS  BANC DE TOOL_UTILS (LOT 6R), SANS BUREAU (PROGRAMME PRINCIPAL : ESSAI_OUTILS)
--
--  LANCE PAR scripts/essai_outils.sh, UNE GRAINE PAR EXECUTION. L'ENTREE STANDARD DONNE "I FA" ; LE FICHIER
--  ESSAI_OUTILS.PARAM DU REPERTOIRE COURANT DONNE LA GRAINE, LE NOMBRE D'OPERATIONS DES PARTIES AU HASARD ET LA SCENE
--  A JOUER SEULE (0 : TOUTES ; -N : TOUTES SAUF LA SCENE N).
--
--  LE BANC TIENT LA PLACE DU BUREAU (COMME BANC_DIALOGUES). CHAQUE ROUTINE DE TOOL_UTILS EST COMPAREE A UN MODELE ECRIT
--  A PART, QUI NE SE SERT PAS D'ELLE :
--  - LA VIRGULE FIXE (FIX_RATIO, FIX_MUL, FIX_ROUND) CONTRE UN CALCUL SUR LONG_LONG : L'ARRONDI AU PLUS PRES, LA
--    DEMIE ELOIGNEE DE ZERO POUR LE QUOTIENT ET LE PRODUIT (LE 68000), VERS LE HAUT POUR FIX_ROUND ; LA SATURATION ;
--  - LES BITS (BIT_TST, BIT_SET, BIT_CLR) CONTRE UN TABLEAU D'OCTETS : LE BIT N EST LE BIT N mod 8, LE BIT 0 ETANT
--    CELUI DE POIDS FAIBLE, DE L'OCTET N / 8 (LA NUMEROTATION DE TAHX) ; LES OPERATIONS LOGIQUES, LE DECALAGE, LES
--    MOTS, LE PRODUIT SUR 64 BITS ET DELTA_POINT CONTRE UN CALCUL BIT A BIT SUR LONG_LONG ;
--  - LES CHAINES (NEW_STRING, SET_STRING, GET_STRING, GET_IND_STRING) : TRANCHES, CHAINES VIDES, LISTES ABSENTES OU
--    COUPEES, INDICES AU BORD ;
--  - MUNGER CONTRE UN MODELE SUR UNE CHAINE ADA, CAS CHOISIS PUIS AU HASARD ;
--  - PACK_BITS ET UNPACK_BITS : UNE SUITE CONNUE (NOTE TECHNIQUE 1023 D'APPLE), L'ALLER ET RETOUR, UN DECODEUR DU
--    BANC, LA TAILLE AU PIRE, LES POINTEURS AVANCES, LES OCTETS VOISINS INTACTS ;
--  - LES ANGLES (SLOPE_FROM_ANGLE, ANGLE_FROM_SLOPE) CONTRE PT_TO_ANGLE (LOT 6D) ET LA FORMULE DE L'ANGLE DOUBLE ;
--  - LES ICONES ET LES MOTIFS (GET_ICON, PLOT_ICON, GET_PATTERN, GET_IND_PATTERN, GET_CURSOR, GET_PICTURE,
--    SCREEN_RES) : L'ICONE TRACEE DANS UN PLAN EN MEMOIRE ET A L'ECRAN CONTRE SES BITS ; RESSOURCES ABSENTES,
--    ICONE NULLE OU PURGEE, INDICES HORS DE LA LISTE ; EN ZONE SERREE (LE BLOC DE L'ICONE OU DE LA CHAINE DEPLACE
--    PENDANT L'OPERATION) ;
--  - SHIELD_CURSOR : LE CURSEUR LU A L'ECRAN. LE BANC ECRIT "ACTION N M X Y" ET LE SCRIPT AMENE LE POINTEUR EN X, Y.
--
--  LES REGLES ATTENDUES SONT CELLES DU LOT 6R (INSIDE MACINTOSH I-465, "THE TOOLBOX UTILITIES", ET LES DECISIONS DE
--  VINCENT : LES BITS NUMEROTES COMME DANS TAHX, NEW_STRING D'UNE CHAINE VIDE REND UNE POIGNEE NULLE, MUNGER COMPTE
--  SES POSITIONS A PARTIR DE 1 ET REND 0 S'IL NE TROUVE PAS).
--
--  SORTIE : "SCENE N TITRE", DES LIGNES "  ECHEC ..." (LES QUARANTE PREMIERES PAR SCENE), "  N ECHEC(S)" PAR SCENE EN
--  ECHEC, LES LIGNES "ACTION" POUR LE SCRIPT, PUIS "BILAN N ECHEC(S)".

with TEXT_IO, SYSTEM, UNCHECKED_CONVERSION, CALENDAR;
with ASM_CODE, TYPES, MEMORY, KALINDA, GLOBALES, FLOPPY_DRVR, VIDEO_DRVR;
use  TYPES, KALINDA;

package body  BANC_OUTILS  is

  use SYSTEM, MEMORY, NOYAU, EVENTS, DRAW, WINDOWS, TOOL_UTILS;

  MOI		        : TSK;
  MES_GLOBALES	        : GLOBALES.PROG_TASK_GLOBS;
  ECHECS, ECHECS_SCENE      : NATURAL		        := 0;
  GRAINE, NB_OPS	        : INTEGER		        := 1;
  SEULE		        : INTEGER		        := 0;						--| UNE SCENE SEULEMENT (0 : TOUTES ; -N : SAUF LA N)
  GERME		        : LONG		        := 1;
  PORT_AVANT	        : GRAF_PORT;								--| LE PORT DU GESTIONNAIRE DE FENETRES
  PORT_MODELE	        : GRAF_PORT;								--| UN PORT DU BANC, SUR UN PLAN EN MEMOIRE
  FICHIER_RES	        : FILES.FILE_TYPE;
  AVEC_RESSOURCES	        : BOOLEAN		        := FALSE;						--| LES RESSOURCES DU BANC SONT POSEES
  NA		        : NATURAL		        := 0;						--| NUMERO DE L'ACTION DEMANDEE AU SCRIPT

  DEUX_31		        : constant LONG_LONG	        := 2147483648;
  DEUX_32		        : constant LONG_LONG	        := 4294967296;
  UN_FIXE		        : constant		        := 65536;

  ARMEMENTS	        : NATURAL		        := 0;
  GAINS		        : NATURAL		        := 0;
  DEPLACES	        : NATURAL		        := 0;						--| LE BLOC VISE A CHANGE DE PLACE (ZONE SERREE)
  RESTE_ARME	        : LONG		        := 0;
  CIBLE		        : MEMORY.HDL	        := null;						--| LE BLOC A DEPLACER (ZONE SERREE)
  COUSSIN		        : MEMORY.HDL	        := null;

  function  EN_POIGNEE  is new UNCHECKED_CONVERSION( STRING_HDL, MEMORY.HDL );
  function  EN_POIGNEE  is new UNCHECKED_CONVERSION( ICON_HDL, MEMORY.HDL );
  function  EN_TEXTE  is new UNCHECKED_CONVERSION( MEMORY.HDL, STRING_HDL );
  function  EN_ICONE  is new UNCHECKED_CONVERSION( MEMORY.HDL, ICON_HDL );

--______________________________________________________________________________________________________________________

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

  procedure VERIFIE ( B :BOOLEAN; S :STRING ) is
  begin
    if not B then ECHEC( S ); end if;
  end VERIFIE;

  function  IMG ( N :LONG_LONG ) return STRING is
    S			: constant STRING		:= LONG_LONG'IMAGE( N );
  begin
    if N >= 0 then return S( S'FIRST + 1 .. S'LAST ); end if;
    return S;
  end IMG;

  function  IMG ( N :LONG ) return STRING is
  begin
    return IMG( LONG_LONG( N ) );
  end IMG;

  function  IMG ( N :INTEGER ) return STRING is
  begin
    return IMG( LONG_LONG( N ) );
  end IMG;

  function  IMG ( N :SHORT ) return STRING is
  begin
    return IMG( LONG_LONG( N ) );
  end IMG;

  function  LISIBLE ( S :STRING ) return STRING is							--| LES CARACTERES DE COMMANDE EN ?
    R			: STRING( 1 .. S'LENGTH )	:= S;
  begin
    for I in R'RANGE loop
      if R( I ) < ' ' or R( I ) > '~' then R( I ) := '?'; end if;
    end loop;
    if R'LENGTH > 40 then return '"' & R( 1 .. 40 ) & """..."; end if;
    return '"' & R & '"';
  end LISIBLE;

  function  HASARD ( N :POSITIVE ) return NATURAL is							--| 0 .. N - 1 (LEHMER, METHODE DE SCHRAGE)
  begin
    GERME := 16807 * ( GERME mod 127773 ) - 2836 * ( GERME / 127773 );
    if GERME <= 0 then GERME := GERME + 2147483647; end if;
    return NATURAL( GERME mod LONG( N ) );
  end HASARD;

  function  LONG_AU_HASARD return LONG is								--| LES 32 BITS AU HASARD ; UNE FOIS SUR QUATRE, UNE
    BORDS			: constant array ( 0 .. 15 ) of LONG := ( 0, 1, -1, 2, 65535, 65536, -65536, 32767, 32768, -32768, 16#7FFF_FFFF#,	--| VALEUR AU BORD
      -16#7FFF_FFFF#, LONG'FIRST, 16#4000_0000#, -16#4000_0000#, 16#00FF_00FF# );
  begin
    if HASARD( 4 ) = 0 then return BORDS( HASARD( 16 ) ); end if;
    return LONG( LONG_LONG( HASARD( 65536 ) ) * 65536 + LONG_LONG( HASARD( 65536 ) ) - DEUX_31 );
  end LONG_AU_HASARD;

  function  SHORT_AU_HASARD return SHORT is
    BORDS			: constant array ( 0 .. 11 ) of SHORT := ( 0, 1, -1, 2, 3, 7, 255, 256, 32767, -32767, SHORT'FIRST, 100 );
  begin
    if HASARD( 4 ) = 0 then return BORDS( HASARD( 12 ) ); end if;
    return SHORT( HASARD( 65536 ) - 32768 );
  end SHORT_AU_HASARD;

  procedure SCENE ( N :POSITIVE; TITRE :STRING ) is
  begin
    if ECHECS_SCENE > 0 then DIT( "  " & IMG( ECHECS_SCENE ) & " ECHEC(S)" ); end if;
    ECHECS_SCENE := 0;
    DIT( "SCENE" & POSITIVE'IMAGE( N ) & " " & TITRE );
  end SCENE;

  function  NON_SIGNE ( X :LONG ) return LONG_LONG is							--| LES 32 BITS DE X LUS SANS SIGNE
  begin
    return LONG_LONG( X ) mod DEUX_32;
  end NON_SIGNE;

  function  SIGNE_32 ( U :LONG_LONG ) return LONG is							--| LES 32 BITS DE POIDS FAIBLE DE U, LUS AVEC SIGNE
    V			: constant LONG_LONG	:= U mod DEUX_32;
  begin
    if V >= DEUX_31 then return LONG( V - DEUX_32 ); end if;
    return LONG( V );
  end SIGNE_32;

  function  SIGNE_16 ( U :LONG_LONG ) return SHORT is							--| LES 16 BITS DE POIDS FAIBLE DE U, LUS AVEC SIGNE
    V			: constant LONG_LONG	:= U mod 65536;
  begin
    if V >= 32768 then return SHORT( V - 65536 ); end if;
    return SHORT( V );
  end SIGNE_16;

--______________________________________________________________________________________________________________________
--  LA ZONE SERREE (COMME BANC_DIALOGUES)

  function  GAGNE_DE_LA_PLACE ( NEED :SBYTES ) return SBYTES is						--| LA PLACE MANQUE : LE COUSSIN EST RENDU, ET LE
    H, BLOQUEUR		: MEMORY.HDL;								--| BLOC VISE EST DEPLACE
    T			: SBYTES;
    A			: ADDRESS;
  begin
    if COUSSIN = null then return 0; end if;
    DISPOS_HANDLE( COUSSIN );
    GAINS := GAINS + 1;
    if CIBLE /= null and then CIBLE /= GZ_SAVE_HND then							--| AGRANDI, LE BLOC N'A PLUS LA PLACE DE RESTER
      H := CIBLE; CIBLE := null;									--| OU IL EST ; IL REPREND ENSUITE SA TAILLE
      T := GET_HANDLE_SIZE( H );
      A := H.all;
      BLOQUEUR := NEW_HANDLE( 64 );									--| UN BLOC DERRIERE LUI, S'IL EST LE DERNIER
      SET_HANDLE_SIZE( H, LONG( T ) * 8 + 8192 );
      SET_HANDLE_SIZE( H, LONG( T ) * 8 );
      DISPOS_HANDLE( BLOQUEUR );
      if H.all /= A then
        DEPLACES := DEPLACES + 1;
        if abs DIFF_ADDRESS( H.all, A ) >= INT( T ) then							--| L'ANCIENNE PLACE DU BLOC, LIBRE, EST ECRASEE : CE QUI Y
          declare											--| LIRAIT ENCORE NE RETROUVE PAS SES DONNEES (SANS CELA
            ICI		        : constant ADDRESS	        := A;					--| ELLES Y RESTENT LE PLUS SOUVENT, ET L'ERREUR NE SE VOIT PAS)
            ANCIEN		        : UBYTE_ARRAY( 1 .. NATURAL( T ) );
            for ANCIEN use at ICI;
          begin
            ANCIEN := ( others => 16#EE# );
          end;
        end if;
      end if;
    end if;
    return 1;
  end GAGNE_DE_LA_PLACE;

  procedure CALIBRE is
    N			: LONG;
    H			: MEMORY.HDL;
    L1			: SBYTES;
  begin
    for K in 0 .. 6 loop
      MAX_MEM( N );
      begin
        H := NEW_HANDLE( N - LONG( K ) * 128 );
        L1 := FREE_MEM;
        DISPOS_HANDLE( H );
        if L1 > 0 then
          RESTE_ARME := LONG( K ) * 128;
          return;
        end if;
      exception
        when others => null;
      end;
    end loop;
    RESTE_ARME := 1024;
  end CALIBRE;

  procedure ARME ( H :MEMORY.HDL ) is									--| LA ZONE EST REMPLIE PAR UN COUSSIN : LA
    N			: LONG;									--| PREMIERE ALLOCATION QUI N'Y TIENT PAS APPELLE
  begin												--| GAGNE_DE_LA_PLACE, QUI DEPLACE LE BLOC DE H
    if COUSSIN /= null then DISPOS_HANDLE( COUSSIN ); end if;
    CIBLE := null;
    if H = null then return; end if;
    MAX_MEM( N );
    COUSSIN := NEW_HANDLE( N - RESTE_ARME );
    CIBLE := H;
    ARMEMENTS := ARMEMENTS + 1;
  end ARME;

  procedure DESARME is
  begin
    CIBLE := null;
    if COUSSIN /= null then DISPOS_HANDLE( COUSSIN ); end if;
  end DESARME;

--______________________________________________________________________________________________________________________
--  SCENE 1 : LA VIRGULE FIXE

  function  SATURE ( MAGNITUDE :LONG_LONG; NEGATIF :BOOLEAN ) return LONG is					--| LE RESULTAT BORNE : 16#7FFFFFFF#, OU -2**31
  begin
    if NEGATIF then
      if MAGNITUDE >= DEUX_31 then return LONG'FIRST; end if;
      return LONG( -MAGNITUDE );
    end if;
    if MAGNITUDE >= DEUX_31 then return LONG'LAST; end if;
    return LONG( MAGNITUDE );
  end SATURE;

  function  RATIO_MODELE ( N, D :SHORT ) return LONG is							--| N / D ARRONDI AU PLUS PRES, LA DEMIE ELOIGNEE DE
    A			: constant LONG_LONG	:= abs LONG_LONG( N );				--| ZERO ; D NUL : LE PLUS GRAND FIXE, DU SIGNE DE N
    B			: constant LONG_LONG	:= abs LONG_LONG( D );
  begin
    if D = 0 then
      if N < 0 then return -LONG'LAST; end if;
      return LONG'LAST;
    end if;
    return SATURE( ( 2 * A * UN_FIXE + B ) / ( 2 * B ), ( N < 0 ) /= ( D < 0 ) );
  end RATIO_MODELE;

  function  PRODUIT_MODELE ( A, B :LONG ) return LONG is							--| A * B / 65536 ARRONDI AU PLUS PRES, LA DEMIE
    P			: constant LONG_LONG	:= LONG_LONG( A ) * LONG_LONG( B );			--| ELOIGNEE DE ZERO, BORNE
  begin
    return SATURE( ( abs P + UN_FIXE / 2 ) / UN_FIXE, P < 0 );
  end PRODUIT_MODELE;

  function  ARRONDI_MODELE ( X :LONG ) return SHORT is							--| L'ENTIER LE PLUS PROCHE, LA DEMIE VERS LE HAUT
    Y			: constant LONG_LONG	:= LONG_LONG( X ) + UN_FIXE / 2;			--| (4,5 DONNE 5 ET -3,5 DONNE -3), BORNE A 32767
    Q			: LONG_LONG;
  begin
    if Y >= 0 then Q := Y / UN_FIXE; else Q := -( ( -Y + UN_FIXE - 1 ) / UN_FIXE ); end if;
    if Q > 32767 then Q := 32767; end if;
    return SHORT( Q );
  end ARRONDI_MODELE;

  procedure ESSAIE_RATIO ( N, D :SHORT ) is
    R			: FIXED;
  begin
    R := FIX_RATIO( N, D );
    VERIFIE( LONG( R ) = RATIO_MODELE( N, D ), "FIX_RATIO(" & IMG( N ) & "," & IMG( D ) & ") REND " & IMG( LONG( R ) ) & ", ATTENDU "
      & IMG( RATIO_MODELE( N, D ) ) );
  exception
    when others => ECHEC( "FIX_RATIO(" & IMG( N ) & "," & IMG( D ) & ") LEVE UNE EXCEPTION, ATTENDU " & IMG( RATIO_MODELE( N, D ) ) );
  end ESSAIE_RATIO;

  procedure ESSAIE_PRODUIT ( A, B :LONG ) is
    R			: FIXED;
  begin
    R := FIX_MUL( FIXED( A ), FIXED( B ) );
    VERIFIE( LONG( R ) = PRODUIT_MODELE( A, B ), "FIX_MUL(" & IMG( A ) & "," & IMG( B ) & ") REND " & IMG( LONG( R ) ) & ", ATTENDU "
      & IMG( PRODUIT_MODELE( A, B ) ) );
  exception
    when others => ECHEC( "FIX_MUL(" & IMG( A ) & "," & IMG( B ) & ") LEVE UNE EXCEPTION, ATTENDU " & IMG( PRODUIT_MODELE( A, B ) ) );
  end ESSAIE_PRODUIT;

  procedure ESSAIE_ARRONDI ( X :LONG ) is
    R			: SHORT;
  begin
    R := FIX_ROUND( FIXED( X ) );
    VERIFIE( R = ARRONDI_MODELE( X ), "FIX_ROUND(" & IMG( X ) & ") REND " & IMG( R ) & ", ATTENDU " & IMG( ARRONDI_MODELE( X ) ) );
  exception
    when others => ECHEC( "FIX_ROUND(" & IMG( X ) & ") LEVE UNE EXCEPTION, ATTENDU " & IMG( ARRONDI_MODELE( X ) ) );
  end ESSAIE_ARRONDI;

  procedure VIRGULE_FIXE is
    BORDS			: constant array ( 1 .. 16 ) of SHORT := ( SHORT'FIRST, -32767, -256, -7, -3, -2, -1, 0, 1, 2, 3, 7, 255, 256, 32766,
      32767 );
    DEMI			: constant LONG		:= UN_FIXE / 2;
  begin
    SCENE( 1, "LA VIRGULE FIXE" );
    VERIFIE( RATIO_MODELE( 1, 2 ) = 32768 and RATIO_MODELE( 2, 3 ) = 43691 and RATIO_MODELE( -2, 3 ) = -43691		--| LE MODELE D'ABORD
      and RATIO_MODELE( SHORT'FIRST, 1 ) = LONG'FIRST and RATIO_MODELE( SHORT'FIRST, -1 ) = LONG'LAST
      and RATIO_MODELE( 0, 0 ) = LONG'LAST and RATIO_MODELE( -5, 0 ) = -LONG'LAST, "LE MODELE DE FIX_RATIO EST FAUX" );
    VERIFIE( PRODUIT_MODELE( 3 * DEMI, 2 * UN_FIXE ) = 3 * UN_FIXE and PRODUIT_MODELE( 3, DEMI ) = 2 and PRODUIT_MODELE( -3, DEMI ) = -2
      and PRODUIT_MODELE( 30000 * UN_FIXE, 2 * UN_FIXE ) = LONG'LAST and PRODUIT_MODELE( -30000 * UN_FIXE, 2 * UN_FIXE ) = LONG'FIRST
      and PRODUIT_MODELE( LONG'FIRST, LONG'FIRST ) = LONG'LAST and PRODUIT_MODELE( LONG'FIRST, UN_FIXE ) = LONG'FIRST,
      "LE MODELE DE FIX_MUL EST FAUX" );
    VERIFIE( ARRONDI_MODELE( DEMI ) = 1 and ARRONDI_MODELE( 3 * DEMI ) = 2 and ARRONDI_MODELE( -DEMI ) = 0 and ARRONDI_MODELE( -3 * DEMI ) = -1
      and ARRONDI_MODELE( -7 * DEMI ) = -3 and ARRONDI_MODELE( 9 * DEMI ) = 5 and ARRONDI_MODELE( DEMI - 1 ) = 0
      and ARRONDI_MODELE( -DEMI - 1 ) = -1 and ARRONDI_MODELE( LONG'LAST ) = 32767 and ARRONDI_MODELE( LONG'FIRST ) = SHORT'FIRST,
      "LE MODELE DE FIX_ROUND EST FAUX" );
    for I in BORDS'RANGE loop
      for J in BORDS'RANGE loop
        ESSAIE_RATIO( BORDS( I ), BORDS( J ) );
      end loop;
    end loop;
    for N in SHORT range -40 .. 40 loop									--| LES PETITES FRACTIONS : L'ARRONDI DU DERNIER
      for D in SHORT range -12 .. 12 loop								--| CHIFFRE
        ESSAIE_RATIO( N, D );
      end loop;
    end loop;
    for K in 1 .. 4 * NB_OPS loop
      ESSAIE_RATIO( SHORT_AU_HASARD, SHORT_AU_HASARD );
    end loop;
    ESSAIE_PRODUIT( 3 * DEMI, 2 * UN_FIXE ); ESSAIE_PRODUIT( 3, DEMI ); ESSAIE_PRODUIT( -3, DEMI ); ESSAIE_PRODUIT( 1, DEMI );
    ESSAIE_PRODUIT( -1, DEMI ); ESSAIE_PRODUIT( 1, DEMI - 1 ); ESSAIE_PRODUIT( UN_FIXE, UN_FIXE ); ESSAIE_PRODUIT( -UN_FIXE, UN_FIXE );
    ESSAIE_PRODUIT( 100 * UN_FIXE, 100 * UN_FIXE ); ESSAIE_PRODUIT( 181 * UN_FIXE, 181 * UN_FIXE ); ESSAIE_PRODUIT( 182 * UN_FIXE, 182 * UN_FIXE );
    ESSAIE_PRODUIT( 30000 * UN_FIXE, 2 * UN_FIXE ); ESSAIE_PRODUIT( -30000 * UN_FIXE, 2 * UN_FIXE ); ESSAIE_PRODUIT( LONG'FIRST, LONG'FIRST );
    ESSAIE_PRODUIT( LONG'FIRST, UN_FIXE ); ESSAIE_PRODUIT( LONG'FIRST, -UN_FIXE ); ESSAIE_PRODUIT( LONG'LAST, LONG'LAST );
    ESSAIE_PRODUIT( LONG'FIRST, 1 ); ESSAIE_PRODUIT( LONG'FIRST, 0 ); ESSAIE_PRODUIT( 0, 0 ); ESSAIE_PRODUIT( 12345678, 87654 );
    for K in 1 .. 4 * NB_OPS loop
      ESSAIE_PRODUIT( LONG_AU_HASARD, LONG_AU_HASARD );
      ESSAIE_PRODUIT( LONG( HASARD( 4000000 ) ) - 2000000, LONG( HASARD( 4000000 ) ) - 2000000 );			--| DES OPERANDES ORDINAIRES
    end loop;
    for K in LONG range -6 .. 6 loop									--| AUTOUR DES DEMIES
      ESSAIE_ARRONDI( K * DEMI - 1 ); ESSAIE_ARRONDI( K * DEMI ); ESSAIE_ARRONDI( K * DEMI + 1 );
    end loop;
    ESSAIE_ARRONDI( LONG'LAST ); ESSAIE_ARRONDI( LONG'LAST - DEMI ); ESSAIE_ARRONDI( LONG'LAST - DEMI + 1 ); ESSAIE_ARRONDI( LONG'FIRST );
    ESSAIE_ARRONDI( LONG'FIRST + DEMI ); ESSAIE_ARRONDI( LONG'FIRST + DEMI - 1 ); ESSAIE_ARRONDI( 32767 * UN_FIXE );
    for K in 1 .. 4 * NB_OPS loop
      ESSAIE_ARRONDI( LONG_AU_HASARD );
    end loop;
  end VIRGULE_FIXE;

--______________________________________________________________________________________________________________________
--  SCENE 2 : LES BITS ET LES ENTIERS LONGS

  package D_BITS is
    NB_OCTETS		: constant		:= 48;
    type OCTETS  is array ( INTEGER range 0 .. NB_OCTETS + 1 ) of UBYTE;					--| UN OCTET DE GARDE DE CHAQUE COTE
    pragma PACK( OCTETS );
    VRAIS, VOULUS		: OCTETS;
  end D_BITS;
  use D_BITS;

  function  BIT_MODELE ( N :LONG ) return BOOLEAN is							--| LE BIT N mod 8 (0 : POIDS FAIBLE) DE L'OCTET N / 8
  begin
    return ( VOULUS( 1 + INTEGER( N / 8 ) ) / 2 ** INTEGER( N mod 8 ) ) mod 2 = 1;
  end BIT_MODELE;

  procedure POSE_MODELE ( N :LONG; V :BOOLEAN ) is
    P			: constant UBYTE		:= 2 ** INTEGER( N mod 8 );
    I			: constant INTEGER		:= 1 + INTEGER( N / 8 );
  begin
    if BIT_MODELE( N ) and not V then VOULUS( I ) := VOULUS( I ) - P; end if;
    if V and not BIT_MODELE( N ) then VOULUS( I ) := VOULUS( I ) + P; end if;
  end POSE_MODELE;

  function  BASE_BITS return PTR is
  begin
    return VRAIS( 1 )'ADDRESS;
  end BASE_BITS;

  procedure COMPARE_BITS ( OU :STRING ) is
    DIT_UN		: BOOLEAN			:= FALSE;
    B			: BOOLEAN;
  begin
    for I in OCTETS'RANGE loop
      if VRAIS( I ) /= VOULUS( I ) and not DIT_UN then
        ECHEC( OU & " : L'OCTET" & INTEGER'IMAGE( I - 1 ) & " VAUT" & UBYTE'IMAGE( VRAIS( I ) ) & ", ATTENDU" & UBYTE'IMAGE( VOULUS( I ) ) );
        DIT_UN := TRUE;
      end if;
    end loop;
    VRAIS := VOULUS;
    for N in LONG range 0 .. NB_OCTETS * 8 - 1 loop
      begin
        B := BIT_TST( BASE_BITS, N );
        if B /= BIT_MODELE( N ) and not DIT_UN then
          ECHEC( OU & " : BIT_TST DU BIT " & IMG( N ) & " REND " & BOOLEAN'IMAGE( B ) );
          DIT_UN := TRUE;
        end if;
      exception
        when others =>
          if not DIT_UN then ECHEC( OU & " : BIT_TST DU BIT " & IMG( N ) & " LEVE UNE EXCEPTION" ); end if;
          DIT_UN := TRUE;
      end;
    end loop;
  end COMPARE_BITS;

  function  LOGIQUE_MODELE ( A, B :LONG; QUOI :CHARACTER ) return LONG is					--| BIT A BIT : '&' ET, '|' OU, '^' OU EXCLUSIF, '~' NON (DE A)
    UA			: LONG_LONG		:= NON_SIGNE( A );
    UB			: LONG_LONG		:= NON_SIGNE( B );
    R, P			: LONG_LONG		:= 0;
    X, Y, Z		: BOOLEAN;
  begin
    P := 1;
    for K in 0 .. 31 loop
      X := UA mod 2 = 1; Y := UB mod 2 = 1;
      case QUOI is
        when '&' => Z := X and Y;
        when '|' => Z := X or Y;
        when '^' => Z := X /= Y;
        when others => Z := not X;
      end case;
      if Z then R := R + P; end if;
      P := P * 2; UA := UA / 2; UB := UB / 2;
    end loop;
    return SIGNE_32( R );
  end LOGIQUE_MODELE;

  function  DECALAGE_MODELE ( V :LONG; COMPTE :SHORT ) return LONG is						--| A GAUCHE SI LE COMPTE EST POSITIF, A DROITE
    N			: constant INTEGER		:= ( abs INTEGER( COMPTE ) ) mod 32;			--| SINON, DE abs COMPTE mod 32 POSITIONS ; DES ZEROS
    U			: constant LONG_LONG	:= NON_SIGNE( V );					--| ENTRENT
  begin
    if COMPTE >= 0 then return SIGNE_32( U * 2 ** N ); end if;
    return SIGNE_32( U / 2 ** N );
  end DECALAGE_MODELE;

  procedure ESSAIE_LOGIQUE ( A, B :LONG ) is
    procedure UNE ( NOM :STRING; R, VOULU :LONG ) is
    begin
      VERIFIE( R = VOULU, NOM & "(" & IMG( A ) & "," & IMG( B ) & ") REND " & IMG( R ) & ", ATTENDU " & IMG( VOULU ) );
    end UNE;
  begin
    UNE( "BIT_AND", BIT_AND( A, B ), LOGIQUE_MODELE( A, B, '&' ) );
    UNE( "BIT_OR", BIT_OR( A, B ), LOGIQUE_MODELE( A, B, '|' ) );
    UNE( "BIT_XOR", BIT_XOR( A, B ), LOGIQUE_MODELE( A, B, '^' ) );
    UNE( "BIT_NOT", BIT_NOT( A ), LOGIQUE_MODELE( A, B, '~' ) );
    UNE( "HI_WORD", LONG( HI_WORD( A ) ), LONG( SIGNE_16( NON_SIGNE( A ) / 65536 ) ) );
    UNE( "LO_WORD", LONG( LO_WORD( A ) ), LONG( SIGNE_16( NON_SIGNE( A ) ) ) );
  exception
    when others => ECHEC( "UNE OPERATION LOGIQUE SUR " & IMG( A ) & " ET " & IMG( B ) & " LEVE UNE EXCEPTION" );
  end ESSAIE_LOGIQUE;

  procedure ESSAIE_DECALAGE ( V :LONG; COMPTE :SHORT ) is
    R			: LONG;
  begin
    R := BIT_SHIFT( V, COMPTE );
    VERIFIE( R = DECALAGE_MODELE( V, COMPTE ), "BIT_SHIFT(" & IMG( V ) & "," & IMG( COMPTE ) & ") REND " & IMG( R ) & ", ATTENDU "
      & IMG( DECALAGE_MODELE( V, COMPTE ) ) );
  exception
    when others => ECHEC( "BIT_SHIFT(" & IMG( V ) & "," & IMG( COMPTE ) & ") LEVE UNE EXCEPTION" );
  end ESSAIE_DECALAGE;

  procedure ESSAIE_LONG_MUL ( A, B :LONG ) is
    P			: constant LONG_LONG	:= LONG_LONG( A ) * LONG_LONG( B );
    BAS			: constant LONG_LONG	:= P mod DEUX_32;					--| LA MOITIE BASSE, SANS SIGNE
    HAUT			: constant LONG_LONG	:= ( P - BAS ) / DEUX_32;				--| LA MOITIE HAUTE, AVEC LE SIGNE DU PRODUIT
    D			: INT_64_BIT		:= ( HI_LONG => 12345, LO_LONG => 54321 );
  begin
    LONG_MUL( A, B, D );
    VERIFIE( D.HI_LONG = LONG( HAUT ) and D.LO_LONG = SIGNE_32( BAS ), "LONG_MUL(" & IMG( A ) & "," & IMG( B ) & ") REND (" & IMG( D.HI_LONG )
      & "," & IMG( D.LO_LONG ) & "), ATTENDU (" & IMG( HAUT ) & "," & IMG( SIGNE_32( BAS ) ) & ")" );
  exception
    when others => ECHEC( "LONG_MUL(" & IMG( A ) & "," & IMG( B ) & ") LEVE UNE EXCEPTION" );
  end ESSAIE_LONG_MUL;

  procedure ESSAIE_DELTA ( A, B :POINT ) is
    VOULU			: constant LONG		:= SIGNE_32( ( ( LONG_LONG( A.V ) - LONG_LONG( B.V ) ) mod 65536 ) * 65536	--| V EN POIDS FORT, H EN POIDS FAIBLE,
      + ( LONG_LONG( A.H ) - LONG_LONG( B.H ) ) mod 65536 );						--| CHACUN MODULO 65536
    R			: LONG;
  begin
    R := DELTA_POINT( A, B );
    VERIFIE( R = VOULU, "DELTA_POINT((" & IMG( A.H ) & "," & IMG( A.V ) & "),(" & IMG( B.H ) & "," & IMG( B.V ) & ")) REND " & IMG( R )
      & ", ATTENDU " & IMG( VOULU ) );
  exception
    when others => ECHEC( "DELTA_POINT((" & IMG( A.H ) & "," & IMG( A.V ) & "),(" & IMG( B.H ) & "," & IMG( B.V ) & ")) LEVE UNE EXCEPTION" );
  end ESSAIE_DELTA;

  procedure BITS is
    N			: LONG;
    X			: LONG;
    QUATRE		: array ( 0 .. 3 ) of UBYTE	:= ( 1, 0, 0, 16#80# );
  begin
    SCENE( 2, "LES BITS ET LES ENTIERS LONGS" );
    for I in OCTETS'RANGE loop VOULUS( I ) := UBYTE( ( I * 37 + 11 ) mod 256 ); end loop;
    VRAIS := VOULUS;
    COMPARE_BITS( "AU DEPART" );
    begin												--| LA NUMEROTATION DE TAHX : LE BIT 0 EST LE BIT DE
      VERIFIE( BIT_TST( QUATRE( 0 )'ADDRESS, 0 ) and not BIT_TST( QUATRE( 0 )'ADDRESS, 7 ) and not BIT_TST( QUATRE( 0 )'ADDRESS, 8 )	--| POIDS FAIBLE DU PREMIER OCTET
        and BIT_TST( QUATRE( 0 )'ADDRESS, 31 ) and not BIT_TST( QUATRE( 0 )'ADDRESS, 24 ),
        "BIT_TST NE NUMEROTE PAS LES BITS A PARTIR DU POIDS FAIBLE DU PREMIER OCTET" );
      X := 16#0000_0102#;										--| LE BIT N D'UN ENTIER RANGE POIDS FAIBLE D'ABORD
      VERIFIE( BIT_TST( X'ADDRESS, 1 ) and BIT_TST( X'ADDRESS, 8 ) and not BIT_TST( X'ADDRESS, 0 ) and not BIT_TST( X'ADDRESS, 9 ),
        "BIT_TST SUR UN ENTIER LONG : LE BIT N N'EST PAS CELUI DE POIDS 2**N" );
      BIT_SET( X'ADDRESS, 31 ); BIT_CLR( X'ADDRESS, 1 ); BIT_SET( X'ADDRESS, 4 );
      VERIFIE( X = SIGNE_32( DEUX_31 + 16#0110# ), "BIT_SET ET BIT_CLR SUR UN ENTIER LONG : IL VAUT " & IMG( X ) );
    exception
      when others => ECHEC( "BIT_TST, BIT_SET OU BIT_CLR LEVE UNE EXCEPTION" );
    end;
    for K in 1 .. 2 * NB_OPS loop
      N := LONG( HASARD( NB_OCTETS * 8 ) );
      begin
        if HASARD( 2 ) = 0 then
          BIT_SET( BASE_BITS, N ); POSE_MODELE( N, TRUE );
          COMPARE_BITS( "BIT_SET DU BIT " & IMG( N ) );
        else
          BIT_CLR( BASE_BITS, N ); POSE_MODELE( N, FALSE );
          COMPARE_BITS( "BIT_CLR DU BIT " & IMG( N ) );
        end if;
      exception
        when others => ECHEC( "BIT_SET OU BIT_CLR DU BIT " & IMG( N ) & " LEVE UNE EXCEPTION" ); VRAIS := VOULUS;
      end;
    end loop;
    for I in INTEGER range 0 .. NB_OCTETS * 8 - 1 loop							--| TOUS LES BITS, UN A UN
      begin
        BIT_SET( BASE_BITS, LONG( I ) ); POSE_MODELE( LONG( I ), TRUE );
      exception
        when others => null;
      end;
    end loop;
    COMPARE_BITS( "TOUS LES BITS MIS" );
    for I in INTEGER range 0 .. NB_OCTETS * 8 - 1 loop
      begin
        BIT_CLR( BASE_BITS, LONG( I ) ); POSE_MODELE( LONG( I ), FALSE );
      exception
        when others => null;
      end;
    end loop;
    COMPARE_BITS( "TOUS LES BITS OTES" );
    begin												--| UN NUMERO NEGATIF : RIEN, ET BIT_TST REND FAUX (L'OCTET
      VRAIS( 0 ) := 0; VOULUS( 0 ) := 0;								--| DE GARDE ET LE PREMIER OCTET, A ZERO, NE CHANGENT PAS)
      BIT_SET( BASE_BITS, -1 ); BIT_SET( BASE_BITS, -8 ); BIT_SET( BASE_BITS, -3 );
      COMPARE_BITS( "BIT_SET D'UN NUMERO DE BIT NEGATIF" );
      VRAIS( 0 ) := 255; VOULUS( 0 ) := 255; VRAIS( 1 ) := 255; VOULUS( 1 ) := 255;
      BIT_CLR( BASE_BITS, -1 ); BIT_CLR( BASE_BITS, -8 ); BIT_CLR( BASE_BITS, -3 );
      VERIFIE( not BIT_TST( BASE_BITS, -1 ) and not BIT_TST( BASE_BITS, -8 ) and not BIT_TST( BASE_BITS, LONG'FIRST ),
        "BIT_TST D'UN NUMERO DE BIT NEGATIF REND VRAI" );
      COMPARE_BITS( "BIT_CLR D'UN NUMERO DE BIT NEGATIF" );
    exception
      when others => ECHEC( "UN NUMERO DE BIT NEGATIF LEVE UNE EXCEPTION" ); VRAIS := VOULUS;
    end;
    VERIFIE( LOGIQUE_MODELE( 16#0F0F#, 16#00FF#, '&' ) = 16#000F# and LOGIQUE_MODELE( 16#0F0F#, 16#00FF#, '|' ) = 16#0FFF#	--| LE MODELE D'ABORD
      and LOGIQUE_MODELE( 16#0F0F#, 16#00FF#, '^' ) = 16#0FF0# and LOGIQUE_MODELE( 0, 0, '~' ) = -1 and LOGIQUE_MODELE( -1, 0, '~' ) = 0
      and LOGIQUE_MODELE( LONG'FIRST, -1, '&' ) = LONG'FIRST, "LE MODELE DES OPERATIONS LOGIQUES EST FAUX" );
    VERIFIE( DECALAGE_MODELE( 1, 31 ) = LONG'FIRST and DECALAGE_MODELE( -1, -31 ) = 1 and DECALAGE_MODELE( 3, 1 ) = 6
      and DECALAGE_MODELE( -1, -1 ) = LONG'LAST and DECALAGE_MODELE( 5, 32 ) = 5 and DECALAGE_MODELE( 5, 33 ) = 10
      and DECALAGE_MODELE( 8, -35 ) = 1 and DECALAGE_MODELE( 1, SHORT'FIRST ) = 1, "LE MODELE DE BIT_SHIFT EST FAUX" );
    ESSAIE_LOGIQUE( 16#0F0F#, 16#00FF# ); ESSAIE_LOGIQUE( 0, 0 ); ESSAIE_LOGIQUE( -1, 0 ); ESSAIE_LOGIQUE( LONG'FIRST, -1 );
    ESSAIE_LOGIQUE( 16#1234_5678#, LONG'LAST ); ESSAIE_LOGIQUE( 16#0001_FFFF#, 16#7FFF_8000# ); ESSAIE_LOGIQUE( -65536, 65535 );
    for K in 1 .. 2 * NB_OPS loop
      ESSAIE_LOGIQUE( LONG_AU_HASARD, LONG_AU_HASARD );
    end loop;
    for C in SHORT range -70 .. 70 loop
      ESSAIE_DECALAGE( 1, C ); ESSAIE_DECALAGE( -1, C ); ESSAIE_DECALAGE( LONG'FIRST, C ); ESSAIE_DECALAGE( 16#1234_5678#, C );
      ESSAIE_DECALAGE( LONG_AU_HASARD, C );
    end loop;
    ESSAIE_DECALAGE( -1, SHORT'FIRST ); ESSAIE_DECALAGE( -1, SHORT'LAST ); ESSAIE_DECALAGE( 12345, -32767 ); ESSAIE_DECALAGE( 0, 17 );
    ESSAIE_LONG_MUL( 0, 0 ); ESSAIE_LONG_MUL( 1, 1 ); ESSAIE_LONG_MUL( -1, 1 ); ESSAIE_LONG_MUL( -1, -1 ); ESSAIE_LONG_MUL( 65536, 65536 );
    ESSAIE_LONG_MUL( LONG'FIRST, LONG'FIRST ); ESSAIE_LONG_MUL( LONG'FIRST, LONG'LAST ); ESSAIE_LONG_MUL( LONG'LAST, LONG'LAST );
    ESSAIE_LONG_MUL( LONG'FIRST, -1 ); ESSAIE_LONG_MUL( 100000, 100000 ); ESSAIE_LONG_MUL( -100000, 100000 ); ESSAIE_LONG_MUL( 46341, 46341 );
    for K in 1 .. 2 * NB_OPS loop
      ESSAIE_LONG_MUL( LONG_AU_HASARD, LONG_AU_HASARD );
    end loop;
    ESSAIE_DELTA( ( H => 5, V => 7 ), ( H => 2, V => 3 ) ); ESSAIE_DELTA( ( H => 2, V => 3 ), ( H => 5, V => 7 ) );
    ESSAIE_DELTA( ( H => 0, V => 0 ), ( H => 0, V => 0 ) ); ESSAIE_DELTA( ( H => 32767, V => SHORT'FIRST ), ( H => SHORT'FIRST, V => 32767 ) );
    ESSAIE_DELTA( ( H => -1, V => 0 ), ( H => 0, V => 0 ) ); ESSAIE_DELTA( ( H => 0, V => -1 ), ( H => 0, V => 0 ) );
    for K in 1 .. NB_OPS loop
      ESSAIE_DELTA( ( H => SHORT_AU_HASARD, V => SHORT_AU_HASARD ), ( H => SHORT_AU_HASARD, V => SHORT_AU_HASARD ) );
    end loop;
  end BITS;

--______________________________________________________________________________________________________________________
--  LES RESSOURCES DU BANC

  package D_RESSOURCES is
    LISTE_BANC		: constant SHORT		:= 2000;						--| STR# : CINQ CHAINES (LA DEUXIEME VIDE, LA QUATRIEME DE 255)
    LISTE_COUPEE		: constant SHORT		:= 2001;						--| STR# DONT LA DERNIERE CHAINE ANNONCE PLUS QU'IL N'Y A
    CHAINE_BANC		: constant SHORT		:= 2002;						--| STR
    MOTIFS_BANC		: constant SHORT		:= 2003;						--| PAT# DE TROIS MOTIFS
    ICONE_BANC		: constant SHORT		:= 2004;						--| ICON
    ABSENTE		: constant SHORT		:= 2999;						--| AUCUNE RESSOURCE DE CE NUMERO
    TEXTE_SEUL		: constant STRING		:= "Une chaine seule";
    subtype TROIS_MOTIFS  is PAT_LIST( 3 );
    MOTIFS_VOULUS		: TROIS_MOTIFS;
    ICONE_VOULUE		: ICON;
    H_ICONE		: ICON_HDL;
  end D_RESSOURCES;
  use D_RESSOURCES;

  function  LONGUE ( N :NATURAL ) return STRING is							--| N CARACTERES QUI NE SE REPETENT PAS DE PRES
    R			: STRING( 1 .. N );
  begin
    for I in R'RANGE loop R( I ) := CHARACTER'VAL( 33 + ( I * 7 + I / 13 ) mod 90 ); end loop;
    return R;
  end LONGUE;

  function  CHAINE_VOULUE ( I :INTEGER ) return STRING is							--| LA CHAINE I DE LA LISTE DU BANC
  begin
    case I is
      when 1 => return "Un";
      when 2 => return "";
      when 3 => return "Trois, plus longue";
      when 4 => return LONGUE( 255 );
      when 5 => return "Fin";
      when others => return "";
    end case;
  end CHAINE_VOULUE;

  function  LISTE_DE ( S :STRING ) return STRING_HDL is							--| UN BLOC DE CHAINES DONT LE CONTENU EST S
    H			: constant STRING_HDL	:= STRS.NEW_HANDLE( S'LENGTH );
  begin
    H.all.all.E := S'LENGTH;
    H.all.all.T( 1 .. S'LENGTH ) := STRS.TABLE_ELEMENTS( S );
    return H;
  end LISTE_DE;

  function  PREFIXEE ( S :STRING ) return STRING is							--| LA CHAINE PRECEDEE DE SA LONGUEUR
  begin
    return CHARACTER'VAL( S'LENGTH ) & S;
  end PREFIXEE;

  procedure PREPARE_RESSOURCES is									--| DANS UN FICHIER DE RESSOURCES CREE SUR LE VOLUME
    use FILES, RESOURCES;
    VOL			: VOLUME;
    RACINE		: FOLDER;
    HM			: MEMORY.HDL;
  begin
    VOL := MOUNT( FLOPPY_DRVR.FLOPPY_A );
    RACINE := ROOT_FOLDER( VOL );
    CREATE_RES_FILE( "BANC_OUTILS", RACINE );
    OPEN_RES_FILE( FICHIER_RES, "BANC_OUTILS", RACINE );
    ADD_RESOURCE( EN_POIGNEE( LISTE_DE( PREFIXEE( CHAINE_VOULUE( 1 ) ) & PREFIXEE( CHAINE_VOULUE( 2 ) ) & PREFIXEE( CHAINE_VOULUE( 3 ) )
      & PREFIXEE( CHAINE_VOULUE( 4 ) ) & PREFIXEE( CHAINE_VOULUE( 5 ) ) ) ), ( 'S', 'T', 'R', '#' ), LISTE_BANC, "" );
    ADD_RESOURCE( EN_POIGNEE( LISTE_DE( PREFIXEE( "ab" ) & CHARACTER'VAL( 10 ) & "cdef" ) ), ( 'S', 'T', 'R', '#' ), LISTE_COUPEE, "" );
    ADD_RESOURCE( EN_POIGNEE( LISTE_DE( TEXTE_SEUL ) ), ( 'S', 'T', 'R', ' ' ), CHAINE_BANC, "" );
    for K in SHORT range 1 .. 3 loop
      for V in SHORT range 0 .. 7 loop
        for H in SHORT range 0 .. 7 loop
          MOTIFS_VOULUS.PATS( K )( V, H ) := ( V * K + H ) mod ( K + 2 ) = 0;
        end loop;
      end loop;
    end loop;
    HM := NEW_HANDLE( MOTIFS_VOULUS'SIZE );
    declare											--| LA LISTE RECOPIEE OCTET A OCTET DANS LE BLOC
      N			  : constant NATURAL	  := MOTIFS_VOULUS'SIZE / 8;
      A			  : constant ADDRESS	  := HM.all;
      B			  : constant ADDRESS	  := MOTIFS_VOULUS'ADDRESS;
      DST			  : UBYTE_ARRAY( 1 .. N );
      for DST use at A;
      SRC			  : UBYTE_ARRAY( 1 .. N );
      for SRC use at B;
    begin
      DST := SRC;
    end;
    ADD_RESOURCE( HM, ( 'P', 'A', 'T', '#' ), MOTIFS_BANC, "" );
    for V in SHORT range 0 .. COTE_ICONE - 1 loop								--| UNE ICONE SANS SYMETRIE, AU MASQUE TROUE
      for H in SHORT range 0 .. COTE_ICONE - 1 loop
        ICONE_VOULUE.D( V, H ) := ( V * 5 + H * 3 + V * H ) mod 7 < 3;
        ICONE_VOULUE.MSK( V, H ) := ( V + 2 * H ) mod 5 /= 0 and V in 2 .. 28 and H in 1 .. 30;
      end loop;
    end loop;
    H_ICONE := ICNS.NEW_HANDLE;
    H_ICONE.all.all.O := ICONE_VOULUE;
    ADD_RESOURCE( EN_POIGNEE( H_ICONE ), ( 'I', 'C', 'O', 'N' ), ICONE_BANC, "" );
    UPDATE_RES_FILE( FICHIER_RES );
    AVEC_RESSOURCES := GET_RESOURCE( ( 'I', 'C', 'O', 'N' ), ICONE_BANC ) /= null and GET_RESOURCE( ( 'S', 'T', 'R', '#' ), LISTE_BANC ) /= null;
  exception
    when others => AVEC_RESSOURCES := FALSE;
  end PREPARE_RESSOURCES;

--______________________________________________________________________________________________________________________
--  SCENE 3 : LES CHAINES

  function  CHAINE_JUSTE ( H :STRING_HDL; VOULU :STRING; OU :STRING ) return BOOLEAN is				--| LA LONGUEUR EN ENTETE, LA TAILLE DE LA TABLE ET LE TEXTE
    L			: constant NATURAL		:= VOULU'LENGTH;
  begin
    if H = null then ECHEC( OU & " : LA POIGNEE EST NULLE" ); return FALSE; end if;
    if H.all.all.E /= L then
      ECHEC( OU & " : LA LONGUEUR EST" & NATURAL'IMAGE( H.all.all.E ) & ", ATTENDU" & NATURAL'IMAGE( L ) ); return FALSE;
    end if;
    if STRS.GET_HANDLE_SIZE( H ) /= L or ( L > 0 and then H.all.all.T'FIRST /= 1 ) then
      ECHEC( OU & " : LA TABLE A" & NATURAL'IMAGE( STRS.GET_HANDLE_SIZE( H ) ) & " ELEMENTS A PARTIR DE" & INTEGER'IMAGE( H.all.all.T'FIRST )
        & ", ATTENDU" & NATURAL'IMAGE( L ) & " A PARTIR DE 1" );
      return FALSE;
    end if;
    if STRING( H.all.all.T( 1 .. L ) ) /= VOULU then
      ECHEC( OU & " : LE TEXTE EST " & LISIBLE( STRING( H.all.all.T( 1 .. L ) ) ) & ", ATTENDU " & LISIBLE( VOULU ) ); return FALSE;
    end if;
    return TRUE;
  end CHAINE_JUSTE;

  procedure COMPARE_CHAINE ( H :STRING_HDL; VOULU :STRING; OU :STRING ) is
  begin
    if CHAINE_JUSTE( H, VOULU, OU ) then null; end if;
  exception
    when others => ECHEC( OU & " : LA LECTURE DE LA CHAINE LEVE UNE EXCEPTION" );
  end COMPARE_CHAINE;

  procedure ESSAIE_INDICE ( LISTE, INDICE :SHORT; VOULU :STRING ) is
    S			: STR255;
    OU			: constant STRING		:= "GET_IND_STRING(" & IMG( LISTE ) & "," & IMG( INDICE ) & ")";
  begin
    S.LEN := 77; S.S := ( others => '#' );
    GET_IND_STRING( LISTE, INDICE, S );
    if NATURAL( S.LEN ) /= VOULU'LENGTH then
      ECHEC( OU & " REND" & UBYTE'IMAGE( S.LEN ) & " CARACTERES, ATTENDU" & NATURAL'IMAGE( VOULU'LENGTH ) );
    elsif S.S( 1 .. VOULU'LENGTH ) /= VOULU then
      ECHEC( OU & " REND " & LISIBLE( S.S( 1 .. VOULU'LENGTH ) ) & ", ATTENDU " & LISIBLE( VOULU ) );
    elsif VOULU'LENGTH < 255 and then S.S( VOULU'LENGTH + 1 ) /= '#' then
      ECHEC( OU & " ECRIT AU-DELA DE LA LONGUEUR RENDUE" );
    end if;
  exception
    when others => ECHEC( OU & " LEVE UNE EXCEPTION, ATTENDU " & LISIBLE( VOULU ) );
  end ESSAIE_INDICE;

  procedure CHAINES is
    H, H2			: STRING_HDL;
    S			: constant STRING( 1 .. 20 )	:= "0123456789ABCDEFGHIJ";
    DECALEE		: constant STRING( 11 .. 17 ) := "Decalee";
    AVANT			: STRING_HDL;
  begin
    SCENE( 3, "LES CHAINES" );
    begin												--| NEW_STRING
      H := NEW_STRING( "" );
      VERIFIE( H = null, "NEW_STRING D'UNE CHAINE VIDE NE REND PAS UNE POIGNEE NULLE" );
      H := NEW_STRING( S( 9 .. 8 ) );
      VERIFIE( H = null, "NEW_STRING D'UNE TRANCHE VIDE NE REND PAS UNE POIGNEE NULLE" );
      H := NEW_STRING( "A" ); COMPARE_CHAINE( H, "A", "NEW_STRING D'UN CARACTERE" ); STRS.DISPOS_HANDLE( H );
      H := NEW_STRING( S( 5 .. 9 ) ); COMPARE_CHAINE( H, "45678", "NEW_STRING D'UNE TRANCHE" ); STRS.DISPOS_HANDLE( H );
      H := NEW_STRING( DECALEE ); COMPARE_CHAINE( H, "Decalee", "NEW_STRING D'UNE CHAINE QUI NE COMMENCE PAS A 1" ); STRS.DISPOS_HANDLE( H );
      H := NEW_STRING( LONGUE( 255 ) ); COMPARE_CHAINE( H, LONGUE( 255 ), "NEW_STRING DE 255 CARACTERES" ); STRS.DISPOS_HANDLE( H );
      H := NEW_STRING( LONGUE( 3000 ) ); COMPARE_CHAINE( H, LONGUE( 3000 ), "NEW_STRING DE 3000 CARACTERES" ); STRS.DISPOS_HANDLE( H );
    exception
      when others => ECHEC( "NEW_STRING LEVE UNE EXCEPTION" );
    end;
    begin												--| SET_STRING
      H := null;
      SET_STRING( H, "Bonjour" ); COMPARE_CHAINE( H, "Bonjour", "SET_STRING D'UNE POIGNEE NULLE" );
      AVANT := H;
      SET_STRING( H, "Bonsoir, plus long" ); COMPARE_CHAINE( H, "Bonsoir, plus long", "SET_STRING PLUS LONG" );
      SET_STRING( H, "Court" ); COMPARE_CHAINE( H, "Court", "SET_STRING PLUS COURT" );
      SET_STRING( H, LONGUE( 700 ) ); COMPARE_CHAINE( H, LONGUE( 700 ), "SET_STRING DE 700 CARACTERES" );
      VERIFIE( H = AVANT, "SET_STRING CHANGE UNE POIGNEE QUI N'ETAIT PAS NULLE" );
    exception
      when others => ECHEC( "SET_STRING LEVE UNE EXCEPTION" );
    end;
    begin												--| UNE TRANCHE : LE TEXTE VA A PARTIR DE 1
      if H = null then H := STRS.NEW_HANDLE( 0 ); end if;
      SET_STRING( H, S( 5 .. 9 ) ); COMPARE_CHAINE( H, "45678", "SET_STRING D'UNE TRANCHE" );
    exception
      when others => ECHEC( "SET_STRING D'UNE TRANCHE LEVE UNE EXCEPTION" );
    end;
    begin
      if H = null then H := STRS.NEW_HANDLE( 0 ); end if;
      SET_STRING( H, DECALEE ); COMPARE_CHAINE( H, "Decalee", "SET_STRING D'UNE CHAINE QUI NE COMMENCE PAS A 1" );
    exception
      when others => ECHEC( "SET_STRING D'UNE CHAINE QUI NE COMMENCE PAS A 1 LEVE UNE EXCEPTION" );
    end;
    begin												--| LA CHAINE VIDE : LA POIGNEE RESTE, DE LONGUEUR 0 ;
      if H = null then H := STRS.NEW_HANDLE( 0 ); end if;							--| UNE POIGNEE NULLE RESTE NULLE (COMME NEW_STRING)
      AVANT := H;
      SET_STRING( H, "" );
      VERIFIE( H = AVANT, "SET_STRING D'UNE CHAINE VIDE CHANGE LA POIGNEE" );
      COMPARE_CHAINE( H, "", "SET_STRING D'UNE CHAINE VIDE" );
      SET_STRING( H, "Encore" ); COMPARE_CHAINE( H, "Encore", "SET_STRING APRES UNE CHAINE VIDE" );
      H2 := null;
      SET_STRING( H2, "" );
      VERIFIE( H2 = null, "SET_STRING D'UNE CHAINE VIDE A UNE POIGNEE NULLE NE LA LAISSE PAS NULLE" );
      if H2 /= null then STRS.DISPOS_HANDLE( H2 ); end if;
    exception
      when others => ECHEC( "SET_STRING D'UNE CHAINE VIDE LEVE UNE EXCEPTION" );
    end;
    if H /= null then STRS.DISPOS_HANDLE( H ); end if;
    begin												--| GET_STRING
      H := GET_STRING( CHAINE_BANC ); COMPARE_CHAINE( H, TEXTE_SEUL, "GET_STRING" );
      H := GET_STRING( ABSENTE );
      VERIFIE( H = null, "GET_STRING D'UNE RESSOURCE ABSENTE NE REND PAS UNE POIGNEE NULLE" );
    exception
      when others => ECHEC( "GET_STRING LEVE UNE EXCEPTION" );
    end;
    for I in SHORT range -1 .. 7 loop									--| GET_IND_STRING : DANS LA LISTE ET A SES BORDS
      ESSAIE_INDICE( LISTE_BANC, I, CHAINE_VOULUE( INTEGER( I ) ) );
    end loop;
    ESSAIE_INDICE( LISTE_BANC, SHORT'LAST, "" ); ESSAIE_INDICE( LISTE_BANC, SHORT'FIRST, "" );
    ESSAIE_INDICE( ABSENTE, 1, "" ); ESSAIE_INDICE( ABSENTE, 0, "" ); ESSAIE_INDICE( ABSENTE, 3, "" );		--| LA LISTE ABSENTE
    ESSAIE_INDICE( LISTE_COUPEE, 1, "ab" ); ESSAIE_INDICE( LISTE_COUPEE, 2, "cdef" ); ESSAIE_INDICE( LISTE_COUPEE, 3, "" );	--| LA LISTE COUPEE : CE QU'IL Y A
    ESSAIE_INDICE( -1, 1, "OK" ); ESSAIE_INDICE( -1, 2, "^0" ); ESSAIE_INDICE( -1, 0, "" ); ESSAIE_INDICE( -1, 99, "" );	--| LA LISTE -1 DE LA ROM
  end CHAINES;

--______________________________________________________________________________________________________________________
--  SCENE 4 : MUNGER

  package D_MUNGER is
    MAXT			: constant		:= 6000;
    TEXTE			: STRING( 1 .. MAXT );							--| LE MODELE : LE TEXTE ATTENDU DANS LA POIGNEE
    LT			: NATURAL			:= 0;
    HT			: STRING_HDL;
  end D_MUNGER;
  use D_MUNGER;

  function  MUNGER_MODELE ( DEBUT :POSITIVE; C1 :STRING; S1 :POSITIVE; L1 :INTEGER; C2 :STRING; S2 :POSITIVE; L2 :NATURAL ) return NATURAL is
    AVEC_CIBLE		: constant BOOLEAN		:= C1'LENGTH > 0 and L1 > 0;				--| UNE CIBLE A CHERCHER : C1( S1 .. S1 + L1 - 1 )
    P, N			: NATURAL			:= 0;
    procedure REMPLACE ( OU :POSITIVE; COMBIEN :NATURAL ) is						--| TEXTE( OU .. OU + COMBIEN - 1 ) DEVIENT C2( S2 .. S2 + L2 - 1 )
      SUITE		  : constant STRING		  := TEXTE( OU + COMBIEN .. LT );
    begin
      if L2 > 0 then TEXTE( OU .. OU + L2 - 1 ) := C2( S2 .. S2 + L2 - 1 ); end if;
      TEXTE( OU + L2 .. OU + L2 + SUITE'LENGTH - 1 ) := SUITE;
      LT := LT - COMBIEN + L2;
    end REMPLACE;
  begin
    if DEBUT > LT + 1 then return 0; end if;								--| HORS DU TEXTE : RIEN
    if AVEC_CIBLE then
      if S1 < C1'FIRST or else S1 + L1 - 1 > C1'LAST then return 0; end if;					--| UNE TRANCHE QUI SORT DE SA CHAINE : RIEN
      for I in DEBUT .. LT - L1 + 1 loop
        if TEXTE( I .. I + L1 - 1 ) = C1( S1 .. S1 + L1 - 1 ) then P := I; exit; end if;
      end loop;
      if P = 0 then return 0; end if;									--| PAS TROUVEE
      if C2'LENGTH = 0 then return P; end if;								--| PAS DE REMPLACANTE : SIMPLE RECHERCHE
      if L2 > 0 and then ( S2 < C2'FIRST or else S2 + L2 - 1 > C2'LAST ) then return 0; end if;
      REMPLACE( P, L1 );
      return P + L2;
    end if;
    if L1 < 0 or else L1 > LT - DEBUT + 1 then N := LT - DEBUT + 1; else N := L1; end if;				--| PAS DE CIBLE : LA SECTION DE L1 CARACTERES, OU
    if L2 > 0 and then ( C2'LENGTH = 0 or else S2 < C2'FIRST or else S2 + L2 - 1 > C2'LAST ) then return 0; end if;	--| JUSQU'A LA FIN
    REMPLACE( DEBUT, N );
    return DEBUT + L2;
  end MUNGER_MODELE;

  procedure REFAIT_TEXTE is										--| LA POIGNEE REFAITE D'APRES LE MODELE
  begin
    if HT /= null then STRS.DISPOS_HANDLE( HT ); end if;
    HT := STRS.NEW_HANDLE( LT );
    HT.all.all.E := LT;
    HT.all.all.T( 1 .. LT ) := STRS.TABLE_ELEMENTS( TEXTE( 1 .. LT ) );
  end REFAIT_TEXTE;

  procedure POSE_TEXTE ( S :STRING ) is
  begin
    LT := S'LENGTH;
    TEXTE( 1 .. LT ) := S;
    REFAIT_TEXTE;
  end POSE_TEXTE;

  procedure ESSAIE_MUNGER ( DEBUT :POSITIVE; C1 :STRING; S1 :POSITIVE; L1 :INTEGER; C2 :STRING; S2 :POSITIVE; L2 :NATURAL ) is
    OU			: constant STRING		:= "MUNGER( " & LISIBLE( TEXTE( 1 .. LT ) ) & "," & IMG( DEBUT ) & ", " & LISIBLE( C1 ) & "(" & IMG( C1'FIRST ) & ".."
      & IMG( C1'LAST ) & ")," & IMG( S1 ) & "," & IMG( L1 ) & ", " & LISIBLE( C2 ) & "(" & IMG( C2'FIRST ) & ".." & IMG( C2'LAST ) & "),"
      & IMG( S2 ) & "," & IMG( L2 ) & " )";
    VOULU			: constant NATURAL		:= MUNGER_MODELE( DEBUT, C1, S1, L1, C2, S2, L2 );
    R			: NATURAL;
  begin
    R := MUNGER( HT, DEBUT, C1, S1, L1, C2, S2, L2 );
    if R /= VOULU then
      ECHEC( OU & " REND" & NATURAL'IMAGE( R ) & ", ATTENDU" & NATURAL'IMAGE( VOULU ) );
      REFAIT_TEXTE;
    elsif not CHAINE_JUSTE( HT, TEXTE( 1 .. LT ), OU ) then
      REFAIT_TEXTE;
    end if;
  exception
    when others => ECHEC( OU & " LEVE UNE EXCEPTION, ATTENDU" & NATURAL'IMAGE( VOULU ) ); REFAIT_TEXTE;
  end ESSAIE_MUNGER;

  function  MOT ( N :NATURAL; PREMIER :POSITIVE ) return STRING is						--| N LETTRES DE a A c AU HASARD, A PARTIR DE L'INDICE PREMIER
    R			: STRING( PREMIER .. PREMIER + N - 1 );
  begin
    for I in R'RANGE loop R( I ) := CHARACTER'VAL( CHARACTER'POS( 'a' ) + HASARD( 3 ) ); end loop;
    return R;
  end MOT;

  procedure UN_MUNGER_AU_HASARD is
    C1			: constant STRING		:= MOT( HASARD( 5 ), 1 + HASARD( 4 ) );
    C2			: constant STRING		:= MOT( HASARD( 7 ), 1 + HASARD( 4 ) );
    S1, S2		: POSITIVE;
    L1			: INTEGER;
    L2			: NATURAL;
    DEBUT			: POSITIVE;
  begin
    if LT > 400 then POSE_TEXTE( MOT( 20, 1 ) ); end if;
    DEBUT := 1 + HASARD( LT + 1 );
    if HASARD( 12 ) = 0 then DEBUT := LT + 2 + HASARD( 3 ); end if;						--| QUELQUEFOIS HORS DU TEXTE
    S1 := C1'FIRST + HASARD( C1'LENGTH + 1 );
    L1 := HASARD( C1'LAST - S1 + 3 ) - 1;								--| DE -1 A LA FIN DE LA CHAINE
    if HASARD( 12 ) = 0 then L1 := L1 + 1 + HASARD( 2 ); end if;						--| OU UNE TRANCHE QUI EN SORT
    if HASARD( 3 ) = 0 then S1 := C1'FIRST; L1 := C1'LENGTH; end if;						--| SOUVENT LA CHAINE ENTIERE
    if HASARD( 9 ) = 0 then L1 := HASARD( 12 ); end if;							--| OU UNE LONGUEUR SANS RAPPORT (SECTION SANS CIBLE)
    S2 := C2'FIRST + HASARD( C2'LENGTH + 1 );
    L2 := HASARD( C2'LAST - S2 + 2 );									--| UNE TRANCHE DE LA REMPLACANTE
    if HASARD( 3 ) = 0 then S2 := C2'FIRST; L2 := C2'LENGTH; end if;
    if HASARD( 12 ) = 0 then L2 := L2 + 1 + HASARD( 2 ); end if;						--| OU UNE TRANCHE QUI EN SORT
    if HASARD( 20 ) = 0 and S1 > 1 then S1 := S1 - 1; end if;						--| OU UN DEBUT AVANT LA CHAINE
    if HASARD( 20 ) = 0 and S2 > 1 then S2 := S2 - 1; end if;
    ESSAIE_MUNGER( DEBUT, C1, S1, L1, C2, S2, L2 );
  end UN_MUNGER_AU_HASARD;

  procedure MUNGERS is
    R			: NATURAL;
  begin
    SCENE( 4, "MUNGER" );
    begin
      R := MUNGER( null, 1, "", 1, 0, "abc", 1, 3 );
      VERIFIE( R = 0, "MUNGER D'UNE POIGNEE NULLE REND" & NATURAL'IMAGE( R ) );
    exception
      when others => ECHEC( "MUNGER D'UNE POIGNEE NULLE LEVE UNE EXCEPTION" );
    end;
    POSE_TEXTE( "le chat et le chien" );
    ESSAIE_MUNGER( 1, "le", 1, 2, "", 1, 0 );								--| RECHERCHE SEULE : 1
    ESSAIE_MUNGER( 2, "le", 1, 2, "", 1, 0 );								--| LA SUIVANTE : 12
    ESSAIE_MUNGER( 13, "le", 1, 2, "", 1, 0 );								--| PLUS AUCUNE : 0
    ESSAIE_MUNGER( 1, "chien", 1, 5, "", 1, 0 );								--| A LA FIN DU TEXTE
    ESSAIE_MUNGER( 1, "chiens", 1, 6, "", 1, 0 );								--| LA CIBLE DEPASSE LA FIN : 0
    ESSAIE_MUNGER( 16, "chien", 1, 5, "", 1, 0 );								--| ELLE COMMENCE AVANT LE DEBUT DE LA RECHERCHE : 0
    ESSAIE_MUNGER( 1, "xxchatxx", 3, 4, "", 1, 0 );							--| UNE TRANCHE DE LA CIBLE
    ESSAIE_MUNGER( 1, "chat", 1, 4, "cheval", 1, 6 );							--| REMPLACEMENT PLUS LONG
    ESSAIE_MUNGER( 1, "cheval", 1, 6, "rat", 1, 3 );							--| PLUS COURT
    ESSAIE_MUNGER( 1, "rat", 1, 3, "un gros rat gris", 9, 3 );						--| MEME LONGUEUR, PAR UNE TRANCHE
    ESSAIE_MUNGER( 1, " et", 1, 3, "x", 1, 0 );								--| SUPPRESSION DE LA CIBLE (L2 = 0, REMPLACANTE NON VIDE)
    ESSAIE_MUNGER( 1, "le", 1, 2, "LE", 1, 2 );
    ESSAIE_MUNGER( 3, "le", 1, 2, "LE", 1, 2 );								--| LA SECONDE, DEPUIS LA FIN DE LA PREMIERE
    ESSAIE_MUNGER( 1, "", 1, 0, "Voici ", 1, 6 );								--| INSERTION AU DEBUT
    ESSAIE_MUNGER( LT + 1, "", 1, 0, " !", 1, 2 );							--| A LA FIN
    ESSAIE_MUNGER( 7, "", 1, 0, "donc ", 1, 5 );								--| AU MILIEU
    ESSAIE_MUNGER( 7, "abc", 1, 0, "bien ", 1, 5 );							--| L1 = 0 AVEC UNE CIBLE : INSERTION AUSSI
    ESSAIE_MUNGER( 1, "", 1, 5, "VOILA", 1, 5 );								--| SECTION DE 5 CARACTERES REMPLACEE
    ESSAIE_MUNGER( 1, "", 1, 6, "", 1, 0 );								--| SECTION SUPPRIMEE
    ESSAIE_MUNGER( 6, "", 1, -1, "fin", 1, 3 );								--| DE LA POSITION A LA FIN
    ESSAIE_MUNGER( 3, "", 1, 500, "", 1, 0 );								--| UNE SECTION QUI DEPASSE LA FIN EST COUPEE
    ESSAIE_MUNGER( LT + 2, "", 1, 0, "trop loin", 1, 9 );							--| AU-DELA DE LA FIN PLUS UN : RIEN
    ESSAIE_MUNGER( 1, "", 1, -1, "", 1, 0 );								--| TOUT SUPPRIMER
    ESSAIE_MUNGER( 1, "a", 1, 1, "", 1, 0 );								--| RECHERCHE DANS UN TEXTE VIDE
    ESSAIE_MUNGER( 1, "", 1, 0, "abcabc", 1, 6 );
    ESSAIE_MUNGER( 1, "abc", 2, 3, "z", 1, 1 );								--| TRANCHE DE CIBLE QUI SORT DE SA CHAINE : RIEN
    ESSAIE_MUNGER( 1, "abc", 1, 3, "z", 1, 2 );								--| TRANCHE DE REMPLACANTE QUI SORT : RIEN
    ESSAIE_MUNGER( 1, "", 1, 0, "", 1, 3 );								--| REMPLACANTE VIDE ET L2 > 0 : RIEN
    ESSAIE_MUNGER( 1, "aab", 1, 3, "", 1, 0 );								--| ABSENTE
    POSE_TEXTE( "aaab" );
    ESSAIE_MUNGER( 1, "aab", 1, 3, "", 1, 0 );								--| UN DEBUT DE CIBLE REPRIS : 2
    ESSAIE_MUNGER( 1, "ab", 1, 2, "ab", 1, 2 );
    POSE_TEXTE( LONGUE( 3000 ) );									--| UN TEXTE LONG
    ESSAIE_MUNGER( 1500, "", 1, 0, LONGUE( 2000 ), 1, 2000 );
    ESSAIE_MUNGER( 100, "", 1, 4000, "court", 1, 5 );
    POSE_TEXTE( "abcabcabc" );
    for K in 1 .. 4 * NB_OPS loop
      UN_MUNGER_AU_HASARD;
    end loop;
    if HT /= null then STRS.DISPOS_HANDLE( HT ); end if;
  end MUNGERS;

--______________________________________________________________________________________________________________________
--  SCENE 5 : PACK_BITS ET UNPACK_BITS

  package D_PAQUETS is
    GARDE			: constant UBYTE		:= 16#5A#;
    MAXS			: constant		:= 2400;
    subtype TAMPON	is UBYTE_ARRAY( 0 .. MAXS + 100 );
    SOURCE, PAQUET, RETOUR	: TAMPON;
  end D_PAQUETS;
  use D_PAQUETS;

  function  PLUS ( A :ADDRESS; N :INTEGER ) return ADDRESS is
  begin
    return OFFSET_ADDRESS( A, INT( N ) );
  end PLUS;

  function  DECODE ( NP, L :NATURAL ) return BOOLEAN is							--| LE DECODEUR DU BANC : PAQUET( 1 .. NP ) REDONNE-T-IL
    I			: NATURAL			:= 1;						--| SOURCE( 1 .. L ), EXACTEMENT ? UN OCTET DE TETE N < 128 :
    J			: NATURAL			:= 1;						--| N + 1 OCTETS TELS QUELS ; N > 128 : L'OCTET SUIVANT
    N			: NATURAL;								--| 257 - N FOIS ; 128 : RIEN
  begin
    while I <= NP loop
      N := NATURAL( PAQUET( I ) ); I := I + 1;
      if N < 128 then
        for K in 0 .. N loop
          if I > NP or else J > L or else PAQUET( I ) /= SOURCE( J ) then return FALSE; end if;
          I := I + 1; J := J + 1;
        end loop;
      elsif N > 128 then
        if I > NP then return FALSE; end if;
        for K in 1 .. 257 - N loop
          if J > L or else PAQUET( I ) /= SOURCE( J ) then return FALSE; end if;
          J := J + 1;
        end loop;
        I := I + 1;
      end if;
    end loop;
    return J = L + 1;
  end DECODE;

  function  COMPACTE ( L :INTEGER; OU :STRING ) return INTEGER is						--| PACK_BITS DE SOURCE( 1 .. L ) VERS PAQUET( 1 .. ) ; REND
    PS			: PTR			:= SOURCE( 1 )'ADDRESS;				--| LA TAILLE COMPACTEE, -1 APRES UN ECHEC
    PD			: PTR			:= PAQUET( 1 )'ADDRESS;
    NP			: INTEGER;
  begin
    PAQUET := ( others => GARDE );
    PACK_BITS( PS, PD, SHORT( L ) );
    NP := INTEGER( DIFF_ADDRESS( PD, PAQUET( 1 )'ADDRESS ) );
    if PS /= PLUS( SOURCE( 1 )'ADDRESS, L ) then
      ECHEC( OU & " : PACK_BITS AVANCE LA SOURCE DE " & IMG( INTEGER( DIFF_ADDRESS( PS, SOURCE( 1 )'ADDRESS ) ) ) & ", ATTENDU " & IMG( L ) );
      return -1;
    end if;
    if NP < 0 or NP > L + ( L + 126 ) / 127 then
      ECHEC( OU & " : PACK_BITS REND " & IMG( NP ) & " OCTETS POUR " & IMG( L ) & ", AU PIRE " & IMG( L + ( L + 126 ) / 127 ) );
      return -1;
    end if;
    for I in NP + 1 .. TAMPON'LAST loop
      if PAQUET( I ) /= GARDE or PAQUET( 0 ) /= GARDE then
        ECHEC( OU & " : PACK_BITS ECRIT HORS DE CE QU'IL REND (" & IMG( NP ) & " OCTETS)" );
        return -1;
      end if;
    end loop;
    if not DECODE( NP, L ) then
      ECHEC( OU & " : LES " & IMG( NP ) & " OCTETS DE PACK_BITS NE REDONNENT PAS LES " & IMG( L ) & " DE LA SOURCE" );
      return -1;
    end if;
    return NP;
  exception
    when others => ECHEC( OU & " : PACK_BITS LEVE UNE EXCEPTION" ); return -1;
  end COMPACTE;

  procedure DECOMPACTE ( NP, L :INTEGER; OU :STRING ) is							--| UNPACK_BITS DE PAQUET( 1 .. NP ) VERS RETOUR( 1 .. L ),
    PS			: PTR			:= PAQUET( 1 )'ADDRESS;				--| QUI DOIT ETRE SOURCE( 1 .. L )
    PD			: PTR			:= RETOUR( 1 )'ADDRESS;
  begin
    RETOUR := ( others => GARDE );
    UNPACK_BITS( PS, PD, SHORT( L ) );
    if PS /= PLUS( PAQUET( 1 )'ADDRESS, NP ) or PD /= PLUS( RETOUR( 1 )'ADDRESS, L ) then
      ECHEC( OU & " : UNPACK_BITS AVANCE LA SOURCE DE " & IMG( INTEGER( DIFF_ADDRESS( PS, PAQUET( 1 )'ADDRESS ) ) ) & " ET LA DESTINATION DE "
        & IMG( INTEGER( DIFF_ADDRESS( PD, RETOUR( 1 )'ADDRESS ) ) ) & ", ATTENDU " & IMG( NP ) & " ET " & IMG( L ) );
      return;
    end if;
    for I in 1 .. L loop
      if RETOUR( I ) /= SOURCE( I ) then
        ECHEC( OU & " : UNPACK_BITS REND" & UBYTE'IMAGE( RETOUR( I ) ) & " A L'OCTET " & IMG( I ) & ", ATTENDU" & UBYTE'IMAGE( SOURCE( I ) ) );
        return;
      end if;
    end loop;
    for I in L + 1 .. TAMPON'LAST loop
      if RETOUR( I ) /= GARDE or RETOUR( 0 ) /= GARDE then
        ECHEC( OU & " : UNPACK_BITS ECRIT HORS DES " & IMG( L ) & " OCTETS DEMANDES" );
        return;
      end if;
    end loop;
  exception
    when others => ECHEC( OU & " : UNPACK_BITS LEVE UNE EXCEPTION" );
  end DECOMPACTE;

  procedure ALLER_RETOUR ( L :INTEGER; OU :STRING; TAILLE_VOULUE :INTEGER := -1 ) is
    NP			: constant INTEGER		:= COMPACTE( L, OU );
  begin
    if NP < 0 then return; end if;
    if TAILLE_VOULUE >= 0 and NP /= TAILLE_VOULUE then
      ECHEC( OU & " : PACK_BITS REND " & IMG( NP ) & " OCTETS, ATTENDU " & IMG( TAILLE_VOULUE ) );
    end if;
    DECOMPACTE( NP, L, OU );
  end ALLER_RETOUR;

  procedure REMPLIT_AU_HASARD ( L :NATURAL ) is								--| DES SUITES D'OCTETS EGAUX ET DES OCTETS QUELCONQUES
    I			: NATURAL			:= 1;
    N			: NATURAL;
    B			: UBYTE;
  begin
    while I <= L loop
      B := UBYTE( HASARD( 256 ) );
      case HASARD( 6 ) is
        when 0 => N := 1 + HASARD( 300 );								--| UNE LONGUE SUITE
        when 1 => N := 2 + HASARD( 3 );									--| UNE COURTE (2 A 4)
        when 2 => N := 126 + HASARD( 5 );								--| AUTOUR DE 128
        when others => N := 0;
      end case;
      if N = 0 then
        N := 1 + HASARD( 140 );									--| DES OCTETS QUELCONQUES, PEU VARIES UNE FOIS SUR DEUX
        for K in 1 .. N loop
          exit when I > L;
          if HASARD( 2 ) = 0 then SOURCE( I ) := UBYTE( HASARD( 256 ) ); else SOURCE( I ) := UBYTE( HASARD( 3 ) ); end if;
          I := I + 1;
        end loop;
      else
        for K in 1 .. N loop
          exit when I > L;
          SOURCE( I ) := B; I := I + 1;
        end loop;
      end if;
    end loop;
  end REMPLIT_AU_HASARD;

  procedure COMPACTAGE is
    CONNUE		: constant array ( 1 .. 24 ) of UBYTE := ( 16#AA#, 16#AA#, 16#AA#, 16#80#, 16#00#, 16#2A#, 16#AA#, 16#AA#, 16#AA#, 16#AA#,	--| L'EXEMPLE DE LA NOTE
      16#80#, 16#00#, 16#2A#, 16#22#, 16#AA#, 16#AA#, 16#AA#, 16#AA#, 16#AA#, 16#AA#, 16#AA#, 16#AA#, 16#AA#, 16#AA# );	--| TECHNIQUE 1023
    COMPACTEE		: constant array ( 1 .. 15 ) of UBYTE := ( 16#FE#, 16#AA#, 16#02#, 16#80#, 16#00#, 16#2A#, 16#FD#, 16#AA#, 16#03#, 16#80#,
      16#00#, 16#2A#, 16#22#, 16#F7#, 16#AA# );
    NP, L			: INTEGER;
    PS, PD		: PTR;
    JUSTE			: BOOLEAN;
  begin
    SCENE( 5, "PACK_BITS ET UNPACK_BITS" );
    for I in CONNUE'RANGE loop SOURCE( I ) := CONNUE( I ); end loop;
    NP := COMPACTE( 24, "LA SUITE CONNUE" );
    if NP >= 0 then
      JUSTE := NP = 15;
      for I in COMPACTEE'RANGE loop JUSTE := JUSTE and then PAQUET( I ) = COMPACTEE( I ); end loop;
      VERIFIE( JUSTE, "LA SUITE CONNUE N'EST PAS COMPACTEE COMME DANS LA NOTE TECHNIQUE (" & IMG( NP ) & " OCTETS, ATTENDU 15)" );
    end if;
    PAQUET := ( others => GARDE );									--| ET DANS L'AUTRE SENS, DEPUIS LA SUITE DE LA NOTE
    for I in COMPACTEE'RANGE loop PAQUET( I ) := COMPACTEE( I ); end loop;
    DECOMPACTE( 15, 24, "LA SUITE CONNUE" );
    SOURCE( 1 .. 3 ) := ( 16#AA#, 16#AA#, 16#AA# );							--| UN OCTET DE TETE 16#80# EST SAUTE
    PAQUET := ( others => GARDE ); PAQUET( 1 .. 3 ) := ( 16#80#, 16#FE#, 16#AA# );
    DECOMPACTE( 3, 3, "UN OCTET DE TETE 16#80#" );
    PAQUET := ( others => GARDE ); PAQUET( 1 .. 2 ) := ( 16#FE#, 16#AA# );					--| UNE SUITE PLUS LONGUE QUE LA DEMANDE EST COUPEE
    DECOMPACTE( 2, 2, "UNE SUITE COUPEE PAR LA TAILLE DEMANDEE" );
    SOURCE( 1 .. 4 ) := ( 1, 2, 3, 4 );
    PAQUET := ( others => GARDE ); PAQUET( 1 .. 5 ) := ( 3, 1, 2, 3, 4 );					--| DES OCTETS TELS QUELS, COUPES DE MEME
    DECOMPACTE( 3, 2, "DES OCTETS TELS QUELS COUPES PAR LA TAILLE DEMANDEE" );
    begin												--| UNE TAILLE NULLE OU NEGATIVE : RIEN NE BOUGE
      for T in SHORT range -1 .. 0 loop
        PS := SOURCE( 1 )'ADDRESS; PD := PAQUET( 1 )'ADDRESS; PAQUET := ( others => GARDE );
        PACK_BITS( PS, PD, T );
        VERIFIE( PS = SOURCE( 1 )'ADDRESS and PD = PAQUET( 1 )'ADDRESS and PAQUET( 1 ) = GARDE, "PACK_BITS DE " & IMG( T ) & " OCTET FAIT QUELQUE CHOSE" );
        PS := PAQUET( 1 )'ADDRESS; PD := RETOUR( 1 )'ADDRESS; RETOUR := ( others => GARDE );
        UNPACK_BITS( PS, PD, T );
        VERIFIE( PS = PAQUET( 1 )'ADDRESS and PD = RETOUR( 1 )'ADDRESS and RETOUR( 1 ) = GARDE, "UNPACK_BITS DE " & IMG( T ) & " OCTET FAIT QUELQUE CHOSE" );
      end loop;
    exception
      when others => ECHEC( "PACK_BITS OU UNPACK_BITS D'UNE TAILLE NULLE OU NEGATIVE LEVE UNE EXCEPTION" );
    end;
    for I in 1 .. 300 loop SOURCE( I ) := 7; end loop;							--| DES TAILLES CONNUES
    ALLER_RETOUR( 1, "UN OCTET", 2 );
    ALLER_RETOUR( 3, "TROIS OCTETS EGAUX", 2 );
    ALLER_RETOUR( 128, "128 OCTETS EGAUX", 2 );
    ALLER_RETOUR( 129, "129 OCTETS EGAUX", 4 );
    ALLER_RETOUR( 200, "200 OCTETS EGAUX", 4 );
    for I in 1 .. 300 loop SOURCE( I ) := UBYTE( I mod 251 ); end loop;
    ALLER_RETOUR( 127, "127 OCTETS DIFFERENTS", 128 );
    ALLER_RETOUR( 128, "128 OCTETS DIFFERENTS", 129 );
    ALLER_RETOUR( 129, "129 OCTETS DIFFERENTS", 131 );
    for I in 1 .. 300 loop SOURCE( I ) := UBYTE( ( I / 2 ) mod 251 ); end loop;					--| DES PAIRES : JAMAIS PLUS QUE LE PIRE
    ALLER_RETOUR( 254, "DES PAIRES D'OCTETS EGAUX" );
    for K in 1 .. NB_OPS loop
      case HASARD( 8 ) is
        when 0 => L := HASARD( 6 );
        when 1 => L := 125 + HASARD( 8 );
        when 2 => L := MAXS - HASARD( 3 );
        when others => L := HASARD( 1200 );
      end case;
      REMPLIT_AU_HASARD( L );
      ALLER_RETOUR( L, "AU HASARD (" & IMG( L ) & " OCTETS, OPERATION " & IMG( K ) & ")" );
    end loop;
  end COMPACTAGE;

--______________________________________________________________________________________________________________________
--  SCENE 6 : LES ANGLES ET LES PENTES

  function  ANGLE_DE ( DH, DV :SHORT ) return SHORT is							--| PT_TO_ANGLE (LOT 6D) : L'ANGLE, TRONQUE, DE LA DIRECTION
    A			: SHORT;									--| (DH, DV) DEPUIS LE CENTRE D'UN CARRE ; 0 EN HAUT, 90 A DROITE
  begin
    PT_TO_ANGLE( ( ( H => -100, V => -100 ), ( H => 100, V => 100 ) ), ( H => DH, V => DV ), A );
    return A;
  end ANGLE_DE;

  function  PENTE ( A :SHORT ) return LONG_LONG is
  begin
    return LONG_LONG( SLOPE_FROM_ANGLE( A ) );
  end PENTE;

  function  ANGLE ( P :LONG_LONG ) return SHORT is
  begin
    return ANGLE_FROM_SLOPE( FIXED( P ) );
  end ANGLE;

  procedure SEUIL ( A :SHORT ) is									--| LA PENTE OU ANGLE_FROM_SLOPE PASSE DE A A A + 1 DOIT ETRE
    F			: constant LONG_LONG	:= UN_FIXE;					--| LA TANGENTE DE A + 1/2 : M ETANT CE SEUIL ET T LA TANGENTE
    BAS, HAUT, MILIEU	: LONG_LONG;								--| DE 2 A + 1 (SLOPE_FROM_ANGLE), 2 M = T ( 1 - M * M )
    T, M, FR, GAUCHE, DROITE	: LONG_LONG;
    R			: SHORT;
    ICI			: SHORT			:= A;
  begin
    if A = 0 then ICI := 180; BAS := 0; else BAS := -PENTE( A ); end if;					--| LA PENTE NULLE REND 180
    if A = 89 then HAUT := DEUX_31; else HAUT := -PENTE( A + 1 ); end if;
    while HAUT - BAS > 1 loop
      MILIEU := ( BAS + HAUT ) / 2;
      R := ANGLE( -MILIEU );
      if R = ICI then
        BAS := MILIEU;
      elsif R = A + 1 then
        HAUT := MILIEU;
      else
        ECHEC( "ANGLE_FROM_SLOPE(" & IMG( -MILIEU ) & ") REND " & IMG( R ) & ", ENTRE LES PENTES DE " & IMG( A ) & " ET DE " & IMG( A + 1 ) & " DEGRES" );
        return;
      end if;
    end loop;
    M := HAUT; FR := F;
    T := -PENTE( 2 * A + 1 );
    if M > 4 * F then M := M / 16; FR := F / 16; end if;							--| A L'ECHELLE, POUR TENIR DANS 64 BITS
    GAUCHE := 2 * M * FR * F;
    DROITE := T * ( FR * FR - M * M );
    VERIFIE( abs ( GAUCHE - DROITE ) <= ( abs GAUCHE + abs DROITE ) / 300, "ANGLE_FROM_SLOPE PASSE DE " & IMG( A ) & " A " & IMG( A + 1 )
      & " DEGRES A LA PENTE " & IMG( -HAUT ) & ", QUI N'EST PAS CELLE DU DEMI-DEGRE" );
  exception
    when others => ECHEC( "ANGLE_FROM_SLOPE LEVE UNE EXCEPTION ENTRE " & IMG( A ) & " ET " & IMG( A + 1 ) & " DEGRES" );
  end SEUIL;

  procedure ANGLES is
    T, P			: LONG_LONG;
    DX, DY		: LONG_LONG;
    A, B, R		: SHORT;
    E			: constant		:= 3;
  begin
    SCENE( 6, "LES ANGLES ET LES PENTES" );
    begin												--| DES VALEURS CONNUES : LA PENTE EST DH / DV, V VERS LE BAS
      VERIFIE( PENTE( 0 ) = 0 and PENTE( 180 ) = 0 and PENTE( -180 ) = 0, "SLOPE_FROM_ANGLE DE 0 OU 180 N'EST PAS NULLE" );
      VERIFIE( PENTE( 45 ) = -UN_FIXE, "SLOPE_FROM_ANGLE(45) REND " & IMG( PENTE( 45 ) ) & ", ATTENDU -65536" );
      VERIFIE( PENTE( 135 ) = UN_FIXE, "SLOPE_FROM_ANGLE(135) REND " & IMG( PENTE( 135 ) ) & ", ATTENDU 65536" );
      VERIFIE( PENTE( -45 ) = UN_FIXE, "SLOPE_FROM_ANGLE(-45) REND " & IMG( PENTE( -45 ) ) & ", ATTENDU 65536" );
      VERIFIE( PENTE( 30 ) = -37837, "SLOPE_FROM_ANGLE(30) REND " & IMG( PENTE( 30 ) ) & ", ATTENDU -37837" );
      VERIFIE( PENTE( 60 ) = -113512, "SLOPE_FROM_ANGLE(60) REND " & IMG( PENTE( 60 ) ) & ", ATTENDU -113512" );
      VERIFIE( PENTE( 90 ) = -DEUX_31 and PENTE( -90 ) = -DEUX_31 and PENTE( 270 ) = -DEUX_31,
        "SLOPE_FROM_ANGLE(90) REND " & IMG( PENTE( 90 ) ) & ", ATTENDU LE PLUS PETIT FIXE" );
    exception
      when others => ECHEC( "SLOPE_FROM_ANGLE LEVE UNE EXCEPTION" );
    end;
    begin												--| L'ANGLE EST PRIS MODULO 180 ; LA SYMETRIE
      for K in SHORT range -400 .. 400 loop
        VERIFIE( PENTE( K ) = PENTE( K mod 180 ), "SLOPE_FROM_ANGLE(" & IMG( K ) & ") N'EST PAS SLOPE_FROM_ANGLE(" & IMG( K mod 180 ) & ")" );
      end loop;
      VERIFIE( PENTE( SHORT'FIRST ) = PENTE( 172 ) and PENTE( SHORT'LAST ) = PENTE( 7 ), "SLOPE_FROM_ANGLE AUX BORNES N'EST PAS PRIS MODULO 180" );
      for K in SHORT range 1 .. 89 loop
        VERIFIE( PENTE( 180 - K ) = -PENTE( K ) and PENTE( K ) < 0, "SLOPE_FROM_ANGLE(" & IMG( 180 - K ) & ") N'EST PAS L'OPPOSE DE SLOPE_FROM_ANGLE("
          & IMG( K ) & "), NEGATIVE" );
      end loop;
    exception
      when others => ECHEC( "SLOPE_FROM_ANGLE LEVE UNE EXCEPTION" );
    end;
    for K in SHORT range 1 .. 89 loop									--| CONTRE PT_TO_ANGLE : UN POINT DU RAYON D'ANGLE K, PRIS
      begin											--| SUR LA PENTE RENDUE, EST A LA LIMITE DES SECTEURS K - 1
        T := -PENTE( K );										--| ET K
        DY := 30000;
        if T > UN_FIXE then DY := 30000 * UN_FIXE / T; end if;
        DX := ( T * DY + UN_FIXE / 2 ) / UN_FIXE;
        A := ANGLE_DE( SHORT( DX + E ), SHORT( -DY ) );
        B := ANGLE_DE( SHORT( DX - E ), SHORT( -DY ) );
        VERIFIE( T > 0 and A = K and B = K - 1, "SLOPE_FROM_ANGLE(" & IMG( K ) & ") REND " & IMG( -T ) & " : PT_TO_ANGLE VOIT LES ANGLES " & IMG( B )
          & " ET " & IMG( A ) & " DE PART ET D'AUTRE DE CETTE PENTE, ATTENDU " & IMG( K - 1 ) & " ET " & IMG( K ) );
      exception
        when others => ECHEC( "SLOPE_FROM_ANGLE(" & IMG( K ) & ") : EXCEPTION, OU UNE PENTE HORS DE PROPORTION" );
      end;
    end loop;
    begin												--| ANGLE_FROM_SLOPE : DE 1 A 180, ET L'ALLER ET RETOUR
      VERIFIE( ANGLE( 0 ) = 180, "ANGLE_FROM_SLOPE(0) REND " & IMG( ANGLE( 0 ) ) & ", ATTENDU 180" );
      VERIFIE( ANGLE( 1 ) = 180 and ANGLE( -1 ) = 180, "ANGLE_FROM_SLOPE D'UNE PENTE INFIME NE REND PAS 180" );
      VERIFIE( ANGLE( -DEUX_31 ) = 90 and ANGLE( DEUX_31 - 1 ) = 90, "ANGLE_FROM_SLOPE D'UNE PENTE EXTREME NE REND PAS 90" );
      VERIFIE( ANGLE( -UN_FIXE ) = 45 and ANGLE( UN_FIXE ) = 135, "ANGLE_FROM_SLOPE DE -1 ET DE 1 REND " & IMG( ANGLE( -UN_FIXE ) ) & " ET "
        & IMG( ANGLE( UN_FIXE ) ) & ", ATTENDU 45 ET 135" );
      for K in SHORT range 1 .. 179 loop
        R := ANGLE( PENTE( K ) );
        VERIFIE( R = K, "ANGLE_FROM_SLOPE( SLOPE_FROM_ANGLE(" & IMG( K ) & ") ) REND " & IMG( R ) );
      end loop;
    exception
      when others => ECHEC( "ANGLE_FROM_SLOPE LEVE UNE EXCEPTION" );
    end;
    for K in SHORT range 0 .. 89 loop									--| LE PASSAGE D'UN DEGRE AU SUIVANT SE FAIT AU DEMI-DEGRE
      SEUIL( K );
    end loop;
    for K in 1 .. 4 * NB_OPS loop									--| AU HASARD : L'ANGLE EST CELUI DE PT_TO_ANGLE (TRONQUE)
      begin											--| OU LE SUIVANT, ET LES DEUX SIGNES SE REPONDENT
        DX := LONG_LONG( HASARD( 60001 ) ) - 30000;
        DY := LONG_LONG( HASARD( 60001 ) ) - 30000;
        if DY = 0 then DY := 1; end if;
        P := ( 2 * abs DX * UN_FIXE + abs DY ) / ( 2 * abs DY );
        if ( DX < 0 ) /= ( DY < 0 ) then P := -P; end if;
        R := ANGLE( P );
        A := ANGLE_DE( SHORT( DX ), SHORT( DY ) ) mod 180;
        B := A + 1;
        if A = 0 then A := 180; end if;
        VERIFIE( R = A or R = B, "ANGLE_FROM_SLOPE(" & IMG( P ) & ") (" & IMG( DX ) & " SUR " & IMG( DY ) & ") REND " & IMG( R ) & ", PT_TO_ANGLE "
          & IMG( A ) & " OU " & IMG( B ) );
        B := ANGLE( -P );
        VERIFIE( R in 1 .. 180 and ( ( R = 180 and B = 180 ) or else B = 180 - R ), "ANGLE_FROM_SLOPE(" & IMG( P ) & ") REND " & IMG( R )
          & " ET CELUI DE LA PENTE OPPOSEE " & IMG( B ) );
      exception
        when others => ECHEC( "ANGLE_FROM_SLOPE LEVE UNE EXCEPTION (" & IMG( DX ) & " SUR " & IMG( DY ) & ")" );
      end;
    end loop;
  end ANGLES;

--______________________________________________________________________________________________________________________
--  SCENE 7 : LES ICONES, LES MOTIFS ET LES RESSOURCES

  package D_ICONES is
    COTE_PLAN		: constant		:= 96;
    subtype PLAN  is BITS_PLANE( 0 .. COTE_PLAN - 1, 0 .. COTE_PLAN - 1 );
    CADRE_PLAN		: constant RECT		:= ( ( H => 0, V => 0 ), ( H => COTE_PLAN, V => COTE_PLAN ) );
    COIN_ECRAN		: constant POINT		:= ( H => 584, V => 284 );				--| LE COIN DU CARRE D'ESSAI A L'ECRAN
    DESSIN, AVANT_TRACE, VOULU : PLAN;
  end D_ICONES;
  use D_ICONES;

  procedure PREPARE_PLAN ( DECOUPE :RECT ) is								--| LE PORT DU BANC SUR LE PLAN EN MEMOIRE, GRIS
    BM			: constant BIT_MAP		:= ( DESSIN'ADDRESS, COTE_PLAN / 8, CADRE_PLAN );
  begin
    SET_PORT( PORT_MODELE );
    SET_PORT_BITS( BM );
    CLIP_RECT( CADRE_PLAN );
    FILL_RECT( CADRE_PLAN, PAT_GRAY );
    CLIP_RECT( DECOUPE );
    AVANT_TRACE := DESSIN;
  end PREPARE_PLAN;

  procedure PHOTO is										--| LE CARRE D'ESSAI, LU A L'ECRAN
    DST			: BIT_MAP			:= ( DESSIN'ADDRESS, COTE_PLAN / 8, CADRE_PLAN );
  begin
    COPY_BITS( GLOBALES.SCREEN_BITMAP, DST, ( COIN_ECRAN, ( H => COIN_ECRAN.H + COTE_PLAN, V => COIN_ECRAN.V + COTE_PLAN ) ), CADRE_PLAN,
      SRC_COPY, null );
  end PHOTO;

  procedure COMPARE_ICONE ( BITS :ICON; R, DECOUPE :RECT; AVEC :BOOLEAN; OU :STRING ) is				--| DESSIN DOIT ETRE AVANT_TRACE, ET DANS R ET LA DECOUPE,
    LARGEUR		: constant SHORT		:= R.BOT_RIGHT.H - R.TOP_LEFT.H;			--| LA OU LE MASQUE VAUT 1, LES BITS DE L'ICONE MISE A
    HAUTEUR		: constant SHORT		:= R.BOT_RIGHT.V - R.TOP_LEFT.V;			--| L'ECHELLE (AVEC = FAUX : RIEN N'EST TRACE)
    SV, SH		: SHORT;
    FAUX_PIXELS		: NATURAL			:= 0;
  begin
    VOULU := AVANT_TRACE;
    if AVEC then
      for V in R.TOP_LEFT.V .. R.BOT_RIGHT.V - 1 loop
        for H in R.TOP_LEFT.H .. R.BOT_RIGHT.H - 1 loop
          if PT_IN_RECT( ( H => H, V => V ), DECOUPE ) and PT_IN_RECT( ( H => H, V => V ), CADRE_PLAN ) then
            SV := SHORT( LONG( V - R.TOP_LEFT.V ) * LONG( COTE_ICONE ) / LONG( HAUTEUR ) );
            SH := SHORT( LONG( H - R.TOP_LEFT.H ) * LONG( COTE_ICONE ) / LONG( LARGEUR ) );
            if BITS.MSK( SV, SH ) then VOULU( V, H ) := BITS.D( SV, SH ); end if;
          end if;
        end loop;
      end loop;
    end if;
    for V in PLAN'RANGE( 1 ) loop
      for H in PLAN'RANGE( 2 ) loop
        if DESSIN( V, H ) /= VOULU( V, H ) then FAUX_PIXELS := FAUX_PIXELS + 1; end if;
      end loop;
    end loop;
    VERIFIE( FAUX_PIXELS = 0, OU & " :" & NATURAL'IMAGE( FAUX_PIXELS ) & " PIXELS NE SONT PAS CEUX DE L'ICONE" );
  end COMPARE_ICONE;

  procedure TRACE_ICONE ( H :ICON_HDL; BITS :ICON; R, DECOUPE :RECT; AVEC :BOOLEAN; OU :STRING ) is			--| DANS LE PLAN EN MEMOIRE
  begin
    PREPARE_PLAN( DECOUPE );
    PLOT_ICON( R, H );
    COMPARE_ICONE( BITS, R, DECOUPE, AVEC, OU );
    SET_PORT( PORT_AVANT );
  exception
    when others => ECHEC( OU & " : PLOT_ICON LEVE UNE EXCEPTION" ); SET_PORT( PORT_AVANT );
  end TRACE_ICONE;

  procedure ICONES is
    use RESOURCES;
    PLEIN			: constant RECT		:= ( ( H => 10, V => 20 ), ( H => 10 + COTE_ICONE, V => 20 + COTE_ICONE ) );
    DOUBLE		: constant RECT		:= ( ( H => 16, V => 16 ), ( H => 16 + 2 * COTE_ICONE, V => 16 + 2 * COTE_ICONE ) );
    ETROITE		: constant RECT		:= ( ( H => 0, V => 0 ), ( H => 30, V => 40 ) );
    H			: ICON_HDL;
    HM			: MEMORY.HDL;
    ROM			: ICON;
    P			: PATTERN;
    PH			: PAT_HDL;
    RH, RV		: SHORT;
    A0			: ADDRESS;
    DEPART		: constant NATURAL		:= DEPLACES;
    procedure ESSAIE_MOTIF ( LISTE, INDICE :SHORT; ATTENDU :PATTERN ) is
    begin
      P := PAT_BLACK;
      if ATTENDU = PAT_BLACK then P := PAT_GRAY; end if;
      GET_IND_PATTERN( P, LISTE, INDICE );
      VERIFIE( P = ATTENDU, "GET_IND_PATTERN(" & IMG( LISTE ) & "," & IMG( INDICE ) & ") NE REND PAS LE MOTIF ATTENDU" );
    exception
      when others => ECHEC( "GET_IND_PATTERN(" & IMG( LISTE ) & "," & IMG( INDICE ) & ") LEVE UNE EXCEPTION" );
    end ESSAIE_MOTIF;
  begin
    SCENE( 7, "LES ICONES, LES MOTIFS ET LES RESSOURCES" );
    VERIFIE( AVEC_RESSOURCES, "LES RESSOURCES DU BANC N'ONT PAS PU ETRE POSEES" );
    begin												--| LES RESSOURCES PRESENTES ET ABSENTES
      H := GET_ICON( ICONE_BANC );
      VERIFIE( H = H_ICONE and H /= null, "GET_ICON NE REND PAS L'ICONE DU BANC" );
      VERIFIE( GET_ICON( ABSENTE ) = null, "GET_ICON D'UNE RESSOURCE ABSENTE NE REND PAS UNE POIGNEE NULLE" );
      VERIFIE( GET_ICON( DISK_ICON_ID ) /= null and GET_ICON( TRASH_FULL_ICON_ID ) /= null, "GET_ICON NE REND PAS LES ICONES DE LA ROM" );
      VERIFIE( PATTERNS."="( GET_PATTERN( ABSENTE ), null ), "GET_PATTERN D'UNE RESSOURCE ABSENTE NE REND PAS UNE POIGNEE NULLE" );
      VERIFIE( CURSORS."="( GET_CURSOR( ABSENTE ), null ), "GET_CURSOR D'UNE RESSOURCE ABSENTE NE REND PAS UNE POIGNEE NULLE" );
      VERIFIE( CURSORS."/="( GET_CURSOR( WATCH_CURSOR_ID ), null ) and CURSORS."/="( GET_CURSOR( ARROW_CURSOR_ID ), null ),
        "GET_CURSOR NE REND PAS LES CURSEURS DE LA ROM" );
      VERIFIE( PICTURES."="( GET_PICTURE( ABSENTE ), null ), "GET_PICTURE D'UNE RESSOURCE ABSENTE NE REND PAS UNE POIGNEE NULLE" );
      PH := PATTERNS.NEW_HANDLE;
      PH.all.all.O := MOTIFS_VOULUS.PATS( 2 );
      ADD_RESOURCE( PATTERNS.TO_HDL( PH ), ( 'P', 'A', 'T', ' ' ), MOTIFS_BANC, "" );
      VERIFIE( PATTERNS."="( GET_PATTERN( MOTIFS_BANC ), PH ) and then GET_PATTERN( MOTIFS_BANC ).all.all.O = MOTIFS_VOULUS.PATS( 2 ),
        "GET_PATTERN NE REND PAS LE MOTIF DU BANC" );
      RH := 0; RV := 0;
      SCREEN_RES( RH, RV );
      VERIFIE( RH = 72 and RV = 72, "SCREEN_RES REND " & IMG( RH ) & " ET " & IMG( RV ) );
    exception
      when others => ECHEC( "UNE LECTURE DE RESSOURCE LEVE UNE EXCEPTION" );
    end;
    for K in SHORT range 1 .. 3 loop									--| GET_IND_PATTERN : DANS LA LISTE ET A SES BORDS (HORS DE
      ESSAIE_MOTIF( MOTIFS_BANC, K, MOTIFS_VOULUS.PATS( K ) );						--| LA LISTE, LE MOTIF BLANC)
    end loop;
    ESSAIE_MOTIF( MOTIFS_BANC, 0, PAT_WHITE ); ESSAIE_MOTIF( MOTIFS_BANC, 4, PAT_WHITE ); ESSAIE_MOTIF( MOTIFS_BANC, -1, PAT_WHITE );
    ESSAIE_MOTIF( MOTIFS_BANC, SHORT'LAST, PAT_WHITE ); ESSAIE_MOTIF( MOTIFS_BANC, SHORT'FIRST, PAT_WHITE );
    ESSAIE_MOTIF( ABSENTE, 1, PAT_WHITE ); ESSAIE_MOTIF( ABSENTE, 0, PAT_WHITE );
    ESSAIE_MOTIF( 0, PAT_BLACK_NUM, PAT_BLACK ); ESSAIE_MOTIF( 0, PAT_GRAY_NUM, PAT_GRAY ); ESSAIE_MOTIF( 0, PAT_WHITE_NUM, PAT_WHITE );	--| LA LISTE 0 DE LA ROM
    ESSAIE_MOTIF( 0, 6, PAT_WHITE ); ESSAIE_MOTIF( 0, 0, PAT_WHITE );
    TRACE_ICONE( H_ICONE, ICONE_VOULUE, PLEIN, CADRE_PLAN, TRUE, "L'ICONE DU BANC" );				--| PLOT_ICON
    TRACE_ICONE( H_ICONE, ICONE_VOULUE, DOUBLE, CADRE_PLAN, TRUE, "L'ICONE DU BANC AU DOUBLE" );
    TRACE_ICONE( H_ICONE, ICONE_VOULUE, PLEIN, ETROITE, TRUE, "L'ICONE DU BANC DECOUPEE" );
    begin
      H := GET_ICON( DISK_ICON_ID );
      ROM := H.all.all.O;
      TRACE_ICONE( H, ROM, PLEIN, CADRE_PLAN, TRUE, "L'ICONE DU DISQUE (ROM)" );
    exception
      when others => ECHEC( "LA LECTURE DE L'ICONE DU DISQUE LEVE UNE EXCEPTION" );
    end;
    TRACE_ICONE( null, ICONE_VOULUE, PLEIN, CADRE_PLAN, FALSE, "UNE ICONE NULLE" );
    begin												--| UNE POIGNEE QUI N'EST PAS UNE RESSOURCE, PUIS VIDEE
      H := ICNS.NEW_HANDLE;
      H.all.all.O := ICONE_VOULUE;
      TRACE_ICONE( H, ICONE_VOULUE, PLEIN, CADRE_PLAN, TRUE, "UNE ICONE QUI N'EST PAS UNE RESSOURCE" );
      HM := EN_POIGNEE( H );
      EMPTY_HANDLE( HM );
      TRACE_ICONE( H, ICONE_VOULUE, PLEIN, CADRE_PLAN, FALSE, "UNE ICONE VIDEE DE SES DONNEES" );
    exception
      when others => ECHEC( "UNE ICONE QUI N'EST PAS UNE RESSOURCE : EXCEPTION" );
    end;
    begin												--| A L'ECRAN, DANS LE PORT DU GESTIONNAIRE DE FENETRES
      SET_PORT( PORT_AVANT );
      FILL_RECT( ( COIN_ECRAN, ( H => COIN_ECRAN.H + COTE_PLAN, V => COIN_ECRAN.V + COTE_PLAN ) ), PAT_GRAY );
      PHOTO;
      AVANT_TRACE := DESSIN;
      PLOT_ICON( ( ( H => COIN_ECRAN.H + PLEIN.TOP_LEFT.H, V => COIN_ECRAN.V + PLEIN.TOP_LEFT.V ),
        ( H => COIN_ECRAN.H + PLEIN.BOT_RIGHT.H, V => COIN_ECRAN.V + PLEIN.BOT_RIGHT.V ) ), H_ICONE );
      PHOTO;
      COMPARE_ICONE( ICONE_VOULUE, PLEIN, CADRE_PLAN, TRUE, "L'ICONE DU BANC A L'ECRAN" );
    exception
      when others => ECHEC( "L'ICONE DU BANC A L'ECRAN : EXCEPTION" );
    end;
    begin												--| EN ZONE SERREE : LE BLOC DE L'ICONE EST DEPLACE PAR LA
      for K in 1 .. 6 loop										--| PREMIERE ALLOCATION DU TRACE
        PREPARE_PLAN( CADRE_PLAN );
        A0 := EN_POIGNEE( H_ICONE ).all;
        ARME( EN_POIGNEE( H_ICONE ) );
        PLOT_ICON( PLEIN, H_ICONE );
        DESARME;
        if EN_POIGNEE( H_ICONE ).all /= A0 then DEPLACES := DEPLACES + 1; end if;
        COMPARE_ICONE( ICONE_VOULUE, PLEIN, CADRE_PLAN, TRUE, "L'ICONE DU BANC EN ZONE SERREE" );
        VERIFIE( H_ICONE.all.all.O = ICONE_VOULUE, "L'ICONE DU BANC EST ABIMEE APRES UN TRACE EN ZONE SERREE" );
      end loop;
      SET_PORT( PORT_AVANT );
      VERIFIE( DEPLACES > DEPART, "LA ZONE SERREE N'A PAS DEPLACE LE BLOC DE L'ICONE" );
    exception
      when others => DESARME; ECHEC( "L'ICONE DU BANC EN ZONE SERREE : EXCEPTION" ); SET_PORT( PORT_AVANT );
    end;
    begin												--| L'ICONE PURGEE : ELLE EST RELUE DANS SON FICHIER
      HM := EN_POIGNEE( H_ICONE );
      EMPTY_HANDLE( HM );
      TRACE_ICONE( H_ICONE, ICONE_VOULUE, PLEIN, CADRE_PLAN, TRUE, "L'ICONE DU BANC PURGEE" );
    exception
      when others => ECHEC( "L'ICONE DU BANC PURGEE : EXCEPTION" );
    end;
  end ICONES;

--______________________________________________________________________________________________________________________
--  SCENE 8 : LES CHAINES EN ZONE SERREE

  procedure SERREES is										--| LA CHAINE DONNEE EST DANS UN BLOC RELOGEABLE, QUE LA
    SRC			: STRING_HDL;								--| PREMIERE ALLOCATION DE LA ROUTINE DEPLACE
    H			: STRING_HDL;
    COPIE			: constant STRING		:= LONGUE( 3000 );
    R			: NATURAL;
    A0			: ADDRESS;
    DEPART		: constant NATURAL		:= DEPLACES;
    procedure SERRE is
    begin
      A0 := EN_POIGNEE( SRC ).all;
      ARME( EN_POIGNEE( SRC ) );
    end SERRE;
    procedure LACHE is
    begin
      DESARME;
      if EN_POIGNEE( SRC ).all /= A0 then DEPLACES := DEPLACES + 1; end if;
      VERIFIE( STRING( SRC.all.all.T( 1 .. 3000 ) ) = COPIE, "LA CHAINE DONNEE EST ABIMEE" );
    end LACHE;
  begin
    SCENE( 8, "LES CHAINES EN ZONE SERREE" );
    SRC := LISTE_DE( COPIE );
    for K in 1 .. 4 loop
      declare											--| LA CHAINE EST DONNEE PAR UNE VUE POSEE SUR LE BLOC : LA
        ICI		    : constant ADDRESS	    := SRC.all.all.T( 1 )'ADDRESS;			--| ROUTINE EN RECOIT L'ADRESSE
        VUE		    : STRING( 1 .. 3000 );
        for VUE use at ICI;
      begin
        begin
          SERRE;
          H := NEW_STRING( VUE( 1 .. 2500 ) );
          LACHE;
          COMPARE_CHAINE( H, COPIE( 1 .. 2500 ), "NEW_STRING D'UNE CHAINE QUI BOUGE" );
          if H /= null then STRS.DISPOS_HANDLE( H ); end if;
        exception
          when others => DESARME; ECHEC( "NEW_STRING D'UNE CHAINE QUI BOUGE LEVE UNE EXCEPTION" );
        end;
      end;
      declare
        ICI		    : constant ADDRESS	    := SRC.all.all.T( 1 )'ADDRESS;
        VUE		    : STRING( 1 .. 3000 );
        for VUE use at ICI;
      begin
        begin
          H := NEW_STRING( "x" );
          SERRE;
          SET_STRING( H, VUE );
          LACHE;
          COMPARE_CHAINE( H, COPIE, "SET_STRING D'UNE CHAINE QUI BOUGE" );
          if H /= null then STRS.DISPOS_HANDLE( H ); end if;
        exception
          when others => DESARME; ECHEC( "SET_STRING D'UNE CHAINE QUI BOUGE LEVE UNE EXCEPTION" );
        end;
      end;
      declare
        ICI		    : constant ADDRESS	    := SRC.all.all.T( 1 )'ADDRESS;
        VUE		    : STRING( 1 .. 3000 );
        for VUE use at ICI;
      begin
        begin
          POSE_TEXTE( "debut fin" );
          SERRE;
          R := MUNGER( HT, 7, "", 1, 0, VUE, 201, 2000 );
          LACHE;
          VERIFIE( R = 2007, "MUNGER D'UNE CHAINE QUI BOUGE REND" & NATURAL'IMAGE( R ) & ", ATTENDU 2007" );
          COMPARE_CHAINE( HT, "debut " & COPIE( 201 .. 2200 ) & "fin", "MUNGER D'UNE CHAINE QUI BOUGE" );
        exception
          when others => DESARME; ECHEC( "MUNGER D'UNE CHAINE QUI BOUGE LEVE UNE EXCEPTION" );
        end;
      end;
      declare
        ICI		    : constant ADDRESS	    := SRC.all.all.T( 1 )'ADDRESS;
        VUE		    : STRING( 1 .. 3000 );
        for VUE use at ICI;
      begin
        begin
          POSE_TEXTE( COPIE( 1 .. 300 ) & "abc" );
          SERRE;
          R := MUNGER( HT, 1, VUE, 291, 10, VUE, 1, 3000 );
          LACHE;
          VERIFIE( R = 3291, "MUNGER D'UNE CIBLE ET D'UNE REMPLACANTE QUI BOUGENT REND" & NATURAL'IMAGE( R ) & ", ATTENDU 3291" );
          COMPARE_CHAINE( HT, COPIE( 1 .. 290 ) & COPIE & "abc", "MUNGER D'UNE CIBLE ET D'UNE REMPLACANTE QUI BOUGENT" );
        exception
          when others => DESARME; ECHEC( "MUNGER D'UNE CIBLE ET D'UNE REMPLACANTE QUI BOUGENT LEVE UNE EXCEPTION" );
        end;
      end;
    end loop;
    if HT /= null then STRS.DISPOS_HANDLE( HT ); end if;
    STRS.DISPOS_HANDLE( SRC );
    VERIFIE( DEPLACES > DEPART, "LA ZONE SERREE N'A DEPLACE AUCUN BLOC (" & IMG( ARMEMENTS ) & " ARMEMENTS)" );
  end SERREES;

--______________________________________________________________________________________________________________________
--  SCENE 9 : SHIELD_CURSOR

  package D_CURSEUR is
    COTE_VUE		: constant		:= 40;
    subtype VUE  is BITS_PLANE( 0 .. COTE_VUE - 1, 0 .. COTE_VUE - 1 );
  end D_CURSEUR;
  use D_CURSEUR;

  function  NOIRS ( C :POINT ) return NATURAL is								--| LES PIXELS NOIRS DE L'ECRAN AUTOUR DE C, LUS PAR LE
    V			: VUE			:= ( others => ( others => FALSE ) );			--| PILOTE (LE CURSEUR Y EST S'IL EST MONTRE)
    N			: NATURAL			:= 0;
  begin
    VIDEO_DRVR.READ_LINES( ( V'ADDRESS, COTE_VUE / 8, ( ( H => 0, V => 0 ), ( H => COTE_VUE, V => COTE_VUE ) ) ),
      ( H => C.H - COTE_VUE / 2, V => C.V - COTE_VUE / 2 ), ( H => 0, V => 0 ), COTE_VUE, COTE_VUE );
    for I in VUE'RANGE( 1 ) loop
      for J in VUE'RANGE( 2 ) loop
        if V( I, J ) then N := N + 1; end if;
      end loop;
    end loop;
    return N;
  end NOIRS;

  procedure BLANCHIT ( C :POINT ) is									--| DU BLANC AUTOUR DE C : LE CURSEUR S'Y VOIT
  begin
    SET_PORT( PORT_AVANT );
    FILL_RECT( ( ( H => C.H - COTE_VUE / 2, V => C.V - COTE_VUE / 2 ), ( H => C.H + COTE_VUE / 2, V => C.V + COTE_VUE / 2 ) ), PAT_WHITE );
  end BLANCHIT;

  procedure AMENE ( X, Y :SHORT ) is									--| LE SCRIPT AMENE LE POINTEUR EN X, Y
    M			: POINT;
  begin
    NA := NA + 1;
    DIT( "ACTION" & NATURAL'IMAGE( NA ) & " M " & IMG( X ) & " " & IMG( Y ) );
    for I in 1 .. 160 loop
      M := GET_MOUSE;
      exit when M.H = X and M.V = Y;
      delay 0.05;
    end loop;
    delay 0.1;
    VERIFIE( M.H = X and M.V = Y, "LE POINTEUR N'EST PAS VENU EN " & IMG( X ) & "," & IMG( Y ) & " (IL EST EN " & IMG( M.H ) & "," & IMG( M.V ) & ")" );
  end AMENE;

  procedure CURSEUR is
    M			: POINT;
    NUL			: constant POINT		:= ( H => 0, V => 0 );
    LOIN			: constant RECT		:= ( ( H => 10, V => 10 ), ( H => 60, V => 60 ) );
    function  AUTOUR ( C :POINT; MARGE :SHORT ) return RECT is
    begin
      return ( ( H => C.H - MARGE, V => C.V - MARGE ), ( H => C.H + MARGE, V => C.V + MARGE ) );
    end AUTOUR;
    procedure ESSAIE ( R :RECT; DECALAGE :POINT; CACHE :BOOLEAN; OU :STRING ) is				--| SHIELD_CURSOR CACHE OU NON LE CURSEUR ; SHOW_CURSOR LE
    begin												--| REMONTRE
      SHIELD_CURSOR( R, DECALAGE );
      VERIFIE( ( NOIRS( M ) = 0 ) = CACHE, "SHIELD_CURSOR, " & OU & " : LE CURSEUR EST " & BOOLEAN'IMAGE( NOIRS( M ) > 0 ) & " (VISIBLE)" );
      SHOW_CURSOR;
      VERIFIE( NOIRS( M ) > 0, "SHIELD_CURSOR, " & OU & " : SHOW_CURSOR NE REMONTRE PAS LE CURSEUR" );
    exception
      when others => ECHEC( "SHIELD_CURSOR, " & OU & " : EXCEPTION" );
    end ESSAIE;
  begin
    SCENE( 9, "SHIELD_CURSOR" );
    AMENE( 500, 400 );
    M := ( H => 500, V => 400 );
    BLANCHIT( M );
    VERIFIE( NOIRS( M ) > 0, "LE CURSEUR NE SE VOIT PAS AU DEPART" );
    ESSAIE( LOIN, NUL, FALSE, "UN RECTANGLE LOIN DU CURSEUR" );
    ESSAIE( AUTOUR( M, 30 ), NUL, TRUE, "UN RECTANGLE AUTOUR DU CURSEUR" );
    ESSAIE( ( ( H => M.H + 100, V => M.V - 70 ), ( H => M.H + 160, V => M.V - 10 ) ), ( H => 130, V => -40 ), TRUE,	--| LE RECTANGLE EST DECALE DE
      "UN RECTANGLE AMENE SUR LE CURSEUR PAR LE DECALAGE" );						--| L'OPPOSE DU POINT DONNE
    ESSAIE( AUTOUR( M, 30 ), ( H => 130, V => -40 ), FALSE, "UN RECTANGLE ECARTE DU CURSEUR PAR LE DECALAGE" );
    ESSAIE( ( ( H => M.H + 15, V => M.V - 30 ), ( H => M.H + 60, V => M.V + 30 ) ), NUL, FALSE,			--| LA FLECHE (POINT CHAUD 1, 1) OCCUPE LES
      "UN RECTANGLE CONTRE LE BORD DROIT DU CURSEUR" );							--| COLONNES M.H - 1 A M.H + 14
    ESSAIE( ( ( H => M.H + 14, V => M.V - 30 ), ( H => M.H + 60, V => M.V + 30 ) ), NUL, TRUE, "UN RECTANGLE QUI MORD LE BORD DROIT DU CURSEUR" );
    ESSAIE( ( ( H => M.H - 60, V => M.V - 30 ), ( H => M.H - 1, V => M.V + 30 ) ), NUL, FALSE, "UN RECTANGLE CONTRE LE BORD GAUCHE DU CURSEUR" );
    ESSAIE( ( ( H => M.H - 60, V => M.V - 30 ), ( H => M.H, V => M.V + 30 ) ), NUL, TRUE, "UN RECTANGLE QUI MORD LE BORD GAUCHE DU CURSEUR" );
    ESSAIE( ( ( H => M.H - 30, V => M.V + 15 ), ( H => M.H + 30, V => M.V + 60 ) ), NUL, FALSE, "UN RECTANGLE CONTRE LE BAS DU CURSEUR" );
    ESSAIE( ( ( H => M.H - 30, V => M.V + 14 ), ( H => M.H + 30, V => M.V + 60 ) ), NUL, TRUE, "UN RECTANGLE QUI MORD LE BAS DU CURSEUR" );
    ESSAIE( ( ( H => M.H - 30, V => M.V - 60 ), ( H => M.H + 30, V => M.V - 1 ) ), NUL, FALSE, "UN RECTANGLE CONTRE LE HAUT DU CURSEUR" );
    ESSAIE( ( ( H => M.H - 30, V => M.V - 60 ), ( H => M.H + 30, V => M.V ) ), NUL, TRUE, "UN RECTANGLE QUI MORD LE HAUT DU CURSEUR" );
    ESSAIE( ( M, M ), NUL, FALSE, "UN RECTANGLE VIDE" );
    begin												--| LES NIVEAUX : SHIELD_CURSOR DESCEND TOUJOURS D'UN NIVEAU
      HIDE_CURSOR;
      SHIELD_CURSOR( AUTOUR( M, 30 ), NUL );
      SHOW_CURSOR;
      VERIFIE( NOIRS( M ) = 0, "APRES HIDE_CURSOR ET SHIELD_CURSOR, UN SEUL SHOW_CURSOR REMONTRE LE CURSEUR" );
      SHOW_CURSOR;
      VERIFIE( NOIRS( M ) > 0, "APRES HIDE_CURSOR ET SHIELD_CURSOR, DEUX SHOW_CURSOR NE REMONTRENT PAS LE CURSEUR" );
      HIDE_CURSOR;
      SHIELD_CURSOR( LOIN, NUL );
      SHOW_CURSOR;
      VERIFIE( NOIRS( M ) = 0, "APRES HIDE_CURSOR ET SHIELD_CURSOR AU LOIN, UN SEUL SHOW_CURSOR REMONTRE LE CURSEUR" );
      SHOW_CURSOR;
      VERIFIE( NOIRS( M ) > 0, "APRES HIDE_CURSOR ET SHIELD_CURSOR AU LOIN, DEUX SHOW_CURSOR NE REMONTRENT PAS LE CURSEUR" );
    exception
      when others => ECHEC( "SHIELD_CURSOR APRES HIDE_CURSOR : EXCEPTION" );
    end;
    begin												--| LE CURSEUR HORS DU RECTANGLE RESTE VISIBLE TANT QUE LA
      BLANCHIT( ( H => 540, V => 430 ) );								--| SOURIS NE BOUGE PAS ; IL EST CACHE DES QU'ELLE BOUGE,
      SHIELD_CURSOR( LOIN, NUL );									--| JUSQU'A SHOW_CURSOR
      VERIFIE( NOIRS( M ) > 0, "SHIELD_CURSOR AU LOIN CACHE LE CURSEUR IMMOBILE" );
      AMENE( 540, 430 );
      VERIFIE( NOIRS( M ) = 0, "LE CURSEUR RESTE A SON ANCIENNE PLACE APRES LE MOUVEMENT" );
      VERIFIE( NOIRS( ( H => 540, V => 430 ) ) = 0, "SHIELD_CURSOR AU LOIN, PUIS LA SOURIS BOUGE : LE CURSEUR N'EST PAS CACHE" );
      SHOW_CURSOR;
      VERIFIE( NOIRS( ( H => 540, V => 430 ) ) > 0, "SHIELD_CURSOR AU LOIN, LA SOURIS BOUGE, SHOW_CURSOR : LE CURSEUR NE REVIENT PAS" );
    exception
      when others => ECHEC( "SHIELD_CURSOR PUIS UN MOUVEMENT : EXCEPTION" );
    end;
    NA := NA + 1;
    DIT( "ACTION" & NATURAL'IMAGE( NA ) & " M 1020 760" );							--| LE POINTEUR RANGE
  end CURSEUR;

--______________________________________________________________________________________________________________________

  function  JOUE ( N :POSITIVE ) return BOOLEAN is							--| SEULE : 0 TOUTES LES SCENES, N LA SCENE N,
  begin												--| -N TOUTES SAUF LA SCENE N
    return SEULE = 0 or SEULE = N or ( SEULE < 0 and SEULE /= -N );
  end JOUE;

  procedure BUREAU is
  begin
    MOI := CUR_TSK;											--| LE BANC EST LE BUREAU
    GLOBALES.FINDER_TSK := MOI;
    GLOBALES.INTERACTIVE_TSK := MOI;
    GLOBALES.INTERACTABLES := NO_TSK;
    SET_GADR( MOI, MES_GLOBALES'ADDRESS );

    declare
      NB_DRIVERS		  : constant SHORT		  := RESOURCES.COUNT_RESOURCES( ( 'D', 'R', 'V', 'R' ) );
      DRVR		  : DEVICES.DRIVER;
      RES_H		  : MEMORY.HDL;
      ID			  : SHORT;
      RTYP		  : TYPES.RES_TYPE;
      NAME		  : STRING( 1 .. 32 );
    begin
      for I in 1 .. NB_DRIVERS loop
        RES_H := RESOURCES.GET_IND_RESOURCE( ( 'D', 'R', 'V', 'R' ), I );
        RESOURCES.GET_RES_INFO( RES_H, ID, RTYP, NAME );
        DEVICES.OPEN_DRIVER( DRVR, ID );
      end loop;
    end;
    SET_EVENT_MASK( EVERY_EVENT );
    PORT_AVANT := GET_W_MGR_PORT;
    SET_PORT( PORT_AVANT );

    declare											--| LE VOLUME INSERE : SON DISK_EVENT
      E			  : EVENT_RECORD;
    begin
      for I in 1 .. 200 loop
        GET_OS_EVENT( NONE + DISK_EVENT, E );
        exit when E.WHAT = DISK_EVENT;
        delay 0.05;
      end loop;
    end;

    declare
      F			  : TEXT_IO.FILE_TYPE;
      package ENTIERS  is new TEXT_IO.INTEGER_IO( INTEGER );
    begin
      TEXT_IO.OPEN( F, TEXT_IO.IN_FILE, "ESSAI_OUTILS.PARAM" );
      ENTIERS.GET( F, GRAINE ); ENTIERS.GET( F, NB_OPS ); ENTIERS.GET( F, SEULE );
      TEXT_IO.CLOSE( F );
    exception
      when others => null;
    end;
    GERME := LONG( GRAINE );

    SET_GROW_ZONE( GAGNE_DE_LA_PLACE'ADDRESS );
    CALIBRE;
    OPEN_PORT( PORT_MODELE );
    SET_PORT( PORT_AVANT );
    PREPARE_RESSOURCES;
    SET_PORT( PORT_AVANT );

    if JOUE( 1 ) then begin VIRGULE_FIXE; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if JOUE( 2 ) then begin BITS; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if JOUE( 3 ) then begin CHAINES; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if JOUE( 4 ) then begin MUNGERS; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if JOUE( 5 ) then begin COMPACTAGE; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if JOUE( 6 ) then begin ANGLES; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    SET_PORT( PORT_AVANT );
    if JOUE( 7 ) then begin ICONES; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    DESARME; SET_PORT( PORT_AVANT );
    if JOUE( 8 ) then begin SERREES; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    DESARME; SET_PORT( PORT_AVANT );
    if JOUE( 9 ) then begin CURSEUR; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if ECHECS_SCENE > 0 then DIT( "  " & IMG( ECHECS_SCENE ) & " ECHEC(S)" ); end if;

    NA := NA + 1;
    DIT( "ACTION" & NATURAL'IMAGE( NA ) & " FIN" );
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
    STK_SIZE		: constant SBYTES		:= 128 * 1024;
    HEAP_SIZE		: constant SBYTES		:= 1024 * 1024 - STK_SIZE;
    function TO_ADDRESS  is new UNCHECKED_CONVERSION( ZONE, ADDRESS );
  begin
    MES_GLOBALES.MEM_SIZE := 1024 * 1024;
    MES_GLOBALES.STK_SIZE := STK_SIZE;
    NEW_ZONE( HEAP_SIZE, STK_SIZE );
    NOYAU.GO( "Finder", HEAP_SIZE, STK_SIZE, OFFSET_ADDRESS( TO_ADDRESS( GET_ZONE ), INT( MES_GLOBALES.MEM_SIZE ) ),
      BUREAU'ADDRESS );
  end GO;

end  BANC_OUTILS;
