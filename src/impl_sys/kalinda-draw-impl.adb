--2345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789|
--        1         2         3         4         5         6         7         8         9         0	1	|
-- COPYRIGHT 2023	|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3  HTTP://WWW.GNU.ORG/LICENCES/		|
with text_io; use text_io;

with UNCHECKED_CONVERSION, VIDEO_DRVR, GLOBALES;
use  GLOBALES;

separate ( KALINDA.DRAW )
--======================================================================================================================

	package body		IMPL		is

--======================================================================================================================
  use SYSTEM, TYPES, MEMORY;

--  THE_PORT			: GRAF_PORT;							--| PORT DE TRACE COURANT ACCES PAR GET/SET_PORT

 					-- GRAFPORT ROUTINES
 
  procedure OPEN_PORT		( PORT :in out GRAF_PORT );						--| (0)
  procedure INIT_PORT		( PORT :in out GRAF_PORT );						--| (1)
  procedure CLOSE_PORT		( PORT :in out GRAF_PORT );						--| (2)
  procedure SET_PORT		( PORT :GRAF_PORT );						--| (3)
  function  GET_PORT								return GRAF_PORT;	--| (4)
  procedure GRAF_DEVICE		( DEVICE :SHORT );							--| (5)
  procedure SET_PORT_BITS		( BM :BIT_MAP );							--| (6)
  procedure PORT_SIZE		( WIDTH_HEIGHT :POINT );						--| (7)
  procedure MOVE_PORT_TO		( TOP_LEFT_GLOBAL : POINT );						--| (8)
  procedure SET_ORIGIN		( ORIG :POINT );							--| (9)
  procedure SET_CLIP		( RGN :RGN_HDL );							--| (10)
  procedure GET_CLIP		( RGN :in out RGN_HDL );						--| (11)
  procedure CLIP_RECT		( R :RECT );							--| (12)
  procedure BACK_PAT		( PAT :PATTERN );							--| (13)

					-- CURSOR HANDLING ROUTINES

  procedure INIT_CURSOR;										--| (14)
  procedure SET_CURSOR		( CRSR :CURSOR_REC );						--| (15)
  procedure HIDE_CURSOR;										--| (16)
  procedure SHOW_CURSOR;										--| (17)
  procedure OBSCURE_CURSOR;										--| (18)

					-- PEN AND LINE DRAWING ROUTINES

  procedure HIDE_PEN;										--| (19)
  procedure SHOW_PEN;										--| (20)
  procedure GET_PEN			( PT :out POINT );							--| (21)
  function  GET_PEN_STATE								return PEN_STATE;	--| (22)
  procedure SET_PEN_STATE		( PN_STATE :PEN_STATE );						--| (23)
  procedure PEN_SIZE		( WIDTH, HEIGHT :SHORT );						--| (24)
  procedure PEN_MODE		( MODE :TRANSFER_MODE );						--| (25)
  procedure PEN_PAT			( PAT :PATTERN );							--| (26)
  procedure PEN_NORMAL;										--| (27)
  procedure MOVE_TO			( P :POINT );							--| (28)
  procedure MOVE			( DH, DV :SHORT );							--| (29)
  procedure LINE_TO			( P :POINT );							--| (30)
  procedure LINE			( DH, DV :SHORT );							--| (31)

					-- TEXT DRAWING ROUTINES

  procedure TEXT_FONT		( FONT :SHORT );							--| (32)
  procedure TEXT_FACE		( FACE :STYLE );							--| (33)
  procedure TEXT_MODE		( MODE :TRANSFER_MODE );						--| (34)
  procedure TEXT_SIZE		( SIZE :SHORT );							--| (35)
  procedure SPACE_EXTRA		( EXTRA :FIXED );							--| (36)
  procedure DRAW_CHAR		( CH :CHAR );							--| (37)
  procedure DRAW_STRING		( S :STRING );							--| (38)
  procedure DRAW_TEXT		( TEXT_BUF :ADDRESS; FIRST_BYTE :NATURAL;				--| (39)
				  BYTE_COUNT :POSITIVE );
  function  CHAR_WIDTH		( CH :CHAR )					return SHORT;	--| (40)
  function  STRING_WIDTH		( S :STRING )					return SHORT;	--| (41)
  function  TEXT_WIDTH		( TEXT_BUF :ADDRESS; FIRST_BYTE :NATURAL;				--| (42)
				  BYTE_COUNT :POSITIVE )				return SHORT;
  function  GET_FONT_INFO								return FONT_INFO;	--| (43)

					-- CALCULATIONS WITH RECTANGLES

  procedure OFFSET_RECT		( R :in out RECT; DH_DV :POINT );					--| (44)
  procedure INSET_RECT		( R :in out RECT; DH_DV :POINT );					--| (45)
  function  SECT_RECT		( RECT1, RECT2 :RECT )				return RECT;	--| (46)
  function  UNION_RECT		( RECT1, RECT2 :RECT )				return RECT;	--| (47)
  function  PT_IN_RECT		( PT : POINT; R :RECT )				return BOOLEAN;	--| (48)
  procedure PT_2_RECT		( PT1, PT2 :POINT; DST_RECT :out RECT );				--| (49)
  procedure PT_TO_ANGLE		( R :RECT; PT :POINT; ANGLE :out SHORT );				--| (50)
  function  EMPTY_RECT		( R :RECT )					return BOOLEAN;	--| (51)

					-- GRAPHIC OPERATIONS ON RECTANGLES

  procedure FRAME_RECT		( R :RECT );							--| (52)
  procedure PAINT_RECT		( R :RECT );							--| (53)
  procedure ERASE_RECT		( R :RECT );							--| (54)
  procedure INVERT_RECT		( R :RECT );							--| (55)
  procedure FILL_RECT		( R :RECT; PAT :PATTERN );						--| (56)

					-- GRAPHIC OPERATIONS ON OVALS

  procedure FRAME_OVAL		( R :RECT );							--| (57)
  procedure PAINT_OVAL		( R :RECT );							--| (58)
  procedure ERASE_OVAL		( R :RECT );							--| (59)
  procedure INVERT_OVAL		( R :RECT );							--| (60)
  procedure FILL_OVAL		( R :RECT; PAT :PATTERN );						--| (61)

					-- GRAPHIC OPERATIONS ON ROUNDED-CORNER RECTANGLES

  procedure FRAME_ROUND_RECT		( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );				--| (62)
  procedure PAINT_ROUND_RECT		( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );				--| (63)
  procedure ERASE_ROUND_RECT		( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );				--| (64)
  procedure INVERT_ROUND_RECT		( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );				--| (65)
  procedure FILL_ROUND_RECT 		( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT; PAT :PATTERN );			--| (66)

					-- GRAPHIC OPERATIONS ON ARCS AND WEDGES

  procedure FRAME_ARC		( R :RECT; START_ANGLE, ARC_ANGLE :SHORT );				--| (67)
  procedure PAINT_ARC		( R :RECT; START_ANGLE, ARC_ANGLE :SHORT );				--| (68)
  procedure ERASE_ARC		( R :RECT; START_ANGLE, ARC_ANGLE :SHORT );				--| (69)
  procedure INVERT_ARC		( R :RECT; START_ANGLE, ARC_ANGLE :SHORT );				--| (70)
  procedure FILL_ARC		( R :RECT; START_ANGLE, ARC_ANGLE :SHORT; PAT :PATTERN );			--| (71)

-- CALCULATIONS WITH REGIONS

  function  NEW_RGN									return RGN_HDL;	--| (72)
  procedure OPEN_RGN;										--| (73)
  procedure CLOSE_RGN		( DST_RGN :in out RGN_HDL );						--| (74)
  procedure DISPOSE_RGN		( RGN :in out RGN_HDL );						--| (75)
  procedure COPY_RGN		( SRC_RGN :RGN_HDL; DST_RGN :in out RGN_HDL );				--| (76)
  procedure SET_EMPTY_RGN		( RGN :in out RGN_HDL );						--| (77)
  procedure RECT_RGN		( RGN :in out RGN_HDL; R :RECT );					--| (78)
  procedure OFFSET_RGN		( RGN :in out RGN_HDL; DH_DV :POINT );					--| (79)
  procedure INSET_RGN		( RGN :in out RGN_HDL; DH_DV :POINT );					--| (80)
  procedure SECT_RGN		( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL );			--| (81)
  procedure UNION_RGN		( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL );			--| (82)
  procedure DIFF_RGN		( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL );			--| (83)
  procedure XOR_RGN			( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL );			--| (84)
  function  PT_IN_RGN		( PT :POINT; RGN :RGN_HDL )				return BOOLEAN;	--| (85)
  function  RECT_IN_RGN		( R :RECT; RGN :RGN_HDL )				return BOOLEAN;	--| (86)
  function  EQUAL_RGN		( RGN_A, RGN_B :RGN_HDL )				return BOOLEAN;	--| (67)
  function  EMPTY_RGN		( RGN :RGN_HDL )					return BOOLEAN;	--| (88)

					-- GRAPHIC OPERATIONS ON REGIONS

  procedure FRAME_RGN		( RGN :RGN_HDL );							--| (89)
  procedure PAINT_RGN		( RGN :RGN_HDL );							--| (90)
  procedure ERASE_RGN		( RGN :RGN_HDL );							--| (91)
  procedure INVERT_RGN		( RGN :RGN_HDL );							--| (92)
  procedure FILL_RGN		( RGN :RGN_HDL; PAT :PATTERN );					--| (93)

					-- BIT TRANSFER OPERATIONS

  procedure SCROLL_RECT		( R : RECT; DH, DV : SHORT; UPDATE_RGN : RGN_HDL );			--| (94)
  procedure COPY_BITS		( SRC_BITS :BIT_MAP; DST_BITS :in out BIT_MAP;				--| (95)
				  SRC_RECT, DST_RECT :RECT;
				  MODE :TRANSFER_MODE; MASK :RGN_HDL);
  procedure COPY_MASK		( SRC_BITS, MSK_BITS :BIT_MAP; DST_BITS :in out BIT_MAP;			--| (96)
				  SRC_RECT, MSK_RECT, DST_RECT :RECT );

					-- CALCULATIONS WITH POLYGONS

  function  OPEN_POLY								return POLY_HDL;	--| (97)
  procedure CLOSE_POLY;										--| (98)
  procedure KILL_POLY		( POLY :in out POLY_HDL );						--| (99)
  procedure OFFSET_POLY		( POLY :in out POLY_HDL; DH, DV :SHORT );				--| (100)

-- GRAPHIC OPERATIONS ON POLYGONS

  procedure FRAME_POLY		( POLY :POLY_HDL );							--| (101)
  procedure PAINT_POLY		( POLY :POLY_HDL );							--| (102)
  procedure ERASE_POLY		( POLY :POLY_HDL );							--| (103)
  procedure INVERT_POLY		( POLY :POLY_HDL );							--| (104)
  procedure FILL_POLY		( POLY :POLY_HDL; PAT : PATTERN );					--| (105)

-- CALCULATIONS WITH POINTS

  function  LOCAL_TO_GLOBAL		( PT :POINT )					return POINT;	--| (106)
  function  GLOBAL_TO_LOCAL		( PT :POINT )					return POINT;	--| (107)

