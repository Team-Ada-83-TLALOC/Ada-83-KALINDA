--        Vincent MORIN                 Universite de Bretagne Occidentale                2018-2025 Licence CC BY-SA 4.0
--        1         2         3         4         5         6         7         8         9         10        11        12

with UNCHECKED_CONVERSION, SYSTEM;
with KALINDA, GLOBALES;

separate( KALINDA.MENUS )
--======================================================================================================================

                    package body			IMPL

--======================================================================================================================
is

  use SYSTEM, TYPES, NOYAU, DRAW;

                              --  I N I T I A L I Z A T I O N    A N D    A L L O C A T I O N

  function  NEW_MENU		( NUMBER :MENU_ID; ENTITLED :STRING )			return MENU;	--| (0)
  function  GET_MENU		( RESOURCE_ID :SHORT )				return MENU;	--| (1)
  procedure DISPOSE_MENU		( THE_MENU :in out MENU );						--| (2)

                              --  F O R M I N G    T H E    M E N U S

  procedure APPEND_MENU		( TO_MENU :in out MENU; DATA :STRING );					--| (3)
  procedure ADD_RES_NAMES		( THE_MENU :in out MENU; THE_TYPE :RES_TYPE; AFTER_ITEM :LINE_ID );		--| (4)

                              --  F O R M I N G    T H E    M E N U    B A R

  procedure INSERT_MENU		( THE_MENU :MENU; BEFORE :MENU_ID );					--| (5)
  procedure DRAW_MENU_BAR;										--| (6)
  procedure DELETE_MENU		( OF_ID :MENU_ID );							--| (7)
  procedure CLEAR_MENU_BAR;										--| (8)
  function  GET_NEW_M_BAR		( MENU_BAR_ID :SHORT )				return MBAR;	--| (9)
  function  GET_MENU_BAR								return MBAR;	--| (10)
  procedure SET_MENU_BAR		( MB :MBAR );							--| (11)

                              --  C H O O S I N G    F R O M    A    M E N U

  function  MENU_SELECT		( START_PT :POINT )					return COORD;	--| (12)
  function  MENU_KEY		( CH :CHAR )					return COORD;	--| (13)
  procedure HILITE_MENU		( OF_ID :MENU_ID );							--| (14)

                              --  C O N T R O L L I N G    T H E    A P P E A R A N C E    O F    I T E M S

  procedure SET_ITEM		( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :STRING );			--| (15)
  procedure GET_ITEM		( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :in out STR255 );		--| (16)
  procedure DISABLE_ITEM		( IN_MENU :MENU; ITEM :LINE_ID );					--| (17)
  procedure ENABLE_ITEM		( IN_MENU :MENU; ITEM :LINE_ID );					--| (18)
  procedure CHECK_ITEM		( IN_MENU :MENU; ITEM :LINE_ID; CHECKED :BOOLEAN );			--| (19)
  procedure SET_ITEM_MARK		( IN_MENU :MENU; ITEM :LINE_ID; MARK_CHAR :CHAR );			--| (20)
  function  GET_ITEM_MARK		( IN_MENU :MENU; ITEM :LINE_ID )			return CHAR;	--| (21)
  procedure SET_ITEM_ICON		( IN_MENU :MENU; ITEM :LINE_ID; ICON :UBYTE );				--| (22)
  function  GET_ITEM_ICON		( IN_MENU :MENU; ITEM :LINE_ID )			return UBYTE;	--| (23)
  procedure SET_ITEM_STYLE		( IN_MENU :MENU; ITEM :LINE_ID; CH_STYLE :STYLE );			--| (24)
  function  GET_ITEM_STYLE		( IN_MENU :MENU; ITEM :LINE_ID )			return STYLE;	--| (25)

                              --  M I S C E L L A N E O U S    R O U T I N E S

  procedure CALC_MENU_SIZE		( THE_MENU :MENU );							--| (26)
  function  COUNT_M_ITEM		( THE_MENU :MENU )					return SHORT;	--| (27)
  function  GET_M_HDL		( M :MENU_ID )					return MENU;	--| (28)
  procedure FLASH_MENU_BAR		( M :MENU_ID );							--| (29)
  procedure SET_MENU_FLASH		( COUNT :SHORT );							--| (30)


  MENUS_TOC		:constant DISPATCH.TOC ( 0..30 ) := (						--| TABLE DE SAUT
                              --  0  A  7
                              NEW_MENU'ADDRESS,		GET_MENU'ADDRESS,
                              DISPOSE_MENU'ADDRESS,	APPEND_MENU'ADDRESS,
                              ADD_RES_NAMES'ADDRESS,	INSERT_MENU'ADDRESS,
                              DRAW_MENU_BAR'ADDRESS,	DELETE_MENU'ADDRESS,
                              --  8  A  15
                              CLEAR_MENU_BAR'ADDRESS,	GET_NEW_M_BAR'ADDRESS,
                              GET_MENU_BAR'ADDRESS,	SET_MENU_BAR'ADDRESS,
                              MENU_SELECT'ADDRESS,	MENU_KEY'ADDRESS,
                              HILITE_MENU'ADDRESS,	SET_ITEM'ADDRESS,
                              -- 16  A  23
                              GET_ITEM'ADDRESS,		DISABLE_ITEM'ADDRESS,
                              ENABLE_ITEM'ADDRESS,	CHECK_ITEM'ADDRESS,
                              SET_ITEM_MARK'ADDRESS,	GET_ITEM_MARK'ADDRESS,
                              SET_ITEM_ICON'ADDRESS,	GET_ITEM_ICON'ADDRESS,
                              -- 24  A  30
                              SET_ITEM_STYLE'ADDRESS,	GET_ITEM_STYLE'ADDRESS,
                              CALC_MENU_SIZE'ADDRESS,	COUNT_M_ITEM'ADDRESS,
                              GET_M_HDL'ADDRESS,		FLASH_MENU_BAR'ADDRESS,
                              SET_MENU_FLASH'ADDRESS
                              );

--|---------------------------------------------------------------------------------------------------------------------
--|       LOT 6P. LES REGLES DU MODULE.
--|
--|       UN MENU EST UN BLOC RELOGEABLE : SA FICHE (NUMERO, LARGEUR, HAUTEUR, LIGNES ACTIVES, DEFINITION) PUIS UNE TABLE
--|       DE CARACTERES : LA LONGUEUR DU TITRE ET LE TITRE, PUIS POUR CHAQUE LIGNE LA LONGUEUR DU TEXTE, LE TEXTE ET QUATRE
--|       CARACTERES (ICONE, EQUIVALENT CLAVIER, MARQUE, STYLE), ENFIN UNE LONGUEUR NULLE. LE BIT 0 DES LIGNES ACTIVES EST
--|       CELUI DU MENU ENTIER ; UN MENU A 31 LIGNES AU PLUS. UNE LIGNE DONT LE TEXTE COMMENCE PAR # EST UNE SEPARATION.
--|
--|       UNE BARRE EST UN BLOC RELOGEABLE AUSSI : SES MENUS DE GAUCHE A DROITE, CHACUN AVEC LE BORD GAUCHE DE SON TITRE, ET
--|       LE NUMERO DU MENU ALLUME. SES DEUX PREMIERS MENUS SONT CEUX DU SYSTEME (LES PROGRAMMES, NUMERO 1 ; LA PLUME,
--|       NUMERO 2), REFAITS QUAND LES PROGRAMMES OU LES ACCESSOIRES CHANGENT : TOUTE ROUTINE QUI LIT UNE BARRE COMMENCE PAR
--|       L'ACCORDER (ACCORDE), CE QUI Y REMET LES MENUS DU SYSTEME DU MOMENT. CHAQUE PROGRAMME A SA BARRE ; L'ECRAN MONTRE
--|       CELLE DU PROGRAMME AU PREMIER PLAN, ET UNE ROUTINE NE TRACE QUE SI LA BARRE QU'ELLE TOUCHE EST CELLE-LA.
--|
--|       UN MENU EST DESIGNE PAR SON NUMERO, CELUI DONNE A NEW_MENU (INSIDE MACINTOSH) ; IL NE L'ETAIT QUE PAR SA PLACE
--|       DANS LA BARRE.
--|
--|       AUCUNE ROUTINE NE GARDE UN RENOMMAGE D'UN MENU OU D'UNE BARRE A TRAVERS UN APPEL QUI PEUT ALLOUER (UNE MESURE DE
--|       TEXTE, UN TRACE, UNE RETAILLE) : CE QUI EST LU L'EST PAR M.all.all OU DANS UNE COPIE, CE QUI EST ECRIT L'EST APRES.
--|---------------------------------------------------------------------------------------------------------------------

  CMD			: constant CHAR	:= CHARACTER'VAL( 17 );
  COCHE			: constant CHAR	:= CHARACTER'VAL( 18 );
  DIAMANT			: constant CHAR	:= CHARACTER'VAL( 19 );
  PLUME			: constant CHAR	:= CHARACTER'VAL( 20 );					--| LA PLUME DE KALINDA (LA POMME D'APPLE EST UNE MARQUE)

  MENU_BAR_HEIGHT		: SHORT	renames WINDOWS.MBAR_HEIGHT;

  ID_PROGS		: constant MENU_ID	:= 1;							--| LES NUMEROS DES DEUX MENUS DU SYSTEME
  ID_PLUME		: constant MENU_ID	:= 2;
  NB_SYSTEME		: constant MENU_ID	:= 2;							--| ILS SONT LES DEUX PREMIERS DE TOUTE BARRE

  MENU_INTERVAL		: constant SHORT	:= 8;							--| DE PART ET D'AUTRE D'UN TITRE ; APRES LE TEXTE D'UNE LIGNE
  START_OFFSET		: constant SHORT	:= 7;							--| AVANT LE PREMIER TITRE
  EQUIV_WIDTH		: constant SHORT	:= 28;							--| LA PLACE D'UN EQUIVALENT CLAVIER

  BARRE_INITIALE		: MBAR		:= NO_MBAR;						--| LA BARRE D'AVANT TOUTE TACHE
  MENUS_PORT		: GRAF_PORT;								--| LE PORT DU GESTIONNAIRE : TOUT L'ECRAN, POLICE DU SYSTEME
  MENU_PROGS, MENU_SYSTEM	: MENU;									--| LES DEUX MENUS DU SYSTEME, EN ZONE SYSTEME
  VERSION_SYSTEME		: NATURAL		:= 0;							--| AUGMENTE QUAND L'UN D'EUX EST REFAIT
  VERSION_VUE		: NATURAL		:= 0;							--| GLOBALES.VERSION_PROGRAMMES A LA DERNIERE RECONSTRUCTION
  ACCESSOIRES_VUS		: NATURAL		:= 0;							--| GLOBALES.VERSION_ACCESSOIRES, DE MEME
  NB_FLASHES		: SHORT		:= 3;							--| CLIGNOTEMENTS DE LA LIGNE CHOISIE

  type ACTION_MENU		is ( OP_DRAW, OP_SELECT, OP_CALC );						--| LES MESSAGES DE LA DEFINITION D'UN MENU

  SYSTEM_MENU_STR		: constant STRING	:= "Au sujet de KALINDA...";

  function  EN_CHAR		is new UNCHECKED_CONVERSION( DRAW.STYLE, CHAR );
  function  EN_STYLE	is new UNCHECKED_CONVERSION( CHAR, DRAW.STYLE );
  SANS_STYLE		: constant STYLE	:= ( others => FALSE );


