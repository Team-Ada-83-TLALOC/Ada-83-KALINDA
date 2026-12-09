--        BANC_MENUS                    BANC DE MENUS (LOT 6P), SANS BUREAU (PROGRAMME PRINCIPAL : ESSAI_MENUS)
--
--        LANCE PAR scripts/essai_menus.sh, UNE GRAINE PAR EXECUTION. L'ENTREE STANDARD DONNE "I FA" ; LE FICHIER
--        ESSAI_MENUS.PARAM DU REPERTOIRE COURANT DONNE LA GRAINE, LE NOMBRE D'OPERATIONS DE LA SCENE AU HASARD ET LA SCENE
--        A JOUER SEULE (0 : TOUTES).
--
--        LE BANC TIENT LA PLACE DU BUREAU (COMME BANC_CONTROLES). IL TIENT UN MODELE DE SIX MENUS (NUMERO, TITRE, MENU
--        ACTIF OU NON, ET POUR CHAQUE LIGNE SON TEXTE, SON EQUIVALENT CLAVIER, SA MARQUE, SON ICONE, SON STYLE, ACTIVE OU
--        NON), DE LA BARRE (LES MENUS DANS L'ORDRE) ET DU MENU ALLUME. APRES CHAQUE OPERATION, CONTROLE COMPARE LE SYSTEME
--        AU MODELE :
--          - LE PORT COURANT N'A PAS CHANGE ;
--          - CHAQUE MENU : COUNT_M_ITEM, ET POUR CHAQUE LIGNE GET_ITEM, GET_ITEM_MARK, GET_ITEM_ICON, GET_ITEM_STYLE ;
--          - LA BARRE : GET_M_HDL POUR LES NUMEROS DE -1 A 9 ;
--          - L'ECRAN : LES VINGT LIGNES DE LA BARRE, LUES A L'ECRAN, CONTRE LA BARRE QUE LE MODELE TRACE DANS UN PLAN EN
--            MEMOIRE (LES TITRES A LEUR PLACE, LE TITRE D'UN MENU INACTIF GRISE, LE TITRE DU MENU ALLUME INVERSE).
--        LES LIGNES ACTIVES OU NON SE LISENT PAR MENU_KEY (CHAQUE LIGNE PEUT AVOIR UN EQUIVALENT) ET PAR MENU_SELECT.
--
--        LES REGLES ATTENDUES SONT CELLES DU LOT 6P (INSIDE MACINTOSH I-339, "THE MENU MANAGER", ET LES DECISIONS DE
--        VINCENT) : LE NUMERO DONNE A NEW_MENU EST CELUI QUE RENDENT MENU_SELECT ET MENU_KEY ET QUE PRENNENT HILITE_MENU,
--        DELETE_MENU, GET_M_HDL ET INSERT_MENU ; LES MENUS DU SYSTEME ONT LES NUMEROS 1 ET 2 ; LA LIGNE 0 DESIGNE LE MENU
--        ENTIER (31 LIGNES AU PLUS) ; UNE LIGNE DONT LE TEXTE COMMENCE PAR # EST UNE SEPARATION ; GET_MENU ET ADD_RES_NAMES
--        NE SONT PAS FAITS.
--
--        A LA SCENE 5, LE BANC ECRIT "SONDE N X Y L H MIN MAX" (LA PART DE NOIR, EN CENTIEMES, ATTENDUE DANS UN RECTANGLE DE
--        L'ECRAN PENDANT QUE LE MENU EST DEROULE) PUIS "ACTION N X0 Y0 X1 Y1 ..." : LE SCRIPT ENFONCE LE BOUTON EN (X0, Y0),
--        MENE LE POINTEUR AUX POINTS SUIVANTS, PREND UNE CAPTURE ET Y LIT LES SONDES, PUIS RELACHE.
--
--        SORTIE : "SCENE N TITRE", DES LIGNES "  ECHEC ..." (LES DIX PREMIERES PAR SCENE), "  N ECHEC(S)" PAR SCENE EN
--        ECHEC, LES LIGNES "SONDE" ET "ACTION" POUR LE SCRIPT, PUIS "BILAN N ECHEC(S)".

with TEXT_IO, SYSTEM, UNCHECKED_CONVERSION, CALENDAR;
with ASM_CODE, TYPES, MEMORY, KALINDA, GLOBALES;
use  TYPES, KALINDA;

          package body	BANC_MENUS	is

  use MEMORY, NOYAU, EVENTS, DRAW, WINDOWS, MENUS;

  MOI			  : TSK;
  MES_GLOBALES		  : GLOBALES.PROG_TASK_GLOBS;
  ECHECS, ECHECS_SCENE	  : NATURAL		  := 0;
  GRAINE, NB_OPS		  : INTEGER		  := 1;
  SEULE			  : INTEGER		  := 0;						--| UNE SCENE SEULEMENT (0 : TOUTES)
  GERME			  : LONG			  := 1;

  function  EN_POIGNEE	  is new UNCHECKED_CONVERSION( MENUS.MENU, MEMORY.HDL );
  function  EN_POIGNEE	  is new UNCHECKED_CONVERSION( MENUS.MBAR, MEMORY.HDL );

  LARGEUR_ECRAN		  : constant		  := 1024;
  HB			  : constant		  := 20;						--| HAUTEUR DE LA BARRE
  HL			  : constant		  := 18;						--| HAUTEUR D'UNE LIGNE
  DEPART			  : constant		  := 7;						--| GAUCHE DU PREMIER TITRE
  MARGE			  : constant		  := 8;						--| DE PART ET D'AUTRE D'UN TITRE
  L_MARQUE		  : constant		  := 13;
  L_EQUIV			  : constant		  := 28;
  MAXL			  : constant		  := 31;						--| LIGNES PAR MENU
  NBM			  : constant		  := 6;						--| MENUS DU MODELE
  MAXB			  : constant		  := 16;						--| MENUS DANS UNE BARRE, CEUX DU SYSTEME COMPRIS
  COCHE			  : constant CHARACTER	  := CHARACTER'VAL( 18 );
  PLUME			  : constant CHARACTER	  := CHARACTER'VAL( 20 );
  CADRE_BARRE		  : constant RECT		  := ( ( H => 0, V => 0 ), ( H => LARGEUR_ECRAN, V => HB ) );
  SANS_STYLE		  : constant STYLE		  := ( others => FALSE );

  subtype PLAN_BARRE	  is BITS_PLANE( 0 .. HB - 1, 0 .. LARGEUR_ECRAN - 1 );
  subtype NUM_M		  is INTEGER range 1 .. NBM;

  type LIGNE		  is record
                                  TEXTE		  : STRING( 1 .. 255 );
                                  LEN		  : NATURAL;
                                  EQUIV, MARQUE	  : CHARACTER;
                                  ICONE		  : NATURAL;
                                  FACE		  : STYLE;
                                  ACTIVE	  : BOOLEAN;
                                end record;
  type LIGNES		  is array ( 1 .. MAXL ) of LIGNE;
  type MODELE		  is record
                                  M		  : MENU;							--| NO_MENU : PAS DE MENU
                                  ID		  : MENU_ID;
                                  TITRE		  : STRING( 1 .. 255 );
                                  LT		  : NATURAL;
                                  ACTIF		  : BOOLEAN;
                                  NB		  : NATURAL;
                                  L		  : LIGNES;
                                end record;

  X			  : array ( NUM_M ) of MODELE;
  BARRE			  : array ( 1 .. MAXB ) of NATURAL;						--| LES MENUS DU MODELE DANS LA BARRE, DE GAUCHE
  NB_BARRE		  : NATURAL		  := 0;						--| A DROITE, APRES LES DEUX DU SYSTEME
  ALLUME			  : MENU_ID		  := 0;
  A_JOUR			  : BOOLEAN		  := FALSE;					--| L'ECRAN MONTRE LA BARRE DU MODELE
  SANS_GET_ITEM, SANS_GET_M_HDL : BOOLEAN		  := FALSE;					--| ROUTINES QUI NE RENDENT RIEN : DITES UNE FOIS
  PORT_AVANT		  : GRAF_PORT;
  PORT_MODELE		  : GRAF_PORT;
  VU, VOULU		  : PLAN_BARRE;

  RESERVES		  : array ( 1 .. 300 ) of MEMORY.HDL;						--| BLOCS D'UN EN-TETE, SOUS LES MENUS
  NB_RESERVES		  : NATURAL		  := 0;
  ARMEMENTS, DEPLACES	  : NATURAL		  := 0;
  RESTE_ARME		  : LONG			  := 0;
  COUSSIN			  : MEMORY.HDL		  := null;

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
    if ECHECS_SCENE <= 10 then
      DIT( "  ECHEC " & S );
    end if;
  end ECHEC;

  procedure ECHEC_DIT ( S :STRING ) is									--| UN ECHEC TOUJOURS ECRIT
  begin
    ECHECS := ECHECS + 1;
    ECHECS_SCENE := ECHECS_SCENE + 1;
    DIT( "  ECHEC " & S );
  end ECHEC_DIT;

  procedure VERIFIE ( B :BOOLEAN; S :STRING ) is
  begin
    if not B then ECHEC( S ); end if;
  end VERIFIE;

  function  IMG ( N :LONG ) return STRING is
    S			  : constant STRING		  := LONG'IMAGE( N );
  begin
    if N >= 0 then return S( S'FIRST + 1 .. S'LAST ); end if;
    return S;
  end IMG;

  function  IMG ( N :INTEGER ) return STRING is
  begin
    return IMG( LONG( N ) );
  end IMG;

  function  IMG ( C :COORD ) return STRING is
  begin
    return "(" & IMG( LONG( C.MI ) ) & "," & IMG( LONG( C.LI ) ) & ")";
  end IMG;

  function  LISIBLE ( S :STRING ) return STRING is							--| LES CARACTERES DE COMMANDE EN ?
    R			  : STRING( 1 .. S'LENGTH )	  := S;
  begin
    for I in R'RANGE loop
      if R( I ) < ' ' or R( I ) > '~' then R( I ) := '?'; end if;
    end loop;
    if R'LENGTH > 40 then return R( 1 .. 40 ) & "..."; end if;
    return R;
  end LISIBLE;

  function  HASARD ( N :POSITIVE ) return NATURAL is							--| 0 .. N - 1 (LEHMER, METHODE DE SCHRAGE)
  begin
    GERME := 16807 * ( GERME mod 127773 ) - 2836 * ( GERME / 127773 );
    if GERME <= 0 then GERME := GERME + 2147483647; end if;
    return NATURAL( GERME mod LONG( N ) );
  end HASARD;

  procedure SCENE ( N :POSITIVE; TITRE :STRING ) is
  begin
    if ECHECS_SCENE > 0 then DIT( "  " & IMG( LONG( ECHECS_SCENE ) ) & " ECHEC(S)" ); end if;
    ECHECS_SCENE := 0;
    DIT( "SCENE" & POSITIVE'IMAGE( N ) & " " & TITRE );
  end SCENE;

  function  CAPITALE ( C :CHARACTER ) return CHARACTER is
  begin
    if C in 'a' .. 'z' then return CHARACTER'VAL( CHARACTER'POS( C ) - 32 ); end if;
    return C;
  end CAPITALE;

  function  NOM ( K :NUM_M ) return STRING is
  begin
    return "M" & IMG( K ) & "(" & IMG( LONG( X( K ).ID ) ) & ")";
  end NOM;

--______________________________________________________________________________________________________________________
--        LE MODELE

  function  SEPARATION ( L :LIGNE ) return BOOLEAN is
  begin
    return L.LEN > 0 and then L.TEXTE( 1 ) = '#';
  end SEPARATION;

  procedure AJOUTE ( K :NUM_M; DATA :STRING ) is								--| CE QUE APPEND_MENU DOIT FAIRE DE DATA
    D			  : constant STRING( 1 .. DATA'LENGTH ) := DATA;
    I			  : NATURAL		  := 1;
    N			  : LIGNE;
    C			  : CHARACTER;
    procedure NEUVE is
    begin
      N := ( TEXTE => ( others => ' ' ), LEN => 0, EQUIV => ASCII.NUL, MARQUE => ASCII.NUL, ICONE => 0, FACE => SANS_STYLE,
             ACTIVE => TRUE );
    end NEUVE;
    procedure RANGE_LA is										--| UNE LIGNE SANS TEXTE N'EXISTE PAS ; AU-DELA
    begin												--| DE 31, LES LIGNES SONT PERDUES
      if N.LEN > 0 and X( K ).NB < MAXL then
        X( K ).NB := X( K ).NB + 1;
        X( K ).L( X( K ).NB ) := N;
      end if;
      NEUVE;
    end RANGE_LA;
  begin
    NEUVE;
    while I <= D'LAST loop
      C := D( I );
      if C = ';' or C = ASCII.CR then
        RANGE_LA;
      elsif C = '(' then
        N.ACTIVE := FALSE;
      elsif C = '^' or C = '!' or C = '<' or C = '/' then
        if I < D'LAST then										--| SANS SON CARACTERE, EN FIN DE DATA : RIEN
          I := I + 1;
          case C is
            when '^' => if D( I ) in '1' .. '9' then N.ICONE := CHARACTER'POS( D( I ) ) - CHARACTER'POS( '0' ); end if;
            when '!' => N.MARQUE := D( I );
            when '/' => N.EQUIV := D( I );
            when others =>
              case CAPITALE( D( I ) ) is
                when 'B' => N.FACE( BOLD ) := TRUE;
                when 'I' => N.FACE( ITALIC ) := TRUE;
                when 'U' => N.FACE( UNDERLINE ) := TRUE;
                when 'O' => N.FACE( OUTLINE ) := TRUE;
                when 'S' => N.FACE( SHADOW ) := TRUE;
                when others => null;
              end case;
          end case;
        end if;
      elsif N.LEN < 255 then
        N.LEN := N.LEN + 1;
        N.TEXTE( N.LEN ) := C;
      end if;
      I := I + 1;
    end loop;
    RANGE_LA;
  end AJOUTE;

  function  PLACE ( ID :MENU_ID ) return NATURAL is							--| LE RANG DANS BARRE DU MENU DE CE NUMERO (0 :
  begin												--| PAS LA)
    for I in 1 .. NB_BARRE loop
      if X( BARRE( I ) ).ID = ID then return I; end if;
    end loop;
    return 0;
  end PLACE;

  function  DANS_LA_BARRE ( ID :MENU_ID ) return BOOLEAN is
  begin
    return ID = 1 or ID = 2 or PLACE( ID ) /= 0;
  end DANS_LA_BARRE;

  procedure RETIRE ( ID :MENU_ID ) is									--| CE QUE DELETE_MENU DOIT FAIRE
    P			  : constant NATURAL	  := PLACE( ID );
  begin
    if P = 0 then return; end if;
    for I in P .. NB_BARRE - 1 loop BARRE( I ) := BARRE( I + 1 ); end loop;
    NB_BARRE := NB_BARRE - 1;
    if ALLUME = ID then ALLUME := 0; end if;
  end RETIRE;

  procedure INSERE ( K :NUM_M; AVANT :MENU_ID ) is							--| CE QUE INSERT_MENU DOIT FAIRE
    P			  : NATURAL		  := PLACE( AVANT );
  begin
    if X( K ).M = NO_MENU or X( K ).ID = 0 or DANS_LA_BARRE( X( K ).ID ) or NB_BARRE + 2 >= MAXB then return; end if;
    if AVANT = 1 or AVANT = 2 then P := 1; end if;							--| AVANT UN MENU DU SYSTEME : LE PREMIER APRES EUX
    if P = 0 then P := NB_BARRE + 1; end if;
    for I in reverse P .. NB_BARRE loop BARRE( I + 1 ) := BARRE( I ); end loop;
    BARRE( P ) := K;
    NB_BARRE := NB_BARRE + 1;
  end INSERE;

  procedure CLE ( C :CHARACTER; R :out COORD ) is								--| CE QUE MENU_KEY DOIT RENDRE, ET ALLUMER
  begin
    R := ( 0, 0 );
    if C = ASCII.NUL then return; end if;
    for I in 1 .. NB_BARRE loop
      if X( BARRE( I ) ).ACTIF then
        for J in 1 .. X( BARRE( I ) ).NB loop
          declare
            L		  : LIGNE			  renames X( BARRE( I ) ).L( J );
          begin
            if L.ACTIVE and not SEPARATION( L ) and L.EQUIV /= ASCII.NUL and CAPITALE( L.EQUIV ) = CAPITALE( C ) then
              R := ( X( BARRE( I ) ).ID, LINE_ID( J ) );
              ALLUME := X( BARRE( I ) ).ID;
              return;
            end if;
          end;
        end loop;
      end if;
    end loop;
  end CLE;

  function  LARGEUR ( S :STRING; F :STYLE ) return SHORT is							--| EN POLICE DU SYSTEME (LE PORT COURANT EST
    L			  : SHORT;								--| CELUI DU GESTIONNAIRE DE FENETRES)
  begin
    TEXT_FONT( 0 ); TEXT_SIZE( 0 ); TEXT_FACE( F );
    L := STRING_WIDTH( S );
    TEXT_FACE( SANS_STYLE );
    return L;
  end LARGEUR;

  function  TITRE_SYSTEME ( N :POSITIVE ) return STRING is
  begin
    if N = 1 then return '"' & "Bureau" & '"'; end if;
    return "" & PLUME;
  end TITRE_SYSTEME;

  function  GAUCHE ( RANG :NATURAL ) return SHORT is							--| LE BORD GAUCHE DU TITRE DE RANG 1 .. 2 +
    G			  : SHORT			  := DEPART;					--| NB_BARRE ; UN RANG DE PLUS : LA DROITE DU
  begin												--| DERNIER
    for I in 1 .. RANG - 1 loop
      if I <= 2 then
        G := G + LARGEUR( TITRE_SYSTEME( I ), SANS_STYLE ) + 2 * MARGE;
      else
        G := G + LARGEUR( X( BARRE( I - 2 ) ).TITRE( 1 .. X( BARRE( I - 2 ) ).LT ), SANS_STYLE ) + 2 * MARGE;
      end if;
    end loop;
    return G;
  end GAUCHE;

  function  RANG_DE ( ID :MENU_ID ) return NATURAL is							--| 1 .. 2 + NB_BARRE, 0 SI LE NUMERO N'EST PAS
  begin												--| DANS LA BARRE
    if ID = 1 or ID = 2 then return NATURAL( ID ); end if;
    if PLACE( ID ) = 0 then return 0; end if;
    return PLACE( ID ) + 2;
  end RANG_DE;

  function  LARGEUR_MENU ( K :NUM_M ) return SHORT is							--| LA LARGEUR DU MENU DEROULE, SANS SON CADRE
    W, WL			  : SHORT			  := 0;
  begin
    for J in 1 .. X( K ).NB loop
      WL := L_MARQUE + MARGE;
      if not SEPARATION( X( K ).L( J ) ) then
        WL := WL + LARGEUR( X( K ).L( J ).TEXTE( 1 .. X( K ).L( J ).LEN ), X( K ).L( J ).FACE );
        if X( K ).L( J ).EQUIV /= ASCII.NUL then WL := WL + L_EQUIV; end if;
      end if;
      if WL > W then W := WL; end if;
    end loop;
    return W;
  end LARGEUR_MENU;

  procedure REND is											--| LA BARRE DU MODELE, TRACEE DANS VOULU
    BM			  : constant BIT_MAP	  := ( VOULU'ADDRESS, LARGEUR_ECRAN / 8, CADRE_BARRE );
    G, D			  : SHORT;
  begin
    SET_PORT( PORT_MODELE );
    SET_PORT_BITS( BM );
    PEN_NORMAL; TEXT_FONT( 0 ); TEXT_SIZE( 0 ); TEXT_FACE( SANS_STYLE ); TEXT_MODE( SRC_OR );
    FILL_RECT( ( ( H => 0, V => 0 ), ( H => LARGEUR_ECRAN, V => HB - 1 ) ), PAT_WHITE );
    MOVE_TO( ( H => 0, V => HB - 1 ) ); LINE_TO( ( H => LARGEUR_ECRAN - 1, V => HB - 1 ) );
    MOVE_TO( ( H => DEPART + MARGE, V => HB - 6 ) );
    DRAW_STRING( TITRE_SYSTEME( 1 ) ); MOVE( DV => 0, DH => 2 * MARGE );
    DRAW_STRING( TITRE_SYSTEME( 2 ) ); MOVE( DV => 0, DH => 2 * MARGE );
    for I in 1 .. NB_BARRE loop
      DRAW_STRING( X( BARRE( I ) ).TITRE( 1 .. X( BARRE( I ) ).LT ) ); MOVE( DV => 0, DH => 2 * MARGE );
    end loop;
    SET_PORT( PORT_AVANT );
    for I in 1 .. NB_BARRE loop									--| LE TITRE D'UN MENU INACTIF EST GRISE
      if not X( BARRE( I ) ).ACTIF then
        G := GAUCHE( I + 2 ); D := GAUCHE( I + 3 );
        SET_PORT( PORT_MODELE );
        PEN_MODE( SRC_BIC ); PEN_PAT( PAT_GRAY );
        PAINT_RECT( ( ( H => G, V => 1 ), ( H => D, V => HB - 1 ) ) );
        PEN_NORMAL;
        SET_PORT( PORT_AVANT );
      end if;
    end loop;
    if RANG_DE( ALLUME ) /= 0 then									--| CELUI DU MENU ALLUME EST INVERSE
      G := GAUCHE( RANG_DE( ALLUME ) ); D := GAUCHE( RANG_DE( ALLUME ) + 1 );
      SET_PORT( PORT_MODELE );
      INVERT_RECT( ( ( H => G, V => 1 ), ( H => D, V => HB - 1 ) ) );
      SET_PORT( PORT_AVANT );
    end if;
  end REND;

  procedure PHOTO ( I :in out PLAN_BARRE ) is								--| LA BARRE, LUE A L'ECRAN
    DST			  : BIT_MAP		  := ( I'ADDRESS, LARGEUR_ECRAN / 8, CADRE_BARRE );
  begin
    COPY_BITS( GLOBALES.SCREEN_BITMAP, DST, CADRE_BARRE, CADRE_BARRE, SRC_COPY, null );
  end PHOTO;

  function  ECRAN_JUSTE ( OU :STRING ) return BOOLEAN is
  begin
    REND;
    PHOTO( VU );
    if VU = VOULU then return TRUE; end if;
    for V in VU'RANGE( 1 ) loop
      for H in VU'RANGE( 2 ) loop
        if VU( V, H ) /= VOULU( V, H ) then
          ECHEC( OU & " : LA BARRE A L'ECRAN N'EST PAS CELLE DU MODELE (PREMIER PIXEL DIFFERENT EN (" & IMG( LONG( H ) ) & ","
                 & IMG( LONG( V ) ) & "), ALLUME" & MENU_ID'IMAGE( ALLUME ) & ")" );
          return FALSE;
        end if;
      end loop;
    end loop;
    return FALSE;
  end ECRAN_JUSTE;

  function  CONTROLE ( OU :STRING ) return BOOLEAN is							--| FAUX AU PREMIER ECART (UNE LIGNE D'ECHEC)
    S			  : STR255;
    N			  : INTEGER;
    ATTENDU		  : MENU;
  begin
    if GET_PORT /= PORT_AVANT then
      ECHEC( OU & " : LE PORT COURANT A CHANGE" );
      SET_PORT( PORT_AVANT );
      return FALSE;
    end if;
    for K in NUM_M loop
      if X( K ).M /= NO_MENU then
        N := INTEGER( COUNT_M_ITEM( X( K ).M ) );
        if N /= X( K ).NB then
          ECHEC( OU & " : " & NOM( K ) & " A" & INTEGER'IMAGE( N ) & " LIGNE(S), ATTENDU" & INTEGER'IMAGE( X( K ).NB ) );
          return FALSE;
        end if;
        for J in 1 .. X( K ).NB loop
          declare
            L		  : LIGNE			  renames X( K ).L( J );
            OL		  : constant STRING		  := OU & " : " & NOM( K ) & " LIGNE" & INTEGER'IMAGE( J );
          begin
            S.LEN := 77;
            GET_ITEM( X( K ).M, LINE_ID( J ), S );
            if S.LEN = 0 and L.LEN > 0 and not SANS_GET_ITEM then						--| UNE ROUTINE VIDE NE CACHE PAS LES AUTRES ECARTS
              SANS_GET_ITEM := TRUE;
              ECHEC_DIT( OL & " : GET_ITEM NE REND RIEN (LES TEXTES DES LIGNES NE SONT PLUS COMPARES DANS LA SUITE)" );
            end if;
            if SANS_GET_ITEM then
              null;
            elsif NATURAL( S.LEN ) /= L.LEN or else S.S( 1 .. L.LEN ) /= L.TEXTE( 1 .. L.LEN ) then
              ECHEC( OL & " : GET_ITEM REND """ & LISIBLE( S.S( 1 .. NATURAL( S.LEN ) ) ) & """, ATTENDU """
                     & LISIBLE( L.TEXTE( 1 .. L.LEN ) ) & """" );
              return FALSE;
            end if;
            if GET_ITEM_MARK( X( K ).M, LINE_ID( J ) ) /= L.MARQUE then
              ECHEC( OL & " : MARQUE" & INTEGER'IMAGE( CHARACTER'POS( GET_ITEM_MARK( X( K ).M, LINE_ID( J ) ) ) ) & ", ATTENDU"
                     & INTEGER'IMAGE( CHARACTER'POS( L.MARQUE ) ) );
              return FALSE;
            end if;
            if NATURAL( GET_ITEM_ICON( X( K ).M, LINE_ID( J ) ) ) /= L.ICONE then
              ECHEC( OL & " : ICONE" & INTEGER'IMAGE( INTEGER( GET_ITEM_ICON( X( K ).M, LINE_ID( J ) ) ) ) & ", ATTENDU"
                     & INTEGER'IMAGE( L.ICONE ) );
              return FALSE;
            end if;
            if GET_ITEM_STYLE( X( K ).M, LINE_ID( J ) ) /= L.FACE then
              ECHEC( OL & " : LE STYLE N'EST PAS CELUI ATTENDU" );
              return FALSE;
            end if;
          end;
        end loop;
      end if;
    end loop;
    for ID in MENU_ID range -1 .. 9 loop
      ATTENDU := NO_MENU;
      if PLACE( ID ) /= 0 then ATTENDU := X( BARRE( PLACE( ID ) ) ).M; end if;
      if ATTENDU /= NO_MENU and then GET_M_HDL( ID ) = NO_MENU and then not SANS_GET_M_HDL then
        SANS_GET_M_HDL := TRUE;
        ECHEC_DIT( OU & " : GET_M_HDL(" & MENU_ID'IMAGE( ID ) & " ) REND NO_MENU POUR UN MENU DE LA BARRE (CE N'EST PLUS CONTROLE DANS LA SUITE)" );
      end if;
      if SANS_GET_M_HDL then
        null;
      elsif GET_M_HDL( ID ) /= ATTENDU then
        ECHEC( OU & " : GET_M_HDL(" & MENU_ID'IMAGE( ID ) & " ) NE REND PAS LE MENU ATTENDU (" & IMG( NB_BARRE )
               & " MENU(S) DANS LA BARRE DU MODELE)" );
        return FALSE;
      end if;
    end loop;
    if GET_PORT /= PORT_AVANT then
      ECHEC( OU & " : LE PORT COURANT A CHANGE PENDANT LES LECTURES" );
      SET_PORT( PORT_AVANT );
      return FALSE;
    end if;
    if A_JOUR then return ECRAN_JUSTE( OU ); end if;
    return TRUE;
  end CONTROLE;

  procedure CONTROLE ( OU :STRING ) is
    B			  : BOOLEAN;
  begin
    B := CONTROLE( OU );
  end CONTROLE;

--______________________________________________________________________________________________________________________
--        LES OPERATIONS, SUR LE SYSTEME ET SUR LE MODELE

  procedure CREE ( K :NUM_M; ID :MENU_ID; TITRE :STRING ) is
    L			  : NATURAL		  := TITRE'LENGTH;
  begin
    if L > 255 then L := 255; end if;
    X( K ).M := NEW_MENU( ID, TITRE );
    X( K ).ID := ID; X( K ).LT := L; X( K ).ACTIF := TRUE; X( K ).NB := 0;
    X( K ).TITRE( 1 .. L ) := TITRE( TITRE'FIRST .. TITRE'FIRST + L - 1 );
  end CREE;

  procedure LIGNES_DE ( K :NUM_M; DATA :STRING ) is
  begin
    APPEND_MENU( X( K ).M, DATA );
    AJOUTE( K, DATA );
  end LIGNES_DE;

  procedure DETRUIT ( K :NUM_M ) is
  begin
    if X( K ).M = NO_MENU then return; end if;
    if PLACE( X( K ).ID ) /= 0 and then BARRE( PLACE( X( K ).ID ) ) = K then RETIRE( X( K ).ID ); end if;
    DISPOSE_MENU( X( K ).M );
    if X( K ).M /= NO_MENU then
      ECHEC( "DISPOSE_MENU( " & NOM( K ) & " ) N'A PAS REMIS SON ARGUMENT A NO_MENU" );
      X( K ).M := NO_MENU;
    end if;
  end DETRUIT;

  procedure MET ( K :NUM_M; AVANT :MENU_ID ) is
  begin
    INSERT_MENU( X( K ).M, AVANT );
    INSERE( K, AVANT );
  end MET;

  procedure OTE ( ID :MENU_ID ) is
  begin
    DELETE_MENU( ID );
    RETIRE( ID );
  end OTE;

  procedure TRACE is
  begin
    DRAW_MENU_BAR;
    A_JOUR := TRUE;
  end TRACE;

  procedure ALLUMER ( ID :MENU_ID ) is
  begin
    HILITE_MENU( ID );
    if DANS_LA_BARRE( ID ) then ALLUME := ID; else ALLUME := 0; end if;
  end ALLUMER;

  procedure ACTIVER ( K :NUM_M; J :INTEGER; OUI :BOOLEAN ) is						--| LA LIGNE 0 : LE MENU ENTIER
  begin
    if OUI then ENABLE_ITEM( X( K ).M, LINE_ID( J ) ); else DISABLE_ITEM( X( K ).M, LINE_ID( J ) ); end if;
    if J = 0 then
      X( K ).ACTIF := OUI;
    elsif J in 1 .. X( K ).NB then
      X( K ).L( J ).ACTIVE := OUI;
    end if;
  end ACTIVER;

  procedure TOUCHE ( C :CHARACTER; OU :STRING ) is							--| MENU_KEY CONTRE LE MODELE
    R, A			  : COORD;
  begin
    CLE( C, A );
    R := MENU_KEY( C );
    if R /= A then
      ECHEC( OU & " : MENU_KEY(" & INTEGER'IMAGE( CHARACTER'POS( C ) ) & " ) REND " & IMG( R ) & ", ATTENDU " & IMG( A ) );
    end if;
  end TOUCHE;

  procedure VIDE is											--| PLUS DE MENUS, UNE BARRE NEUVE
  begin
    SET_PORT( PORT_AVANT );
    HILITE_MENU( 0 ); ALLUME := 0;
    for K in NUM_M loop
      if X( K ).M /= NO_MENU then
        begin
          DISPOSE_MENU( X( K ).M );
        exception
          when others => null;
        end;
        X( K ).M := NO_MENU;
      end if;
    end loop;
    NB_BARRE := 0;
    SET_MENU_BAR( GET_NEW_M_BAR( 0 ) );
    A_JOUR := FALSE;
  end VIDE;

--______________________________________________________________________________________________________________________
--        LA ZONE SERREE (COMME BANC_CONTROLES)

  function  GAGNE_DE_LA_PLACE ( NEED :SBYTES ) return SBYTES is
  begin
    if COUSSIN = null then return 0; end if;
    DISPOS_HANDLE( COUSSIN );
    return 1;
  end GAGNE_DE_LA_PLACE;

  procedure CALIBRE is
    N			  : LONG;
    H			  : MEMORY.HDL;
    L1			  : SBYTES;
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

  procedure ARME ( H :MEMORY.HDL ) is									--| NE LAISSER QUE DEUX EN-TETES LIBRES, L'UN
    N			  : LONG;									--| SOUS LE BLOC DE H, L'AUTRE AU-DESSUS
    K			  : NATURAL		  := 0;
  begin
    if COUSSIN /= null then DISPOS_HANDLE( COUSSIN ); end if;
    if H = null then return; end if;
    MAX_MEM( N );
    for I in 1 .. NB_RESERVES loop
      if RESERVES( I ) /= null and then DIFF_ADDRESS( H.all, RESERVES( I ).all ) > 0 then
        K := I;
        exit;
      end if;
    end loop;
    if K = 0 then return; end if;
    COUSSIN := NEW_HANDLE( N - RESTE_ARME );
    DISPOS_HANDLE( RESERVES( K ) );
    ARMEMENTS := ARMEMENTS + 1;
  end ARME;

  procedure DESARME is
  begin
    if COUSSIN /= null then DISPOS_HANDLE( COUSSIN ); end if;
  end DESARME;

--______________________________________________________________________________________________________________________
--        D'AUTRES OPERATIONS SUR LE SYSTEME ET SUR LE MODELE

  procedure RENOMME ( K :NUM_M; J :INTEGER; S :STRING ) is							--| SET_ITEM : UN TEXTE VIDE NE CHANGE RIEN
    L			  : NATURAL		  := S'LENGTH;
  begin
    SET_ITEM( X( K ).M, LINE_ID( J ), S );
    if L > 255 then L := 255; end if;
    if J in 1 .. X( K ).NB and L > 0 then
      X( K ).L( J ).LEN := L;
      X( K ).L( J ).TEXTE( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 );
    end if;
  end RENOMME;

  procedure MARQUER ( K :NUM_M; J :INTEGER; C :CHARACTER ) is
  begin
    SET_ITEM_MARK( X( K ).M, LINE_ID( J ), C );
    if J in 1 .. X( K ).NB then X( K ).L( J ).MARQUE := C; end if;
  end MARQUER;

  procedure COCHER ( K :NUM_M; J :INTEGER; OUI :BOOLEAN ) is
  begin
    CHECK_ITEM( X( K ).M, LINE_ID( J ), OUI );
    if J in 1 .. X( K ).NB then
      if OUI then X( K ).L( J ).MARQUE := COCHE; else X( K ).L( J ).MARQUE := ASCII.NUL; end if;
    end if;
  end COCHER;

  procedure IMAGER ( K :NUM_M; J :INTEGER; N :NATURAL ) is
  begin
    SET_ITEM_ICON( X( K ).M, LINE_ID( J ), UBYTE( N ) );
    if J in 1 .. X( K ).NB then X( K ).L( J ).ICONE := N; end if;
  end IMAGER;

  procedure STYLER ( K :NUM_M; J :INTEGER; F :STYLE ) is
  begin
    SET_ITEM_STYLE( X( K ).M, LINE_ID( J ), F );
    if J in 1 .. X( K ).NB then X( K ).L( J ).FACE := F; end if;
  end STYLER;

  procedure EFFACE_BARRE is
  begin
    CLEAR_MENU_BAR;
    NB_BARRE := 0;
    if ALLUME /= 1 and ALLUME /= 2 then ALLUME := 0; end if;
    A_JOUR := FALSE;
  end EFFACE_BARRE;

  procedure SERVIR is										--| JUSQU'A DEUX EVENEMENTS NULS DE SUITE
    E			  : EVENT_RECORD;
    N			  : NATURAL		  := 0;
  begin
    for I in 1 .. 100 loop
      GET_NEXT_EVENT( EVERY_EVENT, E );
      if E.WHAT = NULL_EVENT then N := N + 1; else N := 0; end if;
      exit when N = 2;
    end loop;
  end SERVIR;

--______________________________________________________________________________________________________________________
--        SCENE 1

  procedure MENUS_ET_LIGNES is
    S			  : STR255;
    L0, L1		  : SBYTES;
    M			  : MENU;
    LONG_TITRE		  : constant STRING( 1 .. 300 ) := ( others => 'T' );
    LONGUE_LIGNE		  : constant STRING( 1 .. 300 ) := ( others => 'x' );
    TRANCHE		  : constant STRING		  := "..Tranche;Deux..";
  begin
    SCENE( 1, "LES MENUS ET LEURS LIGNES" );
    VIDE;
    CREE( 1, 3, "Un" );
    CONTROLE( "NEW_MENU" );
    LIGNES_DE( 1, "Alpha/A;Beta;(Gamma/G;#;Delta!" & COCHE & "<B" );
    CONTROLE( "APPEND_MENU, CINQ LIGNES" );
    LIGNES_DE( 1, "Epsilon^3/e<I<U" );
    CONTROLE( "APPEND_MENU, UNE LIGNE DE PLUS (ICONE, EQUIVALENT, DEUX STYLES)" );
    LIGNES_DE( 1, "Do# majeur;#suite" );
    CONTROLE( "APPEND_MENU, UN # AILLEURS QU'EN TETE" );
    begin
      LIGNES_DE( 1, "Un;;Deux;" & ASCII.CR & "Trois;" );
      CONTROLE( "APPEND_MENU, DES LIGNES VIDES" );
    exception
      when others => ECHEC( "APPEND_MENU, DES LIGNES VIDES : EXCEPTION" );
    end;
    begin
      LIGNES_DE( 1, "Barre/" ); LIGNES_DE( 1, "Chapeau^" ); LIGNES_DE( 1, "Marque!" ); LIGNES_DE( 1, "Style<" );
      LIGNES_DE( 1, "(" ); LIGNES_DE( 1, "" );
      CONTROLE( "APPEND_MENU, UN CARACTERE DE COMMANDE EN FIN DE CHAINE" );
    exception
      when others => ECHEC( "APPEND_MENU, UN CARACTERE DE COMMANDE EN FIN DE CHAINE : EXCEPTION" );
    end;
    begin
      CREE( 2, 4, TRANCHE( 3 .. 9 ) );
      LIGNES_DE( 2, TRANCHE( 11 .. 14 ) );
      CONTROLE( "NEW_MENU ET APPEND_MENU D'UNE TRANCHE DE CHAINE" );
    exception
      when others => ECHEC( "NEW_MENU ET APPEND_MENU D'UNE TRANCHE DE CHAINE : EXCEPTION" );
    end;
    begin
      CREE( 3, 5, LONG_TITRE );
      LIGNES_DE( 3, LONGUE_LIGNE & ";Courte" );
      CONTROLE( "UN TITRE ET UNE LIGNE DE 300 CARACTERES" );
    exception
      when others => ECHEC( "UN TITRE ET UNE LIGNE DE 300 CARACTERES : EXCEPTION" );
    end;

    RENOMME( 1, 2, "Beta, en plus long" ); CONTROLE( "SET_ITEM, PLUS LONG" );
    RENOMME( 1, 1, "Al" );		   CONTROLE( "SET_ITEM, PLUS COURT" );
    RENOMME( 1, 5, "#" );		   CONTROLE( "SET_ITEM, UNE SEPARATION" );
    begin
      RENOMME( 1, 0, "Zero" ); RENOMME( 1, X( 1 ).NB + 1, "Trop loin" ); RENOMME( 1, 3, "" );
      RENOMME( 1, 6, TRANCHE( 3 .. 9 ) );
      CONTROLE( "SET_ITEM HORS DES LIGNES, D'UN TEXTE VIDE, D'UNE TRANCHE" );
    exception
      when others => ECHEC( "SET_ITEM HORS DES LIGNES, D'UN TEXTE VIDE, D'UNE TRANCHE : EXCEPTION" );
    end;
    COCHER( 1, 2, TRUE ); COCHER( 1, 5, FALSE ); MARQUER( 1, 3, '*' ); IMAGER( 1, 1, 7 ); IMAGER( 1, 6, 0 );
    STYLER( 1, 2, ( ITALIC | SHADOW => TRUE, others => FALSE ) ); STYLER( 1, 5, SANS_STYLE );
    CONTROLE( "LES MARQUES, LES ICONES, LES STYLES" );
    begin
      COCHER( 1, 0, TRUE ); MARQUER( 1, 99, '*' ); IMAGER( 1, 99, 3 ); STYLER( 1, 99, ( others => TRUE ) );
      VERIFIE( GET_ITEM_MARK( X( 1 ).M, 99 ) = ASCII.NUL and GET_ITEM_ICON( X( 1 ).M, 99 ) = 0
               and GET_ITEM_STYLE( X( 1 ).M, 99 ) = SANS_STYLE, "UNE LIGNE QUI N'EXISTE PAS A UNE MARQUE, UNE ICONE OU UN STYLE" );
      S.LEN := 77;
      GET_ITEM( X( 1 ).M, 99, S );
      VERIFIE( S.LEN = 0, "GET_ITEM D'UNE LIGNE QUI N'EXISTE PAS NE REND PAS UNE CHAINE VIDE" );
      CONTROLE( "LES MARQUES, LES ICONES, LES STYLES HORS DES LIGNES" );
    exception
      when others => ECHEC( "LES MARQUES, LES ICONES, LES STYLES HORS DES LIGNES : EXCEPTION" );
    end;
    begin
      ACTIVER( 1, 99, FALSE ); ACTIVER( 1, -1, TRUE ); ACTIVER( 1, 0, FALSE ); ACTIVER( 1, 0, TRUE );
      CONTROLE( "ENABLE_ITEM ET DISABLE_ITEM DE LA LIGNE 0 ET HORS DES LIGNES" );
    exception
      when others => ECHEC( "ENABLE_ITEM ET DISABLE_ITEM DE LA LIGNE 0 ET HORS DES LIGNES : EXCEPTION" );
    end;
    begin
      CREE( 4, 6, "Plein" );
      for I in 1 .. 40 loop LIGNES_DE( 4, "Ligne" & INTEGER'IMAGE( I ) ); end loop;
      CONTROLE( "QUARANTE LIGNES DEMANDEES (31 AU PLUS)" );
    exception
      when others => ECHEC( "QUARANTE LIGNES DEMANDEES (31 AU PLUS) : EXCEPTION" );
    end;

    begin												--| LE MENU NUL
      M := NO_MENU;
      APPEND_MENU( M, "Rien" ); SET_ITEM( M, 1, "Rien" ); S.LEN := 77; GET_ITEM( M, 1, S );
      DISABLE_ITEM( M, 1 ); ENABLE_ITEM( M, 0 ); CHECK_ITEM( M, 1, TRUE ); SET_ITEM_MARK( M, 1, '*' );
      SET_ITEM_ICON( M, 1, 1 ); SET_ITEM_STYLE( M, 1, SANS_STYLE ); CALC_MENU_SIZE( M ); INSERT_MENU( M, 0 );
      VERIFIE( S.LEN = 0 and COUNT_M_ITEM( M ) = 0 and GET_ITEM_MARK( M, 1 ) = ASCII.NUL and GET_ITEM_ICON( M, 1 ) = 0
               and GET_ITEM_STYLE( M, 1 ) = SANS_STYLE, "LE MENU NUL A DES LIGNES, UNE MARQUE, UNE ICONE OU UN STYLE" );
      DISPOSE_MENU( M );
      VERIFIE( M = NO_MENU, "LE MENU NUL N'EST PLUS NUL" );
    exception
      when others => ECHEC( "LES ROUTINES LEVENT UNE EXCEPTION POUR NO_MENU" );
    end;
    begin
      VERIFIE( GET_MENU( 128 ) = NO_MENU, "GET_MENU NE REND PAS NO_MENU (PAS FAIT)" );
    exception
      when others => ECHEC( "GET_MENU LEVE UNE EXCEPTION" );
    end;
    ADD_RES_NAMES( X( 1 ).M, ( 'F', 'O', 'N', 'T' ), 0 );
    CONTROLE( "ADD_RES_NAMES (PAS FAIT)" );

    for K in NUM_M loop DETRUIT( K ); end loop;
    L0 := FREE_MEM;
    for I in 1 .. 20 loop
      M := NEW_MENU( 9, "Passager" );
      APPEND_MENU( M, "Un/U;Deux;(Trois" ); APPEND_MENU( M, "Quatre;#;Six" ); SET_ITEM( M, 2, "Deux, mais plus long" );
      DISPOSE_MENU( M );
    end loop;
    L1 := FREE_MEM;
    if L0 /= L1 then ECHEC_DIT( "VINGT MENUS CREES ET DETRUITS :" & SBYTES'IMAGE( L0 - L1 ) & " OCTETS PERDUS" ); end if;
  end MENUS_ET_LIGNES;

--______________________________________________________________________________________________________________________
--        SCENE 2

  procedure LA_BARRE is
    T			  : array ( 1 .. 15 ) of MENU;
    B1, B2		  : MBAR;
    L0, L1		  : SBYTES;
    M			  : MENU;
    AVANT			  : PLAN_BARRE;
    OK			  : BOOLEAN;
  begin
    SCENE( 2, "LA BARRE DES MENUS" );
    VIDE;
    TRACE; CONTROLE( "LA BARRE MINIMALE" );
    CREE( 1, 3, "Fichier" ); LIGNES_DE( 1, "Ouvrir/O;Fermer" );
    CREE( 2, 4, "Edition" ); LIGNES_DE( 2, "Copier/C" );
    CREE( 3, 5, "Rangement" );
    MET( 1, 0 ); MET( 2, 0 ); TRACE;	  CONTROLE( "INSERT_MENU, DEUX MENUS A LA FIN" );
    MET( 3, 4 ); TRACE;		  CONTROLE( "INSERT_MENU AVANT LE MENU 4" );
    OTE( 5 ); MET( 3, 99 ); TRACE;	  CONTROLE( "INSERT_MENU AVANT UN NUMERO QUI N'EST PAS DANS LA BARRE : A LA FIN" );
    OTE( 5 ); MET( 3, 1 ); TRACE;	  CONTROLE( "INSERT_MENU AVANT UN MENU DU SYSTEME : LE PREMIER APRES EUX" );
    MET( 3, 0 ); TRACE;		  CONTROLE( "INSERT_MENU D'UN MENU DEJA DANS LA BARRE" );
    CREE( 4, 4, "Double" ); MET( 4, 0 ); TRACE; CONTROLE( "INSERT_MENU D'UN NUMERO DEJA DANS LA BARRE" );
    CREE( 5, 0, "Zero" );   MET( 5, 0 ); TRACE; CONTROLE( "INSERT_MENU D'UN MENU DE NUMERO 0" );
    CREE( 6, 1, "Faux" );   MET( 6, 0 ); TRACE; CONTROLE( "INSERT_MENU D'UN MENU DE NUMERO 1, CELUI D'UN MENU DU SYSTEME" );
    DETRUIT( 4 ); DETRUIT( 5 ); DETRUIT( 6 );
    OTE( 1 ); OTE( 2 ); OTE( 99 ); OTE( 0 ); TRACE; CONTROLE( "DELETE_MENU D'UN MENU DU SYSTEME, D'UN NUMERO ABSENT" );
    OTE( 4 ); TRACE;		  CONTROLE( "DELETE_MENU DU MENU 4" );

    PHOTO( AVANT );
    MET( 2, 3 ); OTE( 5 );
    PHOTO( VU );
    VERIFIE( VU = AVANT, "INSERT_MENU OU DELETE_MENU ONT TOUCHE L'ECRAN (C'EST DRAW_MENU_BAR QUI TRACE)" );
    TRACE; CONTROLE( "PUIS DRAW_MENU_BAR" );

    begin
      DETRUIT( 1 ); TRACE;		  CONTROLE( "DISPOSE_MENU D'UN MENU DE LA BARRE" );
    exception
      when others => ECHEC( "DISPOSE_MENU D'UN MENU DE LA BARRE : EXCEPTION" );
    end;
    begin
      ACTIVER( 2, 0, FALSE ); A_JOUR := FALSE; TRACE; CONTROLE( "UN MENU INACTIF : SON TITRE GRISE" );
      ACTIVER( 2, 0, TRUE );	A_JOUR := FALSE; TRACE; CONTROLE( "LE MENU DE NOUVEAU ACTIF" );
    exception
      when others => ECHEC( "DISABLE_ITEM( MENU, 0 ) : EXCEPTION" );
    end;
    MET( 3, 0 ); EFFACE_BARRE; TRACE;	  CONTROLE( "CLEAR_MENU_BAR" );

    for I in T'RANGE loop										--| LA BARRE PLEINE : 16 MENUS, DONT 14 ICI
      T( I ) := NEW_MENU( MENU_ID( 9 + I ), "" & CHARACTER'VAL( 64 + I ) );
      INSERT_MENU( T( I ), 0 );
    end loop;
    OK := GET_M_HDL( 24 ) = NO_MENU;
    for I in 1 .. 14 loop OK := OK and GET_M_HDL( MENU_ID( 9 + I ) ) = T( I ); end loop;
    VERIFIE( OK, "LA BARRE PLEINE : LES QUATORZE PREMIERS MENUS N'Y SONT PAS, OU LE QUINZIEME Y EST" );
    DRAW_MENU_BAR;
    CLEAR_MENU_BAR;
    for I in T'RANGE loop DISPOSE_MENU( T( I ) ); end loop;
    A_JOUR := FALSE;
    TRACE; CONTROLE( "APRES LA BARRE PLEINE" );

    B1 := GET_MENU_BAR;										--| UNE AUTRE BARRE
    B2 := GET_NEW_M_BAR( 0 );
    VERIFIE( B2 /= NO_MBAR and B2 /= B1, "GET_NEW_M_BAR NE REND PAS UNE BARRE NEUVE" );
    MET( 2, 0 );
    SET_MENU_BAR( B2 );
    VERIFIE( GET_MENU_BAR = B2 and GET_M_HDL( 4 ) = NO_MENU, "SET_MENU_BAR : LA BARRE COURANTE N'EST PAS LA NOUVELLE, VIDE" );
    SET_MENU_BAR( NO_MBAR );
    VERIFIE( GET_MENU_BAR = B2, "SET_MENU_BAR( NO_MBAR ) A CHANGE LA BARRE COURANTE" );
    SET_MENU_BAR( B1 );
    TRACE; CONTROLE( "RETOUR A LA PREMIERE BARRE" );

    for K in NUM_M loop DETRUIT( K ); end loop;
    TRACE;
    L0 := FREE_MEM;
    for I in 1 .. 20 loop
      M := NEW_MENU( 9, "Passager" );
      APPEND_MENU( M, "Un/U;Deux" );
      INSERT_MENU( M, 0 ); DRAW_MENU_BAR;
      if I mod 2 = 0 then DELETE_MENU( 9 ); end if;
      DISPOSE_MENU( M );
    end loop;
    DRAW_MENU_BAR;
    L1 := FREE_MEM;
    if L0 /= L1 then ECHEC_DIT( "VINGT MENUS MIS DANS LA BARRE PUIS DETRUITS :" & SBYTES'IMAGE( L0 - L1 ) & " OCTETS PERDUS" ); end if;
    CONTROLE( "APRES VINGT MENUS PASSAGERS" );

    declare											--| LES DEUX MENUS DU SYSTEME SONT REFAITS (UN
      Z			  : constant MEMORY.ZONE	  := MEMORY.GET_ZONE;				--| PROGRAMME LANCE, UN ACCESSOIRE DE PLUS) : LA
      S1, S2		  : MENU;									--| BARRE DOIT PORTER LES NOUVEAUX ; LES BLOCS
    begin												--| DES ANCIENS, RENDUS, SONT REPRIS ICI PAR
      GLOBALES.VERSION_PROGRAMMES  := GLOBALES.VERSION_PROGRAMMES + 1;					--| DEUX MENUS QUI NE SONT PAS DANS LA BARRE
      GLOBALES.VERSION_ACCESSOIRES := GLOBALES.VERSION_ACCESSOIRES + 1;
      TRACE;
      MEMORY.SET_ZONE( MEMORY.SYSTEM_ZONE );
      S1 := NEW_MENU( 9, "Remplace" ); S2 := NEW_MENU( 10, "Aussi" );
      MEMORY.SET_ZONE( Z );
      A_JOUR := FALSE; TRACE;
      CONTROLE( "LES MENUS DU SYSTEME REFAITS" );
      DISPOSE_MENU( S1 ); DISPOSE_MENU( S2 );
    exception
      when others => MEMORY.SET_ZONE( Z ); ECHEC( "LES MENUS DU SYSTEME REFAITS : EXCEPTION" );
    end;
  end LA_BARRE;

--______________________________________________________________________________________________________________________
--        SCENE 3

  procedure EQUIVALENTS_ET_ALLUMAGE is
    OK			  : BOOLEAN		  := TRUE;
  begin
    SCENE( 3, "LES EQUIVALENTS CLAVIER, LE MENU ALLUME" );
    VIDE;
    CREE( 1, 3, "Fichier" ); LIGNES_DE( 1, "Ouvrir/O;(Fermer/W;#/X;Quitter/q;Sans" );
    CREE( 2, 4, "Edition" ); LIGNES_DE( 2, "Copier/C;Ouvrir bis/O;Coller/v" );
    MET( 1, 0 ); MET( 2, 0 ); TRACE;
    CONTROLE( "DEUX MENUS" );
    TOUCHE( 'O', "O" );	  CONTROLE( "MENU_KEY O : LE PREMIER MENU QUI A L'EQUIVALENT, SON TITRE ALLUME" );
    TOUCHE( 'o', "o" );	  CONTROLE( "MENU_KEY o : SANS LA CASSE" );
    TOUCHE( 'c', "c" );	  CONTROLE( "MENU_KEY c : L'ALLUMAGE PASSE AU SECOND MENU" );
    TOUCHE( 'W', "W, LIGNE INACTIVE" );	  CONTROLE( "MENU_KEY D'UNE LIGNE INACTIVE : RIEN" );
    TOUCHE( 'X', "X, SEPARATION" );	  CONTROLE( "MENU_KEY D'UNE SEPARATION : RIEN" );
    TOUCHE( 'Q', "Q" );	  CONTROLE( "MENU_KEY Q, EQUIVALENT ECRIT q" );
    TOUCHE( ASCII.NUL, "NUL" ); CONTROLE( "MENU_KEY DU CARACTERE NUL : RIEN" );
    TOUCHE( 'Z', "Z" );	  CONTROLE( "MENU_KEY SANS EQUIVALENT : RIEN" );
    begin
      ACTIVER( 1, 0, FALSE ); TOUCHE( 'O', "O, PREMIER MENU INACTIF" );
      ACTIVER( 1, 0, TRUE );	A_JOUR := TRUE;
      CONTROLE( "MENU_KEY QUAND LE PREMIER MENU EST INACTIF" );
    exception
      when others => ECHEC( "MENU_KEY QUAND LE PREMIER MENU EST INACTIF : EXCEPTION" );
    end;
    ACTIVER( 1, 1, FALSE ); TOUCHE( 'O', "O, PREMIERE LIGNE INACTIVE" );
    ACTIVER( 1, 2, TRUE );  TOUCHE( 'w', "w, LIGNE REDEVENUE ACTIVE" );
    ACTIVER( 1, 1, TRUE );
    CONTROLE( "ENABLE_ITEM ET DISABLE_ITEM" );

    ALLUMER( 0 ); CONTROLE( "HILITE_MENU( 0 )" );
    ALLUMER( 3 ); CONTROLE( "HILITE_MENU( 3 )" );
    ALLUMER( 4 ); CONTROLE( "HILITE_MENU( 4 ) : LE 3 S'ETEINT" );
    ALLUMER( 4 ); CONTROLE( "HILITE_MENU( 4 ) UNE SECONDE FOIS" );
    ALLUMER( 99 ); CONTROLE( "HILITE_MENU D'UN NUMERO ABSENT : TOUT S'ETEINT" );
    ALLUMER( 1 ); CONTROLE( "HILITE_MENU( 1 ), LE MENU DES PROGRAMMES" );
    ALLUMER( 2 ); CONTROLE( "HILITE_MENU( 2 ), LE MENU PLUME" );
    ALLUMER( 3 ); TRACE; CONTROLE( "DRAW_MENU_BAR GARDE LE MENU ALLUME" );
    ALLUMER( 0 ); CONTROLE( "PUIS HILITE_MENU( 0 )" );

    FLASH_MENU_BAR( 0 );
    PHOTO( VU ); REND;
    for V in SHORT range 0 .. HB - 2 loop
      for H in VU'RANGE( 2 ) loop
        OK := OK and ( VU( V, H ) /= VOULU( V, H ) );
      end loop;
    end loop;
    VERIFIE( OK, "FLASH_MENU_BAR( 0 ) N'INVERSE PAS TOUTE LA BARRE" );
    FLASH_MENU_BAR( 0 );    CONTROLE( "FLASH_MENU_BAR( 0 ) DEUX FOIS" );
    FLASH_MENU_BAR( 4 ); ALLUME := 4;									--| L'ECRAN EST CELUI D'UNE BARRE DONT LE MENU 4
    CONTROLE( "FLASH_MENU_BAR( 4 ) : CE TITRE SEUL EST INVERSE" ); ALLUME := 0;					--| SERAIT ALLUME
    FLASH_MENU_BAR( 4 );    CONTROLE( "FLASH_MENU_BAR( 4 ) DEUX FOIS" );
    SET_MENU_FLASH( -3 ); SET_MENU_FLASH( 3 );
    CALC_MENU_SIZE( X( 1 ).M );
    CONTROLE( "SET_MENU_FLASH, CALC_MENU_SIZE" );
  end EQUIVALENTS_ET_ALLUMAGE;

--______________________________________________________________________________________________________________________
--        SCENE 4

  procedure ALLUME_PUIS_RETIRE is
  begin
    SCENE( 4, "LE MENU ALLUME QUITTE LA BARRE" );
    VIDE;
    CREE( 1, 3, "Fichier" ); LIGNES_DE( 1, "Ouvrir/O" );
    CREE( 2, 4, "Edition" ); LIGNES_DE( 2, "Copier/C" );
    MET( 1, 0 ); MET( 2, 0 ); TRACE;
    ALLUMER( 4 ); CONTROLE( "LE MENU 4 ALLUME" );
    OTE( 4 );
    MET( 2, 0 ); TRACE; CONTROLE( "LE MENU ALLUME OTE DE LA BARRE, PUIS REMIS : IL N'EST PLUS ALLUME" );
    ALLUMER( 4 ); OTE( 4 );
    DIT( "  (HILITE_MENU( 0 ) APRES DELETE_MENU DU MENU ALLUME)" );
    ALLUMER( 0 ); TRACE; CONTROLE( "DELETE_MENU DU MENU ALLUME, PUIS HILITE_MENU( 0 )" );
    ALLUMER( 3 ); EFFACE_BARRE;
    MET( 1, 0 ); TRACE; CONTROLE( "CLEAR_MENU_BAR, PUIS LE MENU QUI ETAIT ALLUME REMIS : IL N'EST PLUS ALLUME" );
    ALLUMER( 3 ); EFFACE_BARRE;
    DIT( "  (HILITE_MENU( 0 ) APRES CLEAR_MENU_BAR)" );
    ALLUMER( 0 ); TRACE; CONTROLE( "CLEAR_MENU_BAR, LE MENU 3 ALLUME, PUIS HILITE_MENU( 0 )" );
    MET( 1, 0 ); MET( 2, 0 ); TRACE; ALLUMER( 4 );
    SET_MENU_BAR( GET_NEW_M_BAR( 0 ) ); NB_BARRE := 0; ALLUME := 0; A_JOUR := FALSE;
    DIT( "  (HILITE_MENU( 0 ) DANS UNE AUTRE BARRE)" );
    ALLUMER( 0 ); TRACE; CONTROLE( "UNE BARRE NEUVE, PUIS HILITE_MENU( 0 )" );
    MET( 1, 0 ); TRACE; ALLUMER( 3 );
    begin
      DETRUIT( 1 );
      ALLUMER( 0 ); TRACE; CONTROLE( "DISPOSE_MENU DU MENU ALLUME, PUIS HILITE_MENU( 0 )" );
    exception
      when others => ECHEC( "DISPOSE_MENU DU MENU ALLUME, PUIS HILITE_MENU( 0 ) : EXCEPTION" );
    end;
  end ALLUME_PUIS_RETIRE;

--______________________________________________________________________________________________________________________
--        SCENE 5

  procedure A_LA_SOURIS is										--| LE SCRIPT AGIT SUR L'ECRAN XVFB A CHAQUE
    HD			  : constant		  := 240;						--| "ACTION N ..." ; DESSOUS : LES 240 LIGNES
    subtype PLAN_DESSOUS	  is BITS_PLANE( 0 .. HD - 1, 0 .. LARGEUR_ECRAN - 1 );				--| SOUS LA BARRE
    D_AVANT, D_APRES	  : PLAN_DESSOUS;
    NA			  : NATURAL		  := 0;						--| NUMERO DE L'ACTION
    G1, G2, G3, G4, GV, W1, W2, W4, GM4 : SHORT;
    N			  : NATURAL		  := 60;

    procedure DESSOUS ( I :in out PLAN_DESSOUS ) is
      DST			  : BIT_MAP		  := ( I'ADDRESS, LARGEUR_ECRAN / 8,
                                                                   ( ( H => 0, V => 0 ), ( H => LARGEUR_ECRAN, V => HD ) ) );
    begin
      COPY_BITS( GLOBALES.SCREEN_BITMAP, DST, ( ( H => 0, V => HB ), ( H => LARGEUR_ECRAN, V => HB + HD ) ),
                 ( ( H => 0, V => 0 ), ( H => LARGEUR_ECRAN, V => HD ) ), SRC_COPY, null );
    end DESSOUS;

    function  NB ( V :SHORT ) return STRING is
    begin
      return " " & IMG( LONG( V ) );
    end NB;

    procedure SONDE ( GAUCHE, HAUT, LARG, HAUTEUR :SHORT; MINI, MAXI :NATURAL ) is				--| LA PART DE NOIR ATTENDUE, EN CENTIEMES, MENU
    begin												--| DEROULE (POUR L'ACTION QUI SUIT)
      DIT( "SONDE " & IMG( NA + 1 ) & NB( GAUCHE ) & NB( HAUT ) & NB( LARG ) & NB( HAUTEUR ) & NATURAL'IMAGE( MINI )
           & NATURAL'IMAGE( MAXI ) );
    end SONDE;

    function  LIGNE_V ( J :POSITIVE ) return SHORT is							--| LE HAUT DE LA LIGNE J D'UN MENU DEROULE
    begin
      return SHORT( HB + ( J - 1 ) * HL );
    end LIGNE_V;

    procedure GESTE ( POINTS :STRING; ATTENDU :COORD; OU :STRING; SECOURS :BOOLEAN := FALSE ) is			--| POINTS : "X0 Y0 X1 Y1 ..."
      E			  : EVENT_RECORD;
      FIN			  : constant CALENDAR.TIME	  := CALENDAR."+"( CALENDAR.CLOCK, 10.0 );
      T0			  : CALENDAR.TIME;
      R			  : COORD;
      DUREE		  : DURATION;
    begin
      NA := NA + 1;
      DESSOUS( D_AVANT );
      if SECOURS then
        DIT( "ACTION " & IMG( NA ) & POINTS & " SECOURS" & NB( ( G1 + G2 ) / 2 ) & " 10" );
      else
        DIT( "ACTION " & IMG( NA ) & POINTS );
      end if;
      loop
        GET_NEXT_EVENT( EVERY_EVENT, E );
        exit when E.WHAT = MOUSE_DOWN;
        if CALENDAR.">"( CALENDAR.CLOCK, FIN ) then
          ECHEC( OU & " : PAS DE MOUSE_DOWN EN DIX SECONDES" );
          return;
        end if;
      end loop;
      T0 := CALENDAR.CLOCK;
      R := MENU_SELECT( E.WHERE );
      DUREE := CALENDAR."-"( CALENDAR.CLOCK, T0 );
      if R /= ATTENDU then
        ECHEC( OU & " : MENU_SELECT REND " & IMG( R ) & ", ATTENDU " & IMG( ATTENDU ) );
      end if;
      if SECOURS and DUREE > 3.5 then
        ECHEC( OU & " : MENU_SELECT N'EST REVENU QU'AU PASSAGE DU POINTEUR SUR UN TITRE, APRES" & INTEGER'IMAGE( INTEGER( DUREE ) )
               & " SECONDES" );
      end if;
      ALLUME := ATTENDU.MI;
      if SECOURS then delay 6.0; else delay 1.0; end if;							--| LE SCRIPT RANGE LE POINTEUR
      SERVIR;
      DESSOUS( D_APRES );
      VERIFIE( D_APRES = D_AVANT, OU & " : L'ECRAN SOUS LA BARRE N'EST PAS RENDU COMME IL ETAIT" );
      CONTROLE( OU );
      HILITE_MENU( 0 ); ALLUME := 0;									--| LE TITRE RESTE ALLUME EST ETEINT PAR
      CONTROLE( OU & ", PUIS HILITE_MENU( 0 )" );								--| HILITE_MENU( 0 )
      TRACE;
    end GESTE;

    function  TITRE_EN ( G, D :SHORT ) return STRING is							--| LE MILIEU D'UN TITRE
    begin
      return NB( ( G + D ) / 2 ) & " 10";
    end TITRE_EN;

    function  LIGNE_EN ( G :SHORT; J :POSITIVE ) return STRING is						--| DANS LA LIGNE J DU MENU DE GAUCHE G
    begin
      return NB( G + 20 ) & NB( LIGNE_V( J ) + 9 );
    end LIGNE_EN;

  begin
    SCENE( 5, "MENU_SELECT, A LA SOURIS" );
    VIDE;
    CREE( 1, 3, "Fichier" );
    LIGNES_DE( 1, "Ouvrir/O;(Fermer;#;Quitter/Q;!" & COCHE & "Une coche;<BEn gras;<IEn italique" );
    CREE( 2, 4, "Edition" ); LIGNES_DE( 2, "Couper;Copier;Coller" );
    CREE( 3, 7, "Inactif" ); LIGNES_DE( 3, "Rien;Du tout" );
    CREE( 4, 8, "Bord" );    LIGNES_DE( 4, "Une ligne bien plus large que le titre du menu/B;Deux" );
    MET( 1, 0 ); MET( 2, 0 ); MET( 3, 0 );
    loop												--| UN MENU DE REMPLISSAGE, POUR QUE LE DERNIER
      CREE( 5, 9, STRING'( 1 .. N => '_' ) );								--| SOIT AU BORD DROIT DE L'ECRAN
      MET( 5, 0 );
      exit when GAUCHE( 6 + 1 ) >= 925 or N >= 250;
      OTE( 9 ); DETRUIT( 5 );
      N := N + 2;
    end loop;
    MET( 4, 0 );
    begin
      ACTIVER( 3, 0, FALSE );
    exception
      when others => ECHEC( "DISABLE_ITEM( MENU, 0 ) : EXCEPTION" ); X( 3 ).ACTIF := TRUE;
    end;
    TRACE;
    CONTROLE( "CINQ MENUS" );
    G1 := GAUCHE( 3 ); G2 := GAUCHE( 4 ); G3 := GAUCHE( 5 ); GV := GAUCHE( 6 ); G4 := GAUCHE( 7 );
    W1 := LARGEUR_MENU( 1 ); W2 := LARGEUR_MENU( 2 ); W4 := LARGEUR_MENU( 4 );
    GM4 := LARGEUR_ECRAN - ( W4 + 3 );									--| LE MENU DU BORD, RAMENE DANS L'ECRAN
    DIT( "  (FICHIER EN" & NB( G1 ) & ", LARGE DE" & NB( W1 ) & " ; BORD EN" & NB( G4 ) & " A" & NB( GAUCHE( 8 ) ) & ", LARGE DE"
         & NB( W4 ) & ")" );

    SONDE( G1 + 2, LIGNE_V( 1 ) + 1, W1 - 2, HL - 2, 60, 100 );						--| LA LIGNE 1 ALLUMEE, LA 4 NON, LE TITRE ALLUME
    SONDE( G1 + 2, LIGNE_V( 4 ) + 1, W1 - 2, HL - 2, 0, 40 );
    SONDE( G1 + 1, 2, G2 - G1 - 2, HB - 4, 55, 100 );
    GESTE( TITRE_EN( G1, G2 ) & LIGNE_EN( G1, 1 ), ( 3, 1 ), "DU TITRE Fichier A LA LIGNE 1" );

    SONDE( G1 + 2, LIGNE_V( 2 ) + 1, W1 - 2, HL - 2, 0, 40 );						--| UNE LIGNE INACTIVE NE S'ALLUME PAS
    SONDE( G1 + 32, LIGNE_V( 2 ) + 5, 28, 10, 8, 23 );							--| ET SON TEXTE EST GRISE (LA FIN DE Fermer)
    GESTE( TITRE_EN( G1, G2 ) & LIGNE_EN( G1, 2 ), ( 0, 0 ), "DU TITRE Fichier A LA LIGNE 2, INACTIVE" );

    SONDE( G1 + 2, LIGNE_V( 1 ) + 1, W1 - 2, HL - 2, 0, 40 );						--| LA LIGNE QUITTEE S'ETEINT
    SONDE( G1 + 2, LIGNE_V( 4 ) + 1, W1 - 2, HL - 2, 60, 100 );
    GESTE( TITRE_EN( G1, G2 ) & LIGNE_EN( G1, 1 ) & LIGNE_EN( G1, 4 ), ( 3, 4 ), "DU TITRE Fichier A LA LIGNE 1, PUIS A LA LIGNE 4" );

    SONDE( G1 + 2, LIGNE_V( 3 ) + 1, W1 - 2, HL - 2, 0, 40 );
    GESTE( TITRE_EN( G1, G2 ) & LIGNE_EN( G1, 3 ), ( 0, 0 ), "DU TITRE Fichier A LA LIGNE 3, UNE SEPARATION" );

    SONDE( G1 + 2, LIGNE_V( 4 ) + 1, W1 - 2, HL - 2, 0, 40 );						--| LE POINTEUR A COTE DU MENU : RIEN D'ALLUME
    GESTE( TITRE_EN( G1, G2 ) & NB( G1 + W1 + 60 ) & NB( LIGNE_V( 4 ) + 9 ), ( 0, 0 ),
           "DU TITRE Fichier A LA HAUTEUR DE LA LIGNE 4, A DROITE DU MENU" );

    ALLUMER( 8 );											--| UN TITRE DEJA ALLUME EST ETEINT A L'ENTREE
    SONDE( G4 + 1, 2, GAUCHE( 8 ) - G4 - 2, HB - 4, 0, 45 );
    SONDE( G1 + 1, 2, G2 - G1 - 2, HB - 4, 0, 45 );							--| D'UN TITRE A L'AUTRE
    SONDE( G2 + 1, 2, G3 - G2 - 2, HB - 4, 55, 100 );
    SONDE( G2 + 2, LIGNE_V( 2 ) + 1, W2 - 2, HL - 2, 60, 100 );
    GESTE( TITRE_EN( G1, G2 ) & TITRE_EN( G2, G3 ) & LIGNE_EN( G2, 2 ), ( 4, 2 ), "DU TITRE Fichier AU TITRE Edition, PUIS A SA LIGNE 2" );

    SONDE( G3, HB + 2, 1, HL, 90, 100 );								--| UN MENU INACTIF SE DEROULE, RIEN NE S'Y CHOISIT
    SONDE( G3 + 2, LIGNE_V( 1 ) + 1, 40, HL - 2, 0, 50 );
    SONDE( G3 + 14, LIGNE_V( 2 ) + 5, 44, 10, 8, 23 );							--| SES LIGNES SONT GRISEES (Du tout)
    GESTE( TITRE_EN( G3, GV ) & LIGNE_EN( G3, 1 ), ( 0, 0 ), "DU TITRE Inactif A SA LIGNE 1" );

    SONDE( GM4, HB + 2, 1, HL, 90, 100 );								--| LE MENU DU BORD RESTE DANS L'ECRAN
    SONDE( GM4 + 2, LIGNE_V( 1 ) + 1, W4 - 2, HL - 2, 60, 100 );
    GESTE( TITRE_EN( G4, GAUCHE( 8 ) ) & NB( GM4 + 20 ) & NB( LIGNE_V( 1 ) + 9 ), ( 8, 1 ), "DU TITRE Bord A SA LIGNE 1, LE MENU RAMENE DANS L'ECRAN" );

    STYLER( 2, 1, ( BOLD => TRUE, others => FALSE ) ); W2 := LARGEUR_MENU( 2 );					--| UNE LIGNE MISE EN GRAS ELARGIT LE MENU :
    SONDE( G2 + W2 + 1, HB + 4, 1, HL, 90, 100 );								--| LE BORD DROIT DE SON CADRE
    GESTE( TITRE_EN( G2, G3 ) & LIGNE_EN( G2, 1 ), ( 4, 1 ), "DU TITRE Edition A SA LIGNE 1, MISE EN GRAS : LE MENU S'ELARGIT" );

    RENOMME( 2, 2, "Copier bien plus loin que les autres" ); W2 := LARGEUR_MENU( 2 );				--| UN TEXTE PLUS LONG AUSSI
    SONDE( G2 + W2 + 1, HB + 4, 1, HL, 90, 100 );
    GESTE( TITRE_EN( G2, G3 ) & LIGNE_EN( G2, 2 ), ( 4, 2 ), "DU TITRE Edition A SA LIGNE 2, AU TEXTE ALLONGE : LE MENU S'ELARGIT" );

    GESTE( TITRE_EN( G1, G2 ) & TITRE_EN( G1, G2 ), ( 0, 0 ), "UN CLIC SUR LE TITRE Fichier" );

    SONDE( G1 + 1, 2, G2 - G1 - 2, HB - 4, 0, 45 );							--| LE POINTEUR QUITTE LES TITRES : LE MENU SE
    SONDE( G1 + 2, LIGNE_V( 6 ) + 1, W1 - 2, HL - 2, 30, 70 );						--| REFERME (LE GRIS DU FOND REVIENT)
    GESTE( TITRE_EN( G1, G2 ) & NB( GAUCHE( 8 ) + 12 ) & " 10", ( 0, 0 ),
           "DU TITRE Fichier A LA BARRE, A DROITE DES TITRES, ET RELACHE LA", SECOURS => TRUE );

    GESTE( NB( GAUCHE( 8 ) + 12 ) & " 10" & NB( GAUCHE( 8 ) + 12 ) & " 10", ( 0, 0 ),
           "UN CLIC DANS LA BARRE, A DROITE DES TITRES", SECOURS => TRUE );
    DIT( "ACTION " & IMG( NA + 1 ) & " FIN" );
  end A_LA_SOURIS;

--______________________________________________________________________________________________________________________
--        SCENE 6

  procedure ZONE_SERREE is										--| LE BLOC DU MENU OU CELUI DE LA BARRE EST
    H			  : MEMORY.HDL;								--| DEPLACE PAR LA PREMIERE ALLOCATION DE
    A			  : SYSTEM.ADDRESS;								--| L'OPERATION
    use SYSTEM;
    procedure SERRE ( SUR_LA_BARRE :BOOLEAN ) is
    begin
      if SUR_LA_BARRE then H := EN_POIGNEE( GET_MENU_BAR ); else H := EN_POIGNEE( X( 1 ).M ); end if;
      A := H.all;
      ARME( H );
    end SERRE;
    procedure LACHE ( OU :STRING ) is
    begin
      DESARME;
      if H.all /= A then DEPLACES := DEPLACES + 1; end if;
      CONTROLE( OU & " (ZONE SERREE)" );
    end LACHE;
  begin
    SCENE( 6, "LA ZONE SERREE : LE MENU OU LA BARRE DEPLACES PENDANT L'OPERATION" );
    VIDE;
    ARMEMENTS := 0; DEPLACES := 0;
    CREE( 1, 3, "Fichier" ); LIGNES_DE( 1, "Ouvrir/O;Fermer/W" );
    CREE( 2, 4, "Edition" ); LIGNES_DE( 2, "Copier/C" );
    MET( 1, 0 ); TRACE; CONTROLE( "UN MENU DANS LA BARRE" );
    for I in 1 .. 12 loop
      SERRE( FALSE ); LIGNES_DE( 1, "Ligne" & INTEGER'IMAGE( I ) & "/" & CHARACTER'VAL( 64 + I ) );	  LACHE( "APPEND_MENU" );
      SERRE( FALSE ); RENOMME( 1, 1 + I mod 3, "Texte" & INTEGER'IMAGE( I * 1000 ) );		  LACHE( "SET_ITEM" );
      SERRE( FALSE ); MARQUER( 1, 2, '*' ); STYLER( 1, 1, ( BOLD => TRUE, others => FALSE ) );	  LACHE( "SET_ITEM_MARK, SET_ITEM_STYLE" );
      SERRE( FALSE ); ACTIVER( 1, 2, I mod 2 = 0 );					  LACHE( "ENABLE_ITEM, DISABLE_ITEM" );
      SERRE( I mod 2 = 0 ); TOUCHE( 'W', "W" );						  LACHE( "MENU_KEY" );
      SERRE( I mod 2 = 0 ); ALLUMER( 0 );						  LACHE( "HILITE_MENU( 0 )" );
      SERRE( TRUE );  MET( 2, 3 ); TRACE;						  LACHE( "INSERT_MENU, DRAW_MENU_BAR" );
      SERRE( I mod 2 = 0 ); ALLUMER( 4 );						  LACHE( "HILITE_MENU( 4 )" );
      SERRE( TRUE );  TRACE;								  LACHE( "DRAW_MENU_BAR" );
      SERRE( TRUE );  OTE( 4 ); TRACE;							  LACHE( "DELETE_MENU, DRAW_MENU_BAR" );
      SERRE( FALSE ); CALC_MENU_SIZE( X( 1 ).M );						  LACHE( "CALC_MENU_SIZE" );
    end loop;
    DIT( "  (" & IMG( ARMEMENTS ) & " OPERATIONS EN ZONE SERREE," & NATURAL'IMAGE( DEPLACES ) & " BLOCS DEPLACES)" );
    VERIFIE( DEPLACES >= 10, "LE BANC : LA SCENE N'A DEPLACE QUE" & NATURAL'IMAGE( DEPLACES ) & " BLOCS" );
  end ZONE_SERREE;

--______________________________________________________________________________________________________________________
--        SCENE 7

  procedure HASARDS is
    ALPHABET		  : constant STRING		  := "AaBbCc dXy#;/(!<^1BIuO;;" & ASCII.CR;
    LETTRES		  : constant STRING		  := "ABcd e";
    TOUCHES		  : constant STRING		  := "AaBbCcdXy1#;" & ASCII.NUL;
    SERRER		  : constant BOOLEAN	  := GRAINE mod 2 = 0;
    K			  : NUM_M;
    J			  : INTEGER;
    ID			  : MENU_ID;
    H			  : MEMORY.HDL;

    function  TEXTE ( DE :STRING; MAXI :NATURAL ) return STRING is
      S			  : STRING( 1 .. HASARD( MAXI + 1 ) );
    begin
      for I in S'RANGE loop S( I ) := DE( DE'FIRST + HASARD( DE'LENGTH ) ); end loop;
      return S;
    end TEXTE;

    function  UN_STYLE return STYLE is
      F			  : STYLE;
    begin
      for I in STYLE_ITEM loop F( I ) := HASARD( 3 ) = 0; end loop;
      return F;
    end UN_STYLE;

    function  OPERATION ( N :POSITIVE ) return BOOLEAN is							--| FAUX AU PREMIER ECART
      SORTE		  : constant NATURAL	  := HASARD( 14 );
      OU			  : constant STRING		  := "OPERATION" & INTEGER'IMAGE( N ) & " (";
      procedure FAIS ( QUOI :STRING ) is
      begin
        DIT( "  " & OU & QUOI & ")" );
      end FAIS;
    begin
      K := 1 + HASARD( NBM );
      ID := MENU_ID( HASARD( 9 ) );
      H := null;
      if SERRER and HASARD( 3 ) = 0 then
        if HASARD( 2 ) = 0 and X( K ).M /= NO_MENU then H := EN_POIGNEE( X( K ).M ); else H := EN_POIGNEE( GET_MENU_BAR ); end if;
        ARME( H );
      end if;
      if X( K ).M = NO_MENU then
        declare
          T		  : constant STRING		  := "T" & TEXTE( LETTRES, 6 );
        begin
          if GRAINE < 0 then FAIS( "NEW_MENU" ); end if;
          CREE( K, MENU_ID( HASARD( 8 ) ), T );
          DESARME;
          return CONTROLE( OU & "NEW_MENU " & NOM( K ) & " """ & T & """)" );
        end;
      end if;
      J := HASARD( X( K ).NB + 3 ) - 1;									--| -1 .. NB + 1
      case SORTE is
        when 0 =>
          DETRUIT( K ); TRACE; DESARME;
          return CONTROLE( OU & "DISPOSE_MENU M" & IMG( K ) & ", DRAW_MENU_BAR)" );
        when 1 | 2 =>
          declare
            D		  : constant STRING		  := TEXTE( ALPHABET, 30 );
          begin
            LIGNES_DE( K, D ); DESARME;
            return CONTROLE( OU & "APPEND_MENU " & NOM( K ) & " """ & LISIBLE( D ) & """)" );
          end;
        when 3 =>
          declare
            D		  : constant STRING		  := TEXTE( ALPHABET, 12 );
          begin
            RENOMME( K, J, D ); DESARME;
            return CONTROLE( OU & "SET_ITEM " & NOM( K ) & INTEGER'IMAGE( J ) & " """ & LISIBLE( D ) & """)" );
          end;
        when 4 =>
          ACTIVER( K, J, HASARD( 2 ) = 0 );
          if J = 0 then TRACE; end if;
          DESARME;
          return CONTROLE( OU & "ENABLE_ITEM OU DISABLE_ITEM " & NOM( K ) & INTEGER'IMAGE( J ) & ")" );
        when 5 =>
          case HASARD( 4 ) is
            when 0 => COCHER( K, J, HASARD( 2 ) = 0 );
            when 1 => MARQUER( K, J, ALPHABET( 1 + HASARD( ALPHABET'LENGTH ) ) );
            when 2 => IMAGER( K, J, HASARD( 256 ) );
            when others => STYLER( K, J, UN_STYLE );
          end case;
          DESARME;
          return CONTROLE( OU & "MARQUE, ICONE OU STYLE " & NOM( K ) & INTEGER'IMAGE( J ) & ")" );
        when 6 | 7 =>
          MET( K, ID ); TRACE; DESARME;
          return CONTROLE( OU & "INSERT_MENU " & NOM( K ) & " AVANT" & MENU_ID'IMAGE( ID ) & ", DRAW_MENU_BAR)" );
        when 8 =>
          OTE( ID ); TRACE; DESARME;
          return CONTROLE( OU & "DELETE_MENU" & MENU_ID'IMAGE( ID ) & ", DRAW_MENU_BAR)" );
        when 9 | 10 =>
          declare
            C		  : constant CHARACTER	  := TOUCHES( 1 + HASARD( TOUCHES'LENGTH ) );
          begin
            TOUCHE( C, OU & "MENU_KEY)" ); DESARME;
            return CONTROLE( OU & "MENU_KEY" & INTEGER'IMAGE( CHARACTER'POS( C ) ) & ")" );
          end;
        when 11 =>
          ALLUMER( ID ); DESARME;
          return CONTROLE( OU & "HILITE_MENU" & MENU_ID'IMAGE( ID ) & ")" );
        when 12 =>
          if HASARD( 6 ) = 0 then EFFACE_BARRE; end if;
          TRACE; DESARME;
          return CONTROLE( OU & "CLEAR_MENU_BAR UNE FOIS SUR SIX, DRAW_MENU_BAR)" );
        when others =>
          FLASH_MENU_BAR( ID ); FLASH_MENU_BAR( ID ); CALC_MENU_SIZE( X( K ).M ); DESARME;
          return CONTROLE( OU & "FLASH_MENU_BAR" & MENU_ID'IMAGE( ID ) & " DEUX FOIS, CALC_MENU_SIZE)" );
      end case;
    exception
      when others =>
        DESARME;
        ECHEC( OU & "SORTE" & NATURAL'IMAGE( SORTE ) & " SUR " & NOM( K ) & " LIGNE" & INTEGER'IMAGE( J ) & ", NUMERO"
               & MENU_ID'IMAGE( ID ) & ") : EXCEPTION" );
        return FALSE;
    end OPERATION;

  begin
    SCENE( 7, "AU HASARD, CONTRE LE MODELE" );
    VIDE;
    TRACE;
    ARMEMENTS := 0;
    for N in 1 .. NB_OPS loop
      exit when not OPERATION( N );
    end loop;
    if SERRER then DIT( "  (" & IMG( ARMEMENTS ) & " OPERATIONS EN ZONE SERREE)" ); end if;
  end HASARDS;

--______________________________________________________________________________________________________________________

  procedure BUREAU is
  begin
    MOI := CUR_TSK;											--| LE BANC EST LE BUREAU
    GLOBALES.FINDER_TSK      := MOI;
    GLOBALES.INTERACTIVE_TSK := MOI;
    GLOBALES.INTERACTABLES   := NO_TSK;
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
      P			  : TEXT_IO.FILE_TYPE;
      package ENTIERS	  is new TEXT_IO.INTEGER_IO( INTEGER );
    begin
      TEXT_IO.OPEN( P, TEXT_IO.IN_FILE, "ESSAI_MENUS.PARAM" );
      ENTIERS.GET( P, GRAINE ); ENTIERS.GET( P, NB_OPS ); ENTIERS.GET( P, SEULE );
      TEXT_IO.CLOSE( P );
    exception
      when others => null;
    end;
    GERME := LONG( GRAINE );

    for I in RESERVES'RANGE loop									--| LES RESERVES D'ABORD : ELLES RESTENT SOUS
      RESERVES( I ) := NEW_HANDLE( 0 );									--| LES BLOCS ALLOUES ENSUITE
    end loop;
    NB_RESERVES := RESERVES'LAST;
    SET_GROW_ZONE( GAGNE_DE_LA_PLACE'ADDRESS );
    CALIBRE;
    OPEN_PORT( PORT_MODELE );
    SET_PORT( PORT_AVANT );
    for K in NUM_M loop X( K ).M := NO_MENU; end loop;

    if SEULE = 0 or SEULE = 1 then begin MENUS_ET_LIGNES;	      exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if SEULE = 0 or SEULE = 2 then begin LA_BARRE;	      exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if SEULE = 0 or SEULE = 3 then begin EQUIVALENTS_ET_ALLUMAGE; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if SEULE = 0 or SEULE = 4 then begin ALLUME_PUIS_RETIRE;      exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if SEULE = 0 or SEULE = 5 then
      begin A_LA_SOURIS; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); DIT( "ACTION 99 FIN" ); end;
    end if;
    if SEULE = 0 or SEULE = 6 then begin ZONE_SERREE;	      exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if SEULE = 0 or SEULE = 7 then begin HASARDS;		      exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end; end if;
    if ECHECS_SCENE > 0 then DIT( "  " & IMG( LONG( ECHECS_SCENE ) ) & " ECHEC(S)" ); end if;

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
    use SYSTEM;
    STK_SIZE		  : constant SBYTES		  := 128 * 1024;
    HEAP_SIZE		  : constant SBYTES		  := 1024 * 1024 - STK_SIZE;
    function TO_ADDRESS	  is new UNCHECKED_CONVERSION( ZONE, ADDRESS );
  begin
    MES_GLOBALES.MEM_SIZE := 1024 * 1024;
    MES_GLOBALES.STK_SIZE := STK_SIZE;
    NEW_ZONE( HEAP_SIZE, STK_SIZE );
    NOYAU.GO( "Finder", HEAP_SIZE, STK_SIZE, OFFSET_ADDRESS( TO_ADDRESS( GET_ZONE ), INT( MES_GLOBALES.MEM_SIZE ) ),
              BUREAU'ADDRESS );
  end GO;

end	BANC_MENUS;