-- MISCELLANEOUS ROUTINES

  function  RANDOM									return SHORT;	--| (108)
  function  GET_PIXEL		( H, V :SHORT )					return BOOLEAN;	--| (109)
  procedure STUFF_HEX		( THING_PTR :PTR; S :STRING );					--| (110)
  procedure SCALE_PT		( PT :in out POINT; SRC_RECT, DST_RECT :RECT );				--| (111)
  procedure MAP_PT			( PT :in out POINT; SRC_RECT, DST_RECT :RECT );				--| (112)
  procedure MAP_RECT		( R :in out RECT; SRC_RECT, DST_RECT :RECT );				--| (113)
  procedure MAP_RGN			( RGN :in out RGN_HDL; SRC_RECT, DST_RECT :RECT );			--| (114)
  procedure MAP_POLY		( POLY :in out POLY_HDL; SRC_RECT, DST_RECT :RECT );			--| (115)


  DRAW_TOC		:constant DISPATCH.TOC ( 0..115 ) := (						--| TABLE DE SAUT

				--  GRAFPORT ROUTINES						(0 .. 13)

		IMPL.OPEN_PORT'ADDRESS,		IMPL.INIT_PORT'ADDRESS,
		IMPL.CLOSE_PORT'ADDRESS,		IMPL.SET_PORT'ADDRESS,
		IMPL.GET_PORT'ADDRESS,		IMPL.GRAF_DEVICE'ADDRESS,
		IMPL.SET_PORT_BITS'ADDRESS,		IMPL.PORT_SIZE'ADDRESS,
		IMPL.MOVE_PORT_TO'ADDRESS,		IMPL.SET_ORIGIN'ADDRESS,
		IMPL.SET_CLIP'ADDRESS,		IMPL.GET_CLIP'ADDRESS,
		IMPL.CLIP_RECT'ADDRESS,		IMPL.BACK_PAT'ADDRESS,

				--  CURSOR HANDLING ROUTINES						(14 .. 18)

		IMPL.INIT_CURSOR'ADDRESS,		IMPL.SET_CURSOR'ADDRESS,
		IMPL.HIDE_CURSOR'ADDRESS,		IMPL.SHOW_CURSOR'ADDRESS,
		IMPL.OBSCURE_CURSOR'ADDRESS,

				--  PEN AND LINE DRAWING ROUTINES					(19 .. 31)

						IMPL.HIDE_PEN'ADDRESS,
		IMPL.SHOW_PEN'ADDRESS,		IMPL.GET_PEN'ADDRESS,
		IMPL.GET_PEN_STATE'ADDRESS,		IMPL.SET_PEN_STATE'ADDRESS,
		IMPL.PEN_SIZE'ADDRESS,		IMPL.PEN_MODE'ADDRESS,
		IMPL.PEN_PAT'ADDRESS,		IMPL.PEN_NORMAL'ADDRESS,
		IMPL.MOVE_TO'ADDRESS,		IMPL.MOVE'ADDRESS,
		IMPL.LINE_TO'ADDRESS,		IMPL.LINE'ADDRESS,

				--  TEXT DRAWING ROUTINES						(32 .. 43)

		IMPL.TEXT_FONT'ADDRESS,		IMPL.TEXT_FACE'ADDRESS,
		IMPL.TEXT_MODE'ADDRESS,		IMPL.TEXT_SIZE'ADDRESS,
		IMPL.SPACE_EXTRA'ADDRESS,		IMPL.DRAW_CHAR'ADDRESS,
		IMPL.DRAW_STRING'ADDRESS,		IMPL.DRAW_TEXT'ADDRESS,
		IMPL.CHAR_WIDTH'ADDRESS,		IMPL.STRING_WIDTH'ADDRESS,
		IMPL.TEXT_WIDTH'ADDRESS,		IMPL.GET_FONT_INFO'ADDRESS,

				--  CALCULATIONS WITH RECTANGLES					(44 .. 51)

		IMPL.OFFSET_RECT'ADDRESS,		IMPL.INSET_RECT'ADDRESS,
		IMPL.SECT_RECT'ADDRESS,		IMPL.UNION_RECT'ADDRESS,
		IMPL.PT_IN_RECT'ADDRESS,		IMPL.PT_2_RECT'ADDRESS,
		IMPL.PT_TO_ANGLE'ADDRESS,		IMPL.EMPTY_RECT'ADDRESS,

				--  GRAPHIC OPERATIONS ON RECTANGLES					(52 .. 56)
		IMPL.FRAME_RECT'ADDRESS,		IMPL.PAINT_RECT'ADDRESS,
		IMPL.ERASE_RECT'ADDRESS,		IMPL.INVERT_RECT'ADDRESS,
		IMPL.FILL_RECT'ADDRESS,

				--  GRAPHIC OPERATIONS ON OVALS					(57 .. 61)

						IMPL.FRAME_OVAL'ADDRESS,
		IMPL.PAINT_OVAL'ADDRESS,		IMPL.ERASE_OVAL'ADDRESS,
		IMPL.INVERT_OVAL'ADDRESS,		IMPL.FILL_OVAL'ADDRESS,

				--  GRAPHIC OPERATIONS ON ROUNDED-CORNER RECTANGLES			(62 .. 66)

		IMPL.FRAME_ROUND_RECT'ADDRESS,	IMPL.PAINT_ROUND_RECT'ADDRESS,
		IMPL.ERASE_ROUND_RECT'ADDRESS,	IMPL.INVERT_ROUND_RECT'ADDRESS,
		IMPL.FILL_ROUND_RECT'ADDRESS,

				--  GRAPHIC OPERATIONS ON ARCS AND WEDGES				(67.. 71)

						IMPL.FRAME_ARC'ADDRESS,
		IMPL.PAINT_ARC'ADDRESS,		IMPL.ERASE_ARC'ADDRESS,
		IMPL.INVERT_ARC'ADDRESS,		IMPL.FILL_ARC'ADDRESS,

				--  CALCULATIONS WITH REGIONS	(72 .. 88)

		IMPL.NEW_RGN'ADDRESS,		IMPL.OPEN_RGN'ADDRESS,
		IMPL.CLOSE_RGN'ADDRESS,		IMPL.DISPOSE_RGN'ADDRESS,
		IMPL.COPY_RGN'ADDRESS,		IMPL.SET_EMPTY_RGN'ADDRESS,
		IMPL.RECT_RGN'ADDRESS,		IMPL.OFFSET_RGN'ADDRESS,
		IMPL.INSET_RGN'ADDRESS,		IMPL.SECT_RGN'ADDRESS,
		IMPL.UNION_RGN'ADDRESS,		IMPL.DIFF_RGN'ADDRESS,
		IMPL.XOR_RGN'ADDRESS,		IMPL.PT_IN_RGN'ADDRESS,
		IMPL.RECT_IN_RGN'ADDRESS,		IMPL.EQUAL_RGN'ADDRESS,
		IMPL.EMPTY_RGN'ADDRESS,

				--  GRAPHIC OPERATIONS ON REGIONS					(89 .. 93)

						IMPL.FRAME_RGN'ADDRESS,
		IMPL.PAINT_RGN'ADDRESS,		IMPL.ERASE_RGN'ADDRESS,
		IMPL.INVERT_RGN'ADDRESS,		IMPL.FILL_RGN'ADDRESS,

				--  BIT TRANSFER OPERATIONS	(94 .. 96)

		IMPL.SCROLL_RECT'ADDRESS,		IMPL.COPY_BITS'ADDRESS,
		IMPL.COPY_MASK'ADDRESS,

				--  CALCULATIONS WITH POLYGONS					(97 .. 100)

						IMPL.OPEN_POLY'ADDRESS,
		IMPL.CLOSE_POLY'ADDRESS,		IMPL.KILL_POLY'ADDRESS,
		IMPL.OFFSET_POLY'ADDRESS,

				--  GRAPHIC OPERATIONS ON POLYGONS					(101 .. 105)

						IMPL.FRAME_POLY'ADDRESS,
		IMPL.PAINT_POLY'ADDRESS,		IMPL.ERASE_POLY'ADDRESS,
		IMPL.INVERT_POLY'ADDRESS,		IMPL.FILL_POLY'ADDRESS,

				--  CALCULATIONS WITH POINTS	(106 .. 107)

		IMPL.LOCAL_TO_GLOBAL'ADDRESS,		IMPL.GLOBAL_TO_LOCAL'ADDRESS,

				--  MISCELLANEOUS ROUTINES						(108 .. 115)

		IMPL.RANDOM'ADDRESS,		IMPL.GET_PIXEL'ADDRESS,
		IMPL.STUFF_HEX'ADDRESS,		IMPL.SCALE_PT'ADDRESS,
		IMPL.MAP_PT'ADDRESS,		IMPL.MAP_RECT'ADDRESS,
		IMPL.MAP_RGN'ADDRESS,		IMPL.MAP_POLY'ADDRESS
		);


  CUR_PAT				: PATTERN			:= PAT_BLACK;

  LE_CURSEUR			: CURSOR_REC;							--| RECOPIE STATIQUE POUR LE CURSEUR COURANT
  SOUS_CURSEUR			: BITS_PLANE(0..15,0..15);						--| RECOPIE DES PIXELS QUI SONT CACHES PAR LE CURSEUR
  CURSEUR_BITS			: BIT_MAP			:= ( LE_CURSEUR.DATA'ADDRESS, 2, ((0,0),(16,16)) );
  SOUS_CURS_BITS			: BIT_MAP			:= ( SOUS_CURSEUR'ADDRESS, 2, ((0,0),(16,16)) );
  CURSOR_RECT			: RECT;								--| RECTANGLE DELIMITANT LA PARTIE VISIBLE DU CURSEUR SUR L'IMAGE ET SUR LE MASQUE DE CE CURSEUR
  CURSOR_LOC			: POINT;								--| LES COORDONNEES ECRAN DU POINT GAUCHE HAUT DU RECTANGLE CURSEUR
  CURSOR_OBSCURED			: BOOLEAN			:= FALSE;					--| CURSEUR OBSCURCI (ObscureCursor) : CACHE JUSQU'A CE QUE LA
  LIEU_OBSCURCI			: POINT			:= (0, 0);				--| SOURIS QUITTE CE LIEU, MALGRE LES HIDE/SHOW DES TRACES
  CURSOR_VISIBLE			: BOOLEAN			:= FALSE;					--| INITIALEMENT INVISIBLE
  CURSOR_LEVEL			: SHORT			:= -32000;				--| INDIQUE LE NOMBRE D'APPELS A "CACHER" POUR EQUILIBRER AVEC UN NOMBRE EGAL D'APPELS A "MONTRER"
												--| INITIALISE TRES NEGATIF POUR AUTORISER LES SHOW_CURSOR DE L'ELABORATION SANS TRACE

  CRSR_ARROW			: constant CURSOR_REC := (
	DATA=>  (	( O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O ),
		( O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O ),
		( O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O ),
		( O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O ),
		( O,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O ),
		( O,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O ),
		( O,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O ),
		( O,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O ),
		( O,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O ),
		( O,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O ),
		( O,N,N,O,N,N,O,O,O,O,O,O,O,O,O,O ),
		( O,N,O,O,O,N,N,O,O,O,O,O,O,O,O,O ),
		( O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O ),
		( O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O ),
		( O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O ),
		( O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O )
	),
	MASK =>(	( N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O ),
		( N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O ),
		( N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O ),
		( N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O ),
		( N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O ),
		( N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O ),
		( N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O ),
		( N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O ),
		( N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O ),
		( N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O ),
		( N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O ),
		( N,N,N,O,N,N,N,N,O,O,O,O,O,O,O,O ),
		( N,N,O,O,N,N,N,N,O,O,O,O,O,O,O,O ),
		( N,O,O,O,O,N,N,N,N,O,O,O,O,O,O,O ),
		( O,O,O,O,O,N,N,N,N,O,O,O,O,O,O,O ),
		( O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O )
	),
	HOT_SPOT	=> (1,1)
);


  type TABLE_RECTS			is array( INTEGER range <> ) of RECT;					--| POUR LA FONCTION QUI SUIT

  function  N_RECT_INTERSECT		( TR : TABLE_RECTS )				return RECT;	--| UTILISE DANS LE CORPS QUI SUIT

  --|-------------------------------------------------------------------------------------------------------------------
  --|		DRAW_RGNS
  package DRAW_RGNS is
  --|-------------------------------------------------------------------------------------------------------------------

  subtype SEGMENTS			is RGN_HDL;							--| FACILITE L'ECRITURE POUR LA REFERENCE AUX TABLES DE V HH M CONTENU DES REGIONS
  
  type OPRGN			is ( OPSECT, OPDIFF, OPUNION, OPXOR );
  END_MARK			: constant SHORT	:= -32768;					--| LA MARQUE DE FIN DE LIGNE ET DE FIN DE REGION = -32768, UNE VALEUR INTERDITE DE COORDONNEE	

  function  COMPOSE			( C :POINT )					return POINT_2D;	--| FABRIQUE UN POINT_2D (Z32) AVEC V EN POIDS FORT ET H EN POIDS FAIBLE
  function  DECOMPOSE		( P :POINT_2D )					return POINT;	--| TRANSFORMATION INVERSE
  procedure TRIER			( C :in out COLLECTEUR );						--| TRIER DOUBLEMENT LES POINTS EXTREMITES DE SEGMENTS PAR CLE V ET SOUS CLE H	
  procedure FABRIQUER		( LA_REGION :in out RGN_HDL; C :COLLECTEUR );				--| FABRIQUE LA REGION DEFINITIVE AU FORMAT V1 H1 H1' H2 H2' ... M V2 HH ... M M	 
    procedure DEVELOPPE_EN_POINTS ( LA_REGION :RGN_HDL; C :out COLLECTEUR );					--| OPERATION INVERSE UTILE AU RETRECISSEMENT DE REGION
    procedure NORMALISER	  ( LA_REGION :in out RGN_HDL );						--| LOT 6B : RECTANGLE ET REGION VIDE SANS DONNEES, VIDE EN ((0,0),(0,0))
    procedure TRANSFEREREGION	  ( S :SEGMENTS; IFIN :SHORT; R :in out RGN_HDL );				--| LOT 6B : COPIE S( 1 .. IFIN ) DANS R, CADRE ET FORME NORMALE
    type TABLE_RANGEES	  is array ( SHORT range <> ) of SHORT;						--| LOT 6C : UNE VALEUR PAR LIGNE V
    procedure REGION_DE_RANGEES ( R :in out RGN_HDL; G, D :TABLE_RANGEES );					--| LOT 6C : LA LIGNE V A LES PIXELS G( V ) <= H < D( V )
    procedure OVALE		  ( CADRE :RECT; R :in out RGN_HDL;						--| LOT 6C : L'OVALE INSCRIT DANS LE CADRE, LIGNES VMIN .. VMAX-1
                                  VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST );
    procedure RECT_ARRONDI	  ( CADRE :RECT; LARGEUR, HAUTEUR :SHORT; R :in out RGN_HDL;			--| LOT 6C : COINS EN QUARTS D'OVALE LARGEUR X HAUTEUR
                                  VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST );
    procedure AJOUTE_REGION	  ( R :RGN_HDL );								--| LOT 6C : AJOUTE R A LA REGION EN CONSTRUCTION (OPEN_RGN)
    procedure AJOUTE_POINTS	  ( C :COLLECTEUR; D, F :POINT );						--| LOT 6D : DEUX POINTS D'INVERSION AU COLLECTEUR C
    function  NOUVEAU_COLLECTEUR return COLLECTEUR;							--| LOT 6D : UN COLLECTEUR VIDE
    procedure REGION_DU_COLLECTEUR ( C :in out COLLECTEUR; R :in out RGN_HDL );					--| LOT 6D : TRI, PAIRES EGALES ANNULEES, REGION ; C EST LIBERE
    procedure AJOUTE_ARETE	  ( C :COLLECTEUR; A, B :POINT;						--| LOT 6D : L'ARETE A-B EN ESCALIER (CENTRES DES PIXELS), SES
                                  VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST );			--| LIGNES RAMENEES A VMIN .. VMAX
    function  CADRE_DU_POLYGONE ( P :POLY_HDL ) return RECT;						--| LOT 6D : LE PLUS PETIT RECTANGLE DES POINTS (polyBBox)
    procedure AJOUTE_AU_POLYGONE ( P :POLY_HDL; DEPART, ARRIVEE :POINT );					--| LOT 6D : UNE LIGNE AU POLYGONE EN CONSTRUCTION (OPEN_POLY)
    procedure REGION_DU_POLYGONE ( P :POLY_HDL; R :in out RGN_HDL;						--| LOT 6D : L'INTERIEUR DU POLYGONE FERME (PARITE)
                                   VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST );
    type TABLE_SINUS	  is array ( SHORT range 0 .. 90 ) of LONG;					--| LOT 6D : SIN( K DEGRES ) * 2**24, ARRONDI
    SINUS			  : constant TABLE_SINUS	  := (
                                         0,   292803,   585516,   878052,  1170319,  1462231,  1753697,  2044628,
                                   2334937,  2624535,  2913333,  3201244,  3488179,  3774052,  4058776,  4342263,
                                   4624427,  4905183,  5184445,  5462127,  5738146,  6012416,  6284856,  6555381,
                                   6823909,  7090358,  7354647,  7616697,  7876426,  8133756,  8388608,  8640905,
                                   8890570,  9137527,  9381700,  9623016,  9861400, 10096781, 10329086, 10558244,
                                  10784187, 11006844, 11226149, 11442034, 11654434, 11863283, 12068519, 12270079,
                                  12467901, 12661926, 12852093, 13038346, 13220627, 13398880, 13573053, 13743091,
                                  13908942, 14070557, 14227886, 14380881, 14529495, 14673684, 14813402, 14948609,
                                  15079262, 15205322, 15326749, 15443509, 15555564, 15662880, 15765426, 15863169,
                                  15956081, 16044131, 16127295, 16205546, 16278861, 16347217, 16410594, 16468971,
                                  16522332, 16570661, 16613941, 16652161, 16685309, 16713374, 16736348, 16754223,
                                  16766996, 16774661, 16777216 );
    procedure SECTEUR	  ( CADRE :RECT; DEBUT, ETENDUE :LONG; R :in out RGN_HDL;				--| LOT 6D : L'OVALE DANS LE SECTEUR [DEBUT, DEBUT + ETENDUE[,
                                  VMIN, VMAX, HMIN, HMAX :SHORT );						--| 1 <= ETENDUE <= 180
    function  ANGLE_DU_POINT	  ( CADRE :RECT; PT :POINT ) return SHORT;					--| LOT 6D : PT_TO_ANGLE
  procedure XOR_SEGMENTS_LIGNE	( SA, SB :SEGMENTS; SR :in out SEGMENTS; IA, IB, IR :SHORT );		--| MET DANS SR EN IR LA COMBINAISON EN OU EXCLUSIF DES LIGNES A ET B DE SEGMENTS DEBUTANT EN IA ET IB DANS LES TABLES SA ET SB
  procedure XOR_SEGMENTS_LIGNE_LR	( SA, SB :SEGMENTS; SR :in out SEGMENTS; IA, IB :SHORT; IR :in out SHORT );
  procedure XOR_ACCU		( SA :SEGMENTS; SQ, ST :in out SEGMENTS; IA :in out SHORT; IQ, TMP :SHORT );
  procedure CONTRACTE_SEGMENTS	( SA :SEGMENTS; SR:in out SEGMENTS; DH :SHORT; IA, IR :SHORT );
  procedure AJOUTE_SEGMENT		( D, F :POINT);
  procedure OPERATION_RGN		( OP :OPRGN; SRCRGNA, SRCRGNB :RGN_HDL; DSTRGN :in out RGN_HDL);

  --|-------------------------------------------------------------------------------------------------------------------
  end DRAW_RGNS;
  package body DRAW_RGNS is separate;
  use DRAW_RGNS;

 --PROCEDURE TRANSFERT_REGION_MASQUE_NON_PROTEGE ( R :RGN_HDL; MO :PATTERN; SRC_BITS, MSK_BITS :BIT_MAP; SRC_RECT, DST_RECT :RECT );

  --|-------------------------------------------------------------------------------------------------------------------
  --|		STD_PROCS
  package STD_PROCS is
  --|-------------------------------------------------------------------------------------------------------------------

    type GRAF_VERB			is (VFRAME, VPAINT, VERASE, VINVERT, VFILL);				--| ACTION GRAPHIQUE
  
    procedure STD_TEXT		( BYTE_COUNT :LONG; TEXT_BUF :ADDRESS; NUMER, DENOM :POINT );
    function  STD_TX_MEAS		( BYTE_COUNT :LONG; TEXT_BUF :ADDRESS; NUMER, DENOM :POINT ) return SHORT;
    procedure STD_LINE		( NEW_PT :POINT );
    procedure STD_RECT		( VERB :GRAF_VERB; R :RECT );
    procedure STD_RRECT	  ( VERB :GRAF_VERB; R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );			--| LOT 6C : LA TAILLE DES COINS
    procedure STD_OVAL		( VERB :GRAF_VERB; R :RECT );
    procedure STD_ARC	  ( VERB :GRAF_VERB; R :RECT; START_ANGLE, ARC_ANGLE :SHORT );			--| LOT 6D : LES ANGLES (ILS ETAIENT PERDUS)
    procedure STD_POLY		( VERB :GRAF_VERB; POLY :POLY_HDL );
    procedure STD_RGN		( VERB :GRAF_VERB; RGN :RGN_HDL );
    procedure STD_BITS		( SRC_BITS :BIT_MAP; DST_BITS :in out BIT_MAP; SRC_RECT, DST_RECT :RECT;
				  MODE :TRANSFER_MODE; MASKRGN :RGN_HDL );
    procedure STD_COMMENT		( KIND, DATASIZE :LONG; DATAHANDLE :MEMORY.HDL );
    procedure STD_GET_PIC		( ADATA :PTR; BYTECOUNT :LONG);
    procedure STD_PUT_PIC		( ADATA :PTR; BYTECOUNT :LONG);

    procedure UNPROTECTED_FILL_RECT	( R :RECT; MO :PATTERN);						--| ECRITURE D'UN RECTANGLE A L'ECRAN SANS PROTECTION D'ADRESSAGE
    procedure UNPROTECTED_FILL_RGN 	( R: RGN_HDL; MO :PATTERN );						--| ECRITURE D'UNE REGION A L'ECRAN SANS PROTECTION D'ADRESSAGE (REGION EN COORDONNEES LOCALES DU PORT)

  --|-------------------------------------------------------------------------------------------------------------------
  end STD_PROCS;
  package body STD_PROCS is separate;
  use STD_PROCS;

--|---------------------------------------------------------------------------------------------------------------------
function H_PT ( PT: POINT_2D ) return SHORT is begin 
  return SHORT(PT mod (2**16) - 2**15);
end H_PT;
--|---------------------------------------------------------------------------------------------------------------------
function V_PT ( PT: POINT_2D ) return SHORT is begin 
return SHORT(PT / (2**16));
end V_PT;

--|---------------------------------------------------------------------------------------------------------------------
--|				MANIPULATION DES PORTS GRAPHIQUES
--|---------------------------------------------------------------------------------------------------------------------


--______________________________________________________________________________________________________________________

	procedure			INIT_PORT			( PORT :in out GRAF_PORT ) is

  use GRAF_PORTS;
begin
  if PORT = null then										--| PAS DE PORT A INITIALISER
    PORT := GRAF_PORTS.NEW_HANDLE;									--| EN ALLOUER UN
    MEMORY.HLOCK( GRAF_PORTS.TO_HDL( PORT ) );								--| LOT 6B : VERROUILLE, IL NE BOUGERA PAS (DRAW LE RENOMME)
  end if;
  PORT.all.all.NEXT := null;										--| PAS DE CHAINAGE DE L'OBJET PORT
  PORT.all.all.O :=	(
		DEVICE		=> 0,
		PORT_BITS		=> SCREEN_BITMAP,							--| ADRESSE D'UN PLAN IMAGE, ICI L'ECRAN
		PORT_RECT		=> ( (0,0), SCREEN_BITMAP.BOUNDS.BOT_RIGHT ),				--| RECTANGLE DANS LEQUEL ON PEUT TRACER AU PORT
		VIS_RGN		=> null,								--| PAS DE RESTRICTION DE VISIBILITE
		CLIP_RGN		=> null,								--| PAS DE DECOUPE
		BK_PAT		=> PAT_WHITE,							--| FOND BLANC
		FILL_PAT		=> PAT_BLACK,							--| REMPLISSAGE NOIR
		PN_STATE		=> (	PN_LOC	=> (0,0),						--| POSITION DE DEPART DE LA PLUME
					PN_SIZE	=> (1,1),						--| TAILLE MINIMALE DE LA PLUME
					PN_MODE	=> SRC_COPY,					--| TRACE STANDARD POUR LA PLUME
					PN_PAT	=> PAT_BLACK					--| MOTIF STANDARD POUR LA PLUME
				),
		PN_VIS		=> 0,
		TX_FONT		=> 0,								--| POLICE SYSTEME
		TX_FACE		=> ( others => FALSE),						--| PAS DE GRAS OU D'ITALIQUE
		TX_MODE		=> SRC_COPY,							--| TRANSFERT COPIE POUR LE TEXTE
		TX_SIZE		=> 12,								--| TAILLE SYSTEME STANDARD
		SP_EXTRA		=> 0,
		PAT_STRETCH	=> 0,
		PIC_SAVE		=> null,
		RGN_SAVE		=> null,
		POLY_SAVE		=> null
		);
  SET_PORT( PORT );											--| EN FAIRE LE PORT COURANT

end	INIT_PORT;


--______________________________________________________________________________________________________________________

	procedure			OPEN_PORT			( PORT :in out GRAF_PORT ) is

begin
  INIT_PORT( PORT );										--| INITIALISER LE PORT
  declare
    GP		: GRAF_REC	renames PORT.all.all.O;						--| OBJET GRAFPORT
  begin
    RECT_RGN( GP.VIS_RGN, GP.PORT_RECT );								--| REGION DE VISIBILITE MISE AU RECTANGLE DE PORT
    RECT_RGN( GP.CLIP_RGN, GP.PORT_RECT );								--| REGION DE DECOUPE PAREILLE
  end;

end	OPEN_PORT;

--______________________________________________________________________________________________________________________

	procedure			CLOSE_PORT		( PORT :in out GRAF_PORT ) is

  GP		: GRAF_REC	renames PORT.all.all.O;						--| OBJET GRAFPORT
begin
  RGNS.DISPOS_HANDLE( GP.VIS_RGN );									--| DESALLOCATION DE LA REGION DE VISIBILITE
  RGNS.DISPOS_HANDLE( GP.CLIP_RGN );									--| DESALLOCATION DE LA REGION DE DECOUPE
  GRAF_PORTS.DISPOS_HANDLE( PORT );									--| DESALLOCATION DU PORT

end	CLOSE_PORT;

--______________________________________________________________________________________________________________________

	function			GET_PORT			return GRAF_PORT is

begin
  return GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).ALL.THE_PORT;						--| ALLER CHERCHER LE PORT COURANT
--  return THE_PORT;										--| ALLER CHERCHER LE PORT COURANT

end	GET_PORT;

--______________________________________________________________________________________________________________________

	procedure			SET_PORT			( PORT : GRAF_PORT ) is
begin
  GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).ALL.THE_PORT := PORT;						--| POSITIONNER LE PORT COURANT DANS LES GLOBALES DE LA TACHE EN COURS