--|---------------------------------------------------------------------------------------------------------------------
--|       LA TABLE D'UN MENU
--|---------------------------------------------------------------------------------------------------------------------

--|       FUNCTION NOMBRE
function NOMBRE ( M :MENU ) return LINE_ID is								--| LE NOMBRE DE LIGNES
  IC : NATURAL := CHAR'POS( M.all.all.T( 0 ) ) + 1;
  L  : NATURAL;
  N  : LINE_ID := 0;
begin
  loop
    L := CHAR'POS( M.all.all.T( IC ) );
    exit when L = 0;
    N := N + 1;
    IC := IC + L + 5;
  end loop;
  return N;
end NOMBRE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION DEBUT
function DEBUT ( M :MENU; J :LINE_ID ) return NATURAL is							--| L'INDICE DE LA LONGUEUR DE LA LIGNE J ; POUR
  IC : NATURAL := CHAR'POS( M.all.all.T( 0 ) ) + 1;							--| J AU-DELA DE LA DERNIERE, CELUI DE LA
  L  : NATURAL;											--| LONGUEUR NULLE QUI TERMINE LA TABLE
  N  : LINE_ID := 1;
begin
  loop
    L := CHAR'POS( M.all.all.T( IC ) );
    exit when L = 0 or N >= J;
    N := N + 1;
    IC := IC + L + 5;
  end loop;
  return IC;
end DEBUT;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION EXISTE
function EXISTE ( M :MENU; J :LINE_ID ) return BOOLEAN is
begin
  return M /= NO_MENU and then J >= 1 and then J <= NOMBRE( M );
end EXISTE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION TEXTE
function TEXTE ( M :MENU; J :LINE_ID ) return STRING is							--| LE TEXTE DE LA LIGNE J (0 : LE TITRE), RECOPIE
  IC : NATURAL := 0;
