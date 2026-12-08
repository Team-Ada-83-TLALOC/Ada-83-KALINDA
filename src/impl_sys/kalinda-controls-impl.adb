--	Vincent MORIN		Universite de Bretagne Occidentale		2018-2025	Licence CC BY-SA 4.0
--	1	2	3	4	5	6	7	8	9	10	11	12


with UNCHECKED_CONVERSION;
with DISPATCH, KALINDA, GLOBALES;

separate( KALINDA.CONTROLS )

--======================================================================================================================

		package body			IMPL

--======================================================================================================================
is

  use SYSTEM, TYPES, MEMORY, DRAW, TOOL_UTILS, WINDOWS;


		-- INITIALIZATION AND ALLOCATION

  function  NEW_CONTROL		( THE_WINDOW :WINDOW; BOUNDS_RECT :RECT; TITLE :STRING; PROC_ID :VARIANT;	--| (0)
 				  VISIBLE :BOOLEAN := TRUE;
 				  VALUE :SHORT := 0; MIN :SHORT := 0; MAX :SHORT:= 1;
 				  REF_CON :MEMORY.HDL := null )			return CONTROL;
  function  GET_NEW_CONTROL		( CONTROL_ID :SHORT; THE_WINDOW :WINDOW )		return CONTROL;	--| (1)
  procedure DISPOSE_CONTROL		( THE_CONTROL :in out CONTROL );					--| (2)
  procedure KILL_CONTROLS		( OF_WINDOW :WINDOW );						--| (3)

		-- CONTROL DISPLAY

  procedure SET_C_TITLE		( THE_CONTROL :CONTROL; TITLE :STRING );				--| (4)
  procedure GET_C_TITLE		( THE_CONTROL :CONTROL; TITLE :in out STR255 );				--| (5)
  procedure HIDE_CONTROL		( THE_CONTROL :CONTROL );						--| (6)
  procedure SHOW_CONTROL		( THE_CONTROL :CONTROL );						--| (7)
  procedure DRAW_CONTROLS		( OF_WINDOW :WINDOW );						--| (8)
  procedure HILITE_CONTROL		( THE_CONTROL :CONTROL; PART :CONTROL_PART:= WHOLE );			--| (9)

		-- MOUSE LOCATION

  procedure FIND_CONTROL		( LOCAL_POINT :POINT; THE_WINDOW :WINDOW;				--| (10)
 				  WHICH_CONTROL :out CONTROL; PART :out CONTROL_PART );
  function  TRACK_CONTROL		( THE_CONTROL :CONTROL; START_PT : POINT;				--| (11)
 				  ACTION_PROC :ADDRESS:= NULL_ADDRESS )			return CONTROL_PART;
  function  TEST_CONTROL		( THE_CONTROL :CONTROL; LOCAL_POINT :POINT)		return CONTROL_PART;--| (12)

		-- CONTROL MOVEMENT AND SIZING

  procedure MOVE_CONTROL		( THE_CONTROL :CONTROL; NEW_TOP_LEFT :POINT );				--| (13)
  procedure DRAG_CONTROL		( THE_CONTROL :CONTROL; START_PT :POINT;				--| (14)
				  LIMIT_RECT, SLOP_RECT :RECT; AXE :CONSTRAINT );
  procedure SIZE_CONTROL		( THE_CONTROL :CONTROL; WIDTH, HEIGHT :SHORT );				--| (15)

-- CONTROL SETTING AND RANGE

  procedure SET_CTL_VALUE		( OF_CONTROL :CONTROL; TO :SHORT );					--| (16)
  function  GET_CTL_VALUE		( OF_CONTROL :CONTROL )			return SHORT;		--| (17)
  procedure SET_CTL_MIN		( OF_CONTROL :CONTROL; TO :SHORT );					--| (18)
  function  GET_CTL_MIN		( OF_CONTROL :CONTROL )			return SHORT;		--| (19)
  procedure SET_CTL_MAX		( OF_CONTROL :CONTROL; TO :SHORT );					--| (20)
  function  GET_CTL_MAX		( OF_CONTROL :CONTROL )			return SHORT;		--| (21)

-- MISCELLANEOUS ROUTINES

  procedure SET_C_REF_CON		( THE_CONTROL :CONTROL; DATA :MEMORY.HDL );				--| (22)
  function  GET_C_REF_CON		( THE_CONTROL :CONTROL )			return MEMORY.HDL;		--| (23)
  procedure SET_CTL_ACTION		( THE_CONTROL :CONTROL; ACTION_PROC :ADDRESS );				--| (24)
  function  GET_CTL_ACTION		( THE_CONTROL :CONTROL )			return ADDRESS;		--| (25)
--  procedure SET_CONTROL_LIST_OF	( THE_WINDOW :WINDOW; TO :CONTROL );					--| (26)
--  function  CONTROL_LIST_OF		( THE_WINDOW :WINDOW )			return CONTROL;		--| (27)
  function  NEXT_OF			( THE_CONTROL :CONTROL )			return CONTROL;		--| (26)


  CONTROLS_TOC		:constant DISPATCH.TOC ( 0..26 ) := (				--| TABLE DE SAUT
				-- 0  A  7
			NEW_CONTROL'ADDRESS,	GET_NEW_CONTROL'ADDRESS,
			DISPOSE_CONTROL'ADDRESS,	KILL_CONTROLS'ADDRESS,
			SET_C_TITLE'ADDRESS,	GET_C_TITLE'ADDRESS,
			HIDE_CONTROL'ADDRESS,	SHOW_CONTROL'ADDRESS,
				-- 8  A  15
			DRAW_CONTROLS'ADDRESS,	HILITE_CONTROL'ADDRESS,
			FIND_CONTROL'ADDRESS,	TRACK_CONTROL'ADDRESS,
			TEST_CONTROL'ADDRESS,	MOVE_CONTROL'ADDRESS,
			DRAG_CONTROL'ADDRESS,	SIZE_CONTROL'ADDRESS,
				-- 16  A  23
			SET_CTL_VALUE'ADDRESS,	GET_CTL_VALUE'ADDRESS,
			SET_CTL_MIN'ADDRESS,	GET_CTL_MIN'ADDRESS,
			SET_CTL_MAX'ADDRESS,	GET_CTL_MAX'ADDRESS,
			SET_C_REF_CON'ADDRESS,	GET_C_REF_CON'ADDRESS,
				-- 24  A  28
			SET_CTL_ACTION'ADDRESS,	GET_CTL_ACTION'ADDRESS,
--		SET_CONTROL_LIST_OF'ADDRESS,	CONTROL_LIST_OF'ADDRESS,
			CONTROLS.IMPL.NEXT_OF'ADDRESS
			);

  STANDARD_CDEF_HDL	: CDEFS.HDL	:= CDEFS.NEW_HANDLE( 0 );
   
  UP_ARROW_BITS		: BITS_PLANE(0..15, 0..15)	:= (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,N,O,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,N,O,O,O,N,O,O,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,N,O,O,O,O,N),
         (N,O,O,N,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,N,N,N,N,O,O,O,N,N,N,N,O,O,N),
         (N,O,O,O,O,N,O,O,O,N,O,O,O,O,O,N),
         (N,O,O,O,O,N,O,O,O,N,O,O,O,O,O,N),
         (N,O,O,O,O,N,O,O,O,N,O,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N)	);
      
  HILITED_UP_ARROW_BITS	: BITS_PLANE(0..15, 0..15)	:= (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,N,N,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,O,O,O,O,O,N),
         (N,O,O,O,N,N,N,N,N,N,N,O,O,O,O,N),
         (N,O,O,N,N,N,N,N,N,N,N,N,O,O,O,N),
         (N,O,N,N,N,N,N,N,N,N,N,N,N,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,O,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,O,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,O,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N));
      
  DOWN_ARROW_BITS	: BITS_PLANE(0..15, 0..15)	:= (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,O,O,O,O,O,N),
         (N,O,O,O,O,N,O,O,O,N,O,O,O,O,O,N),
         (N,O,O,O,O,N,O,O,O,N,O,O,O,O,O,N),
         (N,O,O,O,O,N,O,O,O,N,O,O,O,O,O,N),
         (N,O,N,N,N,N,O,O,O,N,N,N,N,O,O,N),
         (N,O,O,N,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,N,O,O,O,O,N),
         (N,O,O,O,O,N,O,O,O,N,O,O,O,O,O,N),
         (N,O,O,O,O,O,N,O,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N));
         
  HILITED_DOWN_ARROW_BITS	: BITS_PLANE(0..15, 0..15)	:= (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,O,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,O,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,O,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,O,O,O,O,O,N),
         (N,O,N,N,N,N,N,N,N,N,N,N,N,O,O,N),
         (N,O,O,N,N,N,N,N,N,N,N,N,O,O,O,N),
         (N,O,O,O,N,N,N,N,N,N,N,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,O,O,O,O,O,N),
         (N,O,O,O,O,O,N,N,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N));
      
  LEFT_ARROW_BITS	: BITS_PLANE(0..15, 0..15)	:= (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,N,O,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,N,O,O,N,N,N,N,N,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,N,O,O,N),
         (N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,N,O,O,N),
         (N,O,O,O,O,N,O,O,N,N,N,N,N,O,O,N),
         (N,O,O,O,O,O,N,O,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N));
      
  HILITED_LEFT_ARROW_BITS	: BITS_PLANE(0..15, 0..15)	:= (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,N,N,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,N,N,N,O,O,N),
         (N,O,O,O,N,N,N,N,N,N,N,N,N,O,O,N),
         (N,O,O,N,N,N,N,N,N,N,N,N,N,O,O,N),
         (N,O,O,O,N,N,N,N,N,N,N,N,N,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,N,N,N,O,O,N),
         (N,O,O,O,O,O,N,N,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N));
      
  RIGHT_ARROW_BITS	: BITS_PLANE(0..15, 0..15)	:= (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,N,O,O,O,O,O,N),
         (N,O,O,N,N,N,N,N,O,O,N,O,O,O,O,N),
         (N,O,O,N,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,N),
         (N,O,O,N,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,N,N,N,N,N,O,O,N,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,N,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N));
      
  HILITED_RIGHT_ARROW_BITS	: BITS_PLANE(0..15, 0..15) := (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,N,N,O,O,O,O,O,N),
         (N,O,O,N,N,N,N,N,N,N,N,O,O,O,O,N),
         (N,O,O,N,N,N,N,N,N,N,N,N,O,O,O,N),
         (N,O,O,N,N,N,N,N,N,N,N,N,N,O,O,N),
         (N,O,O,N,N,N,N,N,N,N,N,N,O,O,O,N),
         (N,O,O,N,N,N,N,N,N,N,N,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,N,N,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N));
   
         
  type THUMBCONSTRAINTS	is record
                                LIMIT, SLOP	  : RECT;
                                AXIS		  : WINDOWS.CONSTRAINT;
                              end record;

  use CTRLS;

  COTE_CASE		: constant SHORT	:= 12;							--| COTE DE LA CASE A COCHER ET DU ROND
  RETRAIT_TITRE		: constant SHORT	:= 16;							--| DU BORD GAUCHE AU TITRE D'UNE CASE OU D'UN ROND
  ABANDON			: constant POINT	:= ( H => -32768, V => -32768 );				--| CE QUE REND DRAG_GRAY_RGN HORS DU CADRE SLOP