--  THE_PORT := PORT;										--| POSITIONNER LE PORT COURANT DANS LES GLOBALES DE LA TACHE EN COURS
end	SET_PORT;

--______________________________________________________________________________________________________________________

	procedure			GRAF_DEVICE		( DEVICE :SHORT ) is
begin
  GET_PORT.all.all.O.DEVICE := DEVICE;									--| ALLER CHERCHER LE CHAMP DEVICE

end	GRAF_DEVICE;

--______________________________________________________________________________________________________________________

	procedure			SET_PORT_BITS		( BM :BIT_MAP ) is
begin
  GET_PORT.all.all.O.PORT_BITS := BM;									--| ALLER CHERCHER LE BITMAP DU PORT

end	SET_PORT_BITS;

--______________________________________________________________________________________________________________________

	procedure			PORT_SIZE			( WIDTH_HEIGHT :POINT ) is
  PORT		: GRAF_REC	renames GET_PORT.all.all.O;						--| ACCEDER AU PORT COURANT DE LA TACHE EN COURS
begin
  PORT.PORT_RECT.BOT_RIGHT := PORT.PORT_RECT.TOP_LEFT + WIDTH_HEIGHT;						--| RETAILLER LE PORT EN LARGEUR ET HAUTEUR
end	PORT_SIZE;

--______________________________________________________________________________________________________________________

	procedure			MOVE_PORT_TO		( TOP_LEFT_GLOBAL :POINT ) is

  PORT		: GRAF_REC	renames GET_PORT.all.all.O;						--| ACCEDER AU PORT COURANT DE LA TACHE EN COURS
  PBNDS		: RECT		renames PORT.PORT_BITS.BOUNDS;
  PRECT		: RECT		renames PORT.PORT_RECT;
  HL		: POINT		:= PRECT.BOT_RIGHT - PRECT.TOP_LEFT;					--| DIAGONALE HAUTEUR LARGEUR DU PORT_RECT
  TL		: POINT		:= PBNDS.TOP_LEFT + TOP_LEFT_GLOBAL;					--| NOUVEAU TOP_LEFT DU PORT_RECT
begin
  PRECT := ( TL , TL + HL );										--| NOUVELLES COORDONNEES DU PORT_RECT

end	MOVE_PORT_TO;

--______________________________________________________________________________________________________________________

	procedure			SET_ORIGIN		( ORIG :POINT ) is

  PORT		: GRAF_REC	renames GET_PORT.all.all.O;						--| ACCEDER AU PORT COURANT DE LA TACHE EN COURS
  PRECT		: RECT		renames PORT.PORT_RECT;						--| CADRE DU PORT
  D		: POINT		:= ORIG - PRECT.TOP_LEFT;						--| ECART A L'ORIGINE DEMANDEE
begin
  OFFSET_RECT( PORT.PORT_BITS.BOUNDS, D );								--| DEPLACER LE BOUNDS_RECT
  OFFSET_RECT( PRECT, D );										--| DEPLACER LE PORT_RECT
  OFFSET_RGN ( PORT.VIS_RGN, D );									--| LA VIS_RGN AUSSI

end	SET_ORIGIN;

--______________________________________________________________________________________________________________________

	procedure			SET_CLIP			( RGN :RGN_HDL ) is
begin 
  COPY_RGN ( RGN, GET_PORT.all.all.O.CLIP_RGN );

end	SET_CLIP;

--______________________________________________________________________________________________________________________

	procedure			GET_CLIP			( RGN :in out RGN_HDL ) is
begin 
  COPY_RGN ( GET_PORT.all.all.O.CLIP_RGN, RGN );

end	GET_CLIP;

--______________________________________________________________________________________________________________________

	procedure			CLIP_RECT			( R :RECT ) is
begin 
  RECT_RGN ( GET_PORT.all.all.O.CLIP_RGN, R );

end	CLIP_RECT;

--______________________________________________________________________________________________________________________

	procedure			BACK_PAT			( PAT :PATTERN ) is
begin 
  GET_PORT.all.all.O.BK_PAT := PAT;

end	BACK_PAT;


--|---------------------------------------------------------------------------------------------------------------------
--|				MANIPULATION DU CURSEUR
--|---------------------------------------------------------------------------------------------------------------------

			--  SEMAPHORE POUR EVITER EN MULTITACHE DE REENTRER DANS LES PROCEDURES DE POINTEUR
task CURSOR_ACCESS is
  entry LOCK;
  entry UNLOCK;
end	CURSOR_ACCESS;

task body CURSOR_ACCESS is
  FREE	: BOOLEAN	:= TRUE;
begin
  loop
    select
      when FREE	=> accept LOCK do FREE := FALSE; end;							--| SI LIBRE METTRE LE VERROU EN PLACE
    or
      when not FREE => accept UNLOCK do FREE := TRUE; end;							--| SI VERROUILLE, DEVERROUILLER
    or
      terminate;											--| ARRET DU SYSTEME : PLUS AUCUN APPELANT POSSIBLE
    end select;
  end loop;
end CURSOR_ACCESS;
--______________________________________________________________________________________________________________________

	procedure			INIT_CURSOR		is
begin
  CURSOR_OBSCURED := FALSE;										--| CURSEUR NON EFFACE
  CURSOR_LEVEL    := 0;										--| CURSEUR REMIS AU NIVEAU ZERO (MAIS NON VISIBLE AU DEBUT)
  SET_CURSOR( CRSR_ARROW );

end	INIT_CURSOR;

--______________________________________________________________________________________________________________________

	procedure			SET_CURSOR		( CRSR :CURSOR_REC ) is

begin
  HIDE_CURSOR;
  LE_CURSEUR := CRSR;
  SHOW_CURSOR;

end	SET_CURSOR;

--______________________________________________________________________________________________________________________

	procedure			OBSCURCIR_OU_HIDE_CURSOR	( CACHER :BOOLEAN ) is

  NH, NV		: SHORT;
  CSI, CSE	: POINT;
begin
  CURSOR_ACCESS.LOCK;										--| LE CURSEUR EST OCCUPE
  if CACHER then CURSOR_LEVEL := CURSOR_LEVEL-1; end if;							--| SON NIVEAU EST DESCENDU
  if CURSOR_VISIBLE then										--| LE CURSEUR EST VISIBLE ET PEUT ETRE CACHE
    CSI.H := CURSOR_RECT.TOP_LEFT.H;									--| COIN_IMAGE.H = COORDONNEE GAUCHE DU RECTANGLE DE CURSEUR
    NH    := CURSOR_RECT.BOT_RIGHT.H - CSI.H;								--| NOMBRE DE COLONNES CURSEUR VISIBLES
    if NH /= 0 then											--| SI LE RECTANGLE DE CURSEUR A UNE LARGEUR NON NULLE
      CSI.V := CURSOR_RECT.TOP_LEFT.V;									--| COIN_IMAGE.V = COORDONNEE HAUTE DU RECTANGLE DE CURSEUR
      NV    := CURSOR_RECT.BOT_RIGHT.V - CSI.V;								--| NOMBRE DE LIGNES CURSEUR VISIBLES
      if NV /= 0 then										--| SI LE RECTANGLE DE CURSEUR A UNE HAUTEUR NON NULLE
        CURSOR_RECT := ((0,0), (0,0));									--| RAZ DU RECTANGLE (CURSEUR CACHE)
        CSE         := CURSOR_LOC;									--| RECOPIER LE COIN CURSEUR (POUR INCREMENTATION)
        VIDEO_DRVR.WRITE_LINES( SOUS_CURS_BITS, CSI, CSE, NV, NH, SRC_COPY );					--| RECOPIER LES LIGNES
      end if;
    end if;
    CURSOR_VISIBLE := FALSE;										--| LE CURSEUR EST CACHE
  end if;
  CURSOR_ACCESS.UNLOCK;										--| CURSEUR LIBERE

exception
  when others =>											--| NE JAMAIS GARDER LE VERROU SUR EXCEPTION
    CURSOR_ACCESS.UNLOCK;
    raise;

end	OBSCURCIR_OU_HIDE_CURSOR;

--______________________________________________________________________________________________________________________

	procedure			HIDE_CURSOR		is

begin
  OBSCURCIR_OU_HIDE_CURSOR( TRUE );

end	HIDE_CURSOR;

--______________________________________________________________________________________________________________________

	procedure			SHOW_CURSOR		is

begin
  CURSOR_ACCESS.LOCK;										--| LE CURSEUR EST OCCUPE
  CURSOR_LEVEL := CURSOR_LEVEL+1;									--| NIVEAU DE VISIBILITE INCREMENTE
  if CURSOR_OBSCURED and then EVENTS.GET_MOUSE /= LIEU_OBSCURCI then						--| LA SOURIS A BOUGE : LE CURSEUR OBSCURCI REAPPARAIT
    CURSOR_OBSCURED := FALSE;
  end if;