begin
  if J > 0 then IC := DEBUT( M, J ); end if;
  declare
    S : STRING( 1 .. CHAR'POS( M.all.all.T( IC ) ) );
  begin
    for K in S'RANGE loop S( K ) := M.all.all.T( IC + K ); end loop;
    return S;
  end;
end TEXTE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION INDICATEUR
function INDICATEUR ( M :MENU; J :LINE_ID; LEQUEL :NATURAL ) return CHAR is					--| 0 : L'ICONE, 1 : L'EQUIVALENT, 2 : LA MARQUE,
  IC : constant NATURAL := DEBUT( M, J );								--| 3 : LE STYLE
begin
  return M.all.all.T( IC + CHAR'POS( M.all.all.T( IC ) ) + 1 + LEQUEL );
end INDICATEUR;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE FIXE_INDICATEUR
procedure FIXE_INDICATEUR ( M :MENU; J :LINE_ID; LEQUEL :NATURAL; C :CHAR ) is
  IC : NATURAL;
begin
  if not EXISTE( M, J ) then return; end if;
  IC := DEBUT( M, J );
  M.all.all.T( IC + CHAR'POS( M.all.all.T( IC ) ) + 1 + LEQUEL ) := C;
end FIXE_INDICATEUR;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION SEPARATION
function SEPARATION ( M :MENU; J :LINE_ID ) return BOOLEAN is						--| LE TEXTE COMMENCE PAR #
begin
  return M.all.all.T( DEBUT( M, J ) + 1 ) = '#';
end SEPARATION;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION CHOISISSABLE
function CHOISISSABLE ( M :MENU; J :LINE_ID ) return BOOLEAN is						--| LE MENU ET LA LIGNE SONT ACTIFS, ET LA LIGNE
begin												--| N'EST PAS UNE SEPARATION
  return EXISTE( M, J ) and then M.all.all.E.ENABLED( 0 ) and then M.all.all.E.ENABLED( J ) and then not SEPARATION( M, J );
end CHOISISSABLE;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE REMPLACE
procedure REMPLACE ( M :MENU; OU, ANCIENS :NATURAL; NEUFS :MENS.TABLE_ELEMENTS ) is				--| DANS LA TABLE, LES ANCIENS ELEMENTS A PARTIR
  VIEUX  : constant MENS.TABLE_ELEMENTS := M.all.all.T;							--| DE OU SONT REMPLACES PAR NEUFS. LA TABLE EST
  TAILLE : constant NATURAL := DEBUT( M, LINE_ID'LAST ) + 1;						--| RECOPIEE AVANT LA RETAILLE, ET RECRITE APRES
begin												--| (LE BLOC PEUT AVOIR BOUGE)
  MENS.SET_HANDLE_SIZE( MENS.HDL( M ), TAILLE - ANCIENS + NEUFS'LENGTH );
  for I in 0 .. OU - 1 loop M.all.all.T( I ) := VIEUX( I ); end loop;
  for I in NEUFS'RANGE loop M.all.all.T( OU + I - NEUFS'FIRST ) := NEUFS( I ); end loop;
  for I in OU + ANCIENS .. TAILLE - 1 loop M.all.all.T( I - ANCIENS + NEUFS'LENGTH ) := VIEUX( I ); end loop;
end REMPLACE;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE CALCULE
procedure CALCULE ( M :MENU ) is									--| LA LARGEUR ET LA HAUTEUR DU MENU DEROULE,
  SAVE_PORT : constant GRAF_PORT := GET_PORT;								--| EN POLICE DU SYSTEME : LA PLACE DE LA MARQUE,
  N	  : constant LINE_ID   := NOMBRE( M );								--| LE TEXTE DANS SON STYLE, UNE MARGE, ET LA
  W, WL	  : SHORT		   := 0;									--| PLACE D'UN EQUIVALENT CLAVIER S'IL Y EN A UN
begin
  SET_PORT( MENUS_PORT );
  for J in 1 .. N loop
    WL := MARK_WIDTH + MENU_INTERVAL;
    if not SEPARATION( M, J ) then
      declare
        S : constant STRING := TEXTE( M, J );
        F : constant STYLE  := EN_STYLE( INDICATEUR( M, J, 3 ) );
      begin
        TEXT_FACE( F );
        WL := WL + STRING_WIDTH( S );
        TEXT_FACE( SANS_STYLE );
      end;
      if INDICATEUR( M, J, 1 ) /= ASCII.NUL then WL := WL + EQUIV_WIDTH; end if;
    end if;
    if WL > W then W := WL; end if;
  end loop;
  SET_PORT( SAVE_PORT );
  M.all.all.E.WIDTH	 := W;
  M.all.all.E.HEIGHT := SHORT( N ) * MENU_LINE_HEIGHT;
end CALCULE;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE AJOUTE_LIGNES
procedure AJOUTE_LIGNES ( M :MENU; DATA :STRING; TEL_QUEL :BOOLEAN ) is					--| LES LIGNES DECRITES PAR DATA, A LA FIN DU MENU.
  D      : constant STRING( 1 .. DATA'LENGTH ) := DATA;							--| ; OU RETOUR : FIN DE LIGNE ; ^C : ICONE (DE 1
  NEUFS  : MENS.TABLE_ELEMENTS( 0 .. 5 * ( DATA'LENGTH + 1 ) );						--| A 9) ; !C : MARQUE ; <C : STYLE (B, I, U, O OU
  POS    : NATURAL := 0;										--| S) ; /C : EQUIVALENT CLAVIER ; ( : LIGNE
  N0     : constant LINE_ID := NOMBRE( M );								--| INACTIVE. UN DE CES CARACTERES EN FIN DE DATA,
  N      : LINE_ID := N0;										--| SANS LE SUIVANT, EST IGNORE. UNE LIGNE SANS
  INACTIVES : array ( LINE_ID range 1 .. MAX_LINES ) of BOOLEAN := ( others => FALSE );				--| TEXTE N'EST PAS CREEE ; AU-DELA DE MAX_LINES,
  T      : STRING( 1 .. 255 );									--| LES LIGNES SONT PERDUES. TEL_QUEL : DATA EST
  L      : NATURAL := 0;										--| LE TEXTE D'UNE SEULE LIGNE, SANS COMMANDES
  ICONE, EQUIV, MARQUE : CHAR := ASCII.NUL;								--| (LES NOMS DES PROGRAMMES ET DES ACCESSOIRES)
  FACE   : STYLE := SANS_STYLE;
  INACTIVE : BOOLEAN := FALSE;
  I      : NATURAL := 1;
  C      : CHAR;

  procedure RANGE_LA is
  begin
    if L > 0 and N < MAX_LINES then
      N := N + 1;
      INACTIVES( N ) := INACTIVE;
      NEUFS( POS ) := CHAR'VAL( L );
      for K in 1 .. L loop NEUFS( POS + K ) := T( K ); end loop;
      NEUFS( POS + L + 1 ) := ICONE;
      NEUFS( POS + L + 2 ) := EQUIV;
      NEUFS( POS + L + 3 ) := MARQUE;
      NEUFS( POS + L + 4 ) := EN_CHAR( FACE );
      POS := POS + L + 5;
    end if;
    L := 0; ICONE := ASCII.NUL; EQUIV := ASCII.NUL; MARQUE := ASCII.NUL; FACE := SANS_STYLE; INACTIVE := FALSE;
  end RANGE_LA;

  procedure GARDE ( C :CHAR ) is
  begin
    if L < 255 then L := L + 1; T( L ) := C; end if;
  end GARDE;

begin
  while I <= D'LAST loop
    C := D( I );
    if TEL_QUEL then
      GARDE( C );
    elsif C = ';' or C = ASCII.CR then
      RANGE_LA;
    elsif C = '(' then
      INACTIVE := TRUE;
    elsif C = '^' or C = '!' or C = '<' or C = '/' then
      if I < D'LAST then
        I := I + 1;
        case C is
          when '^' => if D( I ) in '1' .. '9' then ICONE := CHAR'VAL( CHAR'POS( D( I ) ) - CHAR'POS( '0' ) ); end if;
          when '!' => MARQUE := D( I );
          when '/' => EQUIV := D( I );
          when others =>
            case D( I ) is
              when 'B' | 'b' => FACE( BOLD ) := TRUE;
              when 'I' | 'i' => FACE( ITALIC ) := TRUE;
              when 'U' | 'u' => FACE( UNDERLINE ) := TRUE;
              when 'O' | 'o' => FACE( OUTLINE ) := TRUE;
              when 'S' | 's' => FACE( SHADOW ) := TRUE;
              when others => null;
            end case;
        end case;
      end if;
    else
      GARDE( C );
    end if;
    I := I + 1;
  end loop;
  RANGE_LA;
  if N = N0 then return; end if;
  REMPLACE( M, DEBUT( M, LINE_ID'LAST ), 0, NEUFS( 0 .. POS - 1 ) );
  for J in N0 + 1 .. N loop M.all.all.E.ENABLED( J ) := not INACTIVES( J ); end loop;
  CALCULE( M );
end AJOUTE_LIGNES;

--|---------------------------------------------------------------------------------------------------------------------
--|       LA DEFINITION STANDARD D'UN MENU
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE STD_MENU_PROC
procedure STD_MENU_PROC ( A :ACTION_MENU; ME :MENU; CADRE :RECT; PTTOUCHE :POINT; TOUCHEE :in out LINE_ID ) is	--| OP_DRAW : LE MENU DEROULE, DANS CADRE.
												--| OP_SELECT : LA LIGNE SOUS PTTOUCHE S'ALLUME,
  function HAUT_DE ( J :LINE_ID ) return SHORT is								--| TOUCHEE (LA LIGNE ALLUMEE, 0 SI AUCUNE) EST
  begin												--| ETEINTE ET MISE A JOUR. LE PORT COURANT EST
    return CADRE.TOP_LEFT.V + ( SHORT( J ) - 1 ) * MENU_LINE_HEIGHT;						--| CELUI DU GESTIONNAIRE
  end HAUT_DE;

  procedure INVERSE ( J :LINE_ID ) is
  begin
    INVERT_RECT( ( ( V => HAUT_DE( J ),		         H => CADRE.TOP_LEFT.H + 1 ),
                   ( V => HAUT_DE( J ) + MENU_LINE_HEIGHT, H => CADRE.BOT_RIGHT.H - 2 ) ) );
  end INVERSE;

begin
  if A = OP_DRAW then
    declare
      MENU_RECT : RECT	     := CADRE;
      N	      : constant LINE_ID := NOMBRE( ME );
      ENTIER    : constant BOOLEAN := ME.all.all.E.ENABLED( 0 );
      STRBASE   : SHORT;
    begin
      MENU_RECT.TOP_LEFT.H := MENU_RECT.TOP_LEFT.H + 1;							--| LE FOND, DANS LE CADRE (SIMPLE A GAUCHE,
      MENU_RECT.BOT_RIGHT  := MENU_RECT.BOT_RIGHT - ( 2, 2 );						--| DOUBLE A DROITE ET EN BAS)
      ERASE_RECT( MENU_RECT );
      INSET_RECT( MENU_RECT, ( -1, -1 ) );
      FRAME_RECT( MENU_RECT );
      MOVE_TO( ( V => CADRE.TOP_LEFT.V + 2,	H => MENU_RECT.BOT_RIGHT.H ) );
      LINE_TO( ( V => MENU_RECT.BOT_RIGHT.V - 1,	H => MENU_RECT.BOT_RIGHT.H ) );
      MOVE_TO( ( V => MENU_RECT.BOT_RIGHT.V,	H => MENU_RECT.TOP_LEFT.H + 3 ) );
      LINE_TO( MENU_RECT.BOT_RIGHT );
      for J in 1 .. N loop
        STRBASE := HAUT_DE( J ) + MENU_LINE_HEIGHT - 4;							--| LA LIGNE DE BASE DU TEXTE
        if SEPARATION( ME, J ) then
          MOVE_TO( ( V => STRBASE - 5, H => MENU_RECT.TOP_LEFT.H ) );
          LINE( DV => 0, DH => MENU_RECT.BOT_RIGHT.H - MENU_RECT.TOP_LEFT.H );
        else
          declare
            S     : constant STRING := TEXTE( ME, J );							--| TOUT EST RECOPIE AVANT DE TRACER
            F     : constant STYLE  := EN_STYLE( INDICATEUR( ME, J, 3 ) );
            EQUIV : constant CHAR   := INDICATEUR( ME, J, 1 );
            MARK  : constant CHAR   := INDICATEUR( ME, J, 2 );
          begin
            MOVE_TO( ( V => STRBASE, H => MENU_RECT.TOP_LEFT.H + MARK_WIDTH ) );
            TEXT_FACE( F );
            DRAW_STRING( S );
            TEXT_FACE( SANS_STYLE );
            if MARK /= ASCII.NUL then
              MOVE_TO( ( V => STRBASE, H => MENU_RECT.TOP_LEFT.H + 3 ) );
              DRAW_CHAR( MARK );
            end if;
            if EQUIV /= ASCII.NUL then
              MOVE_TO( ( V => STRBASE, H => MENU_RECT.BOT_RIGHT.H - EQUIV_WIDTH ) );
              DRAW_CHAR( CMD ); DRAW_CHAR( EQUIV );
            end if;
          end;
          if not ENTIER or else not ME.all.all.E.ENABLED( J ) then						--| UNE LIGNE INACTIVE, OU TOUTES CELLES D'UN
            PEN_MODE( SRC_BIC ); PEN_PAT( PAT_GRAY );							--| MENU INACTIF : GRISEE
            PAINT_RECT( ( ( V => HAUT_DE( J ),		      H => MENU_RECT.TOP_LEFT.H + 1 ),
                          ( V => HAUT_DE( J ) + MENU_LINE_HEIGHT, H => MENU_RECT.BOT_RIGHT.H - 2 ) ) );
            PEN_NORMAL;
          end if;
        end if;
      end loop;
    end;

  elsif A = OP_SELECT then
    declare
      NITEM : LINE_ID := 0;
    begin
      if PT_IN_RECT( PTTOUCHE, CADRE ) then								--| LE POINTEUR DOIT ETRE DANS LE MENU (IL
        NITEM := LINE_ID( ( PTTOUCHE.V - CADRE.TOP_LEFT.V ) / MENU_LINE_HEIGHT + 1 );				--| SUFFISAIT QU'IL SOIT A LA HAUTEUR D'UNE LIGNE)
        if not CHOISISSABLE( ME, NITEM ) then NITEM := 0; end if;
      end if;
      if NITEM /= TOUCHEE then
        if TOUCHEE /= 0 then INVERSE( TOUCHEE ); end if;
        if NITEM /= 0 then INVERSE( NITEM ); end if;
        TOUCHEE := NITEM;
      end if;
    end;
  end if;
end STD_MENU_PROC;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION CREE_MENU
function CREE_MENU ( NUMBER :MENU_ID; ENTITLED :STRING ) return MENU is					--| UN MENU SANS LIGNES, ACTIF. LE TITRE EST
  E  : constant STRING( 1 .. ENTITLED'LENGTH ) := ENTITLED;							--| RAMENE A DES BORNES QUI PARTENT DE 1 (IL ETAIT
  L  : NATURAL := E'LENGTH;										--| ECRIT AVEC LES BORNES DE LA CHAINE RECUE) ET
  M  : MENU;											--| COUPE A 255 CARACTERES
begin
  if L > 255 then L := 255; end if;
  M := MENU( MENS.NEW_HANDLE( L + 2 ) );
  M.all.all.E := ( ID        => NUMBER,
                   WIDTH     => 0,
                   HEIGHT    => 0,
                   ENABLED   => ( others => TRUE ),
                   MENU_PROC => STD_MENU_PROC'ADDRESS );
  M.all.all.T( 0 ) := CHAR'VAL( L );
  for K in 1 .. L loop M.all.all.T( K ) := E( K ); end loop;
  M.all.all.T( L + 1 ) := ASCII.NUL;
  return M;
end CREE_MENU;



--|---------------------------------------------------------------------------------------------------------------------
--|       LES BARRES
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE PLACE_TITRES
procedure PLACE_TITRES ( B :MBAR ) is									--| LE BORD GAUCHE DE CHAQUE TITRE ET LA DROITE DU
  SAVE_PORT : constant GRAF_PORT := GET_PORT;								--| DERNIER. LES TITRES SONT MESURES D'ABORD, LA
  N	  : constant MENU_ID   := B.all.all.E.LAST_MENU;							--| BARRE EST ECRITE ENSUITE
  LARGEURS  : array ( MENU_NUMBER ) of SHORT;
  G	  : SHORT		   := START_OFFSET;
begin
  SET_PORT( MENUS_PORT );
  for R in 1 .. N loop
    LARGEURS( R ) := STRING_WIDTH( TEXTE( B.all.all.T( R ).MNU, 0 ) ) + 2 * MENU_INTERVAL;
  end loop;
  SET_PORT( SAVE_PORT );
  for R in 1 .. N loop
    B.all.all.T( R ).MENU_LEFT := G;
    G := G + LARGEURS( R );
  end loop;
  B.all.all.E.RIGHT_LAST_MENU := G;
end PLACE_TITRES;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE ACCORDE
procedure ACCORDE ( B :MBAR ) is									--| LES MENUS DU SYSTEME DU MOMENT DANS LA BARRE :
begin												--| ELLE POUVAIT GARDER LA POIGNEE D'UN MENU REFAIT
  B.all.all.T( 1 ).MNU := MENU_PROGS;									--| DEPUIS, DONC DETRUIT
  B.all.all.T( 2 ).MNU := MENU_SYSTEM;
  if B.all.all.E.PROG_MENU_VERSION /= VERSION_SYSTEME then
    B.all.all.E.PROG_MENU_VERSION := VERSION_SYSTEME;
    PLACE_TITRES( B );
  end if;
end ACCORDE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION BARRE_MINIMALE
function BARRE_MINIMALE return MBAR is									--| UNE BARRE NEUVE, AVEC LES DEUX MENUS DU SYSTEME
  B : constant MBAR := MBAR( MBARS.NEW_HANDLE( NATURAL( MAX_MENUS ) ) );
begin
  B.all.all := ( PREMIER => 1,
                 DERNIER => MAX_MENUS,
                 E	     => ( LAST_MENU	        => NB_SYSTEME,
                              RIGHT_LAST_MENU   => START_OFFSET,
                              PROG_MENU_VERSION => VERSION_SYSTEME,
                              HILITED	        => 0 ),
                 NEXT    => null,
                 T	     => ( others => ( MENU_LEFT => 0, MNU => null ) ) );
  B.all.all.T( 1 ).MNU := MENU_PROGS;
  B.all.all.T( 2 ).MNU := MENU_SYSTEM;
  PLACE_TITRES( B );
  return B;
end BARRE_MINIMALE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION BARRE_COURANTE
function BARRE_COURANTE return MBAR is									--| LA BARRE DE LA TACHE COURANTE, CREEE MINIMALE A
  A : constant ADDRESS := GADR( CUR_TSK );								--| SA PREMIERE DEMANDE (DANS SA ZONE), ET ACCORDEE
  B : MBAR;
begin
  if A = NULL_ADDRESS then
    B := BARRE_INITIALE;
  else
    if GLOBALES.GLOBS( A ).all.BARRE = NO_MBAR then
      B := BARRE_MINIMALE;
      GLOBALES.GLOBS( A ).all.BARRE := B;
    end if;
    B := GLOBALES.GLOBS( A ).all.BARRE;
  end if;
  ACCORDE( B );
  return B;
end BARRE_COURANTE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION BARRE_AFFICHEE
function BARRE_AFFICHEE return MBAR is									--| CELLE DU PROGRAMME AU PREMIER PLAN, SINON
  T : constant TSK := GLOBALES.INTERACTIVE_TSK;								--| CELLE DE L'APPELANT
  B : MBAR;
begin
  if T /= NO_TSK and then GADR( T ) /= NULL_ADDRESS and then GLOBALES.GLOBS( GADR( T ) ).all.BARRE /= NO_MBAR then
    B := GLOBALES.GLOBS( GADR( T ) ).all.BARRE;
    ACCORDE( B );
    return B;
  end if;
  return BARRE_COURANTE;
end BARRE_AFFICHEE;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION RANG
function RANG ( B :MBAR; ID :MENU_ID ) return MENU_ID is							--| LA PLACE DANS LA BARRE DU MENU DE CE NUMERO
begin												--| (0 : IL N'Y EST PAS)
  for R in 1 .. B.all.all.E.LAST_MENU loop
    if B.all.all.T( R ).MNU.all.all.E.ID = ID then return R; end if;
  end loop;
  return 0;
end RANG;
--|---------------------------------------------------------------------------------------------------------------------
--|       FUNCTION CADRE_TITRE
function CADRE_TITRE ( B :MBAR; R :MENU_ID ) return RECT is							--| LE RECTANGLE DU TITRE DE RANG R
  D : SHORT := B.all.all.E.RIGHT_LAST_MENU;
begin
  if R < B.all.all.E.LAST_MENU then D := B.all.all.T( R + 1 ).MENU_LEFT; end if;
  return ( ( V => 1, H => B.all.all.T( R ).MENU_LEFT ), ( V => MENU_BAR_HEIGHT - 1, H => D ) );
end CADRE_TITRE;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE INVERSE_TITRE
procedure INVERSE_TITRE ( B :MBAR; R :MENU_ID ) is							--| A L'ECRAN, SI CETTE BARRE EST CELLE QU'IL
  SAVE_PORT : constant GRAF_PORT := GET_PORT;								--| MONTRE
begin
  if R = 0 or else B /= BARRE_AFFICHEE then return; end if;
  SET_PORT( MENUS_PORT );
  INVERT_RECT( CADRE_TITRE( B, R ) );
  SET_PORT( SAVE_PORT );
end INVERSE_TITRE;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE ALLUME
procedure ALLUME ( B :MBAR; ID :MENU_ID ) is								--| LE MENU ALLUME DE LA BARRE DEVIENT CELUI DE CE
  ANCIEN	: constant MENU_ID := B.all.all.E.HILITED;							--| NUMERO ; AUCUN SI LE NUMERO N'EST PAS DANS LA
  NOUVEAU : MENU_ID	         := ID;									--| BARRE. L'ANCIEN TITRE EST ETEINT, LE NOUVEAU
begin												--| ALLUME
  if RANG( B, ID ) = 0 then NOUVEAU := 0; end if;
  if NOUVEAU = ANCIEN then return; end if;
  INVERSE_TITRE( B, RANG( B, ANCIEN ) );
  INVERSE_TITRE( B, RANG( B, NOUVEAU ) );
  B.all.all.E.HILITED := NOUVEAU;
end ALLUME;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE RETIRE
procedure RETIRE ( B :MBAR; R :MENU_ID ) is								--| LE MENU DE RANG R QUITTE LA BARRE ; S'IL ETAIT
begin												--| ALLUME, PLUS AUCUN NE L'EST (L'ECRAN N'EST PAS
  if B.all.all.E.HILITED = B.all.all.T( R ).MNU.all.all.E.ID then B.all.all.E.HILITED := 0; end if;			--| TOUCHE : C'EST DRAW_MENU_BAR QUI TRACE)
  for I in R .. B.all.all.E.LAST_MENU - 1 loop
    B.all.all.T( I ).MNU := B.all.all.T( I + 1 ).MNU;
  end loop;
  B.all.all.E.LAST_MENU := B.all.all.E.LAST_MENU - 1;
  PLACE_TITRES( B );
end RETIRE;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE TRACE_BARRE
procedure TRACE_BARRE ( B :MBAR ) is									--| LA BARRE, A L'ECRAN : LES TITRES, CELUI D'UN
  SAVE_PORT : constant GRAF_PORT := GET_PORT;								--| MENU INACTIF GRISE, CELUI DU MENU ALLUME
  MENU_RECT : RECT		   := MENUS_PORT.all.all.O.PORT_RECT;						--| INVERSE
  N	  : constant MENU_ID   := B.all.all.E.LAST_MENU;
begin
  MENU_RECT.BOT_RIGHT.V := MENU_BAR_HEIGHT - 1;
  SET_PORT( MENUS_PORT );
  PEN_NORMAL;
  FILL_RECT( MENU_RECT, PAT_WHITE );
  MOVE_TO( ( V => MENU_BAR_HEIGHT - 1, H => 0 ) );
  LINE_TO( MENU_RECT.BOT_RIGHT - ( V => 0, H => 1 ) );
  for R in 1 .. N loop
    declare
      S : constant STRING := TEXTE( B.all.all.T( R ).MNU, 0 );
    begin
      MOVE_TO( ( V => MENU_BAR_HEIGHT - 6, H => B.all.all.T( R ).MENU_LEFT + MENU_INTERVAL ) );
      DRAW_STRING( S );
    end;
    if not B.all.all.T( R ).MNU.all.all.E.ENABLED( 0 ) then
      PEN_MODE( SRC_BIC ); PEN_PAT( PAT_GRAY );
      PAINT_RECT( CADRE_TITRE( B, R ) );
      PEN_NORMAL;
    end if;
  end loop;
  if RANG( B, B.all.all.E.HILITED ) /= 0 then
    INVERT_RECT( CADRE_TITRE( B, RANG( B, B.all.all.E.HILITED ) ) );
  end if;
  SET_PORT( SAVE_PORT );
end TRACE_BARRE;


--|---------------------------------------------------------------------------------------------------------------------
--|       LES MENUS DU SYSTEME
--|---------------------------------------------------------------------------------------------------------------------

--|       PROCEDURE RECONSTRUIT_MENU_PROGS
procedure RECONSTRUIT_MENU_PROGS is									--| LOT 5A. LE TITRE EST LE NOM, ENTRE GUILLEMETS,
  ANCIEN : MENS.HDL		  := MENS.HDL( MENU_PROGS );							--| DU PROGRAMME AU PREMIER PLAN ; LES LIGNES SONT
  T      : NOYAU.TSK	  := GLOBALES.INTERACTABLES;							--| LES AUTRES, DU PLUS RECEMMENT QUITTE AU PLUS
  Z      : constant MEMORY.ZONE := MEMORY.GET_ZONE;							--| ANCIEN. LE MENU VIT EN ZONE SYSTEME. LOT 6P :
												--| UN NOM EST PRIS TEL QUEL (UN / Y DEVENAIT UN
  function NOM_DE ( P :NOYAU.TSK ) return STRING is							--| EQUIVALENT CLAVIER)
  begin
    if P = GLOBALES.FINDER_TSK then
      return "Bureau";
    end if;
    for I in GLOBALES.PROGRAMMES'RANGE loop
      if GLOBALES.PROGRAMMES( I ).T = P then
        return GLOBALES.PROGRAMMES( I ).NOM.S( 1 .. NATURAL( GLOBALES.PROGRAMMES( I ).NOM.LEN ) );
      end if;
    end loop;
    return "?";
  end NOM_DE;

begin
  MEMORY.SET_ZONE( MEMORY.SYSTEM_ZONE );
  MENU_PROGS := CREE_MENU( ID_PROGS, '"' & NOM_DE( GLOBALES.INTERACTIVE_TSK ) & '"' );
  while T /= NOYAU.NO_TSK loop
    AJOUTE_LIGNES( MENU_PROGS, NOM_DE( T ), TEL_QUEL => TRUE );
    T := GLOBALES.GLOBS( NOYAU.GADR( T ) ).all.NEXT_INTERACTABLE;
  end loop;
  MEMORY.SET_ZONE( Z );
  if MENS."/="( ANCIEN, null ) then MENS.DISPOS_HANDLE( ANCIEN ); end if;
  VERSION_SYSTEME := VERSION_SYSTEME + 1;
exception
  when others =>
    MEMORY.SET_ZONE( Z );
    raise;
end RECONSTRUIT_MENU_PROGS;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE RECONSTRUIT_MENU_PLUME
procedure RECONSTRUIT_MENU_PLUME is									--| LOT 5C. "Au sujet de KALINDA..." PUIS, S'IL Y
  ANCIEN : MENS.HDL		  := MENS.HDL( MENU_SYSTEM );							--| EN A, UN TRAIT ET LES ACCESSOIRES DE BUREAU,
  Z      : constant MEMORY.ZONE := MEMORY.GET_ZONE;							--| LEURS NOMS PRIS TELS QUELS (LOT 6P). UN NOM
  L      : NATURAL;											--| VIDE GARDE SA LIGNE, POUR LA NUMEROTATION
begin
  MEMORY.SET_ZONE( MEMORY.SYSTEM_ZONE );
  MENU_SYSTEM := CREE_MENU( ID_PLUME, "" & PLUME );
  AJOUTE_LIGNES( MENU_SYSTEM, SYSTEM_MENU_STR, TEL_QUEL => TRUE );
  if GLOBALES.NB_ACCESSOIRES > 0 then
    AJOUTE_LIGNES( MENU_SYSTEM, "#", TEL_QUEL => TRUE );
    for I in 1 .. GLOBALES.NB_ACCESSOIRES loop
      L := NATURAL( GLOBALES.ACCESSOIRES( I ).LEN );
      if L > 0 and then GLOBALES.ACCESSOIRES( I ).S( 1 ) /= '#' then
        AJOUTE_LIGNES( MENU_SYSTEM, GLOBALES.ACCESSOIRES( I ).S( 1 .. L ), TEL_QUEL => TRUE );
      else
        AJOUTE_LIGNES( MENU_SYSTEM, "?", TEL_QUEL => TRUE );
        MENU_SYSTEM.all.all.E.ENABLED( NOMBRE( MENU_SYSTEM ) ) := FALSE;
      end if;
    end loop;
  end if;
  MEMORY.SET_ZONE( Z );
  if MENS."/="( ANCIEN, null ) then MENS.DISPOS_HANDLE( ANCIEN ); end if;
  VERSION_SYSTEME := VERSION_SYSTEME + 1;
exception
  when others =>
    MEMORY.SET_ZONE( Z );
    raise;
end RECONSTRUIT_MENU_PLUME;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE AU_SUJET_DE_KALINDA
procedure AU_SUJET_DE_KALINDA is									--| LOT 5C. UNE NOTE, DANS LE PROGRAMME QUI A
  OUVERTS : NATURAL := 0;										--| CHOISI LA LIGNE : LES PROGRAMMES OUVERTS, LA
  INUTILE : DIALOGS.ITEM_ID;										--| MEMOIRE LIBRE DE LA ZONE ORIGINE

  function IMAGE ( N :NATURAL ) return STRING is
    I : constant STRING := NATURAL'IMAGE( N );
  begin
    return I( 2 .. I'LAST );
  end IMAGE;

begin
  for I in GLOBALES.PROGRAMMES'RANGE loop
    if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then
      OUVERTS := OUVERTS + 1;
    end if;
  end loop;
  DIALOGS.PARAM_TEXT( "KALINDA, syst" & E_GRAVE & "me " & E_AIGU & "crit en Ada 83 " & A_GRAVE & " la mani" & E_GRAVE & "re du Macintosh Plus. "
                      & "Applications ouvertes : " & IMAGE( OUVERTS ) & ". M" & E_AIGU & "moire libre : "
                      & IMAGE( NATURAL( MEMORY."/"( MEMORY.FREE_MEM( MEMORY.ORIG_ZONE ), 1024 ) ) ) & " Ko." );
  INUTILE := DIALOGS.NOTE_ALERT( -1 );
end AU_SUJET_DE_KALINDA;
--|---------------------------------------------------------------------------------------------------------------------
--|       PROCEDURE CHOISIT_AU_MENU_PROGS
procedure CHOISIT_AU_MENU_PROGS ( NUMERO :LINE_ID ) is							--| LE PROGRAMME CHOISI, LE NUMERO-IEME DE LA
  T : NOYAU.TSK := GLOBALES.INTERACTABLES;								--| CHAINE INTERACTABLES, PASSE AU PREMIER PLAN
begin												--| (LOT 5A)
  for I in 2 .. NUMERO loop
    exit when T = NOYAU.NO_TSK;
    T := GLOBALES.GLOBS( NOYAU.GADR( T ) ).all.NEXT_INTERACTABLE;
  end loop;
  if T /= NOYAU.NO_TSK then
    SEGMENT_LOADER.SET_FRONT_PROGRAM( T );
  end if;
end CHOISIT_AU_MENU_PROGS;


--|---------------------------------------------------------------------------------------------------------------------
--|       INITIALIZATION AND ALLOCATION
--|---------------------------------------------------------------------------------------------------------------------

--|#####################################################################################################################
--|       FUNCTION NEW_MENU
function NEW_MENU ( NUMBER :MENU_ID; ENTITLED :STRING ) return MENU is					--| LOT 6P : LE NUMERO EST GARDE DANS LE MENU (IL
begin												--| ETAIT IGNORE). LE MENU N'EST PAS DANS LA BARRE
  return CREE_MENU( NUMBER, ENTITLED );
end NEW_MENU;
--|#####################################################################################################################
--|       FUNCTION GET_MENU
function GET_MENU ( RESOURCE_ID :SHORT ) return MENU is							--| LOT 6P : PAS FAIT (PAS DE RESSOURCE 'MENU') :
begin												--| NO_MENU. ELLE PRENAIT LA RESSOURCE TELLE QUELLE
  return NO_MENU;											--| POUR UN MENU
end GET_MENU;
--|#####################################################################################################################
--|       PROCEDURE DISPOSE_MENU
procedure DISPOSE_MENU ( THE_MENU :in out MENU ) is							--| LOT 6P : LE MENU QUITTE D'ABORD LA BARRE
  B : MBAR;											--| COURANTE (ELLE GARDAIT SA POIGNEE), PUIS IL EST
  H : MENS.HDL := MENS.HDL( THE_MENU );									--| RENDU ET L'ARGUMENT REVIENT A NO_MENU. LES
begin												--| MENUS DU SYSTEME NE SE DETRUISENT PAS
  if THE_MENU = NO_MENU or THE_MENU = MENU_PROGS or THE_MENU = MENU_SYSTEM then return; end if;
  B := BARRE_COURANTE;
  for R in NB_SYSTEME + 1 .. B.all.all.E.LAST_MENU loop
    if B.all.all.T( R ).MNU = THE_MENU then
      RETIRE( B, R );
      exit;
    end if;
  end loop;
  MENS.DISPOS_HANDLE( H );
  THE_MENU := NO_MENU;
end DISPOSE_MENU;
--|#####################################################################################################################


--|---------------------------------------------------------------------------------------------------------------------
--|       FORMING THE MENUS
--|---------------------------------------------------------------------------------------------------------------------

--|#####################################################################################################################
--|       PROCEDURE APPEND_MENU
procedure APPEND_MENU ( TO_MENU :in out MENU; DATA :STRING ) is						--| LES LIGNES QUE DATA DECRIT (AJOUTE_LIGNES)
begin
  if TO_MENU = NO_MENU then return; end if;
  AJOUTE_LIGNES( TO_MENU, DATA, TEL_QUEL => FALSE );
end APPEND_MENU;
--|#####################################################################################################################
--|       PROCEDURE ADD_RES_NAMES
procedure ADD_RES_NAMES ( THE_MENU :in out MENU; THE_TYPE :RES_TYPE; AFTER_ITEM :LINE_ID ) is			--| PAS FAIT
begin
  null;
end ADD_RES_NAMES;
--|#####################################################################################################################


--|---------------------------------------------------------------------------------------------------------------------
--|       FORMING THE MENU BAR
--|---------------------------------------------------------------------------------------------------------------------

--|#####################################################################################################################
--|       PROCEDURE INSERT_MENU
procedure INSERT_MENU ( THE_MENU :MENU; BEFORE :MENU_ID ) is						--| LOT 6P : AVANT LE MENU DE NUMERO BEFORE ; A LA
  B  : MBAR;											--| FIN SI CE NUMERO N'EST PAS DANS LA BARRE ;
  ID : MENU_ID;											--| APRES LES MENUS DU SYSTEME SI C'EST L'UN
  P  : MENU_ID;											--| D'EUX. RIEN SI LE MENU OU SON NUMERO Y SONT
begin												--| DEJA, SI SON NUMERO EST 0, SI LA BARRE EST
  if THE_MENU = NO_MENU then return; end if;								--| PLEINE. L'ECRAN N'EST PAS TOUCHE
  B := BARRE_COURANTE;
  ID := THE_MENU.all.all.E.ID;
  if ID = 0 or else RANG( B, ID ) /= 0 or else B.all.all.E.LAST_MENU >= MAX_MENUS then return; end if;
  for R in 1 .. B.all.all.E.LAST_MENU loop
    if B.all.all.T( R ).MNU = THE_MENU then return; end if;
  end loop;
  P := RANG( B, BEFORE );
  if P = 0 then
    P := B.all.all.E.LAST_MENU + 1;
  elsif P <= NB_SYSTEME then
    P := NB_SYSTEME + 1;
  end if;
  for R in reverse P .. B.all.all.E.LAST_MENU loop
    B.all.all.T( R + 1 ).MNU := B.all.all.T( R ).MNU;
  end loop;
  B.all.all.T( P ).MNU := THE_MENU;
  B.all.all.E.LAST_MENU := B.all.all.E.LAST_MENU + 1;
  PLACE_TITRES( B );
end INSERT_MENU;
--|#####################################################################################################################
--|       PROCEDURE DRAW_MENU_BAR
procedure DRAW_MENU_BAR is										--| L'ECRAN MONTRE LA BARRE DU PROGRAMME AU
begin												--| PREMIER PLAN, QUEL QUE SOIT L'APPELANT (LOT 5B)
  if GLOBALES.VERSION_PROGRAMMES /= VERSION_VUE then							--| LES PROGRAMMES OU LE PREMIER PLAN ONT CHANGE
    VERSION_VUE := GLOBALES.VERSION_PROGRAMMES;
    RECONSTRUIT_MENU_PROGS;
  end if;
  if GLOBALES.VERSION_ACCESSOIRES /= ACCESSOIRES_VUS then							--| LES ACCESSOIRES ONT CHANGE (LOT 5C)
    ACCESSOIRES_VUS := GLOBALES.VERSION_ACCESSOIRES;
    RECONSTRUIT_MENU_PLUME;
  end if;
  TRACE_BARRE( BARRE_AFFICHEE );
end DRAW_MENU_BAR;
--|#####################################################################################################################
--|       PROCEDURE DELETE_MENU
procedure DELETE_MENU ( OF_ID :MENU_ID ) is								--| LOT 6P : LE MENU DE CE NUMERO QUITTE LA BARRE
  B : constant MBAR	   := BARRE_COURANTE;								--| (C'ETAIT CELUI DE CETTE PLACE). RIEN POUR UN
  R : constant MENU_ID := RANG( B, OF_ID );								--| MENU DU SYSTEME OU UN NUMERO ABSENT
begin
  if R > NB_SYSTEME then RETIRE( B, R ); end if;
end DELETE_MENU;
--|#####################################################################################################################
--|       PROCEDURE CLEAR_MENU_BAR
procedure CLEAR_MENU_BAR is										--| IL NE RESTE QUE LES MENUS DU SYSTEME
  B : constant MBAR := BARRE_COURANTE;
begin
  if B.all.all.E.HILITED /= ID_PROGS and B.all.all.E.HILITED /= ID_PLUME then B.all.all.E.HILITED := 0; end if;
  B.all.all.E.LAST_MENU := NB_SYSTEME;
  PLACE_TITRES( B );
end CLEAR_MENU_BAR;
--|#####################################################################################################################
--|       FUNCTION GET_NEW_M_BAR
function GET_NEW_M_BAR ( MENU_BAR_ID :SHORT ) return MBAR is						--| UNE BARRE NEUVE, AVEC LES MENUS DU SYSTEME (LA
begin												--| RESSOURCE 'MBAR' N'EST PAS LUE)
  return BARRE_MINIMALE;
end GET_NEW_M_BAR;
--|#####################################################################################################################
--|       FUNCTION GET_MENU_BAR
function GET_MENU_BAR return MBAR is									--| LA BARRE DU PROGRAMME, ELLE-MEME (PAS UNE COPIE)
begin
  return BARRE_COURANTE;
end GET_MENU_BAR;
--|#####################################################################################################################
--|       PROCEDURE SET_MENU_BAR
procedure SET_MENU_BAR ( MB :MBAR ) is									--| MB DEVIENT LA BARRE DU PROGRAMME ; NO_MBAR : RIEN
  A : constant ADDRESS := GADR( CUR_TSK );
begin
  if MB = NO_MBAR then return; end if;
  if A = NULL_ADDRESS then
    BARRE_INITIALE := MB;
  else
    GLOBALES.GLOBS( A ).all.BARRE := MB;
  end if;
end SET_MENU_BAR;
--|#####################################################################################################################


--|---------------------------------------------------------------------------------------------------------------------
--|       CHOOSING FROM A MENU
--|---------------------------------------------------------------------------------------------------------------------

--|#####################################################################################################################
--|       FUNCTION MENU_SELECT
function MENU_SELECT ( START_PT :POINT ) return COORD is							--| LOT 6P. SUIT LA SOURIS TANT QUE LE BOUTON EST
  SAVE_PORT : constant GRAF_PORT := GET_PORT;								--| ENFONCE : LE MENU DU TITRE SOUS LE POINTEUR EST
  B	  : constant MBAR	   := BARRE_COURANTE;							--| DEROULE, LA LIGNE SOUS LE POINTEUR ALLUMEE. AU
  ECRAN	  : constant RECT	   := MENUS_PORT.all.all.O.PORT_RECT;						--| RELACHER SUR UNE LIGNE ACTIVE, REND LE NUMERO
  PT	  : POINT		   := START_PT;								--| DU MENU ET LA LIGNE, LE TITRE RESTANT ALLUME ;
  R	  : MENU_ID;										--| SINON (0, 0). HORS DES TITRES, ELLE ATTEND LE
  NOLI	  : LINE_ID	   := 0;									--| RELACHER (ELLE TOURNAIT SANS FIN, BOUTON LEVE,
  LACHE	  : BOOLEAN	   := FALSE;								--| JUSQU'AU PASSAGE DU POINTEUR SUR UN TITRE).
  RESULTAT  : COORD		   := ( 0, 0 );								--| START_PT EST EN COORDONNEES GLOBALES

  function RANG_EN ( P :POINT ) return MENU_ID is								--| LE RANG DU TITRE SOUS P (0 : AUCUN)
  begin
    if P.V < 0 or P.V >= MENU_BAR_HEIGHT then return 0; end if;
    for I in 1 .. B.all.all.E.LAST_MENU loop
      if P.H >= CADRE_TITRE( B, I ).TOP_LEFT.H and P.H < CADRE_TITRE( B, I ).BOT_RIGHT.H then return I; end if;
    end loop;
    return 0;
  end RANG_EN;

begin
  if B /= BARRE_AFFICHEE then return ( 0, 0 ); end if;							--| LA BARRE A L'ECRAN N'EST PAS CELLE DE L'APPELANT
  ALLUME( B, 0 );
  GLOBALES.CARET_MENU_STOPPED := TRUE;
  SET_PORT( MENUS_PORT );
  PEN_NORMAL;

  loop
    R := RANG_EN( PT );
    if R = 0 then											--| HORS DES TITRES : ATTENDRE
      exit when not EVENTS.WAIT_MOUSE_UP;
      delay 0.01;
      PT := EVENTS.GET_MOUSE;
    else
      declare
        M	     : constant MENU      := B.all.all.T( R ).MNU;
        INFO   : constant MENU_INFO := M.all.all.E;
        TITRE  : constant RECT      := CADRE_TITRE( B, R );
        LARGE  : constant SHORT     := INFO.WIDTH + 3;
        HAUT   : constant SHORT     := INFO.HEIGHT + 2;
        GAUCHE : SHORT	      := TITRE.TOP_LEFT.H;
        CADRE  : RECT;
        ICI    : constant RECT      := ( ( 0, 0 ), ( V => HAUT, H => LARGE ) );
        SAVE   : BITS_PLANE( 0 .. HAUT - 1, 0 .. LARGE - 1 );						--| L'ECRAN SOUS LE MENU
        SAVE_BITS : DRAW.BIT_MAP := ( SAVE'ADDRESS, ( LARGE + 7 ) / 8, ICI );

        procedure MPROC ( A :ACTION_MENU; ME :MENU; CADRE :RECT; HIT_PT :POINT; WHICH_ITEM :in out LINE_ID );
        pragma INTERFACE ( ADA, MPROC ); for MPROC use at INFO.MENU_PROC;

      begin
        if GAUCHE + LARGE > ECRAN.BOT_RIGHT.H then GAUCHE := ECRAN.BOT_RIGHT.H - LARGE; end if;			--| LE MENU RESTE DANS L'ECRAN
        if GAUCHE < ECRAN.TOP_LEFT.H then GAUCHE := ECRAN.TOP_LEFT.H; end if;
        CADRE := ( ( V => MENU_BAR_HEIGHT, H => GAUCHE ), ( V => MENU_BAR_HEIGHT + HAUT, H => GAUCHE + LARGE ) );
        INVERT_RECT( TITRE );
        if INFO.HEIGHT /= 0 then
          COPY_BITS( GLOBALES.SCREEN_BITMAP, SAVE_BITS, CADRE, ICI, SRC_COPY, null );
          MPROC( OP_DRAW, M, CADRE, PT, NOLI );
        end if;
        NOLI := 0;
        loop
          LACHE := not EVENTS.WAIT_MOUSE_UP;
          exit when LACHE;
          PT := EVENTS.GET_MOUSE;
          if INFO.HEIGHT /= 0 then MPROC( OP_SELECT, M, CADRE, PT, NOLI ); end if;				--| ALLUME LA LIGNE SOUS LE POINTEUR, ETEINT L'AUTRE
          exit when PT.V < MENU_BAR_HEIGHT and then RANG_EN( PT ) /= R;					--| UN AUTRE TITRE, OU PLUS DE TITRE
          delay 0.005;
        end loop;
        if LACHE and NOLI /= 0 then									--| LA LIGNE CHOISIE CLIGNOTE
          for I in 1 .. 2 * NB_FLASHES loop
            INVERT_RECT( ( ( V => CADRE.TOP_LEFT.V + ( SHORT( NOLI ) - 1 ) * MENU_LINE_HEIGHT, H => CADRE.TOP_LEFT.H + 1 ),
                           ( V => CADRE.TOP_LEFT.V + SHORT( NOLI ) * MENU_LINE_HEIGHT,	     H => CADRE.BOT_RIGHT.H - 2 ) ) );
            delay 0.04;
          end loop;
          RESULTAT := ( INFO.ID, NOLI );
        end if;
        if INFO.HEIGHT /= 0 then
          COPY_BITS( SAVE_BITS, GLOBALES.SCREEN_BITMAP, ICI, CADRE, SRC_COPY, null );				--| L'ECRAN SOUS LE MENU EST RENDU
        end if;
        if RESULTAT.MI = 0 or RESULTAT.MI = ID_PROGS or RESULTAT.MI = ID_PLUME then
          INVERT_RECT( TITRE );									--| LE TITRE S'ETEINT, SAUF CELUI D'UN CHOIX
        end if;
        NOLI := 0;
      end;
      exit when LACHE;
    end if;
  end loop;

  SET_PORT( SAVE_PORT );
  GLOBALES.CARET_MENU_STOPPED := FALSE;
  if RESULTAT.MI = ID_PROGS then									--| LES MENUS DU SYSTEME SONT SERVIS ICI : POUR
    CHOISIT_AU_MENU_PROGS( RESULTAT.LI );								--| L'APPELANT IL NE S'EST RIEN PASSE
    RESULTAT := ( 0, 0 );
  elsif RESULTAT.MI = ID_PLUME then
    if RESULTAT.LI = 1 then
      AU_SUJET_DE_KALINDA;
    elsif RESULTAT.LI >= 3 and then NATURAL( RESULTAT.LI ) - 2 <= GLOBALES.NB_ACCESSOIRES then
      GLOBALES.ACCESSOIRE_DEMANDE := NATURAL( RESULTAT.LI ) - 2;						--| LE BUREAU LE LANCERA (LOT 5C)
    end if;
    RESULTAT := ( 0, 0 );
  elsif RESULTAT.MI /= 0 then
    B.all.all.E.HILITED := RESULTAT.MI;									--| SON TITRE EST RESTE ALLUME
  end if;
  return RESULTAT;
exception
  when others =>
    SET_PORT( SAVE_PORT );
    GLOBALES.CARET_MENU_STOPPED := FALSE;
    raise;
end MENU_SELECT;
--|#####################################################################################################################
--|       FUNCTION MENU_KEY
function MENU_KEY ( CH :CHAR ) return COORD is								--| LE MENU ET LA LIGNE DONT CH EST L'EQUIVALENT
  B : constant MBAR := BARRE_COURANTE;									--| CLAVIER, SANS LA CASSE (LOT 6M) ; LE TITRE DU
  M : MENU;											--| MENU EST ALLUME. LOT 6P : LE NUMERO DU MENU ;
												--| UNE LIGNE OU UN MENU INACTIFS, UNE SEPARATION
  function CAPITALE ( C :CHAR ) return CHAR is								--| NE REPONDENT PAS ; LE CARACTERE NUL NON PLUS
  begin												--| (IL REPONDAIT POUR TOUTE LIGNE SANS EQUIVALENT)
    if C in 'a' .. 'z' then
      return CHAR'VAL( CHAR'POS( C ) - 32 );
    end if;
    return C;
  end CAPITALE;

begin
  if CH = ASCII.NUL then return ( 0, 0 ); end if;
  for R in NB_SYSTEME + 1 .. B.all.all.E.LAST_MENU loop
    M := B.all.all.T( R ).MNU;
    for J in 1 .. NOMBRE( M ) loop
      if CHOISISSABLE( M, J ) and then CAPITALE( INDICATEUR( M, J, 1 ) ) = CAPITALE( CH ) then
        ALLUME( B, M.all.all.E.ID );
        return ( M.all.all.E.ID, J );
      end if;
    end loop;
  end loop;
  return ( 0, 0 );
end MENU_KEY;
--|#####################################################################################################################
--|       PROCEDURE HILITE_MENU
procedure HILITE_MENU ( OF_ID :MENU_ID ) is								--| LOT 6P : ALLUME LE TITRE DU MENU DE CE NUMERO
												--| ET ETEINT CELUI QUI L'ETAIT ; 0 OU UN NUMERO
												--| ABSENT : ETEINT. LE MENU ALLUME EST NOTE DANS
begin												--| LA BARRE (UNE VARIABLE COMMUNE A TOUS LES
  ALLUME( BARRE_COURANTE, OF_ID );									--| PROGRAMMES LE NOTAIT : LA ROUTINE TOURNAIT SANS
end HILITE_MENU;											--| FIN QUAND CE MENU N'ETAIT PLUS DANS LA BARRE)
--|#####################################################################################################################


--|---------------------------------------------------------------------------------------------------------------------
--|       CONTROLLING THE APPEARANCE OF ITEMS
--|---------------------------------------------------------------------------------------------------------------------

--|#####################################################################################################################
--|       PROCEDURE SET_ITEM
procedure SET_ITEM ( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :STRING ) is					--| LOT 6P : FAIT. LE TEXTE DE LA LIGNE, SANS
  S  : constant STRING( 1 .. ITEM_STRING'LENGTH ) := ITEM_STRING;						--| CARACTERES DE COMMANDE ; UN TEXTE VIDE OU UNE
  L  : NATURAL := S'LENGTH;										--| LIGNE QUI N'EXISTE PAS : RIEN
  IC : NATURAL;
begin
  if L = 0 or else not EXISTE( IN_MENU, ITEM ) then return; end if;
  if L > 255 then L := 255; end if;
  IC := DEBUT( IN_MENU, ITEM );
  declare
    NEUFS : MENS.TABLE_ELEMENTS( 0 .. L );
  begin
    NEUFS( 0 ) := CHAR'VAL( L );
    for K in 1 .. L loop NEUFS( K ) := S( K ); end loop;
    REMPLACE( IN_MENU, IC, CHAR'POS( IN_MENU.all.all.T( IC ) ) + 1, NEUFS );
  end;
  CALCULE( IN_MENU );
end SET_ITEM;
--|#####################################################################################################################
--|       PROCEDURE GET_ITEM
procedure GET_ITEM ( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :in out STR255 ) is				--| LOT 6P : FAIT. LEN = 0 POUR UNE LIGNE QUI
begin												--| N'EXISTE PAS
  ITEM_STRING.LEN := 0;
  if not EXISTE( IN_MENU, ITEM ) then return; end if;
  declare
    S : constant STRING := TEXTE( IN_MENU, ITEM );
  begin
    ITEM_STRING.S( 1 .. S'LENGTH ) := S;
    ITEM_STRING.LEN := UBYTE( S'LENGTH );
  end;
end GET_ITEM;
--|#####################################################################################################################
--|       PROCEDURE DISABLE_ITEM
procedure DISABLE_ITEM ( IN_MENU :MENU; ITEM :LINE_ID ) is							--| LOT 6P : LA LIGNE 0 EST LE MENU ENTIER (SON
begin												--| TITRE SERA GRISE PAR DRAW_MENU_BAR) ; UNE
  if IN_MENU = NO_MENU then return; end if;								--| LIGNE QUI N'EXISTE PAS : RIEN
  if ITEM = 0 or else EXISTE( IN_MENU, ITEM ) then IN_MENU.all.all.E.ENABLED( ITEM ) := FALSE; end if;
end DISABLE_ITEM;
--|#####################################################################################################################
--|       PROCEDURE ENABLE_ITEM
procedure ENABLE_ITEM ( IN_MENU :MENU; ITEM :LINE_ID ) is
begin
  if IN_MENU = NO_MENU then return; end if;
  if ITEM = 0 or else EXISTE( IN_MENU, ITEM ) then IN_MENU.all.all.E.ENABLED( ITEM ) := TRUE; end if;
end ENABLE_ITEM;
--|#####################################################################################################################
--|       PROCEDURE CHECK_ITEM
procedure CHECK_ITEM ( IN_MENU :MENU; ITEM :LINE_ID; CHECKED :BOOLEAN ) is					--| LA COCHE, OU PAS DE MARQUE
begin
  if CHECKED then
    FIXE_INDICATEUR( IN_MENU, ITEM, 2, COCHE );
  else
    FIXE_INDICATEUR( IN_MENU, ITEM, 2, ASCII.NUL );
  end if;
end CHECK_ITEM;
--|#####################################################################################################################
--|       PROCEDURE SET_ITEM_MARK
procedure SET_ITEM_MARK ( IN_MENU :MENU; ITEM :LINE_ID; MARK_CHAR :CHAR ) is
begin
  FIXE_INDICATEUR( IN_MENU, ITEM, 2, MARK_CHAR );
end SET_ITEM_MARK;
--|#####################################################################################################################
--|       FUNCTION GET_ITEM_MARK
function GET_ITEM_MARK ( IN_MENU :MENU; ITEM :LINE_ID ) return CHAR is
begin
  if not EXISTE( IN_MENU, ITEM ) then return ASCII.NUL; end if;
  return INDICATEUR( IN_MENU, ITEM, 2 );
end GET_ITEM_MARK;
--|#####################################################################################################################
--|       PROCEDURE SET_ITEM_ICON
procedure SET_ITEM_ICON ( IN_MENU :MENU; ITEM :LINE_ID; ICON :UBYTE ) is					--| L'ICONE EST GARDEE, PAS TRACEE
begin
  FIXE_INDICATEUR( IN_MENU, ITEM, 0, CHAR'VAL( ICON ) );
end SET_ITEM_ICON;
--|#####################################################################################################################
--|       FUNCTION GET_ITEM_ICON
function GET_ITEM_ICON ( IN_MENU :MENU; ITEM :LINE_ID ) return UBYTE is
begin
  if not EXISTE( IN_MENU, ITEM ) then return 0; end if;
  return CHAR'POS( INDICATEUR( IN_MENU, ITEM, 0 ) );
end GET_ITEM_ICON;
--|#####################################################################################################################
--|       PROCEDURE SET_ITEM_STYLE
procedure SET_ITEM_STYLE ( IN_MENU :MENU; ITEM :LINE_ID; CH_STYLE :STYLE ) is					--| LOT 6P : LE STYLE EST TRACE, ET COMPTE DANS LA
begin												--| LARGEUR DU MENU
  if not EXISTE( IN_MENU, ITEM ) then return; end if;
  FIXE_INDICATEUR( IN_MENU, ITEM, 3, EN_CHAR( CH_STYLE ) );
  CALCULE( IN_MENU );
end SET_ITEM_STYLE;
--|#####################################################################################################################
--|       FUNCTION GET_ITEM_STYLE
function GET_ITEM_STYLE ( IN_MENU :MENU; ITEM :LINE_ID ) return STYLE is					--| SANS STYLE POUR UNE LIGNE QUI N'EXISTE PAS
begin												--| (ELLE LISAIT LA TABLE N'IMPORTE OU)
  if not EXISTE( IN_MENU, ITEM ) then return SANS_STYLE; end if;
  return EN_STYLE( INDICATEUR( IN_MENU, ITEM, 3 ) );
end GET_ITEM_STYLE;
--|#####################################################################################################################


--|---------------------------------------------------------------------------------------------------------------------
--|       MISCELLANEOUS ROUTINES
--|---------------------------------------------------------------------------------------------------------------------

--|#####################################################################################################################
--|       PROCEDURE CALC_MENU_SIZE
procedure CALC_MENU_SIZE ( THE_MENU :MENU ) is								--| LOT 6P : FAIT (LE MODULE LE FAIT LUI-MEME APRES
begin												--| CHAQUE CHANGEMENT)
  if THE_MENU /= NO_MENU then CALCULE( THE_MENU ); end if;
end CALC_MENU_SIZE;
--|#####################################################################################################################
--|       FUNCTION COUNT_M_ITEM
function COUNT_M_ITEM ( THE_MENU :MENU ) return SHORT is
begin
  if THE_MENU = NO_MENU then return 0; end if;
  return SHORT( NOMBRE( THE_MENU ) );
end COUNT_M_ITEM;
--|#####################################################################################################################
--|       FUNCTION GET_M_HDL
function GET_M_HDL ( M :MENU_ID ) return MENU is								--| LOT 6P : FAIT. LE MENU DE CE NUMERO DANS LA
  B : constant MBAR	   := BARRE_COURANTE;								--| BARRE DU PROGRAMME ; NO_MENU S'IL N'Y EST PAS,
  R : constant MENU_ID := RANG( B, M );									--| ET POUR LES MENUS DU SYSTEME
begin
  if R > NB_SYSTEME then return B.all.all.T( R ).MNU; end if;
  return NO_MENU;
end GET_M_HDL;
--|#####################################################################################################################
--|       PROCEDURE FLASH_MENU_BAR
procedure FLASH_MENU_BAR ( M :MENU_ID ) is								--| INVERSE LE TITRE DU MENU DE CE NUMERO ; TOUTE
  SAVE_PORT : constant GRAF_PORT := GET_PORT;								--| LA BARRE POUR 0 OU UN NUMERO ABSENT (INSIDE
  B	  : constant MBAR	   := BARRE_COURANTE;							--| MACINTOSH I-361). LE MENU ALLUME NE CHANGE PAS
  TOUTE	  : RECT		   := MENUS_PORT.all.all.O.PORT_RECT;
begin
  if B /= BARRE_AFFICHEE then return; end if;
  if RANG( B, M ) /= 0 then
    INVERSE_TITRE( B, RANG( B, M ) );
  else
    TOUTE.BOT_RIGHT.V := MENU_BAR_HEIGHT - 1;
    SET_PORT( MENUS_PORT );
    INVERT_RECT( TOUTE );
    SET_PORT( SAVE_PORT );
  end if;
end FLASH_MENU_BAR;
--|#####################################################################################################################
--|       PROCEDURE SET_MENU_FLASH
procedure SET_MENU_FLASH ( COUNT :SHORT ) is								--| LE NOMBRE DE CLIGNOTEMENTS DE LA LIGNE CHOISIE
begin
  if COUNT < 0 then NB_FLASHES := 0; else NB_FLASHES := COUNT; end if;
end SET_MENU_FLASH;
--|#####################################################################################################################


begin
  OPEN_PORT( MENUS_PORT );										--| LE PORT DU GESTIONNAIRE DES MENUS
  MENU_PROGS  := CREE_MENU( ID_PROGS, '"' & "Bureau" & '"' );						--| LES DEUX MENUS DU SYSTEME (LE BUREAU S'APPELAIT
  MENU_SYSTEM := CREE_MENU( ID_PLUME, "" & PLUME );							--| "Finder", NOM DEPOSE PAR APPLE)
  AJOUTE_LIGNES( MENU_SYSTEM, SYSTEM_MENU_STR, TEL_QUEL => TRUE );
  BARRE_INITIALE := BARRE_MINIMALE;									--| LA BARRE D'AVANT TOUTE TACHE

  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_MENUS ) := MENUS_TOC'ADDRESS;					--| PORTER L'ADRESSE DE TOC MENUS DANS LA TABLE DES TOCS DU SYSTEME
  end if;

--======================================================================================================================
end	IMPL;
          ----