--|-------------------------------------------------------------------------------------------------
--|       LOT 6O. LA FICHE D'UN CONTROLE EST UN BLOC RELOGEABLE : UNE ALLOCATION (NEW_RGN, GET_CLIP, UNE REGION QUI GRANDIT,
--|       UNE POLICE CHARGEE ...) PEUT LA DEPLACER. AUCUNE ROUTINE NE GARDE DONC UN RENOMMAGE DE LA FICHE A TRAVERS UN APPEL :
--|       CE QUI EST LU L'EST DANS UNE COPIE (K), PRISE AVANT ; CE QUI EST ECRIT L'EST PAR C.all.all.O, APRES.
--|-------------------------------------------------------------------------------------------------

--|-------------------------------------------------------------------------------------------------
--|       GEOMETRIE DE LA BARRE DE DEFILEMENT STANDARD, COMMUNE AU TRACE, AU TEST, AU CALCUL DES REGIONS ET AU TIRAGE DU
--|       CURSEUR. LE CURSEUR EST UN CARRE DE SCROLLER_WIDTH DONT LES TRAITS DE BORD SE CONFONDENT AVEC CEUX DE LA BARRE ET
--|       DES FLECHES.
--|-------------------------------------------------------------------------------------------------

--|       FUNCTION VERTICALE
function VERTICALE ( B :RECT ) return BOOLEAN is
begin
  return B.BOT_RIGHT.V - B.TOP_LEFT.V > B.BOT_RIGHT.H - B.TOP_LEFT.H;
end VERTICALE;
--|-------------------------------------------------------------------------------------------------
--|       FUNCTION LONGUEUR
function LONGUEUR ( B :RECT ) return SHORT is								--| DANS LE SENS DE LA BARRE
begin
  if VERTICALE( B ) then return B.BOT_RIGHT.V - B.TOP_LEFT.V; end if;
  return B.BOT_RIGHT.H - B.TOP_LEFT.H;
end LONGUEUR;
--|-------------------------------------------------------------------------------------------------
--|       FUNCTION COURSE
function COURSE ( B :RECT ) return SHORT is								--| PIXELS DONT LE CURSEUR PEUT SE DEPLACER :
  D : SHORT := LONGUEUR( B ) - 3*SCROLLER_WIDTH + 2;							--| DEUX FLECHES ET LE CURSEUR, QUI PARTAGENT
begin												--| DEUX TRAITS
  if D < 0 then D := 0; end if;
  return D;
end COURSE;
--|-------------------------------------------------------------------------------------------------
--|       FUNCTION POSITION_CURSEUR
function POSITION_CURSEUR ( K :CONTROL_REC ) return SHORT is						--| DECALAGE DU CURSEUR DANS SA COURSE, SELON
  AMPLITUDE : constant LONG := LONG( K.MAX ) - LONG( K.MIN );						--| LA VALEUR
begin
  if AMPLITUDE <= 0 then return 0; end if;								--| PAS DE COURSE UTILE : LE CURSEUR EN TETE
  return SHORT( ( LONG( K.VAL ) - LONG( K.MIN ) ) * LONG( COURSE( K.BOUNDS ) ) / AMPLITUDE );
end POSITION_CURSEUR;
--|-------------------------------------------------------------------------------------------------
--|       FUNCTION VALEUR_EN
function VALEUR_EN ( K :CONTROL_REC; P :SHORT ) return SHORT is						--| VALEUR POUR UN DECALAGE DU CURSEUR (ARRONDI)
  D : constant LONG := LONG( COURSE( K.BOUNDS ) );
begin
  if D = 0 then return K.MIN; end if;
  return SHORT( LONG( K.MIN ) + ( LONG( P ) * ( LONG( K.MAX ) - LONG( K.MIN ) ) + D / 2 ) / D );
end VALEUR_EN;
--|-------------------------------------------------------------------------------------------------
--|       FUNCTION RECT_CURSEUR
function RECT_CURSEUR ( K :CONTROL_REC ) return RECT is							--| LE CURSEUR, EN COORDONNEES LOCALES DU PORT ;
  B : constant RECT := K.BOUNDS;									--| SON TRAIT DE TETE, A LA POSITION 0, EST SUR
  P : SHORT;											--| CELUI DE LA PREMIERE FLECHE
begin
  if VERTICALE( B ) then
    P := B.TOP_LEFT.V + SCROLLER_WIDTH - 1 + POSITION_CURSEUR( K );
    return ( TOP_LEFT => ( H => B.TOP_LEFT.H, V => P ), BOT_RIGHT => ( H => B.BOT_RIGHT.H, V => P + SCROLLER_WIDTH ) );
  end if;
  P := B.TOP_LEFT.H + SCROLLER_WIDTH - 1 + POSITION_CURSEUR( K );
  return ( TOP_LEFT => ( H => P, V => B.TOP_LEFT.V ), BOT_RIGHT => ( H => P + SCROLLER_WIDTH, V => B.BOT_RIGHT.V ) );