--  CURSOR_BUSY := TRUE;										--| CURSEUR EN TRAITEMENT

  if CURSOR_LEVEL >= 0 then										--| NIVEAU DE VISIBILITE POSITIF OU NUL : CURSEUR AMENE EN VISIBILITE
    CURSOR_LEVEL := 0;										--| SI LE CURSEUR EST "HYPERVISIBLE" LE RENDRE VISIBLE POUR Q'UN SEUL APPEL A HIDECURSOR PUISSE LE CACHER
    if not CURSOR_VISIBLE and not CURSOR_OBSCURED then							--| LE CURSEUR N'EST PAS VISIBLE (NI OBSCURCI), ON VA LE MONTRER
      CURSOR_LOC := EVENTS.GET_MOUSE;
      CURSOR_LOC := CURSOR_LOC - LE_CURSEUR.HOT_SPOT;							--| COORDONNEES GLOBALES DU COIN GAUCHE HAUT DE L'IMAGE DU CURSEUR
      declare
        CSI		: POINT		:= (0,0);
        NV		: SHORT		:= VIDEO_DRVR.SCREEN_HEIGHT - CURSOR_LOC.V;			--| NOMBRE DE PIXELS ENTRE L'ORIGINE ET LE BAS DE L'ECRAN
        NH		: SHORT		:= VIDEO_DRVR.SCREEN_WIDTH - CURSOR_LOC.H;			--| NOMBRE DE PIXELS ENTRE L'ORIGINE ET LA DROITE DE L'ECRAN
      begin
        if CURSOR_LOC.H < 0 then CSI.H := -CURSOR_LOC.H; end if;						--| POSITION DU DEBUT HORIZONTAL VISIBLE SUR L'IMAGE DU CURSEUR
        if NH > 0 then										--| S'IL Y A DES PIXELS DU CURSEUR VISIBLES
          if NH > 16 then NH := 16-CSI.H; end if;								--| S'IL Y EN A PLUS QUE LA LARGEUR DU CURSEUR PHYSIQUE, LIMITER AUX PIXELS DU CURSEUR

          if CURSOR_LOC.V < 0 then CSI.V := -CURSOR_LOC.V; end if;						--| POSITION DU DEBUT VERTICAL VISIBLE SUR L'IMAGE DU CURSEUR
          if NV > 0 then										--| S'IL Y A DES PIXELS DU CURSEUR VISIBLES
            if NV > 16 then NV := 16-CSI.V; end if;							--| S'IL Y EN A PLUS QUE LA HAUTEUR DU CURSEUR PHYSIQUE, LIMITER AUX PIXELS DU CURSEUR

            CURSOR_RECT := ( CSI, CSI + (H=>NH,V=>NV) );
            declare
              CSE		: POINT		:= CURSOR_LOC + CSI;					--| COORDONNEES DE DEBUT DE TRANSFERT
              MSK_MMP	: BIT_MAP		:= (LE_CURSEUR.MASK'ADDRESS, 2, ((0,0),(16,16)));
            begin
              CURSOR_LOC := CSE;
              VIDEO_DRVR.READ_LINES        ( SOUS_CURS_BITS, CSE, CSI, NV, NH );				--| SAUVER LA LIGNE ECRAN DANS LE SOUS CURSEUR
              VIDEO_DRVR.WRITE_MASKED_LINES( CURSEUR_BITS, CSI, CSE, NV, NH, SRC_COPY, MSK_MMP );			--| ECRIRE UNE LIGNE CURSEUR
            end;
            CURSOR_VISIBLE := TRUE;									--| LE CURSEUR EST VISIBLE
          end if;
        end if;
      end;
    end if;
  end if;
  CURSOR_ACCESS.UNLOCK;										--| CURSEUR LIBERE

exception
  when others =>											--| NE JAMAIS GARDER LE VERROU SUR EXCEPTION
    CURSOR_ACCESS.UNLOCK;
    raise;

end	SHOW_CURSOR;

--______________________________________________________________________________________________________________________

	procedure			OBSCURE_CURSOR		is

begin
  OBSCURCIR_OU_HIDE_CURSOR( FALSE );
  LIEU_OBSCURCI   := EVENTS.GET_MOUSE;									--| LE CURSEUR RESTE CACHE TANT QUE LA SOURIS NE BOUGE PAS (IL
  CURSOR_OBSCURED := TRUE;										--| REAPPARAISSAIT AU PREMIER HIDE/SHOW D'UN TRACE)

end	OBSCURE_CURSOR;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|	PEN AND LINE DRAWING
--|-------------------------------------------------------------------------------------------------


--______________________________________________________________________________________________________________________

	procedure			HIDE_PEN			is

  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin
  PORT.PN_VIS := PORT.PN_VIS - 1;

end	HIDE_PEN;
--|#################################################################################################
--|	PROCEDURE SHOW_PEN
procedure SHOW_PEN is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin
  PORT.PN_VIS := PORT.PN_VIS + 1;
end SHOW_PEN;
--|#################################################################################################
--|	 PROCEDURE GET_PEN
procedure GET_PEN ( PT :out POINT ) is
begin PT := GET_PORT.all.all.O.PN_STATE.PN_LOC;
end GET_PEN;
--|#################################################################################################
--|	FUNCTION GET_PEN_STATE
function GET_PEN_STATE return PEN_STATE is
begin
  return GET_PORT.all.all.O.PN_STATE;
end GET_PEN_STATE;
--|#################################################################################################
--|	PROCEDURE SET_PEN_STATE
procedure SET_PEN_STATE ( PN_STATE :PEN_STATE ) is
begin
  GET_PORT.all.all.O.PN_STATE := PN_STATE;
end SET_PEN_STATE;
--|#################################################################################################
--|	PROCEDURE PEN_SIZE
procedure PEN_SIZE ( WIDTH, HEIGHT :SHORT ) is
begin 
  GET_PORT.all.all.O.PN_STATE.PN_SIZE := ( WIDTH , HEIGHT );
end PEN_SIZE;


--______________________________________________________________________________________________________________________

	procedure				PEN_MODE				( MODE :TRANSFER_MODE ) is

begin 
  GET_PORT.all.all.O.PN_STATE.PN_MODE := MODE;

end	PEN_MODE;


--______________________________________________________________________________________________________________________

	procedure				PEN_PAT				( PAT :PATTERN ) is

begin 
  GET_PORT.all.all.O.PN_STATE.PN_PAT := PAT;

end	PEN_PAT;


--|#################################################################################################
--|	PROCEDURE PENNORMAL
procedure PEN_NORMAL is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;					--| ACCEDER AU PORT COURANT DE LA TACHE EN COURS
begin 
  PORT.PN_STATE := (
	PN_LOC	=> PORT.PN_STATE.PN_LOC,
	PN_SIZE	=> ( 1 , 1 ),
	PN_MODE	=> SRC_COPY,
	PN_PAT	=> PAT_BLACK
	);
end PEN_NORMAL;
--|#################################################################################################
--|	PROCEDURE MOVE_TO
procedure MOVE_TO ( P :POINT ) is
begin
  GET_PORT.all.all.O.PN_STATE.PN_LOC := P;
end MOVE_TO;
--|#################################################################################################
--|	PROCEDURE MOVE
procedure MOVE ( DH, DV :SHORT ) is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin
  PORT.PN_STATE.PN_LOC := PORT.PN_STATE.PN_LOC + ( H=>DH , V=>DV );
end MOVE;
--|#################################################################################################
--|	PROCEDURE LINE_TO
procedure LINE_TO ( P :POINT ) is
begin
  STD_PROCS.STD_LINE ( P );
end LINE_TO;
--|#################################################################################################
--|	PROCEDURE LINE
procedure LINE ( DH, DV :SHORT ) is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin 
  LINE_TO ( PORT.PN_STATE.PN_LOC + ( H=>DH , V=>DV ) );
end LINE;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|	TEXT DRAWING
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	PROCEDURE TEXT_FONT
procedure TEXT_FONT ( FONT :SHORT ) is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin
  PORT.TX_FONT := FONT;
end TEXT_FONT;
--|#################################################################################################
--|	FUNCTION TEXT_FONT
function TEXT_FONT return SHORT is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin
  return PORT.TX_FONT;
end TEXT_FONT;
--|#################################################################################################
--|	PROCEDURE TEXT_FACE
procedure TEXT_FACE ( FACE :STYLE ) is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin
  PORT.TX_FACE := FACE;
end TEXT_FACE;
--|#################################################################################################
--|	FUNCTION TEXT_FACE
function TEXT_FACE return STYLE is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin
  return PORT.TX_FACE;
end;
--|#################################################################################################
--|	PROCEDURE TEXT_MODE
procedure TEXT_MODE ( MODE :TRANSFER_MODE ) is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin 
  PORT.TX_MODE := MODE;
end TEXT_MODE;
--|#################################################################################################
--|	PROCEDURE TEXT_SIZE
procedure TEXT_SIZE ( SIZE :SHORT ) is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin
  PORT.TX_SIZE := SIZE;
end TEXT_SIZE;
--|#################################################################################################
--|	FUNCTION TEXT_SIZE
function TEXT_SIZE return SHORT is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin
  return  PORT.TX_SIZE;
end;
--|#################################################################################################
--|	PROCEDURE SPACE_EXTRA
procedure SPACE_EXTRA ( EXTRA :FIXED ) is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin 
  PORT.SP_EXTRA := EXTRA;
end SPACE_EXTRA;
--|#################################################################################################
--|	PROCEDURE DRAW_CHAR
procedure DRAW_CHAR ( CH :CHAR ) is
begin
  STD_TEXT ( 1, CH'ADDRESS, (1,1), (1,1) );
end;
--|#################################################################################################
--|	PROCEDURE DRAW_STRING
procedure DRAW_STRING ( S :STRING) is begin 
  STD_TEXT ( LONG( S'LENGTH ), S'ADDRESS, (1,1), (1,1) );
end;
--|#################################################################################################
--|	PROCEDURE DRAW_TEXT
procedure DRAW_TEXT ( TEXT_BUF :ADDRESS; FIRST_BYTE :NATURAL; BYTE_COUNT :POSITIVE ) is
  use SYSTEM;
begin
  STD_TEXT ( LONG(BYTE_COUNT), TYPES.OFFSET_ADDRESS ( TEXT_BUF , INT( FIRST_BYTE ) ), (1,1), (1,1) );
end DRAW_TEXT;
--|#################################################################################################
--|	FUNCTION CHAR_WIDTH
function CHAR_WIDTH ( CH :CHAR ) return SHORT is
begin
  return STD_TX_MEAS ( 1, CH'ADDRESS, (1,1), (1,1) );
end CHAR_WIDTH;
--|#################################################################################################
--|	FUNCTION STRING_WIDTH
function STRING_WIDTH ( S :STRING ) return SHORT is
begin 
  return STD_TX_MEAS ( LONG( S'LENGTH ), S'ADDRESS, (1,1), (1,1) );
end STRING_WIDTH;
--|#################################################################################################
--|	FUNCTION TEXT_WIDTH
function TEXT_WIDTH ( TEXT_BUF :ADDRESS; FIRST_BYTE :NATURAL; BYTE_COUNT :POSITIVE ) return SHORT is
begin
  return STD_TX_MEAS ( LONG(BYTE_COUNT), TYPES.OFFSET_ADDRESS ( TEXT_BUF , INT( FIRST_BYTE ) ), (1,1), (1,1) );
end;
--|#################################################################################################
--|	FUNCTION GET_FONT_INFO
function GET_FONT_INFO return FONT_INFO is
  use FONTS;
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
  FMI	: constant FM_INPUT:= (
		FAMILY	=> PORT.TX_FONT,
		SIZE	=> PORT.TX_SIZE,
		FACE	=> PORT.TX_FACE,
		NEED_BITS	=> FALSE,
		DEVICE	=> 0,
		NUMER	=> (1,1),
		DENOM	=> (1,1)
		);

  FMO	: FM_OUT_PTR;
begin
  FMO := FONTS.FM_SWAP_FONT( FMI );
  return (	ASCENT	=> SHORT ( FMO.ASCENT ),
	DESCENT	=> SHORT ( FMO.DESCENT ),
	WID_MAX	=> SHORT ( FMO.WID_MAX ),
	LEADING	=> SHORT ( FMO.LEADING )
	);
end GET_FONT_INFO;
--|#################################################################################################

--|-------------------------------------------------------------------------------------------------
--|	CALCULS SUR LES RECTANGLES
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	FUNCTION OFFSET_RECT
procedure OFFSET_RECT ( R :in out RECT; DH_DV :POINT ) is
begin
  R := ( R.TOP_LEFT + DH_DV , R.BOT_RIGHT + DH_DV );
end;
--|#################################################################################################
--|	FUNCTION INSET_RECT
procedure INSET_RECT ( R :in out RECT; DH_DV :POINT ) is
begin
  R := ( R.TOP_LEFT + DH_DV , R.BOT_RIGHT - DH_DV );
  if (R.TOP_LEFT.H >= R.BOT_RIGHT.H) or (R.TOP_LEFT.V >= R.BOT_RIGHT.V) then
    R := ( (0,0) , (0,0) );
  end if;
end INSET_RECT;
--|#################################################################################################

--|-------------------------------------------------------------------------------------------
--|	PROCEDURE N_RECT_INTERSECT
function N_RECT_INTERSECT ( TR :TABLE_RECTS ) return RECT is
  INTERSECT	: RECT	:= TR ( TR'FIRST );						--| INITIALISER L'INTERSECT AVEC LE PREMIER RECTANGLE
  MAXHAUT	: SHORT	renames INTERSECT.TOP_LEFT.V;
  MAXGAUCHE	: SHORT	renames INTERSECT.TOP_LEFT.H;
  MINBAS	: SHORT	renames INTERSECT.BOT_RIGHT.V;
  MINDROITE	: SHORT	renames INTERSECT.BOT_RIGHT.H;
begin
  for NR in TR'FIRST+1..TR'LAST loop							--| POUR TOUS LES RECTANGLES SUIVANT LE PREMIER
    declare
      HAUT	: SHORT	renames TR(NR).TOP_LEFT.V;
      GAUCHE	: SHORT	renames TR(NR).TOP_LEFT.H;
      BAS	: SHORT	renames TR(NR).BOT_RIGHT.V;
      DROITE	: SHORT	renames TR(NR).BOT_RIGHT.H;
    begin
      if HAUT > MAXHAUT	then MAXHAUT := HAUT;	end if;
      if DROITE < MINDROITE	then MINDROITE := DROITE;	end if;
      if GAUCHE > MAXGAUCHE	then MAXGAUCHE := GAUCHE;	end if;
      if BAS < MINBAS	then MINBAS := BAS;		end if;
      if MINBAS <= MAXHAUT or else (MINDROITE <= MAXGAUCHE) then
        return ((0,0),(0,0));
      end if;
    end;
  end loop;
  return INTERSECT;
end N_RECT_INTERSECT;
--|#################################################################################################
--|	FUNCTION SECT_RECT
function SECT_RECT ( RECT1, RECT2 :RECT ) return RECT is
begin 
  return N_RECT_INTERSECT ( (RECT1, RECT2) );
end;
--|#################################################################################################
--|	FUNCTION UNION_RECT
function UNION_RECT ( RECT1, RECT2 :RECT ) return RECT is
  R	: RECT	:= RECT1;
begin
  if RECT2.TOP_LEFT.V < R.TOP_LEFT.V	then R.TOP_LEFT.V := RECT2.TOP_LEFT.V; end if;
  if RECT2.BOT_RIGHT.V > R.BOT_RIGHT.V	then R.BOT_RIGHT.V := RECT2.BOT_RIGHT.V;end if;
  if RECT2.TOP_LEFT.H < R.TOP_LEFT.H	then R.TOP_LEFT.H := RECT2.TOP_LEFT.H; end if;
  if RECT2.BOT_RIGHT.H > R.BOT_RIGHT.H	then R.BOT_RIGHT.H := RECT2.BOT_RIGHT.H;end if;
  return R;
end;
--|#################################################################################################
--|	FUNCTION PT_IN_RECT
function PT_IN_RECT ( PT :POINT; R :RECT ) return BOOLEAN is
begin
  return PT.V >= R.TOP_LEFT.V and then PT.V < R.BOT_RIGHT.V and then PT.H >= R.TOP_LEFT.H and then PT.H < R.BOT_RIGHT.H;	--| LOT 6B : LE BORD BAS ET LE BORD DROIT SONT DEHORS
end;
--|#################################################################################################
--|	PROCEDURE PT_2_RECT
procedure PT_2_RECT ( PT1, PT2 :POINT; DST_RECT :out RECT ) is
begin
  DST_RECT := ( PT1, PT2 );										--| LOT 6B : NORMALISE (C'ETAIT ( PT1, PT2 ))
  if PT2.H < PT1.H then DST_RECT.TOP_LEFT.H := PT2.H; DST_RECT.BOT_RIGHT.H := PT1.H; end if;
  if PT2.V < PT1.V then DST_RECT.TOP_LEFT.V := PT2.V; DST_RECT.BOT_RIGHT.V := PT1.V; end if;
end;
--|#################################################################################################
--|	PROCEDURE PTTOANGLE
procedure PT_TO_ANGLE ( R : RECT; PT : POINT; ANGLE :out SHORT ) is						--| LOT 6D : C'ETAIT UN BOUCHON (LE PASCAL EN COMMENTAIRE). L'ANGLE
begin												--| DU POINT, RAPPORTE AU RECTANGLE, TRONQUE
  ANGLE := ANGLE_DU_POINT( R, PT );
end;
--|#################################################################################################
--|	FUNCTION EMPTY_RECT
function EMPTY_RECT ( R :RECT ) return BOOLEAN is
begin
  return (R.TOP_LEFT.V >= R.BOT_RIGHT.V) or else (R.TOP_LEFT.H >= R.BOT_RIGHT.H);
end;

--|-------------------------------------------------------------------------------------------------
--|	OPERATIONS GRAPHIQUES SUR LES RECTANGLES
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	PROCEDURE FRAME_RECT
procedure FRAME_RECT ( R :RECT ) is
begin 
  STD_PROCS.STD_RECT ( VFRAME, R ); end;


--______________________________________________________________________________________________________________________

	procedure				PAINT_RECT			( R :RECT ) is
begin 
  STD_PROCS.STD_RECT( VPAINT, R );

end	PAINT_RECT;


--|#################################################################################################
--|	PROCEDURE ERASE_RECT
procedure ERASE_RECT ( R :RECT ) is
begin 
  STD_PROCS.STD_RECT ( VERASE, R ); 
end;

--______________________________________________________________________________________________________________________

	procedure				INVERT_RECT			( R :RECT ) is
begin 
  STD_PROCS.STD_RECT ( VINVERT, R );

end	INVERT_RECT;


--|#################################################################################################
--|	PROCEDURE FILL_RECT
procedure FILL_RECT ( R :RECT; PAT :PATTERN) is
  PORT	:GRAF_REC	renames GET_PORT.all.all.O;
begin
  PORT.FILL_PAT := PAT;
  STD_PROCS.STD_RECT( VFILL, R ); 
end;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|	OPERATIONS GRAPHIQUES SUR LES OVALES
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	PROCEDURE FRAME_OVAL
procedure FRAME_OVAL ( R :RECT ) is
begin 
  STD_PROCS.STD_OVAL ( VFRAME, R );
end;
--|#################################################################################################
--|	PROCEDURE PAINT_OVAL
procedure PAINT_OVAL ( R :RECT ) is
begin 
  STD_PROCS.STD_OVAL ( VPAINT, R ); 
end;
--|#################################################################################################
--|	PROCEDURE ERASE_OVAL
 procedure ERASE_OVAL ( R :RECT ) is
begin 
  STD_PROCS.STD_OVAL ( VERASE, R ); 
end;
--|#################################################################################################
--|	PROCEDURE INVERT_OAVL
procedure INVERT_OVAL ( R :RECT ) is
begin 
  STD_PROCS.STD_OVAL ( VINVERT, R ); 
end;
--|#################################################################################################
--|	PROCEDURE FILL_OVAL
procedure FILL_OVAL ( R :RECT; PAT :PATTERN ) is
  PORT	:GRAF_REC	renames GET_PORT.all.all.O;
begin
  PORT.FILL_PAT := PAT;
  STD_PROCS.STD_OVAL ( VFILL, R ); 
end;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|	OPERATIONS GRAPHIQUES SUR LES RECTANGLES ARRONDIS
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	PROCEDURE FRAME_ROUND_RECT
procedure FRAME_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT ) is
begin 
  STD_PROCS.STD_RRECT( VFRAME, R, OVAL_WIDTH, OVAL_HEIGHT );						--| LOT 6C : LA TAILLE DES COINS SUIT
end;
--|#################################################################################################
--|	PROCEDURE PAINT_ROUND_RECT
procedure PAINT_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT ) is
begin 
  STD_PROCS.STD_RRECT( VPAINT, R, OVAL_WIDTH, OVAL_HEIGHT );						--| LOT 6C : LA TAILLE DES COINS SUIT
end;
--|#################################################################################################
--|	PROCEDURE ERASE_ROUND_RECT
procedure ERASE_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT ) is
begin 
  STD_PROCS.STD_RRECT( VERASE, R, OVAL_WIDTH, OVAL_HEIGHT );						--| LOT 6C : LA TAILLE DES COINS SUIT
end;
--|#################################################################################################
--|	PROCEDURE INVERT_ROUND_RECT
procedure INVERT_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT ) is
begin 
  STD_PROCS.STD_RRECT( VINVERT, R, OVAL_WIDTH, OVAL_HEIGHT );						--| LOT 6C : LA TAILLE DES COINS SUIT
end;
--|#################################################################################################
--|	PROCEDURE FILL_ROUND_RECT
procedure FILL_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT; PAT :PATTERN ) is
  PORT	:GRAF_REC	renames GET_PORT.all.all.O;
begin
  PORT.FILL_PAT := PAT;
  STD_PROCS.STD_RRECT( VFILL, R, OVAL_WIDTH, OVAL_HEIGHT );							--| LOT 6C : LA TAILLE DES COINS SUIT
end;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|	OPERATIONS GRAPHIQUES SUR LES ARCS ET SECTEURS
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	PROCEDURE FRAME_ARC
procedure FRAME_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT ) is
begin 
  STD_PROCS.STD_ARC( VFRAME, R, START_ANGLE, ARC_ANGLE );							--| LOT 6D : LES ANGLES SUIVENT
end;
--|#################################################################################################
--|	PROCEDURE PAINT_ARC
procedure PAINT_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT ) is
begin 
  STD_PROCS.STD_ARC( VPAINT, R, START_ANGLE, ARC_ANGLE );							--| LOT 6D : LES ANGLES SUIVENT
end;
--|#################################################################################################
--|	PROCEDURE ERASE_ARC
procedure ERASE_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT ) is
begin 
  STD_PROCS.STD_ARC( VERASE, R, START_ANGLE, ARC_ANGLE );							--| LOT 6D : LES ANGLES SUIVENT
end;
--|#################################################################################################
--|	PROCEDURE INVERT_ARC
procedure INVERT_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT ) is
begin 
  STD_PROCS.STD_ARC( VINVERT, R, START_ANGLE, ARC_ANGLE );							--| LOT 6D : LES ANGLES SUIVENT
