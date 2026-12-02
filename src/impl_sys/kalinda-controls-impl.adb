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
	LIMIT, SLOP	: RECT;
	AXIS	: WINDOWS.CONSTRAINT;
	end record;


				-- GEOMETRIE DE LA BARRE DE DEFILEMENT STANDARD				--| COMMUNE AU TRACE, AU TEST, AU CALCUL DES REGIONS
												--| ET AU TIRAGE DU CURSEUR
				--								--| LE CURSEUR EST UN CARRE DE SCROLLER_WIDTH DONT LES TRAITS
				--								--| DE BORD SE CONFONDENT AVEC CEUX DE LA BARRE ET DES FLECHES

  function  VERTICALE		( CREC :CONTROL_REC )		return BOOLEAN is
  begin
    return CREC.BOUNDS.BOT_RIGHT.V - CREC.BOUNDS.TOP_LEFT.V > CREC.BOUNDS.BOT_RIGHT.H - CREC.BOUNDS.TOP_LEFT.H;
  end VERTICALE;

  function  COURSE		( CREC :CONTROL_REC )		return SHORT is				--| PIXELS DONT LE CURSEUR PEUT SE DEPLACER
    D		: SHORT;
  begin
    if VERTICALE( CREC ) then
      D := CREC.BOUNDS.BOT_RIGHT.V - CREC.BOUNDS.TOP_LEFT.V;
    else
      D := CREC.BOUNDS.BOT_RIGHT.H - CREC.BOUNDS.TOP_LEFT.H;
    end if;
    D := D - 3*SCROLLER_WIDTH + 2;									--| DEUX FLECHES ET LE CURSEUR, QUI PARTAGENT DEUX TRAITS
    if D < 0 then D := 0; end if;
    return D;
  end COURSE;

  function  POSITION_CURSEUR	( CREC :CONTROL_REC )		return SHORT is				--| DECALAGE DU CURSEUR DANS SA COURSE, SELON LA VALEUR
    AMPLITUDE	: LONG	:= LONG( CREC.MAX ) - LONG( CREC.MIN );
  begin
    if AMPLITUDE <= 0 then return 0; end if;								--| PAS DE COURSE UTILE : LE CURSEUR RESTE EN TETE
    return SHORT( ( LONG( CREC.VAL ) - LONG( CREC.MIN ) ) * LONG( COURSE( CREC ) ) / AMPLITUDE );
  end POSITION_CURSEUR;

  function  VALEUR_EN		( CREC :CONTROL_REC; P :SHORT )	return SHORT is			--| VALEUR CORRESPONDANT A UN DECALAGE DU CURSEUR (ARRONDI)
    D		: LONG	:= LONG( COURSE( CREC ) );
  begin
    if D = 0 then return CREC.MIN; end if;
    return SHORT( LONG( CREC.MIN ) + ( LONG( P ) * ( LONG( CREC.MAX ) - LONG( CREC.MIN ) ) + D / 2 ) / D );
  end VALEUR_EN;

  function  RECT_CURSEUR	( CREC :CONTROL_REC )		return RECT is				--| LE CURSEUR, EN COORDONNEES LOCALES DU PORT
    P		: SHORT	:= CREC.BOUNDS.TOP_LEFT.V + SCROLLER_WIDTH - 1 + POSITION_CURSEUR( CREC );		--| SON TRAIT DE TETE, A LA POSITION 0 SUR CELUI DE LA FLECHE
  begin
    if VERTICALE( CREC ) then
      return ( TOP_LEFT	=> ( V=> P,			H=> CREC.BOUNDS.TOP_LEFT.H ),
	       BOT_RIGHT	=> ( V=> P + SCROLLER_WIDTH,	H=> CREC.BOUNDS.BOT_RIGHT.H ) );
    else
      P := CREC.BOUNDS.TOP_LEFT.H + SCROLLER_WIDTH - 1 + POSITION_CURSEUR( CREC );
      return ( TOP_LEFT	=> ( V=> CREC.BOUNDS.TOP_LEFT.V,	H=> P ),
	       BOT_RIGHT	=> ( V=> CREC.BOUNDS.BOT_RIGHT.V,	H=> P + SCROLLER_WIDTH ) );
    end if;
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

				-------------
	procedure			STD_INIT_PROC	( C :CONTROL )
				-------------
is
  CTL		: CONTROL_REC	renames C.all.all.O;
begin
  if CTL.VAR_CODE = SCROLL_BAR then									--| CAS DE "CDEF.STANDARD/SCROLLBAR"
    declare
      THUMBRGN	: RGN_HDL	:= NEW_RGN;
    begin
      RECT_RGN( THUMBRGN, RECT_CURSEUR( CTL ) );								--| REGION DU CURSEUR, TENUE A JOUR PAR LE TRACE
      CTL.DATA := RGNS.TO_HDL( THUMBRGN );								--| (LE CALCUL DIVISAIT PAR MAX - MIN, NUL POSSIBLE)
    end;
  end if;

  end	STD_INIT_PROC;
	-------------


				--------------
	procedure			STD_FINAL_PROC			( C :CONTROL )
				--------------
  is
    CREC		: CONTROL_REC		renames C.all.all.O;
  begin
    if CREC.VAR_CODE = SCROLL_BAR then
      declare
        RG	: RGN_HDL			:= RGNS.TO_HDL( CREC.DATA );
      begin
        DISPOSE_RGN( RG );
      end;
    end if;

  end	STD_FINAL_PROC;
	--------------


					-------------
	procedure				STD_DRAW_PROC			( C :CONTROL;
									  CP :CONTROL_PART )

is
  CREC			: CONTROL_REC		renames C.all.all.O;
  SAVE_PORT		: GRAF_PORT		:= GET_PORT;
  SAVE_CLIP		: RGN_HDL;								--| RECOPIE DE LA REGION DE DECOUPE COURANTE
         
begin
  GET_CLIP ( SAVE_CLIP );
  SET_PORT ( PORT_OF ( CREC.OWNER ) );
  if CREC.VAR_CODE = SCROLL_BAR then
    DISPOSE_RGN( SAVE_CLIP );										--| LA BARRE NE TOUCHE PAS A LA DECOUPE (LA COPIE ETAIT PERDUE)