end RECT_CURSEUR;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CALL_INIT
procedure CALL_INIT ( C :CONTROL ) is
  OFS	: OFFSETS renames C.all.all.O.DEF_PROC.all.all.E;
  procedure INIT_PROC ( C :CONTROL);
  pragma INTERFACE ( ADA, INIT_PROC );
  for INIT_PROC use at OFFSET_ADDRESS( OFS'ADDRESS, OFS( OP_INIT ) );
begin INIT_PROC ( C ); end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CALL_FINAL
procedure CALL_FINAL ( C :CONTROL ) is
  OFS	: OFFSETS renames C.all.all.O.DEF_PROC.all.all.E;
  procedure FINAL_PROC ( C :CONTROL );
  pragma INTERFACE ( ADA, FINAL_PROC );
  for FINAL_PROC use at OFFSET_ADDRESS( OFS'ADDRESS, OFS( OP_FINAL ) );
begin FINAL_PROC ( C ); end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CALL_DRAW
procedure CALL_DRAW ( C :CONTROL; CP :CONTROL_PART ) is
  OFS	: OFFSETS renames C.all.all.O.DEF_PROC.all.all.E;
  procedure DRAW_PROC ( C :CONTROL; CP :CONTROL_PART );
  pragma INTERFACE ( ADA, DRAW_PROC );
  for DRAW_PROC use at OFFSET_ADDRESS(  OFS'ADDRESS, OFS( OP_DRAW ) );
begin
  if C.all.all.O.VISIBLE then										--| UN CONTROLE CACHE N'EST PAS DESSINE (SET_CTL_VALUE,
    DRAW_PROC ( C, CP );										--| SET_CTL_MAX, HILITE_CONTROL ... SUR UN CONTROLE INVISIBLE)
  end if;
end;
--|-------------------------------------------------------------------------------------------------
--|	FUNCTION CALL_TEST
function CALL_TEST ( C :CONTROL; PT :POINT ) return CONTROL_PART is
  OFS	: OFFSETS renames C.all.all.O.DEF_PROC.all.all.E;
  function TEST_PROC ( C :CONTROL; PT :POINT ) return CONTROL_PART;
  pragma INTERFACE ( ADA, TEST_PROC );
  for TEST_PROC use at OFFSET_ADDRESS( OFS'ADDRESS, OFS( OP_TEST ) );
begin 
  return TEST_PROC ( C, PT ); end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CALL_CALC
procedure CALL_CALC ( C :CONTROL; CP :CONTROL_PART; RG :in out RGN_HDL ) is
  OFS	: OFFSETS renames C.all.all.O.DEF_PROC.all.all.E;
  procedure CALC_PROC ( C :CONTROL; CP :CONTROL_PART; RG :in out RGN_HDL );
  pragma INTERFACE ( ADA, CALC_PROC );
  for CALC_PROC use at OFFSET_ADDRESS( OFS'ADDRESS, OFS( OP_CALC ) );
begin CALC_PROC ( C, CP, RG ); end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CALL_DRAG
procedure CALL_DRAG (C :CONTROL; CP :CONTROL_PART ) is
  OFS	: OFFSETS renames C.all.all.O.DEF_PROC.all.all.E;
  procedure DRAG_PROC ( C :CONTROL; CP :CONTROL_PART );
  pragma INTERFACE ( ADA, DRAG_PROC );
  for DRAG_PROC use at OFFSET_ADDRESS( OFS'ADDRESS, OFS( OP_DRAG ) );
begin DRAG_PROC ( C, CP ); end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CALL_POSITION
procedure CALL_POSITION ( C :CONTROL; OFFSET :POINT ) is
  OFS	: OFFSETS renames C.all.all.O.DEF_PROC.all.all.E;
  procedure POSITION_PROC ( C :CONTROL; OFFSET :POINT );
  pragma INTERFACE ( ADA, POSITION_PROC );
  for POSITION_PROC use at OFFSET_ADDRESS( OFS'ADDRESS, OFS( OP_POSITION ) );
begin POSITION_PROC ( C, OFFSET ); end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CALL_THUMB
procedure CALL_THUMB ( C :CONTROL; STARTPT :POINT; TC :in out THUMBCONSTRAINTS ) is
  OFS	: OFFSETS renames C.all.all.O.DEF_PROC.all.all.E;
  procedure THUMB_PROC ( C :CONTROL; STARTPT :POINT; TC :in out THUMBCONSTRAINTS );				--| LE CDEF REND LES LIMITES DU TIRAGE (thumbCntl)
  pragma INTERFACE ( ADA, THUMB_PROC );
  for THUMB_PROC use at OFFSET_ADDRESS( OFS'ADDRESS, OFS( OP_THUMB ) );
begin THUMB_PROC ( C, STARTPT, TC ); end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CALL_TRACK
procedure CALL_TRACK ( C :CONTROL; CP :CONTROL_PART ) is
  OFS	: OFFSETS renames C.all.all.O.DEF_PROC.all.all.E;
  procedure TRACK_PROC ( C :CONTROL; CP :CONTROL_PART );
  pragma INTERFACE ( ADA, TRACK_PROC );
  for TRACK_PROC use at OFFSET_ADDRESS( OFS'ADDRESS, OFS( OP_TRACK ) );
begin TRACK_PROC ( C, CP ); end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CALL_ACTION
procedure CALL_ACTION ( C :CONTROL; CP :CONTROL_PART; ACTION :ADDRESS ) is					--| L'ACTION DONNEE A TRACK_CONTROL, OU CELLE DU CONTROLE
  procedure ACTION_PROC ( C :CONTROL; CP :CONTROL_PART );
  pragma INTERFACE ( ADA, ACTION_PROC );
  for ACTION_PROC use at ACTION;
begin ACTION_PROC ( C, CP ); end;

--|-------------------------------------------------------------------------------------------------
--|       LA DEFINITION STANDARD : BOUTON, CASE A COCHER, ROND, BARRE DE DEFILEMENT
--|-------------------------------------------------------------------------------------------------

--|       PROCEDURE STD_INIT_PROC
procedure STD_INIT_PROC ( C :CONTROL ) is								--| MESSAGE initCntl : RIEN. LE CURSEUR D'UNE
begin												--| BARRE EST CALCULE QUAND IL LE FAUT
  null;												--| (RECT_CURSEUR) : IL N'Y A PLUS DE REGION
end STD_INIT_PROC;											--| GARDEE DANS DATA
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_FINAL_PROC
procedure STD_FINAL_PROC ( C :CONTROL ) is								--| MESSAGE dispCntl : RIEN A RENDRE
begin
  null;
end STD_FINAL_PROC;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE TRACE_FLECHE
procedure TRACE_FLECHE ( K :CONTROL_REC; SECONDE :BOOLEAN ) is						--| UNE FLECHE DE LA BARRE, ALLUMEE SI ELLE EST
  VERT  : constant BOOLEAN := VERTICALE( K.BOUNDS );							--| LA PARTIE EN EXERGUE
  COTE  : constant POINT   := ( H => SCROLLER_WIDTH, V => SCROLLER_WIDTH );
  CARRE : constant RECT    := ( ( H => 0, V => 0 ), COTE );
  LOC   : POINT	       := K.BOUNDS.TOP_LEFT;
  BITS  : ADDRESS;
begin
  if SECONDE then
    LOC := K.BOUNDS.BOT_RIGHT - COTE;
    if K.HILITE = DOWN_ARROW then
      if VERT then BITS := HILITED_DOWN_ARROW_BITS'ADDRESS; else BITS := HILITED_RIGHT_ARROW_BITS'ADDRESS; end if;
    else
      if VERT then BITS := DOWN_ARROW_BITS'ADDRESS; else BITS := RIGHT_ARROW_BITS'ADDRESS; end if;
    end if;
  else
    if K.HILITE = UP_ARROW then
      if VERT then BITS := HILITED_UP_ARROW_BITS'ADDRESS; else BITS := HILITED_LEFT_ARROW_BITS'ADDRESS; end if;
    else
      if VERT then BITS := UP_ARROW_BITS'ADDRESS; else BITS := LEFT_ARROW_BITS'ADDRESS; end if;
    end if;
  end if;
  COPY_BITS( SRC_BITS => ( BITS, 2, CARRE ), DST_BITS => GET_PORT.all.all.O.PORT_BITS,
             SRC_RECT => CARRE, DST_RECT => ( LOC, LOC + COTE ), MODE => SRC_COPY, MASK => null );
end TRACE_FLECHE;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE TRACE_BARRE
procedure TRACE_BARRE ( K :CONTROL_REC; CP :CONTROL_PART ) is						--| LA BARRE, OU LA SEULE PARTIE CP : UNE
  B	  : constant RECT := K.BOUNDS;								--| FLECHE, OU LA GLISSIERE ET SON CURSEUR
  GLISSIERE : RECT	        := B;									--| (THUMB)
  T	  : RECT;
begin
  if CP = PAGE_UP or CP = PAGE_DOWN then return; end if;							--| CES PARTIES NE S'ALLUMENT PAS
  if CP = UP_ARROW	 then TRACE_FLECHE( K, FALSE ); return; end if;
  if CP = DOWN_ARROW then TRACE_FLECHE( K, TRUE );  return; end if;
  if VERTICALE( B ) then										--| LA GLISSIERE, TRAITS COMPRIS : ILS SE
    GLISSIERE.TOP_LEFT.V  := B.TOP_LEFT.V  + SCROLLER_WIDTH - 1;						--| CONFONDENT AVEC CEUX DES FLECHES
    GLISSIERE.BOT_RIGHT.V := B.BOT_RIGHT.V - SCROLLER_WIDTH + 1;
  else
    GLISSIERE.TOP_LEFT.H  := B.TOP_LEFT.H  + SCROLLER_WIDTH - 1;
    GLISSIERE.BOT_RIGHT.H := B.BOT_RIGHT.H - SCROLLER_WIDTH + 1;
  end if;
  if CP /= THUMB then
    TRACE_FLECHE( K, FALSE ); TRACE_FLECHE( K, TRUE );
    if LONGUEUR( GLISSIERE ) >= 2 then FRAME_RECT( GLISSIERE ); end if;
  end if;
  if LONGUEUR( GLISSIERE ) < 3 then return; end if;							--| BARRE TROP COURTE : PAS DE GLISSIERE
  INSET_RECT( GLISSIERE, ( H => 1, V => 1 ) );
  if K.HILITE = INACTIVE then										--| BARRE INACTIVE : GLISSIERE BLANCHE, SANS
    FILL_RECT( GLISSIERE, PAT_WHITE );									--| CURSEUR
  else
    FILL_RECT( GLISSIERE, PAT_LTGRAY );
    if LONGUEUR( B ) >= 3*SCROLLER_WIDTH - 2 then								--| LE CURSEUR, S'IL A SA PLACE
      T := RECT_CURSEUR( K );
      FILL_RECT( T, PAT_WHITE ); FRAME_RECT( T );
    end if;
  end if;
end TRACE_BARRE;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE TRACE_TITRE
procedure TRACE_TITRE ( K :CONTROL_REC; OU :RECT; CENTRE :BOOLEAN ) is					--| LE TITRE, DECOUPE PAR OU : CENTRE (BOUTON)
  PORT	        : constant GRAF_PORT := GET_PORT;							--| OU A GAUCHE (CASE, ROND). EN POLICE DU
  T	        : STR255;										--| SYSTEME, QUELLE QUE SOIT CELLE DU PORT,
  L	        : NATURAL	         := 0;								--| QUI EST RENDUE (LA LARGEUR ETAIT MESUREE
  POLICE, TAILLE  : SHORT;										--| DANS LA POLICE DU PORT, LE TITRE TRACE DANS
  FACE	        : STYLE;										--| CELLE DU SYSTEME, QUI RESTAIT AU PORT)
  MODE	        : TRANSFER_MODE;
  LARGEUR, DEPART : SHORT;
  FI	        : FONT_INFO;
  DECOUPE, RG     : RGN_HDL;
begin
  if STRS."="( K.TITLE, null ) or else OU.BOT_RIGHT.H <= OU.TOP_LEFT.H or else OU.BOT_RIGHT.V <= OU.TOP_LEFT.V then
    return;											--| SANS TITRE (IL LEVAIT CONSTRAINT_ERROR), OU
  end if;												--| SANS PLACE
  L := K.TITLE.all.all.E;										--| LE TITRE EST RECOPIE AVANT TOUTE ALLOCATION
  if L > 255 then L := 255; end if;
  if L = 0 then return; end if;
  T.S( 1 .. L ) := STRING( K.TITLE.all.all.T( 1 .. L ) );
  POLICE := PORT.all.all.O.TX_FONT; TAILLE := PORT.all.all.O.TX_SIZE;
  FACE   := PORT.all.all.O.TX_FACE; MODE   := PORT.all.all.O.TX_MODE;
  TEXT_FONT( FONTS.STANDARD_FONT'POS( FONTS.SYSTEM_FONT ) ); TEXT_SIZE( 0 );
  TEXT_FACE( ( others => FALSE ) );			 TEXT_MODE( SRC_OR );
  LARGEUR := STRING_WIDTH( T.S( 1 .. L ) );
  FI	:= GET_FONT_INFO;
  if CENTRE and LARGEUR < OU.BOT_RIGHT.H - OU.TOP_LEFT.H then
    DEPART := ( OU.TOP_LEFT.H + OU.BOT_RIGHT.H ) / 2 - LARGEUR / 2;
  else
    DEPART := OU.TOP_LEFT.H;										--| TROP LONG : DEPUIS LA GAUCHE, ET COUPE
  end if;
  DECOUPE := NEW_RGN; GET_CLIP( DECOUPE );
  RG := NEW_RGN; RECT_RGN( RG, OU ); SECT_RGN( RG, DECOUPE, RG ); SET_CLIP( RG ); DISPOSE_RGN( RG );
  MOVE_TO( ( H => DEPART, V => ( OU.TOP_LEFT.V + OU.BOT_RIGHT.V + FI.ASCENT - FI.DESCENT ) / 2 ) );
  DRAW_STRING( T.S( 1 .. L ) );
  SET_CLIP( DECOUPE ); DISPOSE_RGN( DECOUPE );
  TEXT_FONT( POLICE ); TEXT_SIZE( TAILLE ); TEXT_FACE( FACE ); TEXT_MODE( MODE );
end TRACE_TITRE;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE TRACE_BOUTON
procedure TRACE_BOUTON ( K :CONTROL_REC ) is								--| UN BOUTON, UNE CASE A COCHER OU UN ROND
  B     : constant RECT  := K.BOUNDS;
  UN    : constant POINT := ( H => 1, V => 1 );
  BOITE : constant RECT  := ( B.TOP_LEFT, B.TOP_LEFT + POINT'( H => COTE_CASE, V => COTE_CASE ) );
  R     : RECT;
begin
  ERASE_RECT( B );
  case K.VAR_CODE is
    when PUSH_BUTTON =>
      FRAME_RECT( B );
      R := B; INSET_RECT( R, ( H => 3, V => 3 ) );
      TRACE_TITRE( K, R, TRUE );
      if K.HILITE = BUTTON_OR_BOX then INVERT_RECT( B ); end if;						--| EN EXERGUE : INVERSE

    when CHECK_BOX =>
      FRAME_RECT( BOITE );
      if K.VAL /= 0 then										--| LA CROIX, DANS LE CADRE (ELLE EN DEPASSAIT
        MOVE_TO( BOITE.TOP_LEFT + UN );									--| D'UN PIXEL)
        LINE_TO( BOITE.BOT_RIGHT - UN - UN );
        MOVE_TO( ( H => BOITE.BOT_RIGHT.H - 2, V => BOITE.TOP_LEFT.V + 1 ) );
        LINE_TO( ( H => BOITE.TOP_LEFT.H + 1,  V => BOITE.BOT_RIGHT.V - 2 ) );
      end if;
      if K.HILITE = BUTTON_OR_BOX then									--| EN EXERGUE : LE CADRE EPAISSI
        R := BOITE; INSET_RECT( R, UN ); FRAME_RECT( R );
      end if;
      TRACE_TITRE( K, ( ( H => B.TOP_LEFT.H + RETRAIT_TITRE, V => B.TOP_LEFT.V ), B.BOT_RIGHT ), FALSE );

    when RADIO_BUTTON =>
      FRAME_OVAL( BOITE );
      if K.VAL /= 0 then										--| LE POINT
        R := BOITE; INSET_RECT( R, ( H => 3, V => 3 ) ); FILL_OVAL( R, PAT_BLACK );
      end if;
      if K.HILITE = BUTTON_OR_BOX then									--| EN EXERGUE : LE CERCLE EPAISSI (IL ETAIT
        R := BOITE; INSET_RECT( R, UN ); FRAME_OVAL( R );							--| TRACE DANS LE POINT QUAND LE ROND ETAIT
      end if;											--| MARQUE)
      TRACE_TITRE( K, ( ( H => B.TOP_LEFT.H + RETRAIT_TITRE, V => B.TOP_LEFT.V ), B.BOT_RIGHT ), FALSE );

    when SCROLL_BAR =>
      null;
  end case;
  if K.HILITE = INACTIVE then										--| INACTIF : GRISE, UN PIXEL SUR DEUX EFFACE ;
    PEN_MODE( SRC_BIC ); PEN_PAT( PAT_GRAY );								--| LA MARQUE D'UNE CASE OU D'UN ROND RESTE
    PAINT_RECT( B );										--| (ELLE N'ETAIT PAS TRACEE)
    PEN_NORMAL;
  end if;
end TRACE_BOUTON;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_DRAW_PROC
procedure STD_DRAW_PROC ( C :CONTROL; CP :CONTROL_PART ) is							--| MESSAGE drawCntl : LE CONTROLE (CP WHOLE,
  K	    : constant CONTROL_REC := C.all.all.O;							--| NOTHING, INACTIVE ...) OU UNE PARTIE D'UNE
  SAVE_PORT   : constant GRAF_PORT   := GET_PORT;								--| BARRE (UNE FLECHE, THUMB). DANS LE PORT DE
  ETAT	    : PEN_STATE;										--| SA FENETRE, AVEC UN STYLO ORDINAIRE, DANS
  DECOUPE, RG : RGN_HDL;										--| SON CADRE ET DANS LA DECOUPE DU PORT ; LE
begin												--| PORT COURANT, LE STYLO ET LA DECOUPE SONT
  SET_PORT( PORT_OF( K.OWNER ) );									--| RENDUS (LA DECOUPE ETAIT LUE DANS LE PORT
  ETAT := GET_PEN_STATE;										--| COURANT ET RENDUE A CELUI DE LA FENETRE, ET
  PEN_NORMAL;											--| CELLE DU PORT ETAIT IGNOREE POUR UN BOUTON)
  DECOUPE := NEW_RGN; GET_CLIP( DECOUPE );
  RG := NEW_RGN; RECT_RGN( RG, K.BOUNDS ); SECT_RGN( RG, DECOUPE, RG ); SET_CLIP( RG ); DISPOSE_RGN( RG );
  if K.VAR_CODE = SCROLL_BAR then
    TRACE_BARRE( K, CP );
  else
    TRACE_BOUTON( K );
  end if;
  SET_CLIP( DECOUPE ); DISPOSE_RGN( DECOUPE );
  SET_PEN_STATE( ETAT );
  SET_PORT( SAVE_PORT );
end STD_DRAW_PROC;
--|-------------------------------------------------------------------------------------------------
--|       FUNCTION STD_TEST_PROC
function STD_TEST_PROC ( C :CONTROL; PT :POINT ) return CONTROL_PART is					--| MESSAGE testCntl : LA PARTIE EN PT ;
  K : constant CONTROL_REC := C.all.all.O;								--| INACTIVE POUR UN CONTROLE INACTIF
  B : constant RECT	       := K.BOUNDS;
  T : RECT;
begin
  if not PT_IN_RECT( PT, B ) then return NOTHING; end if;
  if K.HILITE = INACTIVE then return INACTIVE; end if;
  if K.VAR_CODE /= SCROLL_BAR then return BUTTON_OR_BOX; end if;
  T := RECT_CURSEUR( K );
  if VERTICALE( B ) then
    if	PT.V < B.TOP_LEFT.V + SCROLLER_WIDTH  then return UP_ARROW;
    elsif PT.V < T.TOP_LEFT.V		        then return PAGE_UP;
    elsif PT.V < T.BOT_RIGHT.V	        then return THUMB;
    elsif PT.V < B.BOT_RIGHT.V - SCROLLER_WIDTH then return PAGE_DOWN;
    else					   return DOWN_ARROW;
    end if;
  end if;
  if    PT.H < B.TOP_LEFT.H + SCROLLER_WIDTH  then return UP_ARROW;
  elsif PT.H < T.TOP_LEFT.H		      then return PAGE_UP;
  elsif PT.H < T.BOT_RIGHT.H		      then return THUMB;
  elsif PT.H < B.BOT_RIGHT.H - SCROLLER_WIDTH then return PAGE_DOWN;
  else					 return DOWN_ARROW;
  end if;
end STD_TEST_PROC;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_CALC_PROC
procedure STD_CALC_PROC ( C :CONTROL; CP :CONTROL_PART; RG :in out RGN_HDL ) is					--| MESSAGE calcCRgns : LA REGION DU CONTROLE
  K : constant CONTROL_REC := C.all.all.O;								--| OU DU SEUL CURSEUR
begin
  if K.VAR_CODE = SCROLL_BAR and CP = THUMB then
    RECT_RGN( RG, RECT_CURSEUR( K ) );
  else
    RECT_RGN( RG, K.BOUNDS );
  end if;
end STD_CALC_PROC;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_DRAG_PROC
procedure STD_DRAG_PROC ( C :CONTROL; CP :CONTROL_PART ) is							--| MESSAGE dragCntl : RIEN, LE TIRAGE DE
begin												--| DRAG_CONTROL CONVIENT
  null;
end STD_DRAG_PROC;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_POSITION_PROC
procedure STD_POSITION_PROC ( C :CONTROL; OFFSET :POINT ) is						--| MESSAGE posCntl : APRES LE TIRAGE DU
  K : constant CONTROL_REC := C.all.all.O;								--| CURSEUR, EN DEDUIRE LA VALEUR ET LE RETRACER
  P : SHORT;
begin
  if K.VAR_CODE /= SCROLL_BAR then return; end if;
  if VERTICALE( K.BOUNDS ) then
    P := POSITION_CURSEUR( K ) + OFFSET.V;
  else
    P := POSITION_CURSEUR( K ) + OFFSET.H;
  end if;
  if P < 0 then P := 0; end if;									--| RESTER DANS LA COURSE
  if P > COURSE( K.BOUNDS ) then P := COURSE( K.BOUNDS ); end if;
  C.all.all.O.VAL := VALEUR_EN( K, P );
  CALL_DRAW( C, THUMB );
end STD_POSITION_PROC;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_THUMB_PROC
procedure STD_THUMB_PROC ( C :CONTROL; STARTPT :POINT; TC :in out THUMBCONSTRAINTS ) is				--| MESSAGE thumbCntl : LES LIMITES DU TIRAGE
  K     : constant CONTROL_REC := C.all.all.O;								--| DU CURSEUR. LIMIT : LE POINTEUR, DONC LE
  B     : constant RECT	 := K.BOUNDS;								--| CURSEUR, RESTE DANS LA COURSE. SLOP : HORS
  AVANT : constant SHORT	 := POSITION_CURSEUR( K );							--| DE CE CADRE LE TIRAGE EST ABANDONNE ; IL
  APRES : constant SHORT	 := COURSE( B ) - AVANT;							--| DEBORDE DE DEUX LARGEURS SUR LES COTES,
  ECART : constant SHORT	 := 2*SCROLLER_WIDTH;							--| SANS LIMITE DANS LE SENS DE LA BARRE
  LOIN  : constant SHORT	 := 16384;
begin
  if VERTICALE( B ) then
    TC.LIMIT := ( TOP_LEFT  => ( H => B.TOP_LEFT.H,	 V => STARTPT.V - AVANT ),
                  BOT_RIGHT => ( H => B.BOT_RIGHT.H,	 V => STARTPT.V + APRES + 1 ) );
    TC.SLOP  := ( TOP_LEFT  => ( H => B.TOP_LEFT.H - ECART,	 V => -LOIN ),
                  BOT_RIGHT => ( H => B.BOT_RIGHT.H + ECART, V => LOIN ) );
    TC.AXIS  := V_AXIS_ONLY;
  else
    TC.LIMIT := ( TOP_LEFT  => ( H => STARTPT.H - AVANT,	 V => B.TOP_LEFT.V ),
                  BOT_RIGHT => ( H => STARTPT.H + APRES + 1, V => B.BOT_RIGHT.V ) );
    TC.SLOP  := ( TOP_LEFT  => ( H => -LOIN,		 V => B.TOP_LEFT.V - ECART ),
                  BOT_RIGHT => ( H => LOIN,		 V => B.BOT_RIGHT.V + ECART ) );
    TC.AXIS  := H_AXIS_ONLY;
  end if;
end STD_THUMB_PROC;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_TRACK_PROC
procedure STD_TRACK_PROC ( C :CONTROL; CP :CONTROL_PART ) is						--| ACTION PROPRE A LA DEFINITION (autoTrack) :
begin												--| LA DEFINITION STANDARD N'EN A PAS
  null;
end STD_TRACK_PROC;


--|-------------------------------------------------------------------------------------------------
--|       INITIALIZATION AND ALLOCATION
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|       FUNCTION NEW_CONTROL
function NEW_CONTROL ( THE_WINDOW :WINDOW; BOUNDS_RECT :RECT; TITLE :STRING; PROC_ID :VARIANT;			--| LOT 6O : EN TETE DE LA LISTE DE LA FENETRE,
                       VISIBLE :BOOLEAN := TRUE;								--| TRACE S'IL EST VISIBLE. NO_WINDOW : REND UN
                       VALUE :SHORT := 0; MIN :SHORT := 0; MAX :SHORT:= 1;					--| CONTROLE NUL. LE TITRE EST ALLOUE AVANT LA
                       REF_CON :MEMORY.HDL := null ) return CONTROL is					--| FICHE (IL L'ETAIT PENDANT QU'ON LA
  C : CTRLS.HDL;											--| REMPLISSAIT) ; UN TITRE VIDE N'A PAS DE
  T : STRING_HDL;											--| POIGNEE
  V : SHORT := VALUE;
begin
  if THE_WINDOW = NO_WINDOW then return null; end if;
  if V > MAX then V := MAX; end if;									--| LA VALEUR DANS SES BORNES
  if V < MIN then V := MIN; end if;
  T := TOOL_UTILS.NEW_STRING( TITLE );
  C := CTRLS.NEW_HANDLE;
  C.all.all := (
                    NEXT => CTRLS.HDL( CONTROLS.CONTROL_LIST_OF( THE_WINDOW ) ),
                    O    =>	(
                              FAMILY	=> 0,
                              VAR_CODE	=> PROC_ID,
                              VISIBLE	=> VISIBLE,
                              HILITE	=> NOTHING,
                              OWNER	=> THE_WINDOW,
                              BOUNDS	=> BOUNDS_RECT,
                              DEF_PROC	=> STANDARD_CDEF_HDL,
                              DATA	=> null,
                              ACTION	=> NULL_ADDRESS,
                              REF_CON	=> REF_CON,
                              VAL	=> V,
                              MIN	=> MIN,
                              MAX	=> MAX,
                              TITLE	=> T
                              )
                    );
  CALL_INIT( CONTROL( C ) );
  SET_CONTROL_LIST_OF( THE_WINDOW, CONTROL( C ) );							--| CHAINAGE
  CALL_DRAW( CONTROL( C ), WHOLE );									--| TRACE, S'IL EST VISIBLE
  return CONTROL( C );
end NEW_CONTROL;
--|#################################################################################################
--|       FUNCTION GET_NEW_CONTROL
function GET_NEW_CONTROL ( CONTROL_ID :SHORT; THE_WINDOW :WINDOW ) return CONTROL is				--| LOT 6O : PAS FAIT (PAS DE RESSOURCE 'CNTL') :
begin												--| REND UN CONTROLE NUL. ELLE RENDAIT LA
  return null;											--| POIGNEE D'UNE RESSOURCE COMME UN CONTROLE
end GET_NEW_CONTROL;
--|#################################################################################################
--|       PROCEDURE DISPOSE_CONTROL
procedure DISPOSE_CONTROL ( THE_CONTROL :in out CONTROL ) is						--| LOT 6O : LE CONTROLE EST CACHE, RETIRE DE
  C    : CTRLS.HDL := CTRLS.HDL( THE_CONTROL );								--| LA LISTE DE SA FENETRE ET RENDU (LA FICHE
  W    : WINDOW;											--| ET LE TITRE NE L'ETAIENT PAS, ET C'ETAIT UN
  P, Q : CTRLS.HDL;											--| AUTRE CONTROLE QUI QUITTAIT LA LISTE) ;
  T    : STRING_HDL;										--| L'ARGUMENT EST REMIS A NUL. UN CONTROLE NUL :
begin												--| RIEN
  if C = null then return; end if;
  HIDE_CONTROL( THE_CONTROL );
  W := C.all.all.O.OWNER;
  if W /= NO_WINDOW then
    P := null;
    Q := CTRLS.HDL( CONTROLS.CONTROL_LIST_OF( W ) );
    while Q /= null and then Q /= C loop
      P := Q; Q := Q.all.all.NEXT;
    end loop;
    if Q = C then
      if P = null then
        SET_CONTROL_LIST_OF( W, CONTROL( C.all.all.NEXT ) );						--| LE PREMIER DE LA LISTE
      else
        P.all.all.NEXT := C.all.all.NEXT;								--| SINON LE CONTOURNER
      end if;
    end if;
  end if;
  CALL_FINAL( THE_CONTROL );										--| CE QUE LA DEFINITION A A RENDRE
  T := C.all.all.O.TITLE;
  if STRS."/="( T, null ) then STRS.DISPOS_HANDLE( T ); end if;
  CTRLS.DISPOS_HANDLE( C );
  THE_CONTROL := null;
end DISPOSE_CONTROL;
--|#################################################################################################
--|       PROCEDURE KILL_CONTROLS
procedure KILL_CONTROLS ( OF_WINDOW :WINDOW ) is								--| LOT 6O : TOUS LES CONTROLES DE LA FENETRE,
  C : CONTROL;											--| DEPUIS LA TETE DE LA LISTE (LE DERNIER
begin												--| RESTAIT DANS LA LISTE, SANS ETRE RENDU)
  if OF_WINDOW = NO_WINDOW then return; end if;
  loop
    C := CONTROLS.CONTROL_LIST_OF( OF_WINDOW );
    exit when C = null;
    DISPOSE_CONTROL( C );
  end loop;
end KILL_CONTROLS;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|       CONTROL DISPLAY
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|       PROCEDURE SET_C_TITLE
procedure SET_C_TITLE ( THE_CONTROL :CONTROL; TITLE :STRING ) is						--| LOT 6O : LE CONTROLE EST RETRACE (INSIDE
  S : constant STRING( 1 .. TITLE'LENGTH ) := TITLE;							--| MACINTOSH I-321). LA POIGNEE DU TITRE PASSE
  T : STRING_HDL;											--| PAR UNE VARIABLE LOCALE : SET_STRING ALLOUE,
begin												--| ET LE CHAMP DE LA FICHE ETAIT PASSE EN
  if THE_CONTROL = null then return; end if;								--| in out. UN TITRE VIDE REND LA POIGNEE
  T := THE_CONTROL.all.all.O.TITLE;
  if S'LENGTH = 0 then
    if STRS."/="( T, null ) then STRS.DISPOS_HANDLE( T ); end if;
    T := null;
  else
    TOOL_UTILS.SET_STRING( T, S );
  end if;
  THE_CONTROL.all.all.O.TITLE := T;
  CALL_DRAW( THE_CONTROL, WHOLE );
end SET_C_TITLE;
--|#################################################################################################
--|       PROCEDURE GET_C_TITLE
procedure GET_C_TITLE ( THE_CONTROL :CONTROL; TITLE :in out STR255 ) is					--| LOT 6O : LEN ET LES LEN PREMIERS CARACTERES
  T : STRING_HDL;											--| DE S ; UN TITRE VIDE REND LEN = 0 (IL
  L : NATURAL := 0;											--| LEVAIT CONSTRAINT_ERROR)
begin
  TITLE.LEN := 0;
  if THE_CONTROL = null then return; end if;
  T := THE_CONTROL.all.all.O.TITLE;
  if STRS."="( T, null ) then return; end if;
  L := T.all.all.E;
  if L > 255 then L := 255; end if;
  TITLE.S( 1 .. L ) := STRING( T.all.all.T( 1 .. L ) );
  TITLE.LEN := UBYTE( L );
end GET_C_TITLE;
--|#################################################################################################
--|       PROCEDURE HIDE_CONTROL
procedure HIDE_CONTROL ( THE_CONTROL :CONTROL ) is							--| LOT 6O : SA PLACE EST EFFACEE AU MOTIF DU
  SAVE_PORT : constant GRAF_PORT := GET_PORT;								--| FOND ET AJOUTEE A LA MISE A JOUR DE SA
  RG	  : RGN_HDL;										--| FENETRE (LA FICHE, RENOMMEE A TRAVERS
begin												--| NEW_RGN, POUVAIT RESTER VISIBLE)
  if THE_CONTROL = null or else not THE_CONTROL.all.all.O.VISIBLE then return; end if;
  SET_PORT( PORT_OF( THE_CONTROL.all.all.O.OWNER ) );
  RG := NEW_RGN;
  CALL_CALC( THE_CONTROL, WHOLE, RG );
  ERASE_RGN( RG );
  INVAL_RGN( RG );
  DISPOSE_RGN( RG );
  THE_CONTROL.all.all.O.VISIBLE := FALSE;
  SET_PORT( SAVE_PORT );
end HIDE_CONTROL;
--|#################################################################################################
--|       PROCEDURE SHOW_CONTROL
procedure SHOW_CONTROL ( THE_CONTROL :CONTROL ) is
begin
  if THE_CONTROL = null or else THE_CONTROL.all.all.O.VISIBLE then return; end if;
  THE_CONTROL.all.all.O.VISIBLE := TRUE;
  CALL_DRAW( THE_CONTROL, WHOLE );
end SHOW_CONTROL;
--|#################################################################################################
--|       PROCEDURE DRAW_CONTROLS
procedure DRAW_CONTROLS ( OF_WINDOW :WINDOW ) is								--| LES CONTROLES VISIBLES, DU DERNIER CREE AU
  C : CONTROL;											--| PREMIER : LE PREMIER CREE EST DEVANT (INSIDE
begin												--| MACINTOSH I-322)
  if OF_WINDOW = NO_WINDOW then return; end if;
  C := CONTROLS.CONTROL_LIST_OF( OF_WINDOW );
  while C /= null loop
    CALL_DRAW( C, WHOLE );
    C := NEXT_OF( C );
  end loop;
end DRAW_CONTROLS;
--|#################################################################################################
--|       PROCEDURE HILITE_CONTROL
procedure HILITE_CONTROL ( THE_CONTROL :CONTROL; PART :CONTROL_PART:= WHOLE ) is				--| LOT 6O : RIEN SI L'ETAT NE CHANGE PAS
  ANCIEN : CONTROL_PART;										--| (INSIDE MACINTOSH I-322 ; LE CONTROLE ETAIT
begin												--| RETRACE A CHAQUE APPEL). SINON L'ANCIENNE
  if THE_CONTROL = null then return; end if;								--| PARTIE EST RETRACEE ETEINTE ET LA NOUVELLE
  ANCIEN := THE_CONTROL.all.all.O.HILITE;								--| ALLUMEE (UNE FLECHE RESTAIT ALLUMEE QUAND
  if ANCIEN = PART then return; end if;									--| L'EXERGUE PASSAIT A UNE AUTRE PARTIE) ; LE
  THE_CONTROL.all.all.O.HILITE := PART;									--| CONTROLE ENTIER QUAND IL DEVIENT INACTIF OU
  if ANCIEN = INACTIVE or PART = INACTIVE or ANCIEN = WHOLE or PART = WHOLE then				--| CESSE DE L'ETRE
    CALL_DRAW( THE_CONTROL, WHOLE );
  else
    if ANCIEN /= NOTHING then CALL_DRAW( THE_CONTROL, ANCIEN ); end if;
    if PART   /= NOTHING then CALL_DRAW( THE_CONTROL, PART );   end if;
  end if;
end HILITE_CONTROL;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|       MOUSE LOCATION
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|       PROCEDURE FIND_CONTROL
procedure FIND_CONTROL ( LOCAL_POINT :POINT; THE_WINDOW :WINDOW;						--| LOT 6O : LE PREMIER CONTROLE VISIBLE DE LA
                         WHICH_CONTROL :out CONTROL; PART :out CONTROL_PART ) is				--| LISTE QUI CONTIENT LE POINT, ET SA PARTIE
  C  : CONTROL;											--| (INACTIVE S'IL EST INACTIF). RIEN DANS UNE
  ZC : CONTROL_PART;										--| FENETRE CACHEE (INSIDE MACINTOSH I-323) OU
begin												--| NULLE
  WHICH_CONTROL := null; PART := NOTHING;
  if THE_WINDOW = NO_WINDOW or else not WINDOWS.VISIBLE( THE_WINDOW ) then return; end if;
  C := CONTROLS.CONTROL_LIST_OF( THE_WINDOW );
  while C /= null loop
    ZC := TEST_CONTROL( C, LOCAL_POINT );
    if ZC /= NOTHING then
      WHICH_CONTROL := C; PART := ZC;
      return;
    end if;
    C := NEXT_OF( C );
  end loop;
end FIND_CONTROL;
--|#################################################################################################
--|       FUNCTION TRACK_CONTROL
function TRACK_CONTROL ( THE_CONTROL :CONTROL; START_PT : POINT;						--| LOT 6O : UN CONTROLE NUL, CACHE OU INACTIF
                         ACTION_PROC :ADDRESS:= NULL_ADDRESS ) return CONTROL_PART is				--| N'EST PAS SUIVI : NOTHING (ELLE RENDAIT
  SAVE_PORT : constant GRAF_PORT := GET_PORT;								--| INACTIVE, QUE DIALOGS PRENAIT POUR UN CLIC).
  PORT	  : GRAF_PORT;										--| START_PT EST EN COORDONNEES LOCALES DE LA
  ACTION	  : ADDRESS	   := ACTION_PROC;								--| FENETRE DU CONTROLE, DONT LE PORT EST REPRIS
  PARTIE	  : CONTROL_PART;										--| APRES CHAQUE APPEL DE L'ACTION (ELLE PEUT
  RESULTAT  : CONTROL_PART	   := NOTHING;								--| L'AVOIR CHANGE) ; LE PORT COURANT EST RENDU
  CADENCE	  : constant DURATION  := 1.0 / 30.0;								--| INTERVALLE ENTRE DEUX ACTIONS
  procedure ETEINT is										--| ETEINDRE LA PARTIE, SI L'ACTION N'A PAS
  begin												--| CHANGE L'ETAT DU CONTROLE
    if THE_CONTROL.all.all.O.HILITE = PARTIE then HILITE_CONTROL( THE_CONTROL, NOTHING ); end if;
  end ETEINT;
begin
  if THE_CONTROL = null then return NOTHING; end if;
  if not THE_CONTROL.all.all.O.VISIBLE or THE_CONTROL.all.all.O.HILITE = INACTIVE then return NOTHING; end if;
  PORT := PORT_OF( THE_CONTROL.all.all.O.OWNER );
  SET_PORT( PORT );
  if ACTION = NULL_ADDRESS then ACTION := THE_CONTROL.all.all.O.ACTION; end if;					--| A DEFAUT, L'ACTION DU CONTROLE
  PARTIE := CALL_TEST( THE_CONTROL, START_PT );

  if PARTIE = THUMB then										--| TIRER LE CURSEUR : thumbCntl, calcCRgns,
    declare											--| DRAG_GRAY_RGN, PUIS posCntl QUI FIXE LA
      TC	        : THUMBCONSTRAINTS;									--| VALEUR
      B	        : constant RECT    := THE_CONTROL.all.all.O.BOUNDS;
      SAVE_PAT    : constant PATTERN := GLOBALES.DRAG_PATTERN;
      RG, CL, DEC : RGN_HDL;
      DECALAGE    : POINT;
    begin
      CALL_THUMB( THE_CONTROL, START_PT, TC );
      RG := NEW_RGN; CALL_CALC( THE_CONTROL, THUMB, RG );
      DEC := NEW_RGN; GET_CLIP( DEC );
      CL := NEW_RGN; RECT_RGN( CL, B ); SECT_RGN( CL, DEC, CL ); SET_CLIP( CL ); DISPOSE_RGN( CL );			--| LE CONTOUR GRIS RESTE DANS LA BARRE
      GLOBALES.DRAG_PATTERN := PAT_LTGRAY;
      DECALAGE := WINDOWS.DRAG_GRAY_RGN( RG, START_PT, TC.LIMIT, TC.SLOP, TC.AXIS, NULL_ADDRESS );
      GLOBALES.DRAG_PATTERN := SAVE_PAT;
      SET_CLIP( DEC ); DISPOSE_RGN( DEC );
      DISPOSE_RGN( RG );
      if DECALAGE /= ABANDON then									--| RELACHE DANS LE CADRE SLOP
        if DECALAGE /= ( H => 0, V => 0 ) then CALL_POSITION( THE_CONTROL, DECALAGE ); end if;
        RESULTAT := THUMB;
      end if;
    end;

  elsif PARTIE /= NOTHING and PARTIE /= INACTIVE then							--| BOUTON, FLECHE OU PAGE : ALLUMER, AGIR TANT
    declare											--| QUE LE POINTEUR RESTE SUR LA PARTIE ET QUE
      PT	   : POINT;										--| LE BOUTON DE LA SOURIS EST ENFONCE
      DEDANS : BOOLEAN := TRUE;									--| LE POINTEUR EST SUR LA PARTIE DE DEPART
    begin
      HILITE_CONTROL( THE_CONTROL, PARTIE );
      loop
        if DEDANS and ACTION /= NULL_ADDRESS then
          CALL_ACTION( THE_CONTROL, PARTIE, ACTION );
          SET_PORT( PORT );
        end if;
        delay CADENCE;
        exit when not EVENTS.WAIT_MOUSE_UP;								--| SORTIR AU RELACHE DU BOUTON
        PT := GLOBAL_TO_LOCAL( EVENTS.GET_MOUSE );
        if ( CALL_TEST( THE_CONTROL, PT ) = PARTIE ) /= DEDANS then						--| ENTREE OU SORTIE DE LA PARTIE
          DEDANS := not DEDANS;
          if DEDANS then HILITE_CONTROL( THE_CONTROL, PARTIE ); else ETEINT; end if;
        end if;
      end loop;
      if DEDANS then
        ETEINT;
        RESULTAT := PARTIE;
      end if;
    end;
  end if;

  SET_PORT( SAVE_PORT );
  return RESULTAT;
end TRACK_CONTROL;
--|#################################################################################################
--|       FUNCTION TEST_CONTROL
function TEST_CONTROL ( THE_CONTROL :CONTROL; LOCAL_POINT :POINT ) return CONTROL_PART is				--| LA PARTIE D'UN CONTROLE VISIBLE EN CE POINT
begin												--| (INACTIVE S'IL EST INACTIF) ; NOTHING POUR
  if THE_CONTROL = null or else not THE_CONTROL.all.all.O.VISIBLE then return NOTHING; end if;			--| UN CONTROLE NUL OU CACHE
  return CALL_TEST( THE_CONTROL, LOCAL_POINT );
end TEST_CONTROL;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|       CONTROL MOVEMENT AND SIZING
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|       PROCEDURE MOVE_CONTROL
procedure MOVE_CONTROL ( THE_CONTROL :CONTROL; NEW_TOP_LEFT :POINT ) is					--| LE COIN HAUT GAUCHE EST AMENE EN
  VISIBLE : BOOLEAN;										--| NEW_TOP_LEFT ; UN CONTROLE VISIBLE EST CACHE
  B	: RECT;											--| PUIS REMONTRE (LOT 6O : LE CADRE EST LU ET
begin												--| ECRIT APRES HIDE_CONTROL, QUI ALLOUE)
  if THE_CONTROL = null then return; end if;
  VISIBLE := THE_CONTROL.all.all.O.VISIBLE;
  if VISIBLE then HIDE_CONTROL( THE_CONTROL ); end if;
  B := THE_CONTROL.all.all.O.BOUNDS;
  THE_CONTROL.all.all.O.BOUNDS := ( NEW_TOP_LEFT, NEW_TOP_LEFT + ( B.BOT_RIGHT - B.TOP_LEFT ) );
  if VISIBLE then SHOW_CONTROL( THE_CONTROL ); end if;
end MOVE_CONTROL;
--|#################################################################################################
--|       PROCEDURE DRAG_CONTROL
procedure DRAG_CONTROL ( THE_CONTROL :CONTROL; START_PT :POINT;						--| LOT 6O : DANS LE PORT DE LA FENETRE DU
                         LIMIT_RECT, SLOP_RECT :RECT; AXE :CONSTRAINT ) is					--| CONTROLE (START_PT ET LES CADRES SONT DANS
  SAVE_PORT : constant GRAF_PORT := GET_PORT;								--| SES COORDONNEES), LE PORT COURANT RENDU
  RG	  : RGN_HDL;
  DECALAGE  : POINT;
begin
  if THE_CONTROL = null or else not THE_CONTROL.all.all.O.VISIBLE then return; end if;
  SET_PORT( PORT_OF( THE_CONTROL.all.all.O.OWNER ) );
  CALL_DRAG( THE_CONTROL, WHOLE );									--| LA DEFINITION STANDARD N'EN FAIT RIEN
  RG := NEW_RGN;
  CALL_CALC( THE_CONTROL, WHOLE, RG );
  DECALAGE := WINDOWS.DRAG_GRAY_RGN( RG, START_PT, LIMIT_RECT, SLOP_RECT, AXE, NULL_ADDRESS );
  DISPOSE_RGN( RG );
  if DECALAGE /= ABANDON and DECALAGE /= ( H => 0, V => 0 ) then
    MOVE_CONTROL( THE_CONTROL, THE_CONTROL.all.all.O.BOUNDS.TOP_LEFT + DECALAGE );
  end if;
  SET_PORT( SAVE_PORT );
end DRAG_CONTROL;
--|#################################################################################################
--|       PROCEDURE SIZE_CONTROL
procedure SIZE_CONTROL ( THE_CONTROL :CONTROL; WIDTH, HEIGHT :SHORT ) is					--| COMME MOVE_CONTROL
  VISIBLE : BOOLEAN;
begin
  if THE_CONTROL = null then return; end if;
  VISIBLE := THE_CONTROL.all.all.O.VISIBLE;
  if VISIBLE then HIDE_CONTROL( THE_CONTROL ); end if;
  THE_CONTROL.all.all.O.BOUNDS.BOT_RIGHT := THE_CONTROL.all.all.O.BOUNDS.TOP_LEFT + POINT'( H => WIDTH, V => HEIGHT );
  if VISIBLE then SHOW_CONTROL( THE_CONTROL ); end if;
end SIZE_CONTROL;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|       CONTROL SETTING AND RANGE
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|       PROCEDURE SET_CTL_VALUE
procedure SET_CTL_VALUE ( OF_CONTROL :CONTROL; TO :SHORT ) is						--| LA VALEUR, RAMENEE DANS MIN .. MAX ; SI ELLE
  V : SHORT := TO;											--| CHANGE, L'INDICATEUR EST RETRACE
begin
  if OF_CONTROL = null then return; end if;
  if V > OF_CONTROL.all.all.O.MAX then V := OF_CONTROL.all.all.O.MAX; end if;
  if V < OF_CONTROL.all.all.O.MIN then V := OF_CONTROL.all.all.O.MIN; end if;
  if V /= OF_CONTROL.all.all.O.VAL then
    OF_CONTROL.all.all.O.VAL := V;
    CALL_DRAW( OF_CONTROL, THUMB );
  end if;
end SET_CTL_VALUE;
--|#################################################################################################
--|       FUNCTION GET_CTL_VALUE
function GET_CTL_VALUE ( OF_CONTROL :CONTROL ) return SHORT is
begin
  if OF_CONTROL = null then return 0; end if;
  return OF_CONTROL.all.all.O.VAL;
end GET_CTL_VALUE;
--|#################################################################################################
--|       PROCEDURE SET_CTL_MIN
procedure SET_CTL_MIN ( OF_CONTROL :CONTROL; TO :SHORT ) is							--| LE MINIMUM, AU PLUS LE MAXIMUM ; LA VALEUR
  M : SHORT := TO;											--| EST REMONTEE AU BESOIN
begin
  if OF_CONTROL = null then return; end if;
  if M > OF_CONTROL.all.all.O.MAX then M := OF_CONTROL.all.all.O.MAX; end if;
  if M /= OF_CONTROL.all.all.O.MIN then
    OF_CONTROL.all.all.O.MIN := M;
    if OF_CONTROL.all.all.O.VAL < M then OF_CONTROL.all.all.O.VAL := M; end if;
    CALL_DRAW( OF_CONTROL, THUMB );
  end if;
end SET_CTL_MIN;
--|#################################################################################################
--|       FUNCTION GET_CTL_MIN
function GET_CTL_MIN ( OF_CONTROL :CONTROL ) return SHORT is
begin
  if OF_CONTROL = null then return 0; end if;
  return OF_CONTROL.all.all.O.MIN;
end GET_CTL_MIN;
--|#################################################################################################
--|       PROCEDURE SET_CTL_MAX
procedure SET_CTL_MAX ( OF_CONTROL :CONTROL; TO :SHORT ) is							--| LE MAXIMUM, AU MOINS LE MINIMUM ; LA VALEUR
  M : SHORT := TO;											--| EST BAISSEE AU BESOIN
begin
  if OF_CONTROL = null then return; end if;
  if M < OF_CONTROL.all.all.O.MIN then M := OF_CONTROL.all.all.O.MIN; end if;
  if M /= OF_CONTROL.all.all.O.MAX then
    OF_CONTROL.all.all.O.MAX := M;
    if OF_CONTROL.all.all.O.VAL > M then OF_CONTROL.all.all.O.VAL := M; end if;
    CALL_DRAW( OF_CONTROL, THUMB );
  end if;
end SET_CTL_MAX;
--|#################################################################################################
--|       FUNCTION GET_CTL_MAX
function GET_CTL_MAX ( OF_CONTROL :CONTROL ) return SHORT is
begin
  if OF_CONTROL = null then return 0; end if;
  return OF_CONTROL.all.all.O.MAX;
end GET_CTL_MAX;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|       MISCELLANEOUS ROUTINES
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|       PROCEDURE SET_C_REF_CON
procedure SET_C_REF_CON ( THE_CONTROL :CONTROL; DATA :MEMORY.HDL ) is						--| LA REFERENCE DE L'APPLICATION
begin
  if THE_CONTROL = null then return; end if;
  THE_CONTROL.all.all.O.REF_CON := DATA;
end SET_C_REF_CON;
--|#################################################################################################
--|       FUNCTION GET_C_REF_CON
function GET_C_REF_CON ( THE_CONTROL :CONTROL ) return MEMORY.HDL is
begin
  if THE_CONTROL = null then return null; end if;
  return THE_CONTROL.all.all.O.REF_CON;
end GET_C_REF_CON;
--|#################################################################################################
--|       PROCEDURE SET_CTL_ACTION
procedure SET_CTL_ACTION ( THE_CONTROL :CONTROL; ACTION_PROC :ADDRESS ) is					--| L'ACTION QUE TRACK_CONTROL APPELLE QUAND ON
begin												--| NE LUI EN DONNE PAS
  if THE_CONTROL = null then return; end if;
  THE_CONTROL.all.all.O.ACTION := ACTION_PROC;
end SET_CTL_ACTION;
--|#################################################################################################
--|       FUNCTION GET_CTL_ACTION
function GET_CTL_ACTION ( THE_CONTROL :CONTROL ) return ADDRESS is
begin
  if THE_CONTROL = null then return NULL_ADDRESS; end if;
  return THE_CONTROL.all.all.O.ACTION;
end GET_CTL_ACTION;
--|#################################################################################################
--|       FUNCTION NEXT_OF
function NEXT_OF ( THE_CONTROL :CONTROL ) return CONTROL is							--| LE SUIVANT DANS LA LISTE DE LA FENETRE
begin
  if THE_CONTROL = null then return null; end if;
  return CONTROL( CTRLS.HDL( THE_CONTROL ).all.all.NEXT );
end NEXT_OF;
--|#################################################################################################
begin
  HLOCK( CDEFS.TO_HDL( STANDARD_CDEF_HDL ) ); 
  declare
    BASE		: ADDRESS		:=  STANDARD_CDEF_HDL.all.all.E'ADDRESS;
  begin
    STANDARD_CDEF_HDL.all.all.E := (
	OP_INIT		=> DIFF_ADDRESS( STD_INIT_PROC'ADDRESS,     BASE ),
	OP_FINAL		=> DIFF_ADDRESS( STD_FINAL_PROC'ADDRESS,    BASE ),
	OP_DRAW		=> DIFF_ADDRESS( STD_DRAW_PROC'ADDRESS,     BASE ),
	OP_TEST		=> DIFF_ADDRESS( STD_TEST_PROC'ADDRESS,     BASE ),
	OP_CALC		=> DIFF_ADDRESS( STD_CALC_PROC'ADDRESS,     BASE ),
	OP_DRAG		=> DIFF_ADDRESS( STD_DRAG_PROC'ADDRESS,     BASE ),
	OP_POSITION	=> DIFF_ADDRESS( STD_POSITION_PROC'ADDRESS, BASE ),
	OP_THUMB		=> DIFF_ADDRESS( STD_THUMB_PROC'ADDRESS,    BASE ),
	OP_TRACK		=> DIFF_ADDRESS( STD_TRACK_PROC'ADDRESS,    BASE )
	);
  end;

  if  DISPATCH.INSTALLER_LES_IMPL  then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_CONTROLS ) := CONTROLS_TOC'ADDRESS;				--| PORTER L'ADRESSE DE TOC CONTROLS DANS LA TABLE DES TOCS DU SYSTEME
  end if;
--======================================================================================================================
end	IMPL;
	----

--	1	2	3	4	5	6	7	8	9	10	11	12