end;
--|#################################################################################################
--|	PROCEDURE FILL_ARC
procedure FILL_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT; PAT :PATTERN ) is
  PORT	:GRAF_REC	renames GET_PORT.all.all.O;
begin
  PORT.FILL_PAT := PAT;
  STD_PROCS.STD_ARC( VFILL, R, START_ANGLE, ARC_ANGLE );							--| LOT 6D : LES ANGLES SUIVENT
end;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|	CALCULS SUR LES REGIONS
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	FUNCTION NEW_RGN
function NEW_RGN return RGN_HDL is
  R	: RGN_HDL	:= RGNS.NEW_HANDLE ( 0 );					--| ALLOUER LE BLOC REGION
begin
  R.all.all.E:= ( (0,0) , (0,0) );							--| METTRE LE CADRE VIDE COMME ENTETE ET RETOURNER R
  return R;
end;
--|#################################################################################################
--|	PROCEDURE OPENRGN
procedure OPEN_RGN is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin
  PORT.RGN_SAVE := COLLECTEURS.NEW_HANDLE ( 32 );						--| PETITE PLACE ARBITRAIRE INITIALE
  HIDE_PEN;
  PORT.RGN_SAVE.all.all.E := 0;							--| METTRE 0 POINT STOCKE EN ENTETE
end;
--|#################################################################################################
--|	PROCEDURE CLOSE_RGN
procedure CLOSE_RGN ( DST_RGN :in out RGN_HDL ) is
  COLL			  : COLLECTEUR;								--| LOT 6B : LE COLLECTEUR, PRIS AU PORT
  PORT		: GRAF_REC	renames GET_PORT.all.all.O;
begin
  if COLLECTEURS."="( PORT.RGN_SAVE, null ) then								--| PAS DE REGION EN CONSTITUTION, TERMINER
    return;
  end if;
  COLL := PORT.RGN_SAVE; PORT.RGN_SAVE := null;								--| LOT 6B : LA REGION EST FERMEE (MEME SANS POINT)
  SHOW_PEN;								--| REMETTRE LA PLUME CACHEE AU COMMENCEMENT DE REGION
  REGION_DU_COLLECTEUR( COLL, DST_RGN );								--| LOT 6D : TRI, PAIRES ANNULEES, FABRICATION ET LIBERATION
end CLOSE_RGN;
--|#################################################################################################
--|	PROCEDURE DISPOSE_RGN
procedure DISPOSE_RGN ( RGN :in out RGN_HDL ) is
begin
  RGNS.DISPOS_HANDLE ( RGN );							--| LIBERER LA TABLE DES DONNEES
end;
--|#################################################################################################
--|	PROCEDURE COPY_RGN
procedure COPY_RGN ( SRC_RGN :RGN_HDL; DST_RGN :in out RGN_HDL ) is
  use RGNS;
begin
  if EQUAL_RGN ( SRC_RGN , DST_RGN ) then 						--| SI LES RGN_HDLS SONT IDENTIQUES RIEN A FAIRE
  return; end if;
  declare
    TAILLES		: NATURAL	:= SRC_RGN.all.all.T'LENGTH;				--| TAILLE DES DONNEES DE LA REGION SOURCE
    CADRE			  : constant RECT		  := SRC_RGN.all.all.E;				--| LOT 6B : COPIE (UN RENOMMAGE SUIVAIT LA SOURCE DEPLACEE PAR LE
												--| SET_HANDLE_SIZE DE LA DESTINATION)
  begin
    if DST_RGN = null then							--| SI PAS DE DESTINATION RESERVEE
      DST_RGN := RGNS.NEW_HANDLE ( TAILLES );						--| ALLOUER UNE REGION DE MEME TAILLE QUE L'AUTRE
      DST_RGN.all.all.E := CADRE;							--| REPORTER LE CADRE ENTETE
    else								--| UNE DESTINATION EXISTE DEJA
      declare
        TAILLED	: NATURAL	:= DST_RGN.all.all.T'LENGTH;					--| TAILLE DE LA PARTIE DYNAMIQUE DESTINATION EXISTANTE
      begin
        if TAILLES /= TAILLED then RGNS.SET_HANDLE_SIZE ( DST_RGN, TAILLES ); end if;				--| SI LES TAILLES DIFFERENT METTRE LA DESTINATION A LA TAILLE DE LA SOURCE
        DST_RGN.all.all.E := CADRE;							--| REPORTER LE CADRE ENTETE
      end;
    end if;
    if TAILLES > 0 then							--| S'IL Y A DES ELEMENTS OUTRE LE CADRE
      DST_RGN.all.all.T := SRC_RGN.all.all.T;						--| ECRIRE DANS LA DESTINATION LA VALEUR LUE DANS LA SOURCE
    end if;
  end;
end COPY_RGN;
--|#################################################################################################
--|	PROCEDURE SET_EMPTY_RGN
procedure SET_EMPTY_RGN ( RGN :in out RGN_HDL ) is
begin
  RECT_RGN ( RGN, ((0,0),(0,0)) );							--| METTRE AU RECTANGLE NUL (REGION VIDE)
end;
--|#################################################################################################
--|	PROCEDURE RECT_RGN
procedure RECT_RGN ( RGN :in out RGN_HDL; R : RECT ) is
  use RGNS;
begin
  if RGN = null then RGN := NEW_RGN;							--| EN CAS DE REGION INEXISTANTE, ON ALLOUE
  else RGNS.SET_HANDLE_SIZE ( RGN, 0 ); 						--| SINON, ELLE EST VIDEE DE SES DONNEES
  end if;
  if EMPTY_RECT ( R ) then RGN.all.all.E := ( (0,0),(0,0) );					--| ON MET UN RECTANGLE NUL SI UN RECTANGLE VIDE EST DONNE
  else RGN.all.all.E := R;							--| SINON REPORTER LE RECTANGLE
  end if;
end;
--|#################################################################################################
--|	PROCEDURE OFFSET_RGN
procedure OFFSET_RGN ( RGN :in out RGN_HDL; DH_DV : POINT ) is
  use RGNS;
begin
  if EMPTY_RGN( RGN ) then										--| LOT 6B : POIGNEE NULLE OU REGION VIDE (QUI GARDE SON CADRE
    return;											--| ((0,0),(0,0))), ON NE FAIT RIEN
  end if;
  declare
    O	: RGNS.OBJET	renames RGN.all.all;							--| RENOMME APRES LE TEST, COMME DANS INSET_RGN
  begin
  OFFSET_RECT ( O.E, DH_DV );										--| TRANSLATER LE CADRE
  if O.T'LENGTH = 0 then							--| SI LA REGION EST RECTANGULAIRE C'EST TOUT
    return;
  end if;
  declare
    IQ	: SHORT	:= O.T'FIRST;						--| INDICE DE PARCOURS DES VALEURS V HH M DU CONTENU DE LA REGION
    Q	: SHORT;							--| VALEUR LOCALEMENT EXAMINEE
  begin
V:  
    loop
      Q := O.T(IQ);								--| LIRE LA VALEUR V (OU LA MARQUE DE FIN DE REGION)
      exit V when Q = END_MARK;							--| MARQUE DE FIN A LA PLACE D'UN DEBUT DE LIGNE, TERMINER
      O.T(IQ) := Q + DH_DV.V; 							--| TRANSLATER LA COORDONNEE VERTICALE DU DEBUT DE LIGNE
      IQ := IQ + 1;
HH:
      loop
        Q := O.T(IQ);							--| PRENDRE LE PREMIER H SUPPOSE
        exit HH when Q = END_MARK;							--| SI MARQUE DE FIN, FIN DE LIGNE SORTIR DE LA BOUCLE HH
        O.T(IQ) := Q + DH_DV.H;							--| SINON TRANSLATER LA VALEUR H
        IQ:= IQ + 1;							--| PASSER A LA SUITE (H OU MARQUE DE FIN)
      end loop HH;
      IQ:= IQ + 1;								--| PASSER LA MARQUE DE FIN DE LIGNE
    end loop V;
  end;
  end;