SCROLL_BAR_DRAWING:
    declare
      DVDH		: POINT			:= CREC.BOUNDS.BOT_RIGHT - CREC.BOUNDS.TOP_LEFT;		--| LARGEUR ET HAUTEUR DU CONTROLE POUR SAVOIR SI C'EST UNE BARRE HORIZONTALE OU VERTICALE
      HILITED		: CONTROL_PART		:= CREC.HILITE;					--| AMENER L'ETAT D'ALLUMAGE
      PTFLECHE		: POINT;
      SLIDERRECT		: RECT;
      CURSRGN		: RGN_HDL;
               
      procedure TRACE_FLECHE ( ADATA :ADDRESS; LOC :POINT ) is
      begin COPY_BITS (
        SRC_BITS	=> (ADATA, 2, ((0, 0), (SCROLLER_WIDTH, SCROLLER_WIDTH))),
	DST_BITS	=> GET_PORT.all.all.O.PORT_BITS,
	SRC_RECT	=> ((0, 0), (SCROLLER_WIDTH, SCROLLER_WIDTH)),
	DST_RECT	=> (LOC, LOC+(SCROLLER_WIDTH,SCROLLER_WIDTH)),
	MODE	=> SRC_COPY,
	MASK	=> null
	);
      end;
               
      procedure HILITE_UP_BUTTON is
      begin
        PTFLECHE := CREC.BOUNDS.TOP_LEFT;						--| METTRE EN HAUT A GAUCHE LE CARRE DE FLECHE
        if DVDH.V > DVDH.H then							--| BARRE VERTICALE
          TRACE_FLECHE ( HILITED_UP_ARROW_BITS'ADDRESS, PTFLECHE );					--| TRACER LA FLECHE HAUTE ALLUMEE
        else								--| BARRE HORIZONTALE
          TRACE_FLECHE ( HILITED_LEFT_ARROW_BITS'ADDRESS, PTFLECHE );					--| TRACER LA FLECHE DROITE ALLUMEE
        end if;
      end HILITE_UP_BUTTON;
               
      procedure NO_HILITE_UP_BUTTON is
      begin 
        PTFLECHE := CREC.BOUNDS.TOP_LEFT;						--| METTRE EN HAUT A GAUCHE LE CARRE DE FLECHE
        if (DVDH.V > DVDH.H) then							--| BARRE VERTICALE
          TRACE_FLECHE ( UP_ARROW_BITS'ADDRESS, PTFLECHE );						--| TRACER LA FLECHE HAUTE ETEINTE
        else								--| BARRE HORIZONTALE
          TRACE_FLECHE ( LEFT_ARROW_BITS'ADDRESS, PTFLECHE );					--| TRACER LA FLECHE GAUCHE ETEINTE
        end if;
      end NO_HILITE_UP_BUTTON;
               
      procedure HILITE_DOWN_BUTTON is
      begin
        PTFLECHE := CREC.BOUNDS.BOT_RIGHT - (SCROLLER_WIDTH,SCROLLER_WIDTH);					--| METTRE EN BAS A DROITE LE CARRE DE FLECHE ET REMONTER ET DECALER A GAUCHE LE CARRE DE FLECHE
        if DVDH.V > DVDH.H then
          TRACE_FLECHE ( HILITED_DOWN_ARROW_BITS'ADDRESS, PTFLECHE );					--| BARRE VERTICALE, TRACER LA FLECHE BASSE ALLUMEE
        else
          TRACE_FLECHE ( HILITED_RIGHT_ARROW_BITS'ADDRESS, PTFLECHE );					--| BARRE HORIZONTALE, TRACER LA FLECHE DROITE ALLUMEE
        end if;
      end HILITE_DOWN_BUTTON;
               
      procedure NO_HILITE_DOWN_BUTTON is
      begin
        PTFLECHE:= CREC.BOUNDS.BOT_RIGHT - (SCROLLER_WIDTH,SCROLLER_WIDTH);					--| METTRE EN BAS A DROITE LE CARRE DE FLECHE ET REMONTER ET DECALER A GAUCHE LE CARRE DE FLECHE
        if (DVDH.V > DVDH.H) then
          TRACE_FLECHE ( DOWN_ARROW_BITS'ADDRESS, PTFLECHE );					--| BARRE VERTICALE, TRACER LA FLECHE BASSE ETEINTE
        else
          TRACE_FLECHE ( RIGHT_ARROW_BITS'ADDRESS, PTFLECHE );					--| BARRE HORIZONTALE, TRACER LA FLECHE DROITE ETEINTE
        end if;
      end NO_HILITE_DOWN_BUTTON;
               
    begin
         --|	DEMANDE DE TRACE PARTIEL
      if (CP = PAGE_UP) or (CP = PAGE_DOWN) then
        goto FIN;								--| PAS D'ALLUMAGE DE CES PARTIES
      end if;
      if CP = UP_ARROW then							--| SI L'ON DEMANDE A TRACER SEULEMENT LA FLECHE HAUTE/GAUCHE
        if HILITED = UP_ARROW then
          HILITE_UP_BUTTON; 
          goto FIN;								--| SI LE BOUTON EST ALLUME, TRACER AVEC ALLUMAGE
        else
          NO_HILITE_UP_BUTTON; 
          goto FIN;								--| SI LE CONTROLE EST ACTIF SANS ALLUMAGE OU INACTIF, TRACER SANS ALLUMAGE
        end if;
      end if;
      if CP = DOWN_ARROW then							--| SI L'ON DEMANDE A TRACER SEULEMENT LA FLECHE HAUTE/GAUCHE
        if HILITED = DOWN_ARROW then 
          HILITE_DOWN_BUTTON; 
          goto FIN;
        else
          NO_HILITE_DOWN_BUTTON; 
          goto FIN;								--| SI LE CONTROLE EST ACTIF SANS ALLUMAGE OU INACTIF, TRACER SANS ALLUMAGE
        end if;
      end if;
         --|	CALCULER LE CONTOUR DE GLISSIERE
      if DVDH.V > DVDH.H then										--| BARRE VERTICALE
        SLIDERRECT := (
	(V=> CREC.BOUNDS.TOP_LEFT.V  + SCROLLER_WIDTH -1, H=> CREC.BOUNDS.TOP_LEFT.H),
	(V=> CREC.BOUNDS.BOT_RIGHT.V - SCROLLER_WIDTH +1, H=> CREC.BOUNDS.BOT_RIGHT.H)
	);
      else											--| BARRE HORIZONTALE
        SLIDERRECT:= (
	(V=> CREC.BOUNDS.TOP_LEFT.V,  H=> CREC.BOUNDS.TOP_LEFT.H  + SCROLLER_WIDTH -1),
	(V=> CREC.BOUNDS.BOT_RIGHT.V, H=> CREC.BOUNDS.BOT_RIGHT.H - SCROLLER_WIDTH +1)
	);
      end if;
         --|	TRACE DE LA BARRE DANS SON ENSEMBLE SAUF LE CURSEUR
      if CP /= THUMB then										--| ON NE DEMANDE PAS A NE TRACER QUE LE CURSEUR
            --|	TRACER LES FLECHES ET CONTOURER LA GLISSIERE
        if DVDH.V > DVDH.H then									--| BARRE VERTICALE
          if HILITED /= UP_ARROW then									--| SI ELLE N'EST PAS ALLUMEE
            PTFLECHE := CREC.BOUNDS.TOP_LEFT;
            TRACE_FLECHE ( UP_ARROW_BITS'ADDRESS, PTFLECHE );						--| TRACER LA FLECHE DU HAUT
          end if;
          if HILITED /= DOWN_ARROW then									--| SI ELLE N'EST PAS ALLUMEE
            PTFLECHE.V := CREC.BOUNDS.BOT_RIGHT.V - SCROLLER_WIDTH;
            TRACE_FLECHE ( DOWN_ARROW_BITS'ADDRESS, PTFLECHE );						--| TRACER LA FLECHE DU BAS
          end if;
        else											--| BARRE HORIZONTALE
          if HILITED /= UP_ARROW then									--| SI ELLE N'EST PAS ALLUMEE
            PTFLECHE := CREC.BOUNDS.TOP_LEFT;
            TRACE_FLECHE ( LEFT_ARROW_BITS'ADDRESS, PTFLECHE );						--| TRACER LA FLECHE DE GAUCHE
          end if;
          if HILITED /= DOWN_ARROW then									--| SI ELLE N'EST PAS ALLUMEE
            PTFLECHE.H := CREC.BOUNDS.BOT_RIGHT.H-SCROLLER_WIDTH;
            TRACE_FLECHE ( RIGHT_ARROW_BITS'ADDRESS, PTFLECHE );						--| TRACER LA FLECHE DE DROITE
          end if;
        end if;
        FRAME_RECT( SLIDERRECT );									--| ENCADREMENT DE LA GLISSIERE
      end if;
      INSET_RECT( SLIDERRECT, (1,1) );									--| LE CONTENU DE LA GLISSIERE
      if HILITED = INACTIVE then									--| BARRE INACTIVE, Y COMPRIS POUR LE TRACE DU SEUL CURSEUR :
        ERASE_RECT( SLIDERRECT );									--| GLISSIERE BLANCHE, SANS CURSEUR
      else
        FILL_RECT ( SLIDERRECT, PAT_LTGRAY );								--| FOND GRIS DE LA GLISSIERE
        CURSRGN := RGNS.TO_HDL( CREC.DATA );								--| REGION DU CURSEUR, TENUE PAR LE CDEF
        RECT_RGN  ( CURSRGN, RECT_CURSEUR( CREC ) );							--| A LA PLACE QUE DONNE LA VALEUR, ENTRE MIN ET MAX
        ERASE_RGN ( CURSRGN ); FRAME_RGN( CURSRGN );							--| TRACER LE CURSEUR
        if CP /= THUMB then										--| TRACE COMPLET : LA FLECHE ALLUMEE EN DERNIER
          if HILITED = UP_ARROW then HILITE_UP_BUTTON; end if;
          if HILITED = DOWN_ARROW then HILITE_DOWN_BUTTON; end if;
        end if;
      end if;											--| (LES return FINAUX SAUTAIENT LA RESTAURATION DU PORT)
    end	SCROLL_BAR_DRAWING;
	------------------
 
  else					----------------
					CHECK_PUSH_RADIO:
    declare
      BOXSIZE	: constant SHORT	:= 12;
      TITLERECT, BOXRECT: RECT;
               
      procedure TRACE_TITRE ( PUSHBUTTON :BOOLEAN := FALSE) is
        L_TITRE			: SHORT		:= SHORT(CREC.TITLE.all.all.E);			--| LONGUEUR DU TITRE;
        WIDAVAIL			: SHORT		:= TITLERECT.BOT_RIGHT.H - TITLERECT.TOP_LEFT.H;		--| PLACE POUR LE TITRE;
      begin
        if (L_TITRE /= 0) and (WIDAVAIL > 0) then								--| IL Y A DES LETTRES A TRACER ET DE LA PLACE POUR TRACER QUELQUE CHOSE
          declare
            STARTH, STARTV		:SHORT;
            TITLE			:STR255;
            TITLEWID		:SHORT;								--| TAILLE DU TITRE
            FI			:FONT_INFO;
            HALFTITLEWID, CENTERH: SHORT;
          begin
            GET_C_TITLE ( C, TITLE );
            TITLEWID := STRING_WIDTH( TITLE.S( 1 .. POSITIVE( TITLE.LEN ) ) );
            TEXT_FONT ( FONTS.STANDARD_FONT'POS( FONTS.SYSTEM_FONT ) );
            if TITLEWID > WIDAVAIL then TITLEWID:= WIDAVAIL; end if;						--| LE TITRE DEPASSE
            FI := GET_FONT_INFO;
            STARTV := (TITLERECT.BOT_RIGHT.V + TITLERECT.TOP_LEFT.V + FI.ASCENT - FI.DESCENT) / 2;
                        
            if PUSHBUTTON then									--| LE TITRE EST CENTRE DANS LE BOUTON
              HALFTITLEWID := TITLEWID / 2;
              CENTERH := (TITLERECT.BOT_RIGHT.H + TITLERECT.TOP_LEFT.H) / 2;
              STARTH := CENTERH - HALFTITLEWID;
            else
              STARTH := TITLERECT.TOP_LEFT.H + 16;   							--| LE TITRE EST A DROITE DE LA CASE
            end if;
            MOVE_TO ( (V=> STARTV, H=> STARTH) );								--| ALLER AU DEPART DE TEXTE
            declare
              SAVE_CLIP	: RGN_HDL;								--| FAIRE UNE RECOPIE DE LA DECOUPE POUR RESTITUTION
              TITLERGN	: RGN_HDL	:= NEW_RGN;
            begin
              GET_CLIP( SAVE_CLIP );
              RECT_RGN( TITLERGN, TITLERECT );								--| FAIRE UNE REGION DE TITRE
              SECT_RGN( TITLERGN, SAVE_CLIP, TITLERGN );							--| REDUIRE LA REGION DE TITRE PAR LA DECOUPE
              SET_CLIP( TITLERGN ); DISPOSE_RGN ( TITLERGN );						--| CHANGER LA DECOUPE PAR RECOPIE ET DETRUIRE LA REGION DEVENUE INUTILE
              declare
                TITLE	:STR255;
              begin
                GET_C_TITLE( C, TITLE );
                DRAW_STRING( TITLE.S( 1 .. POSITIVE( TITLE.LEN ) ) );						--| DESSINER LE TITRE
              end;
              SET_CLIP( SAVE_CLIP ); DISPOSE_RGN( SAVE_CLIP );						--| REMETTRE LA DECOUPE AVEC LA RECOPIE DE SAUVEGARDE ET DETRUIRE LA COPIE DE SAUVEGARDE
            end;
          end;
        end if;
      end;
               
    begin
      ERASE_RECT( CREC.BOUNDS );									--| EFFACER L'EMPLACEMENT DU CONTROLE
      TITLERECT := CREC.BOUNDS;									--| PRENDRE EN RECOPIE LE CADRE COMME RECTANGLE DE TITRE DU BOUTON
      CLIP_RECT ( CREC.BOUNDS );									--| DECOUPE SUR LE CADRE
               
      if CREC.VAR_CODE = PUSH_BUTTON then								--| POUSSOIR
        FRAME_RECT( TITLERECT );									--| TRACER LE CONTOUR DU BOUTON
        INSET_RECT( TITLERECT, (3,3) );									--| RENTRER LE RECTANGLE DE TITRE
        TRACE_TITRE( TRUE );
        if CREC.HILITE = BUTTON_OR_BOX then INVERT_RECT ( CREC.BOUNDS ); end if;				--| INVERSER LE BOUTON SI EXERGUE DE CELUI-CI
               
      elsif CREC.VAR_CODE = CHECK_BOX then								--| CASE A COCHER
        BOXRECT := (TITLERECT.TOP_LEFT, TITLERECT.TOP_LEFT+(BOXSIZE,BOXSIZE));
        FRAME_RECT( BOXRECT );									--| CADRE DE LA CASE A COCHER
        if CREC.VAL /= 0  and CREC.HILITE /= INACTIVE then							--| VALEUR NON NULLE POUR UNE CASE A COCHER ACTIVE (FAIRE UN CROIX DEDANS)
          MOVE_TO ( BOXRECT.TOP_LEFT );
          LINE_TO ( BOXRECT.BOT_RIGHT );
          MOVE_TO ( (V=> BOXRECT.TOP_LEFT.V,  H=> BOXRECT.BOT_RIGHT.H) );
          LINE_TO ( (V=> BOXRECT.BOT_RIGHT.V, H=> BOXRECT.TOP_LEFT.H ) );
        end if;
        if CREC.HILITE = BUTTON_OR_BOX then								--| SI EXERGUE DE LA CASE A COCHER
          INSET_RECT ( BOXRECT, (1, 1) );								--| RENTRER UN PEU DANS LE CONTOUR
          FRAME_RECT ( BOXRECT );									--| POUR LA CASE A COCHER, TRACER UN SOUS RECTANGLE D'EPAISSISSEMENT
        end if;
        TITLERECT.TOP_LEFT.H := TITLERECT.TOP_LEFT.H + BOXSIZE + 4;						--| DECALER LE BORD GAUCHE DU RECTANGLE DE TITRE 4 PIXELS AU DELA DE LA CASE A COCHER
        if TITLERECT.BOT_RIGHT.H <= TITLERECT.TOP_LEFT.H then						--| SI LE RECTANGLE DEVIENT VIDE
          TITLERECT:= ((0,0),(0,0));
        else
          TRACE_TITRE;
        end if;
                  
      elsif CREC.VAR_CODE = RADIO_BUTTON then								--| RADIO
        BOXRECT := (TITLERECT.TOP_LEFT, TITLERECT.TOP_LEFT+(BOXSIZE,BOXSIZE));
        FRAME_OVAL ( BOXRECT );
        if (CREC.VAL /= 0) and (CREC.HILITE /= INACTIVE) then						--| ETAT ENFONCE D'UN BOUTON ACTIF
          INSET_RECT ( BOXRECT, (2, 2) );
          FILL_OVAL ( BOXRECT, PAT_BLACK );
        end if;
        if CREC.HILITE = BUTTON_OR_BOX then 
          INSET_RECT ( BOXRECT, (1, 1) );								--| RENTRER UN PEU DANS LE CONTOUR
          FRAME_OVAL ( BOXRECT );									--| POUR LA CASE A COCHER, TRACER UN SOUS RECTANGLE D'EPAISSISSEMENT
        end if;	
        TITLERECT.TOP_LEFT.H := TITLERECT.TOP_LEFT.H + BOXSIZE + 4;						--| DECALER LE BORD GAUCHE DU RECTANGLE DE TITRE 4 PIXELS AU DELA DE LA CASE A COCHER
        if TITLERECT.BOT_RIGHT.H <= TITLERECT.TOP_LEFT.H then						--| SI LE RECTANGLE DEVIENT VIDE
          TITLERECT:= ((0,0),(0,0));
        else
          TRACE_TITRE;
        end if;
      end if;
               
      if CREC.HILITE = INACTIVE then									--| SI LE CONTROLE EST INACTIF
        declare ETAT	: PEN_STATE	:= GET_PEN_STATE;
        begin
          PEN_MODE      ( SRC_BIC );									--| MODE ET MOTIF DE TRACE
          PEN_PAT       ( PAT_GRAY );
          PAINT_RECT    ( CREC.BOUNDS );								--| GRISER LE CONTROL
          SET_PEN_STATE( ETAT );									--| RESTAURER MODE ET MOTIF
        end;
      end if;
               
      SET_CLIP    ( SAVE_CLIP );
      DISPOSE_RGN ( SAVE_CLIP );
    end CHECK_PUSH_RADIO;
  end if;
      <<FIN>>
  SET_PORT( SAVE_PORT );

  end	STD_DRAW_PROC;
	-------------


					-------------
	function				STD_TEST_PROC		( C	:CONTROL;
								  PT	:POINT )
								return CONTROL_PART
is
  CREC	: CONTROL_REC	renames C.all.all.O;
begin 
  if CREC.VAR_CODE = SCROLL_BAR then
    if not PT_IN_RECT ( PT, CREC.BOUNDS ) then 
      return NOTHING;
    end if;
                 
    if CREC.HILITE = INACTIVE then 
      return INACTIVE;
    end if;
                 
    declare
      CURSEUR	: RECT		:= RECT_CURSEUR( CREC );
      BORNES	: RECT		renames CREC.BOUNDS;
    begin
      if VERTICALE( CREC ) then									--| BARRE VERTICALE
        if    PT.V < BORNES.TOP_LEFT.V + SCROLLER_WIDTH	then return UP_ARROW;
        elsif PT.V < CURSEUR.TOP_LEFT.V			then return PAGE_UP;
        elsif PT.V < CURSEUR.BOT_RIGHT.V			then return THUMB;
        elsif PT.V < BORNES.BOT_RIGHT.V - SCROLLER_WIDTH	then return PAGE_DOWN;
        else						       return DOWN_ARROW;
        end if;
      else											--| BARRE HORIZONTALE
        if    PT.H < BORNES.TOP_LEFT.H + SCROLLER_WIDTH	then return UP_ARROW;
        elsif PT.H < CURSEUR.TOP_LEFT.H			then return PAGE_UP;
        elsif PT.H < CURSEUR.BOT_RIGHT.H			then return THUMB;
        elsif PT.H < BORNES.BOT_RIGHT.H - SCROLLER_WIDTH	then return PAGE_DOWN;
        else						       return DOWN_ARROW;
        end if;
      end if;
    end;
  else
    if CREC.VAR_CODE = PUSH_BUTTON
	or CREC.VAR_CODE = CHECK_BOX
	or CREC.VAR_CODE = RADIO_BUTTON then
      if PT_IN_RECT ( PT, CREC.BOUNDS ) then								--| ON EST DANS LE CONTROLE
        if CREC.HILITE = INACTIVE then 
          return INACTIVE;										--| SI LE CONTROLE EST INACTIF, DIRE QUE L'ON EST DANS UN INACTIF
        else 
          return BUTTON_OR_BOX;									--| SINON LE CONTROLE EST ACTIF
        end if;
      else 
        return NOTHING;
      end if;
    end if;
  end if;
  return NOTHING;
  end	STD_TEST_PROC;
	-------------


				-------------
	procedure			STD_CALC_PROC		( C	:CONTROL;
							  CP	:CONTROL_PART;
							  RG	:in out RGN_HDL )
				-------------
  is												--| MESSAGE calcCRgns : REGION DU CONTROLE OU DU SEUL CURSEUR
    CREC	: CONTROL_REC	renames C.all.all.O;
  begin
    if CREC.VAR_CODE = SCROLL_BAR and CP = THUMB then
      RECT_RGN( RG, RECT_CURSEUR( CREC ) );
    else
      RECT_RGN( RG, CREC.BOUNDS );									--| SERT A HIDE_CONTROL POUR EFFACER ET INVALIDER
    end if;

  end	STD_CALC_PROC;
	-------------


				-------------
	procedure			STD_DRAG_PROC		( C	:CONTROL;
							  CP	:CONTROL_PART )
				-------------
  is												--| MESSAGE dragCntl : RIEN, LE TIRAGE STANDARD DU CONTROL MANAGER
  begin												--| CONVIENT (COMME LE CDEF STANDARD QUI REND 0)
    null;

  end	STD_DRAG_PROC;
	-------------


				-----------------
	procedure			STD_POSITION_PROC		( C	:CONTROL;
							  OFFSET	:POINT )
				-----------------
  is												--| MESSAGE posCntl : APRES LE TIRAGE DU CURSEUR, EN DEDUIRE
    CREC	: CONTROL_REC	renames C.all.all.O;							--| LA NOUVELLE VALEUR ET REDESSINER LE CURSEUR
    P		: SHORT;
  begin
    if CREC.VAR_CODE /= SCROLL_BAR then return; end if;
    if VERTICALE( CREC ) then
      P := POSITION_CURSEUR( CREC ) + OFFSET.V;
    else
      P := POSITION_CURSEUR( CREC ) + OFFSET.H;
    end if;
    if P < 0 then P := 0; end if;									--| RESTER DANS LA COURSE
    if P > COURSE( CREC ) then P := COURSE( CREC ); end if;
    CREC.VAL := VALEUR_EN( CREC, P );
    CALL_DRAW( C, THUMB );

  end	STD_POSITION_PROC;
	-----------------


				--------------
	procedure			STD_THUMB_PROC		( C	:CONTROL;
							  STARTPT	:POINT;
							  TC	:in out THUMBCONSTRAINTS )
				--------------
  is												--| MESSAGE thumbCntl : LIMITES DU TIRAGE DU CURSEUR
    CREC	: CONTROL_REC	renames C.all.all.O;							--| LIMIT : LE POINTEUR, DONC LE CURSEUR, RESTE DANS LA COURSE
    AVANT	: SHORT		:= POSITION_CURSEUR( CREC );							--| SLOP  : HORS DE CE CADRE LE TIRAGE EST ABANDONNE ; IL
    APRES	: SHORT		:= COURSE( CREC ) - AVANT;							--| DEBORDE DE DEUX LARGEURS SUR LES COTES, SANS LIMITE
    ECART	: constant SHORT	:= 2*SCROLLER_WIDTH;							--| DANS LE SENS DE LA BARRE
    LOIN	: constant SHORT	:= 16384;
    B		: RECT		renames CREC.BOUNDS;
  begin
    if VERTICALE( CREC ) then
      TC.LIMIT := ( TOP_LEFT	=> ( V=> STARTPT.V - AVANT,	H=> B.TOP_LEFT.H ),
		    BOT_RIGHT	=> ( V=> STARTPT.V + APRES + 1,	H=> B.BOT_RIGHT.H ) );
      TC.SLOP  := ( TOP_LEFT	=> ( V=> -LOIN,		H=> B.TOP_LEFT.H - ECART ),
		    BOT_RIGHT	=> ( V=> LOIN,			H=> B.BOT_RIGHT.H + ECART ) );
      TC.AXIS  := V_AXIS_ONLY;
    else
      TC.LIMIT := ( TOP_LEFT	=> ( V=> B.TOP_LEFT.V,		H=> STARTPT.H - AVANT ),
		    BOT_RIGHT	=> ( V=> B.BOT_RIGHT.V,		H=> STARTPT.H + APRES + 1 ) );
      TC.SLOP  := ( TOP_LEFT	=> ( V=> B.TOP_LEFT.V - ECART,	H=> -LOIN ),
		    BOT_RIGHT	=> ( V=> B.BOT_RIGHT.V + ECART,	H=> LOIN ) );
      TC.AXIS  := H_AXIS_ONLY;
    end if;

  end	STD_THUMB_PROC;
	--------------


				--------------
	procedure			STD_TRACK_PROC		( C	:CONTROL;
							  CP	:CONTROL_PART )
				--------------
  is												--| ACTION PROPRE AU CDEF (autoTrack) : LE CDEF STANDARD
  begin												--| N'EN A PAS ; LE SUIVI EST FAIT PAR TRACK_CONTROL
    null;

  end	STD_TRACK_PROC;
	--------------
   
   

  use CTRLS;
   
--|-------------------------------------------------------------------------------------------------
--|	INITIALIZATION AND ALLOCATION
--|-------------------------------------------------------------------------------------------------
   
   
--|#################################################################################################
--|	FUNCTION NEW_CONTROL
				-----------
	function			NEW_CONTROL		( THE_WINDOW	:WINDOW;
							  BOUNDS_RECT	:RECT;
							  TITLE		:STRING;
							  PROC_ID		:VARIANT;
							  VISIBLE		:BOOLEAN	:= TRUE;
							  VALUE		:SHORT	:= 0;
							  MIN		:SHORT	:= 0;
							  MAX		:SHORT	:= 1;
							  REF_CON		:MEMORY.HDL := null )
							return CONTROL
				-----------
  is
  C		: CTRLS.HDL	:= CTRLS.NEW_HANDLE;
  CREC		: CONTROL_REC	renames C.all.all.O;
begin 
  C.all.all := (
		NEXT => CTRLS.HDL( CONTROLS.CONTROL_LIST_OF( THE_WINDOW ) ),
		O    =>	(
			FAMILY	=> FAMILY_ID( VARIANT'POS( PROC_ID ) / 256 ),
			VAR_CODE	=> PROC_ID,
 			VISIBLE	=> VISIBLE,
			HILITE	=> NOTHING,
			OWNER	=> THE_WINDOW,
			BOUNDS	=> BOUNDS_RECT,
			DEF_PROC	=> STANDARD_CDEF_HDL,
			DATA	=> null,
			ACTION	=> NULL_ADDRESS,
			REF_CON	=> REF_CON,
			VAL	=> VALUE,
			MIN	=> MIN,
			MAX	=> MAX,
			TITLE	=> TOOL_UTILS.NEW_STRING( TITLE )
			)
		);
      
    if  VALUE > MAX  then  CREC.VAL := MAX;  end if; 
    if  VALUE < MIN  then  CREC.VAL := MIN;  end if;							--| CONTROLER ET LIMITER VAL
    CALL_INIT( CONTROL(C) );										--| APPEL D'INIT
    if  VISIBLE  then  CALL_DRAW( CONTROL( C ), WHOLE );  end if;						--| DESSIN COMPLET SI VISIBLE
    SET_CONTROL_LIST_OF( THE_WINDOW, CONTROL( C ) );							--| CHAINAGE
    return CONTROL( C );

  end	NEW_CONTROL;
	-----------


				---------------
	function			GET_NEW_CONTROL		( CONTROL_ID :SHORT; THE_WINDOW :WINDOW )
							return CONTROL
				---------------
  is
    function TO_CONTROL is new UNCHECKED_CONVERSION ( MEMORY.HDL, CTRLS.HDL );
    C	: CTRLS.HDL	:= TO_CONTROL( KALINDA.RESOURCES.GET_RESOURCE( ('C','N','T','L'), CONTROL_ID ) );
  begin
      --  C:= NEW_CONTROL( AMC.ALL.GENRE, F, AMC.ALL.CADRE, CHAINES32.TO_STRING( AMC.ALL.TITRE ),
      -- 	AMC.ALL.VALEUR, AMC.ALL.MIN, AMC.ALL.MAX,
      --	AMC.ALL.VISIBLE, FALSE,
      --	AMC.ALL.DONNEE);							--| CONSTRUIRE LE CONTOLE AVEC LES INDICATIONS DU MODELE
    return CONTROL( C );

  end	GET_NEW_CONTROL;
	---------------


				---------------
	procedure			DISPOSE_CONTROL		( THE_CONTROL :in out CONTROL )
				---------------
  is
    CREC		: CONTROL_REC	renames THE_CONTROL.all.all.O;
    W		: WINDOW		renames CREC.OWNER;
    PRECCTL	: CTRLS.HDL	:= null;
    CUR_CTL	: CTRLS.HDL	:= CTRLS.HDL( CONTROLS.CONTROL_LIST_OF( W ) );
  begin
    HIDE_CONTROL( THE_CONTROL );									--| CACHER LE CONTROLE
    loop												--| CHERCHER LE CONTROLE CONCERNE
      if  CUR_CTL = null  then 
        return;
      end if;
      exit when  CONTROL(CUR_CTL) /= THE_CONTROL;
     PRECCTL := CUR_CTL; CUR_CTL := CTRLS.HDL(NEXT_OF( CONTROL(CUR_CTL) ));
    end loop;
      
    if  PRECCTL = null  then
      SET_CONTROL_LIST_OF( W, CONTROL( CUR_CTL.all.all.NEXT ) );						--| ON RETIRE LE PREMIER CONTROLE
    else  PRECCTL.all.all.NEXT := CUR_CTL.all.all.NEXT;							--| SINON CONTOURNER LE CONTROLE RETIRE
    end if;
    CALL_FINAL( THE_CONTROL );									--| ACTIONS EVENTUELLES DE RELACHE

  end	DISPOSE_CONTROL;
	---------------


				-------------
	procedure			KILL_CONTROLS		( OF_WINDOW :WINDOW )
				-------------
  is
    C		: CONTROL		:= CONTROL_LIST_OF( OF_WINDOW );
  begin
    while C /= null loop
      declare
        TMP	: CONTROL		:= C;
      begin
        C := NEXT_OF( C );
        DISPOSE_CONTROL( TMP );
      end;
    end loop;

  end	KILL_CONTROLS;
	-------------

  
   
--|-------------------------------------------------------------------------------------------------
--|	CONTROL DISPLAY
--|-------------------------------------------------------------------------------------------------
   
--|#################################################################################################
--|	PROCEDURE SET_C_TITLE
procedure SET_C_TITLE ( THE_CONTROL :CONTROL; TITLE :STRING ) is
begin
  if THE_CONTROL.all.all.O.TITLE = null then
    THE_CONTROL.all.all.O.TITLE := TOOL_UTILS.NEW_STRING ( TITLE );
  else
    TOOL_UTILS.SET_STRING ( THE_CONTROL.all.all.O.TITLE, TITLE );
  end if;
end;
--|#################################################################################################
--|	FUNCTION GET_C_TITLE
procedure GET_C_TITLE ( THE_CONTROL :CONTROL; TITLE :in out STR255 ) is
  CA	: STRS.OBJET	renames THE_CONTROL.all.all.O.TITLE.all.all;
begin
  TITLE.S( 1 .. CA.E ) := STRING(CA.T( 1 .. CA.E )); TITLE.LEN := UBYTE( CA.E );
end;
--|#################################################################################################
--|	PROCEDURE HIDE_CONTROL
procedure HIDE_CONTROL ( THE_CONTROL :CONTROL ) is
  CREC	:CONTROL_REC	renames THE_CONTROL.all.all.O;
begin
  if CREC.VISIBLE then							--| SI LE CONTROLE EST VISIBLE
    declare
      SAVE_PORT	: GRAF_PORT	:= GET_PORT;
      CTL_RGN	: RGN_HDL	:= NEW_RGN;
    begin
      SET_PORT ( PORT_OF ( CREC.OWNER ) );						--| PASSER AU PORT DU CONTROLE
      CALL_CALC ( THE_CONTROL, WHOLE, CTL_RGN );
      INVAL_RGN ( CTL_RGN );							--| MARQUER LA ZONE DU CONTROLE COMME INVALIDE
      ERASE_RGN ( CTL_RGN );							--| EFFACER LA REGION DU CONTROLE
      DISPOSE_RGN ( CTL_RGN );							--| LIBERER LA REGION TEMPORAIRE (MISE EN UNION DANS L'UPDATERGN DU PORT COURANT
      SET_PORT ( SAVE_PORT );							--| RESTAURER LE PORT
    end;
    CREC.VISIBLE := FALSE;							--| INDIQUER QU'IL EST CACHE
  end if;
end;
--|#################################################################################################
--|	PROCEDURE SHOW_CONTROL
procedure SHOW_CONTROL ( THE_CONTROL :CONTROL ) is
  CREC	: CONTROL_REC	renames THE_CONTROL.all.all.O;
begin
  if not CREC.VISIBLE then							--| SI LE CONTROLE EST CACHE
    CREC.VISIBLE:= TRUE;							--| INDIQUER QU'IL EST VISIBLE
    CALL_DRAW ( THE_CONTROL, WHOLE );							--| DESSINER
  end if;
end;
--|#################################################################################################
--|	PROCEDURE DRAW_CONTROLS
procedure DRAW_CONTROLS ( OF_WINDOW :WINDOW ) is
begin
  if OF_WINDOW /= NO_WINDOW then 
    declare
      CUR_CTL	: CONTROL	:= CONTROL_LIST_OF( OF_WINDOW );					--| POINTER LE PREMIER CONTROL DE LA LISTE
    begin
      while CUR_CTL /= null loop							--| POUR TOUS LES CONTROLES
        CALL_DRAW ( CUR_CTL, WHOLE );
        CUR_CTL:= NEXT_OF ( CUR_CTL );
      end loop;
    end;
  end if;
end;
--|#################################################################################################
--|	PROCEDURE HILITE_CONTROL
procedure HILITE_CONTROL ( THE_CONTROL :CONTROL; PART :CONTROL_PART:= WHOLE ) is
begin
  if THE_CONTROL /= null then							--| RIEN A FAIRE SI LE CONTROLE EST NON NIL
    THE_CONTROL.all.all.O.HILITE := PART;						--| POSITIONNER L'ETAT D'ILLUMINATION APRES TRACE
    CALL_DRAW ( THE_CONTROL, PART );							--| ET DESSINER
  end if;
end;
--|#################################################################################################
   
   
--|-------------------------------------------------------------------------------------------------
--|	MOUSE LOCATION
--|-------------------------------------------------------------------------------------------------
   
--|#################################################################################################
--|	PROCEDURE FIND_CONTROL
procedure FIND_CONTROL ( LOCAL_POINT :POINT; THE_WINDOW :WINDOW; WHICH_CONTROL :out CONTROL; PART :out CONTROL_PART ) is
  CUR_CTL	: CONTROL	:= CONTROL_LIST_OF ( THE_WINDOW );
  ZC	: CONTROL_PART;
begin
  while CUR_CTL /= null loop
    ZC := TEST_CONTROL ( CUR_CTL, LOCAL_POINT );
    if ZC /= NOTHING then
      WHICH_CONTROL := CUR_CTL;
      PART := ZC; 
      return;
    end if;
    CUR_CTL := NEXT_OF ( CUR_CTL );
  end loop;
  PART := NOTHING; WHICH_CONTROL := null;
end;
				-------------
	function			TRACK_CONTROL		( THE_CONTROL	:CONTROL;
							  START_PT	:POINT;
							  ACTION_PROC	:ADDRESS := NULL_ADDRESS )
							return CONTROL_PART
				-------------
  is
    CREC		: CONTROL_REC	renames THE_CONTROL.all.all.O;
    SAVE_PORT		: GRAF_PORT	:= GET_PORT;
    ACTION		: ADDRESS	:= ACTION_PROC;							--| ACTION DONNEE A L'APPEL, A DEFAUT CELLE DU CONTROLE
    PARTIE		: CONTROL_PART;								--| PARTIE TOUCHEE AU DEPART
    RESULTAT		: CONTROL_PART	:= NOTHING;						--| PARTIE RENDUE : CELLE DU DEPART SI LE BOUTON Y EST RELACHE
    CADENCE		: constant DURATION := 1.0 / 30.0;						--| INTERVALLE ENTRE DEUX ACTIONS (FLECHES, PAGES)
  begin
    if CREC.HILITE = INACTIVE then									--| NE RIEN FAIRE SI LE CONTROLE EST INACTIF
      return INACTIVE;
    end if;
    SET_PORT( PORT_OF( CREC.OWNER ) );									--| POINTS EN COORDONNEES LOCALES DE LA FENETRE DU CONTROLE
    if ACTION = NULL_ADDRESS then									--| (ACTION_PROC ETAIT IGNORE : L'ACTION PASSEE PAR LE FINDER
      ACTION := CREC.ACTION;										--| N'ETAIT JAMAIS APPELEE)
    end if;
    PARTIE := CALL_TEST( THE_CONTROL, START_PT );

    if PARTIE = THUMB then										--| TIRER LE CURSEUR : thumbCntl, calcCRgns, DRAG_GRAY_RGN,
      declare											--| PUIS posCntl QUI FIXE LA VALEUR
        TC		: THUMBCONSTRAINTS;
        RG		: RGN_HDL	:= NEW_RGN;
        SAVE_CLIP	: RGN_HDL	:= NEW_RGN;
        SAVE_PAT	: PATTERN	:= GLOBALES.DRAG_PATTERN;
        DECALAGE	: POINT;
      begin
        CALL_THUMB( THE_CONTROL, START_PT, TC );
        CALL_CALC ( THE_CONTROL, THUMB, RG );
        GET_CLIP  ( SAVE_CLIP );
        CLIP_RECT ( CREC.BOUNDS );									--| LE CONTOUR GRIS RESTE DANS LA BARRE
        GLOBALES.DRAG_PATTERN := PAT_LTGRAY;
        DECALAGE := WINDOWS.DRAG_GRAY_RGN( RG, START_PT, TC.LIMIT, TC.SLOP, TC.AXIS, NULL_ADDRESS );
        GLOBALES.DRAG_PATTERN := SAVE_PAT;
        SET_CLIP   ( SAVE_CLIP );
        DISPOSE_RGN( SAVE_CLIP );
        DISPOSE_RGN( RG );
        if DECALAGE /= ( H=> -32768, V=> -32768 ) then							--| RELACHE DANS LE CADRE SLOP
          if DECALAGE /= ( H=> 0, V=> 0 ) then
            CALL_POSITION( THE_CONTROL, DECALAGE );
          end if;
          RESULTAT := THUMB;
        end if;
      end;

    elsif PARTIE /= NOTHING and PARTIE /= INACTIVE then							--| FLECHE OU PAGE : ALLUMER, AGIR TANT QUE LE POINTEUR
      declare											--| RESTE SUR LA PARTIE ET QUE LE BOUTON EST ENFONCE
        PT		: POINT;
        DEDANS	: BOOLEAN	:= TRUE;									--| LE POINTEUR EST SUR LA PARTIE DE DEPART
      begin
        HILITE_CONTROL( THE_CONTROL, PARTIE );
        loop
          if DEDANS and ACTION /= NULL_ADDRESS then
            CALL_ACTION( THE_CONTROL, PARTIE, ACTION );							--| L'ACTION PEUT DEFILER : L'ORIGINE DU PORT CHANGE
          end if;
          delay CADENCE;
          exit when not EVENTS.WAIT_MOUSE_UP;								--| SORTIR AU RELACHE DU BOUTON
          PT := GLOBAL_TO_LOCAL( EVENTS.GET_MOUSE );
          if ( CALL_TEST( THE_CONTROL, PT ) = PARTIE ) /= DEDANS then						--| ENTREE OU SORTIE DE LA PARTIE
            DEDANS := not DEDANS;
            if DEDANS then
              HILITE_CONTROL( THE_CONTROL, PARTIE );
            else
              HILITE_CONTROL( THE_CONTROL, NOTHING );
            end if;
          end if;
        end loop;
        if DEDANS then										--| (LA PARTIE COURANTE ETAIT LUE SANS AVOIR ETE
          HILITE_CONTROL( THE_CONTROL, NOTHING );								--| AFFECTEE QUAND LE RELACHE ETAIT IMMEDIAT)
          RESULTAT := PARTIE;
        end if;
      end;
    end if;

    SET_PORT( SAVE_PORT );
    return RESULTAT;

  end	TRACK_CONTROL;
	-------------
--|#################################################################################################
--|	FUNCTION TEST_CONTROL
function TEST_CONTROL ( THE_CONTROL :CONTROL; LOCAL_POINT :POINT ) return CONTROL_PART is
  CREC	: CONTROL_REC	renames THE_CONTROL.all.all.O;
  ZC	: CONTROL_PART	:= NOTHING;
begin 
  if PT_IN_RECT ( LOCAL_POINT, CREC.BOUNDS ) then							--| LE POINT DOIT D'ABORD ETRE DANS LE RECTANGLE DU CONTROL
    if CREC.VISIBLE then										--| SEUL UN CONTROLE VISIBLE PEUT ETRE TOUCHE ; LE CDEF REND
      ZC := CALL_TEST ( THE_CONTROL, LOCAL_POINT );							--| INACTIVE POUR UN CONTROLE INACTIF (LE TEST ECARTAIT TOUT
    end if;											--| CONTROLE ACTIF NON ALLUME : HILITE = NOTHING)
  end if;
  return ZC;
end;
--|#################################################################################################
   
   
--|-------------------------------------------------------------------------------------------------
--|	DEPLACEMENT ET RETAILLE DES CONTROLS
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	FUNCTION MOVE_CONTROL
procedure MOVE_CONTROL ( THE_CONTROL :CONTROL; NEW_TOP_LEFT :POINT ) is					--| COMME MoveControl : LE COIN HAUT GAUCHE EST AMENE EN
  CREC	: CONTROL_REC	renames THE_CONTROL.all.all.O;						--| NEW_TOP_LEFT (LE DECALAGE RELATIF CONTREDISAIT RETAILLE
  VISIBLE	: BOOLEAN := CREC.VISIBLE;									--| ET DRAG_CONTROL, QUI DONNENT UNE POSITION)
begin
  if VISIBLE then HIDE_CONTROL ( THE_CONTROL ); end if;							--| SI LE CONTROL EST VISIBLE, ON LE CACHE
  OFFSET_RECT ( CREC.BOUNDS, NEW_TOP_LEFT - CREC.BOUNDS.TOP_LEFT );						--| ON CHANGE SON EMPLACEMENT
  if VISIBLE then SHOW_CONTROL ( THE_CONTROL ); end if;						--| SI LE CONTROL ETAIT VISIBLE, ON LE RETRACE
end;
--|#################################################################################################
--|	PROCEDURE DRAG_CONTROL
procedure DRAG_CONTROL ( THE_CONTROL :CONTROL; START_PT :POINT; LIMIT_RECT, SLOP_RECT :RECT; AXE :CONSTRAINT ) is
  CUSTOMDRAG	: CONTROL_PART	:= NOTHING;						--| TIRAGE PARTICULARISE ?
begin
  CALL_DRAG ( THE_CONTROL, CUSTOMDRAG );						--| APPELER UN EVENTUEL TIRAGE PERSONALISE
  if CUSTOMDRAG = NOTHING then							--| RIEN N'A ETE FAIT, TIRAGE STANDARD
    declare
      CTLRGN	: RGN_HDL	:= NEW_RGN;
      OFFSET	: POINT;
    begin
      CALL_CALC ( THE_CONTROL, WHOLE, CTLRGN );
      OFFSET := WINDOWS.DRAG_GRAY_RGN ( CTLRGN, START_PT, LIMIT_RECT, SLOP_RECT, AXE, NULL_ADDRESS );
      DISPOSE_RGN ( CTLRGN );
      declare
        OLDPOS :POINT	renames THE_CONTROL.all.all.O.BOUNDS.TOP_LEFT;				--| ANCIENNE POSITION
      begin
        if OFFSET /= (-32768,-32768) and then ((OFFSET.H /= 0) or (OFFSET.V /= 0)) then				--| UN DEPLACEMENT SUR UN SEUL AXE COMPTE AUSSI
          MOVE_CONTROL ( THE_CONTROL, OLDPOS+OFFSET );						--| DEPLACER LE CONTROL
        end if;
      end;
    end;
  end if;
end;
--|#################################################################################################
--|	PROCEDURE SIZE_CONTROL
procedure SIZE_CONTROL ( THE_CONTROL :CONTROL; WIDTH, HEIGHT :SHORT ) is
  CREC	: CONTROL_REC	renames THE_CONTROL.all.all.O;
  VISIBLE	: BOOLEAN	:= CREC.VISIBLE;						--| MEMORISER L'ETAT DE VISIBILITE
begin
  if VISIBLE then HIDE_CONTROL ( THE_CONTROL ); end if;						--| SI LE CONTROLE EST VISIBLE, ON LE CACHE
  CREC.BOUNDS.BOT_RIGHT := CREC.BOUNDS.TOP_LEFT + (V=> HEIGHT, H=> WIDTH);					--| ON CHANGE SA TAILLE
  if VISIBLE then SHOW_CONTROL ( THE_CONTROL ); end if;						--| SI LE CONTROLE ETAIT VISIBLE, ON LE RETRACE
end;
--|#################################################################################################
   
   
--|-------------------------------------------------------------------------------------------------
--|	CONTROL SETTING AND RANGE
--|-------------------------------------------------------------------------------------------------
   
--|#################################################################################################
--|	PROCEDURE SET_CTL_VALUE
procedure SET_CTL_VALUE ( OF_CONTROL :CONTROL; TO :SHORT ) is
  CREC	: CONTROL_REC	renames OF_CONTROL.all.all.O;
  VAL	: SHORT	renames TO;
begin
  if VAL /= CREC.VAL then
    CREC.VAL := VAL;										--| CHANGER LA VALEUR, BORNEE A MIN .. MAX COMME SetCtlValue
    if CREC.VAL > CREC.MAX then CREC.VAL := CREC.MAX; end if;
    if CREC.VAL < CREC.MIN then CREC.VAL := CREC.MIN; end if;
    CALL_DRAW ( OF_CONTROL, THUMB );									--| PEINDRE L'INDICATEUR DU CONTROLE
  end if;
end;
--|#################################################################################################
--|	FUNCTION GET_CTL_VALUE
function GET_CTL_VALUE ( OF_CONTROL :CONTROL ) return SHORT is
begin 
  return OF_CONTROL.all.all.O.VAL;
end;
--|#################################################################################################
--|	PROCEDURE SET_CTL_MIN
procedure SET_CTL_MIN ( OF_CONTROL :CONTROL; TO :SHORT ) is
  CREC	: CONTROL_REC	renames OF_CONTROL.all.all.O;
  MIN	: SHORT	renames TO;
begin
  if MIN /= CREC.MIN then 
    if MIN > CREC.MAX then CREC.MIN := CREC.MAX;						--| MIN AFFECTE CONTROLE <= A MAX
    else CREC.MIN := MIN;
    end if;
    if CREC.VAL < CREC.MIN then							--| HAUSSER C.VAL AU BESOIN
      CREC.VAL:= CREC.MIN;
    end if;
    CALL_DRAW ( OF_CONTROL, THUMB );							--| PEINDRE L'INDICATEUR DU CONTROLE
  end if;
end;
--|#################################################################################################
--|	FUNCTION GET_CTL_MIN	
function GET_CTL_MIN ( OF_CONTROL :CONTROL ) return SHORT is
begin 
  return OF_CONTROL.all.all.O.MIN;
end;
--|#################################################################################################
--|	PROCEDURE SET_CTL_MAX
procedure SET_CTL_MAX ( OF_CONTROL :CONTROL; TO :SHORT ) is
  CREC	: CONTROL_REC	renames OF_CONTROL.all.all.O;
  MAX	: SHORT	renames TO;
begin
  if MAX /= CREC.MAX then							--| SI CHANGEMENT
    if MAX < CREC.MIN then							--| MAX AFFECTE CONTROLE >= A C.MIN
      CREC.MAX := CREC.MIN; 
    else
      CREC.MAX := MAX; end if;
    if CREC.VAL > CREC.MAX then									--| BAISSER C.VAL AU BESOIN
      CREC.VAL := CREC.MAX;
    end if;
    CALL_DRAW ( OF_CONTROL, THUMB );									--| CHANGER LE MAX ET PEINDRE L'INDICATEUR DU CONTROLE
  end if;
end;
--|#################################################################################################
--|	FUNCTION GET_CTL_MAX
function GET_CTL_MAX ( OF_CONTROL :CONTROL ) return SHORT is
begin 
  return OF_CONTROL.all.all.O.MAX;
end	GET_CTL_MAX;
	-----------
  
   
					--  D I V E R S
 

				-------------
	procedure			SET_C_REF_CON	( THE_CONTROL :CONTROL; DATA :MEMORY.HDL )
				-------------
  is
  begin  THE_CONTROL.all.all.O.REF_CON := DATA;								--| LE REFCON (DATA EST LA REGION DU CURSEUR, PROPRE AU CDEF)

  end	SET_C_REF_CON;
	-------------


				-------------
	function			GET_C_REF_CON	( THE_CONTROL :CONTROL ) return MEMORY.HDL
				-------------
  is
  begin  return THE_CONTROL.all.all.O.REF_CON;								--| LE REFCON

  end	GET_C_REF_CON;
	-------------


				--------------
	procedure			SET_CTL_ACTION	( THE_CONTROL :CONTROL; ACTION_PROC :ADDRESS )
				--------------
  is
  begin  THE_CONTROL.all.all.O.ACTION := ACTION_PROC;

  end	SET_CTL_ACTION;
	--------------


				--------------
	function			GET_CTL_ACTION	( THE_CONTROL :CONTROL ) return ADDRESS
				--------------
  is
  begin  return THE_CONTROL.all.all.O.ACTION;

  end	GET_CTL_ACTION;
	--------------


-- --|#################################################################################################
-- --|	PROCEDURE SET_CONTROL_LIST_OF
-- procedure SET_CONTROL_LIST_OF ( THE_WINDOW :WINDOW; TO :CONTROL ) is
-- begin WINDOWS.SET_CONTROL_LIST_OF ( THE_WINDOW, TO_HDL( TO ) ); end;						
-- --|#################################################################################################
-- --|	FUNCTION CONTROL_LIST_OF
-- function CONTROL_LIST_OF ( THE_WINDOW :WINDOW ) return CONTROL is
-- begin 
-- return TO_HDL ( WINDOWS.CONTROL_LIST_OF ( THE_WINDOW ) ); end;						--| DEBUT DE LISTE DES CONTROLES
--|#################################################################################################
--|	FUNCTION NEXT_OF
function NEXT_OF ( THE_CONTROL :CONTROL ) return CONTROL is
begin 
  return CONTROL( CTRLS.HDL(THE_CONTROL).all.all.NEXT);
end;
--|#################################################################################################
--|	FUNCTION WINDOW_OF
function WINDOW_OF ( THE_CONTROL :CONTROL ) return WINDOW is
begin 
  return CTRLS.HDL(THE_CONTROL).all.all.O.OWNER;
end;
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