end;
--|#################################################################################################
--|	PROCEDURE INSET_RGN
procedure INSET_RGN ( RGN :in out RGN_HDL; DH_DV : POINT ) is						--| LOT 6B : RECRIT. LES LIGNES SONT CONTRACTEES (OU DILATEES)
  use RGNS;											--| EN H, LA REGION EST TRANSPOSEE (H ET V ECHANGES), SES LIGNES
  UN			  : constant SHORT		  := POSITIVE_SHORT'FIRST;				--| SONT CONTRACTEES EN V, ET ELLE EST TRANSPOSEE A NOUVEAU
  TMAX			  : constant LONG		  := LONG( POSITIVE_SHORT'LAST ) - 1;			--| LA PLUS GRANDE TABLE

  function  LONGUEUR	  ( S :SEGMENTS ) return LONG is						--| LE NOMBRE DE H D'UNE LIGNE RANGEE AU DEBUT DE S
    N			  : SHORT			  := UN;
  begin
    while S.all.all.T( N ) /= END_MARK loop N := N + 1; end loop;
    return LONG( N - UN );
  end LONGUEUR;

  procedure PASSE		  ( D :SHORT ) is								--| CONTRACTER LES LIGNES DE D DE CHAQUE COTE (DILATER SI D < 0)
  begin  
    if EMPTY_RGN( RGN ) then return; end if;
    if RGN.all.all.T'LENGTH = 0 then									--| UN RECTANGLE : INSET_RECT LE MET A ((0,0),(0,0)) S'IL DEVIENT VIDE
      INSET_RECT( RGN.all.all.E, ( H => D, V => 0 ) );
      return;
    end if;
    declare
      TA			  : constant NATURAL	  := RGN.all.all.T'LENGTH;				--| UNE LIGNE, CUMULEE OU CONTRACTEE, A MOINS DE TA VALEURS
      CQ, CT, CP, CC	  : SEGMENTS		  := RGNS.NEW_HANDLE( TA );				--| CUMUL, TEMPORAIRE, CONTRACTEE PRECEDENTE, CONTRACTEE
      CR			  : SEGMENTS		  := RGNS.NEW_HANDLE( TA );				--| LE RESULTAT, AGRANDI AU BESOIN
      LA			  : SHORT			  := UN;						--| INDICE DANS LA REGION
      IR			  : SHORT			  := UN;						--| INDICE DANS LE RESULTAT
      DST			  : SHORT;
      V			  : SHORT;
      ECHANGE		  : SEGMENTS;
      BESOIN, TAILLE	  : LONG;
    begin
      CQ.all.all.T( UN ) := END_MARK; CP.all.all.T( UN ) := END_MARK;						--| CUMUL ET CONTRACTEE PRECEDENTE VIDES
      loop
        V := RGN.all.all.T( LA );
        exit when V = END_MARK;									--| FIN DE LA REGION
        LA := LA + 1;
        XOR_ACCU( RGN, CQ, CT, LA, UN, UN );								--| LA LIGNE COURANTE DE LA REGION (LA PASSE A LA SUIVANTE)
        CONTRACTE_SEGMENTS( CQ, CC, D, UN, UN );								--| CONTRACTEE
        BESOIN := LONG( IR ) + LONGUEUR( CP ) + LONGUEUR( CC ) + 3;						--| LE CHANGEMENT A AU PLUS LES H DES DEUX LIGNES, PLUS LE V,
        if BESOIN > LONG( CR.all.all.T'LAST ) then							--| LA MARQUE DE LIGNE ET LA MARQUE FINALE
          if BESOIN > TMAX then raise STORAGE_ERROR; end if;						--| REGION TROP GRANDE (rgnTooBigErr)
          TAILLE := 2 * LONG( CR.all.all.T'LAST );
          if TAILLE < BESOIN then TAILLE := BESOIN; end if;
          if TAILLE > TMAX then TAILLE := TMAX; end if;
          RGNS.SET_HANDLE_SIZE( CR, NATURAL( TAILLE ) );
        end if;
        CR.all.all.T( IR ) := V; DST := IR + 1;
        XOR_SEGMENTS_LIGNE_LR( CP, CC, CR, UN, UN, DST );							--| LE CHANGEMENT EN V, SUIVI DE SA MARQUE
        if DST /= IR + 2 then IR := DST; end if;								--| UN CHANGEMENT VIDE N'EST PAS GARDE
        ECHANGE := CP; CP := CC; CC := ECHANGE;								--| LA CONTRACTEE DEVIENT LA PRECEDENTE
      end loop;
      CR.all.all.T( IR ) := END_MARK;
      TRANSFEREREGION( CR, IR, RGN );									--| CADRE ET FORME NORMALE
      DISPOSE_RGN( CQ ); DISPOSE_RGN( CT ); DISPOSE_RGN( CP ); DISPOSE_RGN( CC ); DISPOSE_RGN( CR );
    end;
  end PASSE;

  procedure TRANSPOSER is										--| ECHANGER H ET V
  begin
    if EMPTY_RGN( RGN ) then return; end if;
    if RGN.all.all.T'LENGTH = 0 then
      declare
        E			  : RECT			  renames RGN.all.all.E;
      begin
        E := ( ( H => E.TOP_LEFT.V, V => E.TOP_LEFT.H ), ( H => E.BOT_RIGHT.V, V => E.BOT_RIGHT.H ) );
      end;
      return;
    end if;
    declare
      POINTS		  : COLLECTEUR;								--| LES POINTS D'INVERSION DE LA REGION
      C			  : POINT;
    begin
      DEVELOPPE_EN_POINTS( RGN, POINTS );
      for NP in POINTS.all.all.T'FIRST .. POINTS.all.all.E loop
        C := DECOMPOSE( POINTS.all.all.T( NP ) );
        POINTS.all.all.T( NP ) := COMPOSE( ( V => C.H, H => C.V ) );						--| TRANSPOSES
      end loop;
      TRIER( POINTS );
      FABRIQUER( RGN, POINTS );									--| LA REGION TRANSPOSEE (DISTINCTS, LES POINTS N'ONT PAS DE DOUBLON)
      COLLECTEURS.DISPOS_HANDLE( POINTS );
    end;
  end TRANSPOSER;

begin
  if EMPTY_RGN( RGN ) then										--| POIGNEE NULLE OU REGION VIDE : RIEN A FAIRE
    return;
  end if;
  if RGN.all.all.T'LENGTH = 0 then									--| UN RECTANGLE
    INSET_RECT( RGN.all.all.E, DH_DV );
    return;
  end if;
  PASSE( DH_DV.H );											--| LES LIGNES
  TRANSPOSER;
  PASSE( DH_DV.V );											--| LES COLONNES
  TRANSPOSER;
end INSET_RGN;
--|#################################################################################################
--|	PROCEDURE SECT_RGN
procedure SECT_RGN ( SRC_RGN_A, SRC_RGN_B : RGN_HDL; DST_RGN :in out RGN_HDL )is
begin
  OPERATION_RGN ( OPSECT, SRC_RGN_A, SRC_RGN_B, DST_RGN );
end;
--|#################################################################################################
--|	PROCEDURE UNION_RGN
procedure UNION_RGN ( SRC_RGN_A, SRC_RGN_B : RGN_HDL; DST_RGN :in out RGN_HDL ) is
begin
  OPERATION_RGN ( OPUNION, SRC_RGN_A, SRC_RGN_B, DST_RGN );
end;
--|#################################################################################################
--|	PROCEDURE DIFF_RGN
procedure DIFF_RGN ( SRC_RGN_A, SRC_RGN_B : RGN_HDL; DST_RGN :in out RGN_HDL ) is
begin
  OPERATION_RGN ( OPDIFF, SRC_RGN_A, SRC_RGN_B, DST_RGN );
end;
--|#################################################################################################
--|	PROCEDURE XOR_RGN
procedure XOR_RGN ( SRC_RGN_A, SRC_RGN_B : RGN_HDL; DST_RGN :in out RGN_HDL ) is
begin
  OPERATION_RGN ( OPXOR, SRC_RGN_A, SRC_RGN_B, DST_RGN );
end;
--|#################################################################################################
--|	FUNCTION PT_IN_RGN
function PT_IN_RGN ( PT : POINT; RGN : RGN_HDL ) return BOOLEAN is						--| LOT 6B : LE PIXEL (H, V) EST DANS LA REGION SI LES POINTS
  DEDANS			  : BOOLEAN		  := FALSE;					--| D'INVERSION (VI, HI) TELS QUE VI <= V ET HI <= H SONT EN
begin												--| NOMBRE IMPAIR. PAS DE TABLE DE TRAVAIL
  if EMPTY_RGN ( RGN ) then							--| ON NE PEUT ETRE DANS UNE REGION INEXISTANTE OU VIDE
    return FALSE;
  end if;
  if not PT_IN_RECT ( PT, RGN.all.all.E ) then								--| SI LE POINT N'EST PAS DANS LE RECTANGLE ENGLOBANT, TERMINER
    return FALSE;
  end if;
  if RGN.all.all.T'LENGTH = 0 then							--| ON EST DANS L'ENGLOBANT, SI LA REGION EST RECTANGULAIRE, RENDRE VRAI
    return TRUE;
  end if;
  declare
    T			  : RGNS.TABLE_ELEMENTS	  renames RGN.all.all.T;
    I			  : SHORT			  := T'FIRST;
    M			  : SHORT;
  begin
    loop
      M := T( I ); I := I + 1;									--| LE V DE LA LIGNE, OU LA MARQUE DE FIN DE REGION
      exit when M = END_MARK or else M > PT.V;								--| LES LIGNES SOUS LE POINT NE COMPTENT PAS
      loop
        M := T( I ); I := I + 1;
        exit when M = END_MARK;
        if M <= PT.H then DEDANS := not DEDANS; end if;							--| UN POINT D'INVERSION A GAUCHE DU PIXEL (OU SUR LUI)
      end loop;
    end loop;
  end;
  return DEDANS;
end;
--|#################################################################################################
--|	FUNCTION RECT_IN_RGN
function RECT_IN_RGN ( R : RECT; RGN : RGN_HDL ) return BOOLEAN is						--| LOT 6B : VRAI SI LE RECTANGLE ET LA REGION ONT UN PIXEL
  INTER			  : RECT;									--| COMMUN (C'ETAIT LES DEUX COINS DE LA DIAGONALE)
  TMP			  : RGN_HDL;
  REPONSE			  : BOOLEAN;
begin
  if EMPTY_RECT( R ) or else EMPTY_RGN( RGN ) then return FALSE; end if;
  INTER := N_RECT_INTERSECT( ( R, RGN.all.all.E ) );
  if EMPTY_RECT( INTER ) then return FALSE; end if;							--| HORS DU CADRE
  if RGN.all.all.T'LENGTH = 0 then return TRUE; end if;							--| UNE REGION RECTANGULAIRE : LE CADRE SUFFIT
  TMP := NEW_RGN;
  RECT_RGN( TMP, INTER );
  SECT_RGN( TMP, RGN, TMP );										--| L'INTERSECTION EST-ELLE VIDE ?
  REPONSE := not EMPTY_RGN( TMP );
  DISPOSE_RGN( TMP );
  return REPONSE;
end;
--|#################################################################################################
--|	FUNCTION EQUAL_RGN
function EQUAL_RGN ( RGN_A, RGN_B : RGN_HDL ) return BOOLEAN is
  use RGNS;
begin
  if RGN_A = RGN_B then							--| MEMES POIGNEES, MEMES REGIONS
    return TRUE; end if;
  if (RGN_A = null) or (RGN_B = null) then						--| DIFFERENCE DE POIGNEE ET UNE NULLE (DIFFERENCE PAR LE CONTENU)
    return FALSE;
  end if;

  declare TA	: LONG	:= RGN_A.all.all.T'LENGTH;					--| PRENDRE LA TAILLE DE RGA DONT ON A PLUSIEURS FOIS BESOIN
  begin
    if TA /= RGN_B.all.all.T'LENGTH then						--| TAILLES DIFFERENTES, REGIONS DIFFERENTES
      return FALSE; end if;
    declare
      RA	: RECT	:= RGN_A.all.all.E;						--| PRENDRE LES CADRES A COMPARER
      RB	: RECT	:= RGN_B.all.all.E;
    begin
      if TA = 0 then							--| LES TAILLES SONT IDENTIQUES ET LES REGIONS RECTANGULAIRES
        return RA = RB;							--| SI LES RECTANGLES SONT EGAUX LES REGIONS AUSSI
      else								--| LES TAILLES SONT IDENTIQUES NON NULLES (LES REGIONS SONT NON RECTANGULAIRES)
        if not (RA = RB) then 
          return FALSE; end if;							--| SI LES ENGLOBANTS DIFFERENT IL Y A UNE DIFFERENCE DE REGIONS
        declare								--| COMPARER LES CONTENUS
          SA	: SEGMENTS	renames RGN_A;
          SB	: SEGMENTS	renames RGN_B;
          NA, NB	: SHORT	:= POSITIVE_SHORT'FIRST;
          LA	: SHORT	:= SA.all.all.T'LAST;
          LB	: SHORT	:= SB.all.all.T'LAST;
        begin
          loop
            if NA > LA then 
              return NB > LB;
            end if;								--| SI L'ON EST EN BOUT DE RGA SANS AVOIR VU DE DIFFERENCE, IDENTITE SI L'ON EST AUSSI EN BOUT DE RGB
            if SA.all.all.T(NA) /= SB.all.all.T(NB) then						--| A LA PREMIERE DIFFERENCE SORTIR
              return FALSE;
            end if;
            NA := NA + 1; NB := NB + 1;							--| AVANCER
          end loop;
        end;
      end if;
    end;
  end;
end;
--|#################################################################################################
--|	FUNCTION EMPTY_RGN
function EMPTY_RGN ( RGN : RGN_HDL ) return BOOLEAN is
  use RGNS;
begin
  if RGN = null or else RGN.all = null then
    return TRUE;
  end if;

  declare
    R	: RECT	renames RGN.all.all.E;
  begin
    return ( (R.BOT_RIGHT.H <= R.TOP_LEFT.H) or (R.BOT_RIGHT.V <= R.TOP_LEFT.V) );
  end;
end;
--|#################################################################################################
--|	PROCEDURE FRAME_RGN
procedure FRAME_RGN ( RGN : RGN_HDL ) is
begin 
  STD_PROCS.STD_RGN ( VFRAME, RGN ); 
end;
--|#################################################################################################
--|	PROCEDURE PAINT_RGN
procedure PAINT_RGN ( RGN : RGN_HDL ) is
begin 
  STD_PROCS.STD_RGN ( VPAINT, RGN ); 
end;
--|#################################################################################################
--|	PROCEDURE ERASE_RGN
procedure ERASE_RGN ( RGN : RGN_HDL ) is
begin 
  STD_PROCS.STD_RGN ( VERASE, RGN ); 
end;
--|#################################################################################################
--|	PROCEDURE INVERT_RGN
procedure INVERT_RGN ( RGN : RGN_HDL ) is
begin 
  STD_PROCS.STD_RGN ( VINVERT, RGN ); 
end;
--|#################################################################################################
--|	PROCEDURE FILL_RGN
procedure FILL_RGN ( RGN : RGN_HDL; PAT : PATTERN ) is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
begin
  PORT.FILL_PAT := PAT;
  STD_PROCS.STD_RGN ( VFILL, RGN );  
end;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|	TRANSFERTS DE POINTS
--|-------------------------------------------------------------------------------------------------

--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE TRANSFERT_RGN_MASQUE_NON_PROTEGE					--| ECRITURE D'UNE REGION A L'ECRAN SANS PROTECTION D'ADRESSAGE (REGION EN COORDONNEES LOCALES DU PORT)
procedure TRANSFERT_RGN_MASQUE_NON_PROTEGE ( R :RGN_HDL; MO :PATTERN; SRC_BITS, MSK_BITS :BIT_MAP; SRC_RECT, DST_RECT :RECT ) is
  GPORT	: GRAF_PORT	:= GET_PORT;
--  GPORT	: GRAF_PORT	:= GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).ALL.THE_PORT;
  PORT	: GRAF_REC	renames GPORT.all.all.O;
  CADRE_DST_BITS	: RECT	:= PORT.PORT_BITS.BOUNDS;					--| CADRE DE L'IMAGE DESTINATION
  POS_SRC	: POINT;							--| VECTEURS DE TRANSLATION POUR RECALER SUR LA DESTINATION OU SUR LA SOURCE LES POINTS DE REGION
  POS_DST	: POINT	:= DST_RECT.TOP_LEFT - CADRE_DST_BITS.TOP_LEFT;				--| VECTEUR DE RECALAGE DES POINTS REGION SUR LA DESTINATION
  V_DST_BITS	: SHORT	renames CADRE_DST_BITS.TOP_LEFT.V;					--| HAUT DE L'IMAGE DESTINATION
  H_DST_BITS	: SHORT	renames CADRE_DST_BITS.TOP_LEFT.H;					--| GAUCHE DE L'IMAGE DESTINATION
  use VIDEO_DRVR;
begin

  HIDE_CURSOR;								--| ENLEVER LE CURSEUR ON DESSINE

  if (SRC_BITS.BASE_ADDR /= NULL_ADDRESS) then						--| TRANSFERT D'UN BITMAP NON ECRAN
    POS_SRC := (SRC_RECT.TOP_LEFT - SRC_BITS.BOUNDS.TOP_LEFT);					--| VECTEUR DE RECALAGE DES POINTS DE LA REGION DANS LE RECTELDIM DE LA SOURCE
  end if;

  declare
    TR	: RGNS.TABLE_ELEMENTS	renames R.all.all.T;
    CR	: SEGMENTS		:= RGNS.NEW_HANDLE( 1024 );				--| BLOC DE TRAVAIL TEMPORAIRE POUR LES OPERATIONS SUR REGION
    TC	: RGNS.TABLE_ELEMENTS	renames CR.all.all.T;
    LA	: SHORT		:= TR'FIRST;					--| INDICES DE SOURCE
    LR, IP	: SHORT		:= TC'FIRST;					--| DE DEBUT DE RECOPIE ET DE PARCOURS DE RECOPIE
    LQ	: SHORT;							--| INDICE POST FIN DE LIGNE EN COURS
    M	: SHORT;							--| VALEUR V H OU MARQUE DU CONTENU DE REGION MASQUE
    VD, VF, HD, HF	: SHORT;
    VHSRC	: POINT;							--| POINT DE DEPART SOURCE POUR TRANSFERT D'IMAGE SOURCE
  begin
    VD := TR(LA) - V_DST_BITS; LA := LA + 1;						--| COORDONNEE GLOBALE V DE LA PREMIERE LIGNE DE REGION
    loop M := TR(LA); TC(IP) := M; LA := LA + 1; IP := IP + 1;					--| RECOPIER LES HH DE LA PREMIERE LIGNE DE SEGMENTS DANS LA ZONE TEMPORAIRE
      exit when (M = END_MARK);							--| ARRET DE RECOPIE MARQUE DE FIN DE LIGNE PASSEE
    end loop;
    LQ := IP;								--| CONSERVER LQ L'INDICE POST FIN DE LIGNE RECOPIEE

TRAITEMENTLIGNES:
    loop
      M := TR(LA); LA := LA + 1;							--| LIRE LA COORDONNEE V RELATIVE OU LA MARQUE DE LA LIGNE DE FIN
      exit TRAITEMENTLIGNES when (M = END_MARK);						--| TERMINER SI C'EST LA FIN DE REGION
      VF := M - V_DST_BITS; 							--| COORDONNEE GLOBALE V DE LA LIGNE SUIVANTE (VFIN)
      IP := LR;								--| REMETTRE L'INDICE DE PARCOURS AU DEBUT DES HH DE LA LIGNE

TRAITEMENTSEGMENTS:
      loop								--| DEBUT DE PLAGE
        M := TC(IP); IP:= IP + 1;							--| LIRE LA SUITE DES DONNEES (COORDONNEE H OU MARQUE DE FIN DE LIGNE)
        exit TRAITEMENTSEGMENTS when (M = END_MARK);						--| MARQUE DE FIN DE LIGNE
        HD := M - H_DST_BITS; HF := TC(IP) - H_DST_BITS; IP := IP + 1;					--| COORDONNEES HORIZONTALES DEBUT ET FIN ET METTRE EN COORDONNEES DESTINATION (ECRAN, GLOBALES)

        if (SRC_BITS.BASE_ADDR /= NULL_ADDRESS) then						--| TRANSFERT D'UN PLANVIDEO SOURCE
          VHSRC := (V=>VD,H=>HD) - POS_DST + POS_SRC;						--| COORDONNEES DU POINT DE DEPART SUR LE PLAN IMAGE SOURCE
          if (MSK_BITS.BASE_ADDR /= NULL_ADDRESS) then						--| AVEC RESTRICTION REGIONALE ET MASQUAGE DE PIXELS INDIVIDUELS
            WRITE_MASKED_LINES ( SRC_BITS, VHSRC, (V=>VD,H=>HD), VF-VD, HF-HD, PORT.PN_STATE.PN_MODE, MSK_BITS );
          else								--| AVEC RESTRICTION REGIONALE SEULE PAS DE MASQUE
            WRITE_LINES( SRC_BITS, VHSRC, (V=>VD,H=>HD), VF-VD, HF-HD, PORT.PN_STATE.PN_MODE );
          end if;
        else								--| TRANSFERT D'UN MOTIF (PAS DE SRC_BITS)
          if (MSK_BITS.BASE_ADDR /= NULL_ADDRESS) then						--| AVEC RESTRICTION REGIONALE ET MASQUAGE DE PIXELS INDIVIDUELS
            WRITE_MASKED_PAT_LINES ( MO, (V=>VD, H=>HD), VF-VD, HF-HD, PORT.PN_STATE.PN_MODE, MSK_BITS );
          else								--| AVEC RESTRICTION REGIONALE SEULE
            WRITE_PAT_LINES ( MO, (V=>VD, H=>HD), VF-VD, HF-HD, PORT.PN_STATE.PN_MODE );
          end if;
        end if;
      end loop TRAITEMENTSEGMENTS;

<<FINLIGNE>>
      VD := VF;								--| A LA PROCHAINE ETAPE LE VD EST L ANCIEN VF
      XOR_SEGMENTS_LIGNE ( CR, R, CR, LR, LA, LQ );						--| LIGNE COURANTE XOR LIGNE SUIVANTE DANS LIGNE CUMUL
      loop M := TR(LA); LA := LA + 1; 
        exit when (M = END_MARK);
      end loop;								--| LIGNE SUIVANTE PASSEE PLUS LOIN

      IP := LR;
      loop M := TC(LQ); TC(IP):= M; LQ:= LQ + 1; IP:= IP + 1;					--| RECOPIER LA LIGNE CUMUL EN ARRIERE DANS LA LIGNE COURANTE
        exit when (M = END_MARK);
      end loop;
      LQ:= IP;								--| LIGNE CUMUL MISE APRES LA LIGNE COURANTE
    end loop TRAITEMENTLIGNES;
  end;

  SHOW_CURSOR;
end TRANSFERT_RGN_MASQUE_NON_PROTEGE;
--|------------------------------------------------------------------------------------------------
--|	PROCEDURE DEPLACE_RECT_NON_PROTEGE
procedure DEPLACE_RECT_NON_PROTEGE ( R :RECT; DH, DV :SHORT ) is
begin
  VIDEO_DRVR.TRANSFER_LINES ( SRC_LOC => R.TOP_LEFT, DST_LOC => R.TOP_LEFT + (DH,DV),
	TRSF_HEI => R.BOT_RIGHT.V - R.TOP_LEFT.V,							--| HAUTEUR : ECART VERTICAL (HAUTEUR ET LARGEUR
	TRSF_WID => R.BOT_RIGHT.H - R.TOP_LEFT.H,							--| ETAIENT INVERSEES)
	MODE => SRC_COPY );
end DEPLACE_RECT_NON_PROTEGE;
--|-------------------------------------------------------------------------------------------
--|	PROCEDURE UNPROTECTED_MOVE_RGN_HDL
procedure UNPROTECTED_MOVE_RGN_HDL ( R :RGN_HDL; DH, DV :SHORT ) is
begin null; end;
--|#################################################################################################
--|	PROCEDURE SCROLL_RECT
procedure SCROLL_RECT ( R :RECT; DH, DV :SHORT; UPDATE_RGN :RGN_HDL ) is
--  GPORT	: GRAF_PORT	:= GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).ALL.THE_PORT;
  GPORT	: GRAF_PORT	:= GET_PORT;
  PORT	: GRAF_REC	renames GPORT.all.all.O;
  RGV	: RGN_HDL	renames PORT.VIS_RGN;
  RGD	: RGN_HDL	renames PORT.CLIP_RGN;
  RECT_A_GLISSER	: RECT;
  RECT_DEPLACE	: RECT;
  RECT_A_COPIER	: RECT;
  RGN_HDL_A_GLISSER	: RGN_HDL;
  RGN_HDL_DEPLACEE	: RGN_HDL;
  RGN_HDL_A_COPIER	: RGN_HDL;
  RGN_MAJ	: RGN_HDL	:= UPDATE_RGN;
  HG	: POINT;							--| POINT SERVANT A LA TRANSLATION EN COORDONNEES GLOBALES
  RECTIMPORT	: RECT;
begin
  if (RGN_MAJ = null) then RGN_MAJ := NEW_RGN; end if;						--| ALLOUER UNE REGION DE MISE A JOUR S'IL N'Y EN A PAS
  declare
    AI	: BIT_MAP	:= PORT.PORT_BITS;
  begin
--      IF AI = NULL THEN RAISE PASD_IMAGE; END IF;
    if (AI = SCREEN_BITMAP) then
      HG := PORT.PORT_BITS.BOUNDS.TOP_LEFT;
    else HG := AI.BOUNDS.TOP_LEFT;
    end if;
    RECTIMPORT := (HG, HG + AI.BOUNDS.BOT_RIGHT);
  end;
--|	CALCULER LE RECTANGLE DE LA ZONE DES OPERATIONS
  RECT_A_GLISSER := N_RECT_INTERSECT (	(RECTIMPORT,						--| RECTANGLE LIMITE D'IMAGE
		RGV.all.all.E,						--| RECTANGLE DE VISIBILITE
		RGD.all.all.E,						--| RECTANGLE DE DECOUPE
		PORT.PORT_RECT)						--| RECTANGLE DU PORT
		);
  if EMPTY_RECT ( RECT_A_GLISSER ) then return; end if;						--| LE RECTANGLE GLISSE REDUIT EST VIDE, TERMINER

  HIDE_CURSOR;								--| CACHER LE CURSEUR
  if RGV.all.all.T'LENGTH /= 0 then goto DECOUPEGENERALE; end if;					--| SI LA REGION DE VISIBILITE EST GENERALE, AFFINER L'INTERSECTION
  if RGD.all.all.T'LENGTH /= 0 then goto DECOUPEGENERALE; end if;					--| SI LA REGION DE DECOUPE EST GENERALE, AFFINER L'INTERSECTION

  RECT_DEPLACE := RECT_A_GLISSER;							--| RECOPIER LE RECTANGLE A GLISSER REDUIT ET EN FAIRE UN DECALE EN ARRIERE
  OFFSET_RECT ( RECT_DEPLACE, (H=>-DH, V=>-DV) );						--| RECOPIER LE RECTANGLE A GLISSER REDUIT ET EN FAIRE UN DECALE EN ARRIERE

  RECT_A_COPIER := N_RECT_INTERSECT ( (RECT_A_GLISSER, RECT_DEPLACE) );					--| ON CALCULE LE RECT_A_COPIER
  if EMPTY_RECT ( RECT_A_COPIER ) then							--| LE RECTANGLE GLISSE REDUIT DE SES PARTIES CACHEES EST VIDE (TOUT EST GLISSE HORS DU RECTANGLE INITIAL)
    UNPROTECTED_FILL_RECT ( RECT_A_GLISSER, PORT.BK_PAT );						--| TOUT LE RECTANGLE VISIBLE EST EFFACE, PUISQUE LE DECALAGE ENVOIE TOUT HORS DE LA REGION VISIBLE
    RECT_RGN ( RGN_MAJ, RECT_A_GLISSER );						--| METTRE EN MISE A JOUR LE RECTANGLE MODIFIE
    goto FINMONTRECURSEUR;							--| TERMINER
  else								--| IL Y A UN RECTANGLE DE BITS ENCORE VISIBLES
    OFFSET_RECT ( RECT_A_COPIER, -HG );							--| METTRE LE RECTANGLE DES BITS RESTANTS EN COORDONNEES GLOBALES
    DEPLACE_RECT_NON_PROTEGE ( RECT_A_COPIER, DH, DV );						--| DEPLACER LE RECTANGLE DES BITS RESTANTS A SA NOUVELLE POSITION
    RGN_HDL_A_GLISSER := NEW_RGN; RECT_RGN ( RGN_HDL_A_GLISSER, RECT_A_GLISSER);				--| PRENDRE LA REGION ENGLOBANTE RECTANGULAIRE EN REGION
    OFFSET_RECT ( RECT_DEPLACE, (H=>2*DH, v=>2*DV) );						--| REDECALER CE RECTANGLE EN AVANT DU GLISSE
    RGN_HDL_DEPLACEE := NEW_RGN; RECT_RGN ( RGN_HDL_DEPLACEE, RECT_DEPLACE );					--| PRENDRE LE RECTANGLE DEPLACE COMME REGION
    DIFF_RGN ( RGN_HDL_A_GLISSER, RGN_HDL_DEPLACEE, RGN_MAJ );					--| LE RETIRER DU RECTANGLE VISIBLE
    goto EFFACEETLIBERE;
  end if;

<<DECOUPEGENERALE>>
  RGN_HDL_A_GLISSER := NEW_RGN; RECT_RGN ( RGN_HDL_A_GLISSER, RECT_A_GLISSER );					--| PRENDRE LA REGION ENGLOBANTE RECTANGULAIRE
  if RGV.all.all.T'LENGTH /= 0 then							--| SI LA REGION DE VISIBILITE EST GENERALE
    SECT_RGN ( RGN_HDL_A_GLISSER, PORT.VIS_RGN, RGN_HDL_A_GLISSER );					--| AFFINER L'INTERSECTION
  end if;
  if RGD.all.all.T'LENGTH /= 0 then							--| SI LA REGION DE DECOUPE EST GENERALE
    SECT_RGN ( RGN_HDL_A_GLISSER, PORT.CLIP_RGN, RGN_HDL_A_GLISSER );					--| AFFINER L'INTERSECTION
  end if;
  RGN_HDL_DEPLACEE := null; COPY_RGN ( RGN_HDL_A_GLISSER, RGN_HDL_DEPLACEE );					--| RECOPIER LA REGION VISIBLE A DEFILER
  OFFSET_RGN ( RGN_HDL_DEPLACEE, (H=>-DH, V=>-DV) );						--| DECALER CETTE RECOPIE EN SENS OPPOSE DU SCROL
  RGN_HDL_A_COPIER := NEW_RGN;
  SECT_RGN ( RGN_HDL_A_GLISSER, RGN_HDL_DEPLACEE, RGN_HDL_A_COPIER );					--| RETIRER DE LA REGION SCROLEE, LA PARTIE QUI SERA INVISIBLE
  if EMPTY_RGN ( RGN_HDL_A_COPIER ) then						--| SI LA REGION A DEPLACER EST NON VIDE
    OFFSET_RGN ( RGN_HDL_A_COPIER, -HG );						--| METTRE LA REGION EN COORDONNEES GLOBALES
    UNPROTECTED_MOVE_RGN_HDL ( RGN_HDL_A_COPIER, DH, DV );						--| DEPLACER LE CONTENU DE LA REGION REDUITE A SA NOUVELLE POSITION
    OFFSET_RGN ( RGN_HDL_DEPLACEE, (H=>2*DH, V=>2*DV) );						--| REDECALER CETTE REGION EN AVANT DU DEFILE
    DIFF_RGN   ( RGN_HDL_A_GLISSER, RGN_HDL_DEPLACEE, RGN_MAJ );					--| RETIRER DE LA REGION INITIALE, CELLE RESTANTE APRES SCROL
  else COPY_RGN ( RGN_HDL_A_GLISSER, RGN_MAJ);						--| SI LA REGION A BIT COPIER EST VIDE, LA MISE A JOUR CONCERNE LA REGION DEPLACEE
  end if;
  DISPOSE_RGN ( RGN_HDL_A_COPIER );
<<EFFACEETLIBERE>>
  UNPROTECTED_FILL_RGN ( RGN_MAJ, PORT.BK_PAT );						--| ERASE CETTE REGION DECOUVERTE
  DISPOSE_RGN ( RGN_HDL_A_GLISSER ); DISPOSE_RGN ( RGN_HDL_DEPLACEE );					--| LIBERER LES REGIONS
<<FINMONTRECURSEUR>>
  SHOW_CURSOR;
end SCROLL_RECT;

--______________________________________________________________________________________________________________________

	procedure				COPY_BITS			( SRC_BITS :BIT_MAP;
								  DST_BITS :in out BIT_MAP;
								  SRC_RECT, DST_RECT :RECT;
								  MODE :TRANSFER_MODE; MASK :RGN_HDL ) is
begin
  STD_PROCS.STD_BITS ( SRC_BITS, DST_BITS, SRC_RECT, DST_RECT, MODE, MASK );

end	COPY_BITS;


--|#################################################################################################
--|	PROCEDURE COPY_MASK
procedure COPY_MASK ( SRC_BITS, MSK_BITS :BIT_MAP; DST_BITS :in out BIT_MAP; SRC_RECT, MSK_RECT, DST_RECT :RECT ) is
  PORT	: GRAF_REC	renames GET_PORT.all.all.O;
  RGV	: RGN_HDL	renames PORT.VIS_RGN;
  RGD	: RGN_HDL	renames PORT.CLIP_RGN;
  SRCHEI	: SHORT	:= SRC_RECT.BOT_RIGHT.V - SRC_RECT.TOP_LEFT.V;
  DSTHEI	: SHORT	:= DST_RECT.BOT_RIGHT.V - DST_RECT.TOP_LEFT.V;
  SRCWID	: SHORT	:= SRC_RECT.BOT_RIGHT.H - SRC_RECT.TOP_LEFT.H;
  DSTWID	: SHORT	:= DST_RECT.BOT_RIGHT.H - DST_RECT.TOP_LEFT.H;
  CHANGEECHELLE	: BOOLEAN	:= (SRCHEI /= DSTHEI) or (SRCWID /= DSTWID);
  HG_DST	: POINT;
  HG_SRC	: POINT;
  DVDH_SRC	: POINT;
  DVDH_DST	: POINT;
  INTERRECTD	: RECT;
  INTERRGN_HDL	: RGN_HDL;
  SRCSCALEDDST	: RECT;
  INTERRECTS	: RECT;
  TRSFHEI, TRSFWID	: SHORT;

  procedure SCALE_RECT_INTER_D (R :RECT ) is
  begin null;
  end;

begin
--|	CALCULER L'INTERSECTION DESTINATION
  declare
    RECTDST_BITS	: RECT	:= PORT.PORT_BITS.BOUNDS;
  begin
    HG_DST := PORT.PORT_BITS.BOUNDS.TOP_LEFT;
    if DST_BITS.BASE_ADDR /= NULL_ADDRESS then						--| SI LA DESTINATION N'EST PAS L'ECRAN, NE PAS TENIR COMPTE DES PORT_RECT, VIS_RGN ET CLIP_RGN
      INTERRECTD := N_RECT_INTERSECT ( (DST_RECT, RECTDST_BITS) );					--| RECTANGLE DETINATION ET CADRE IMAGE DESTINATION
    else
      INTERRECTD:= N_RECT_INTERSECT (
		( DST_RECT,						--| RECTANGLE DESTINATION
		  RECTDST_BITS,						--| CADRE IMAGE DESTINATION
		  RGV.all.all.E,						--| RECTANGLE DE VISIBILITE
		  RGD.all.all.E,						--| RECTANGLE DE DECOUPE
		  PORT.PORT_RECT	)					--| RECTANGLE DU PORT
		);
    end if;
  end;
  if EMPTY_RECT ( INTERRECTD ) then							--| L'INTERSECTION DESTINATION EST VIDE, IL N'Y A RIEN A TRACER
    return;
  end if;

  if RGV.all.all.T'LENGTH /= 0 or RGD.all.all.T'LENGTH /= 0 then					--| LA DECOUPE OU LA VISIBILITE EST GENERALE
    RECT_RGN ( INTERRGN_HDL, INTERRECTD );						--| FABRIQUER UNE REGION POUR LE RECTANGLE INTERSECTION

    if RGV.all.all.T'LENGTH /= 0 then							--| SI VISIBILITE GENERALE
      SECT_RGN ( INTERRGN_HDL, PORT.VIS_RGN, INTERRGN_HDL );					--| CALCULER L'INTERSECTION
    end if;

    if RGD.all.all.T'LENGTH /= 0 then							--| SI DECOUPE GENERALE
      SECT_RGN ( INTERRGN_HDL, PORT.CLIP_RGN, INTERRGN_HDL );					--| CALCULER L'INTERSECTION
    end if;

    if INTERRGN_HDL.all.all.T'LENGTH = 0 then						--| SI LE RESULTAT EST UN RECTANGLE
      INTERRECTD := INTERRGN_HDL.all.all.E;						--| REMPLACER LE RECTANGLE INTERSECTION
      DISPOSE_RGN ( INTERRGN_HDL );							--| LIBERER LA REGION INTERSECTION
    end if;
  end if;
--|	CALCULER LE RECTANGLE INTERSECTION DESTINATION REPORTE SUR LA SOURCE
  SRCSCALEDDST := INTERRECTD;							--| INITIALISER A INTERRECTD LE RECTANGLE REPORTE SUR LA SOURCE (EVENTUELLEMENT MIS A L'ECHELLE)
  if CHANGEECHELLE then
    SCALE_RECT_INTER_D ( SRCSCALEDDST );						--| S'IL Y A EFFECTIVEMENT CHANGEMENT D'ECHELLE
  else								--| IL N'Y A PAS DE FACTEUR D'ECHELLE ENTRE SOURCE ET DESTINATION
    DVDH_SRC := SRC_RECT.TOP_LEFT - DST_RECT.TOP_LEFT;						--| DECALAGES DE REPORT SUR LA SOURCE
    OFFSET_RECT ( SRCSCALEDDST, DVDH_SRC );
  end if;
--|	CALCULER L'INTERSECTION SOURCE
  declare
    RECTSRC_BITS	: RECT	:= SRC_BITS.BOUNDS;
  begin
    HG_SRC := SRC_BITS.BOUNDS.TOP_LEFT;
    INTERRECTS := N_RECT_INTERSECT (
		( SRC_RECT,						--| RECTANGLE SOURCE
		  RECTSRC_BITS,						--| CADRE IMAGE SOURCE
		  MSK_RECT,						--| RECTANGLE MASQUE
		  MSK_BITS.BOUNDS,						--| CADRE IMAGE MASQUE
		  SRCSCALEDDST	)					--| RECTANGLE DETINATION RAMENE A L'ECHELLE SUR LA SOURCE
		);
  end;
  if EMPTY_RECT ( INTERRECTS ) then							--| L'INTERSECTION EST VIDE, IL N'Y A RIEN A TRACER
    return; 
  end if;

  if CHANGEECHELLE then							--| S'IL Y A EFFECTIVEMENT CHANGEMENT D'ECHELLE
    goto SCALING;
  end if;

  DVDH_SRC := INTERRECTS.TOP_LEFT - HG_SRC;
  DVDH_DST := INTERRECTD.TOP_LEFT - HG_DST;
  declare
    LHSRC	: SHORT	:= INTERRECTS.BOT_RIGHT.H - INTERRECTS.TOP_LEFT.H;
    LVSRC	: SHORT	:= INTERRECTS.BOT_RIGHT.V - INTERRECTS.TOP_LEFT.V;
    LHDST	: SHORT	:= INTERRECTD.BOT_RIGHT.H - INTERRECTD.TOP_LEFT.H;
    LVDST	: SHORT	:= INTERRECTD.BOT_RIGHT.V - INTERRECTD.TOP_LEFT.V;
  begin
    TRSFHEI:= LVSRC; 
    if LVDST < TRSFHEI then TRSFHEI:= LVDST; end if;
    TRSFWID:= LHSRC; 
    if LHDST < TRSFWID then TRSFWID:= LHDST; end if;
  end;
  if (TRSFHEI <= 0) or (TRSFWID <= 0) then 
    return;
  end if;

  if DST_BITS.BASE_ADDR = NULL_ADDRESS then						--| DESTINATION ECRAN
    if SRC_BITS.BASE_ADDR = NULL_ADDRESS then						--| SOURCE ECRAN
      HIDE_CURSOR;
      VIDEO_DRVR.TRANSFER_LINES ( DVDH_SRC, DVDH_DST, TRSFHEI, TRSFWID, SRC_COPY);
      SHOW_CURSOR ;
    else								--| SOURCE MEMOIRE
      if EMPTY_RGN ( INTERRGN_HDL ) then						--| PAS DE REGION GENERALE D'INTERSECTION
        HIDE_CURSOR;
        VIDEO_DRVR.WRITE_MASKED_LINES ( SRC_BITS, DVDH_SRC, DVDH_DST, TRSFHEI, TRSFWID, SRC_COPY, MSK_BITS );
        SHOW_CURSOR;
      else
        TRANSFERT_RGN_MASQUE_NON_PROTEGE ( INTERRGN_HDL, PAT_BLACK, SRC_BITS, MSK_BITS, SRC_RECT, DST_RECT ); 			--| UTILITE DU PAT ? INUTILE SI SRC_BITS NON NULL (C EST L UN OU L AUTRE)
        DISPOSE_RGN ( INTERRGN_HDL );
      end if;
    end if;

  else								--| DESTINATION MEMOIRE
    if SRC_BITS.BASE_ADDR = NULL_ADDRESS then						--| A PARTIR DE L'ECRAN
      HIDE_CURSOR;
      VIDEO_DRVR.READ_LINES ( DST_BITS, DVDH_SRC, DVDH_DST, TRSFHEI, TRSFWID );
      SHOW_CURSOR;
    else								--| A PARTIR DE LA MEMOIRE
      for I in 1..TRSFHEI loop
--  COPIERDESUS( ASRC, ADST, TRSFWID );
        DVDH_SRC.V := DVDH_SRC.V + 1;
        DVDH_DST.V := DVDH_DST.V + 1;
      end loop;
    end if;
  end if;

  return;

<<SCALING>> null;
end;


--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
--|	PICTURES
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

--|#################################################################################################
--|	FUNCTION OPENPICTURE
 -- FUNCTION OPENPICTURE (PICFRAME: RECT)	RETURN HPICTURE IS
-- BEGIN 
-- RETURN NULL; END;
--|#################################################################################################
--|	PROCEDURE PICCOMMENT
 -- PROCEDURE PICCOMMENT (KIND, DATASIZE: LONG; DATAHANDLE: HANDLE) IS
-- BEGIN NULL; END;
--|#################################################################################################
--| X)	PROCEDURE CLOSEPICTURE
 -- PROCEDURE CLOSEPICTURE IS
-- BEGIN NULL; END;
--|#################################################################################################
--|	PROCEDURE DRAWPICTURE
 -- PROCEDURE DRAWPICTURE (MYPICTURE: HPICTURE; DST_RECT: RECT) IS
-- BEGIN NULL; END;
--|#################################################################################################
--|	PROCEDURE KILLPICTURE
 -- PROCEDURE KILLPICTURE (MYPICTURE: HPICTURE) IS
-- BEGIN NULL; END;
--|#################################################################################################

--|#################################################################################################
--|	PROCEDURE METTREICONEAUDEMARRAGE
-- PROCEDURE METTREICONEAUDEMARRAGE (L_ICONE: ICONE; LEMASQUE: MSKICONE; TOP_LEFTABSOLU: POINT) IS
-- BEGIN
-- VIDEODRIVER.E.WRITE_MASKED_LINES( (COLOREE, 31,31, (0,0), L_ICONE.O.D), (0,0), TOP_LEFTABSOLU, COTEICONE, COTEICONE, SRCCOPY, LEMASQUE);
-- END;
--|#################################################################################################
--|	PROCEDURE EFFACEZONEICONEAUDEMARRAGE
 -- PROCEDURE EFFACEZONEICONEAUDEMARRAGE (TOP_LEFTABSOLU: POINT; M: MOTIF ) IS	--| DE MEME
-- BEGIN VIDEODRIVER.E.WRITE_PAT_LINES( M.ALL.ALL, TOP_LEFTABSOLU, COTEICONE, COTEICONE, SRCCOPY ); END;
-- 
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
--|	CALCULATIONS WITH POLYGONS
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

--|#################################################################################################
--|	FUNCTION OPEN_POLY
function OPEN_POLY return POLY_HDL is									--| LOT 6D : C'ETAIT UN BOUCHON (NULL). UN POLYGONE SANS POINT,
  PORT			  : GRAF_REC		  renames GET_PORT.all.all.O;				--| ENREGISTRE PAR LES LIGNES ; LA PLUME EST CACHEE
  P			  : POLY_HDL		  := POLYGONS.NEW_HANDLE( 0 );
begin 
  P.all.all.E := ( ( 0, 0 ), ( 0, 0 ) );
  PORT.POLY_SAVE := P;
  HIDE_PEN;
  return P;
end;
--|#################################################################################################
--|	PROCEDURE CLOSE_POLY
procedure CLOSE_POLY is										--| LOT 6D : C'ETAIT UN BOUCHON. FIN DE L'ENREGISTREMENT, LE CADRE
  PORT			  : GRAF_REC		  renames GET_PORT.all.all.O;				--| (polyBBox) EST CALCULE, LA PLUME REVIENT
  P			  : POLY_HDL;
begin
  if POLYGONS."="( PORT.POLY_SAVE, null ) then return; end if;
  P := PORT.POLY_SAVE; PORT.POLY_SAVE := null;
  SHOW_PEN;
  P.all.all.E := CADRE_DU_POLYGONE( P );
end;
--|#################################################################################################
--|	PROCEDURE KILL_POLY
procedure KILL_POLY ( POLY :in out POLY_HDL ) is								--| LOT 6D : C'ETAIT UN BOUCHON. LE POLYGONE EST LIBERE ; S'IL
  PORT			  : GRAF_REC		  renames GET_PORT.all.all.O;				--| ETAIT EN CONSTRUCTION, L'ENREGISTREMENT S'ARRETE ET LA PLUME
begin												--| REVIENT
  if POLYGONS."="( POLY, null ) then return; end if;
  if POLYGONS."="( PORT.POLY_SAVE, POLY ) then PORT.POLY_SAVE := null; SHOW_PEN; end if;
  POLYGONS.DISPOS_HANDLE( POLY );
  POLY := null;
end;
--|#################################################################################################
--| X)	PROCEDURE OFFSET_POLY
procedure OFFSET_POLY ( POLY :in out POLY_HDL ; DH, DV :SHORT ) is						--| LOT 6D : C'ETAIT UN BOUCHON. LES POINTS ET LE CADRE
begin
  if POLYGONS."="( POLY, null ) then return; end if;
  declare
    O			  : POLYGONS.OBJET		  renames POLY.all.all;
  begin
    for K in O.T'RANGE loop
      O.T( K ).H := O.T( K ).H + DH; O.T( K ).V := O.T( K ).V + DV;
    end loop;
    OFFSET_RECT( O.E, ( V => DV, H => DH ) );
  end;
end;
--|#################################################################################################

--|#################################################################################################
--|	GRAPHIC OPERATIONS ON POLYGONS
--|#################################################################################################

--|#################################################################################################
--|	PROCEDURE FRAME_POLY
procedure FRAME_POLY ( POLY : POLY_HDL ) is
begin 
  STD_PROCS.STD_POLY( VFRAME, POLY ); 
end;
--|#################################################################################################
--|	PROCEDURE PAINT_POLY
procedure PAINT_POLY ( POLY : POLY_HDL ) is
begin 
  STD_PROCS.STD_POLY( VPAINT, POLY ); 
end;
--|#################################################################################################
--|	PROCEDURE ERASE_POLY
procedure ERASE_POLY ( POLY : POLY_HDL ) is
begin 
  STD_PROCS.STD_POLY( VERASE, POLY ); 
end;
--|#################################################################################################
--|	PROCEDURE INVERT
procedure INVERT_POLY ( POLY : POLY_HDL ) is
begin 
  STD_PROCS.STD_POLY( VINVERT, POLY ); 
end;
--|#################################################################################################
--|	PROCEDURE FILL
procedure FILL_POLY ( POLY : POLY_HDL; PAT : PATTERN ) is
  PORT			  : GRAF_REC		  renames GET_PORT.all.all.O;				--| LOT 6D : C'ETAIT UNE COPIE DU PORT : LE MOTIF N'Y ALLAIT PAS
begin
  PORT.FILL_PAT := PAT;
  STD_PROCS.STD_POLY( VFILL, POLY ); 
end;
--|#################################################################################################

--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
--|	CALCULATIONS WITH POINTS
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

--|#################################################################################################
--|	FUNCTION "+"
function "+" ( A, B : POINT ) return POINT is
begin 
  return ( H=> A.H + B.H , V=> A.V + B.V );
end;
--|#################################################################################################
--|	FUNCTION "-"
function "-" ( A, B :POINT ) return POINT is
begin 
  return ( H=> A.H - B.H , V=> A.V - B.V );
end;
--|#################################################################################################
--|	FUNCTION "-"
function "-" ( A :POINT ) return POINT is
begin 
  return ( H=> -A.H  , V=> -A.V );
end;
--|#################################################################################################
--|	FUNCTION "="
function "=" ( A, B :POINT ) return BOOLEAN is
begin 
  return (A.H = B.H) and (A.V = B.V);
end;
--|#################################################################################################
--|	FUNCTION LOCAL_TO_GLOBAL
function LOCAL_TO_GLOBAL ( PT :POINT ) return POINT is
begin
  return PT - GET_PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT;
end;
--|#################################################################################################
--|	FUNCTION GLOBAL_TO_LOCAL
function GLOBAL_TO_LOCAL ( PT :POINT ) return POINT is
begin
  return PT + GET_PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT;
end;
--|#################################################################################################


--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
--|	MISCELLANEOUS ROUTINES
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

--|#################################################################################################
--|	FUNCTION RANDOM
function RANDOM return SHORT is									--| LOT 6D : C'ETAIT UN BOUCHON (0). LA GRAINE DU PROGRAMME (randSeed,
  G			  : constant APROG_TASK_GLOBS	  := GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) );		--| 1 AU DEPART) DEVIENT GRAINE * 16 807 MODULO 2**31 - 1
  S			  : LONG_LONG;								--| (LEHMER) ; LE RESULTAT EST SON MOT BAS, SIGNE, -32 768 DONNANT
  BAS			  : LONG_LONG;								--| 0 : DE -32 767 A 32 767 (INSIDE MACINTOSH)
begin 
  S := ( LONG_LONG( G.all.RAND_SEED ) * 16_807 ) mod 2_147_483_647;
  G.all.RAND_SEED := LONG( S );
  BAS := S mod 65_536;
  if BAS >= 32_768 then BAS := BAS - 65_536; end if;
  if BAS = -32_768 then return 0; end if;
  return SHORT( BAS );
end;
--|#################################################################################################
--|	FUNCTION GET_PIXEL
function GET_PIXEL ( H, V :SHORT ) return BOOLEAN is							--| LOT 6C : VRAI SI LE PIXEL (H, V) DU PLAN DU PORT COURANT EST
  PB			  : constant BIT_MAP	  := GET_PORT.all.all.O.PORT_BITS;			--| NOIR (COORDONNEES LOCALES ; FAUX HORS DU PLAN). C'ETAIT
begin												--| TOUJOURS FAUX
  if not PT_IN_RECT( ( H => H, V => V ), PB.BOUNDS ) then return FALSE; end if;
  if PB.BASE_ADDR = SCREEN_BITMAP.BASE_ADDR then								--| L'ECRAN : LU PAR LE PILOTE DANS UN PLAN D'UN PIXEL
    declare
      PIXEL		  : BITS_PLANE( 0 .. 0, 0 .. 0 );
      UN_PIXEL		  : constant BIT_MAP	  := ( PIXEL'ADDRESS, 1, ( ( 0, 0 ), ( 1, 1 ) ) );
    begin
      VIDEO_DRVR.READ_LINES( UN_PIXEL, ( H => H, V => V ) - PB.BOUNDS.TOP_LEFT, ( 0, 0 ), 1, 1 );
      return PIXEL( 0, 0 );
    end;
  end if;
  declare												--| UN PLAN EN MEMOIRE
    type PLAN		  is new BITS_PLANE( PB.BOUNDS.TOP_LEFT.V .. PB.BOUNDS.BOT_RIGHT.V - 1,
                                                   PB.BOUNDS.TOP_LEFT.H .. PB.BOUNDS.BOT_RIGHT.H - 1 );
    BITS			  : PLAN;			  for BITS use at PB.BASE_ADDR;
  begin
    return BITS( V, H );
  end;
end;
--|#################################################################################################
--|	PROCEDURE STUFFHEX
procedure STUFF_HEX ( THING_PTR : PTR; S : STRING ) is							--| LOT 6D : C'ETAIT UN BOUCHON. LES PAIRES DE CHIFFRES
  N			  : constant NATURAL	  := S'LENGTH / 2;					--| HEXADECIMAUX DE S, OCTET PAR OCTET, A L'ADRESSE DONNEE (UN
  function CHIFFRE ( C :CHARACTER ) return NATURAL is							--| DERNIER CHIFFRE SEUL EST IGNORE). UN CARACTERE QUI N'EST PAS
  begin												--| UN CHIFFRE HEXADECIMAL LEVE CONSTRAINT_ERROR, AVANT TOUTE
    case C is											--| ECRITURE
      when '0' .. '9' => return CHARACTER'POS( C ) - CHARACTER'POS( '0' );
      when 'A' .. 'F' => return CHARACTER'POS( C ) - CHARACTER'POS( 'A' ) + 10;
      when 'a' .. 'f' => return CHARACTER'POS( C ) - CHARACTER'POS( 'a' ) + 10;
      when others	  => raise CONSTRAINT_ERROR;
    end case;
  end CHIFFRE;
begin
  if N = 0 then return; end if;
  declare
    VALEURS		  : UBYTE_ARRAY( 0 .. N - 1 );
  begin
    for K in VALEURS'RANGE loop
      VALEURS( K ) := UBYTE( 16 * CHIFFRE( S( S'FIRST + 2 * K ) ) + CHIFFRE( S( S'FIRST + 2 * K + 1 ) ) );
    end loop;
    declare
      DEST		  : UBYTE_ARRAY( 0 .. N - 1 );
      for DEST use at THING_PTR;
    begin
      DEST := VALEURS;
    end;
  end;
end;
--|#################################################################################################
--| FUNCTION PLANCHER
function PLANCHER ( A, B :LONG_LONG ) return LONG_LONG is							--| LOT 6D : LA PARTIE ENTIERE (PAR DEFAUT) DE A / B, B NON NUL
  Q			  : LONG_LONG		  := A / B;
begin
  if A rem B /= 0 and ( ( A < 0 ) /= ( B < 0 ) ) then Q := Q - 1; end if;
  return Q;
end;
--|#################################################################################################
--| FUNCTION PROPORTION
function PROPORTION ( X, S1, S2, D1, D2 :SHORT ) return SHORT is						--| LOT 6D : X, DE [S1, S2], REPORTE SUR [D1, D2] :
  DS			  : constant LONG_LONG	  := LONG_LONG( S2 ) - LONG_LONG( S1 );			--| D1 + PLANCHER( (X - S1) (D2 - D1) / (S2 - S1) ). UNE SOURCE
  DD			  : constant LONG_LONG	  := LONG_LONG( D2 ) - LONG_LONG( D1 );			--| SANS LARGEUR NE DONNE QU'UNE TRANSLATION
  DX			  : constant LONG_LONG	  := LONG_LONG( X ) - LONG_LONG( S1 );
begin
  if DS = 0 then return SHORT( LONG_LONG( D1 ) + DX ); end if;
  return SHORT( LONG_LONG( D1 ) + PLANCHER( DX * DD, DS ) );
end;
--|#################################################################################################
--|	PROCEDURE SCALEPT
procedure SCALE_PT ( PT :in out POINT; SRC_RECT, DST_RECT : RECT ) is						--| LOT 6D : C'ETAIT UN BOUCHON. LA LARGEUR ET LA HAUTEUR PT
  function ECHELLE ( X, S1, S2, D1, D2 :SHORT ) return SHORT is						--| MULTIPLIEES PAR LES RAPPORTS DES LARGEURS ET DES HAUTEURS
    DS			  : constant LONG_LONG	  := LONG_LONG( S2 ) - LONG_LONG( S1 );			--| (PARTIE ENTIERE), AU MOINS (1, 1) (INSIDE MACINTOSH) ; UNE
    R			  : LONG_LONG		  := LONG_LONG( X );				--| SOURCE SANS LARGEUR NE CHANGE PAS LA LARGEUR
  begin
    if DS /= 0 then R := PLANCHER( LONG_LONG( X ) * ( LONG_LONG( D2 ) - LONG_LONG( D1 ) ), DS ); end if;
    if R < 1 then R := 1; end if;
    return SHORT( R );
  end ECHELLE;
begin
  PT.H := ECHELLE( PT.H, SRC_RECT.TOP_LEFT.H, SRC_RECT.BOT_RIGHT.H, DST_RECT.TOP_LEFT.H, DST_RECT.BOT_RIGHT.H );
  PT.V := ECHELLE( PT.V, SRC_RECT.TOP_LEFT.V, SRC_RECT.BOT_RIGHT.V, DST_RECT.TOP_LEFT.V, DST_RECT.BOT_RIGHT.V );
end;
--|#################################################################################################
--|	PROCEDURE MAP_PT
procedure MAP_PT ( PT :in out POINT; SRC_RECT, DST_RECT : RECT ) is						--| LOT 6D : C'ETAIT UN BOUCHON. LE POINT, DE LA SOURCE REPORTE
begin												--| SUR LA DESTINATION (PROPORTION)
  PT.H := PROPORTION( PT.H, SRC_RECT.TOP_LEFT.H, SRC_RECT.BOT_RIGHT.H, DST_RECT.TOP_LEFT.H, DST_RECT.BOT_RIGHT.H );
  PT.V := PROPORTION( PT.V, SRC_RECT.TOP_LEFT.V, SRC_RECT.BOT_RIGHT.V, DST_RECT.TOP_LEFT.V, DST_RECT.BOT_RIGHT.V );
end;
--|#################################################################################################
--|	PROCEDURE MAP_RECT
procedure MAP_RECT ( R :in out RECT; SRC_RECT, DST_RECT : RECT) is						--| LOT 6D : C'ETAIT UN BOUCHON. SES DEUX COINS
begin
  MAP_PT( R.TOP_LEFT, SRC_RECT, DST_RECT );
  MAP_PT( R.BOT_RIGHT, SRC_RECT, DST_RECT );
end;
--|#################################################################################################
--|	PROCEDURE MAP_RGN
procedure MAP_RGN ( RGN :in out RGN_HDL; SRC_RECT, DST_RECT : RECT ) is					--| LOT 6D : C'ETAIT UN BOUCHON. CHAQUE POINT D'INVERSION REPORTE
  C			  : COLLECTEUR;								--| (INSIDE MACINTOSH : MAP_PT SUR TOUS LES POINTS DE LA REGION),
  E			  : RECT;									--| PUIS LA REGION REFAITE : DES POINTS CONFONDUS S'ANNULENT
  Q			  : POINT;
begin
  if RGNS."="( RGN, null ) or else EMPTY_RGN( RGN ) then return; end if;
  if RGN.all.all.T'LENGTH = 0 then									--| UN RECTANGLE (SANS DONNEES) : SES COINS REPORTES, REMIS A
    E := RGN.all.all.E; MAP_RECT( E, SRC_RECT, DST_RECT );							--| L'ENDROIT (UNE DESTINATION RETOURNEE EST UN MIROIR)
    if E.TOP_LEFT.H > E.BOT_RIGHT.H then Q.H := E.TOP_LEFT.H; E.TOP_LEFT.H := E.BOT_RIGHT.H; E.BOT_RIGHT.H := Q.H; end if;
    if E.TOP_LEFT.V > E.BOT_RIGHT.V then Q.V := E.TOP_LEFT.V; E.TOP_LEFT.V := E.BOT_RIGHT.V; E.BOT_RIGHT.V := Q.V; end if;
    RECT_RGN( RGN, E );
    return;
  end if;
  DEVELOPPE_EN_POINTS( RGN, C );
  for K in C.all.all.T'FIRST .. C.all.all.E loop
    Q := DECOMPOSE( C.all.all.T( K ) ); MAP_PT( Q, SRC_RECT, DST_RECT ); C.all.all.T( K ) := COMPOSE( Q );
  end loop;
  REGION_DU_COLLECTEUR( C, RGN );
end;
--|#################################################################################################
--|	PROCEDURE MAP_POLY
procedure MAP_POLY ( POLY :in out POLY_HDL; SRC_RECT, DST_RECT : RECT ) is					--| LOT 6D : C'ETAIT UN BOUCHON. CHAQUE POINT ET LE CADRE
  Q			  : POINT;
begin
  if POLYGONS."="( POLY, null ) then return; end if;
  for K in POLY.all.all.T'RANGE loop
    Q := POLY.all.all.T( K ); MAP_PT( Q, SRC_RECT, DST_RECT ); POLY.all.all.T( K ) := Q;
  end loop;
  MAP_RECT( POLY.all.all.E, SRC_RECT, DST_RECT );
end;
--|#################################################################################################

--  package body VIDEO_DRVR is separate;

begin
  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_DRAW ) := DRAW_TOC'ADDRESS;			--| PORTER L'ADRESSE DE TOC DRAW DANS LA TABLE DES TOCS DU SYSTEME
  end if;				
--|-------------------------------------------------------------------------------------------------
end IMPL;
