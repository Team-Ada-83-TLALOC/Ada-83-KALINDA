
with UNCHECKED_CONVERSION;
with DISPATCH, KALINDA, GLOBALES;

separate( KALINDA.CONTROLS )
--======================================================================================================================

		package body			IMPL			is

--======================================================================================================================

  use SYSTEM, TYPES, MEMORY, DRAW, TOOL_UTILS, WINDOWS;
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------


-- INITIALIZATION AND ALLOCATION

  function  NEW_CONTROL		( THE_WINDOW :WINDOW; BOUNDS_RECT :RECT; TITLE :STRING; PROC_ID :SHORT;		--| (0)
 				  VISIBLE :BOOLEAN := TRUE;
 				  VALUE :SHORT := 0; MIN :SHORT := 0; MAX :SHORT:= 1;
 				  REF_CON :MEMORY.HDL := null )			return CONTROL;
  function  GET_NEW_CONTROL		( CONTROL_ID :SHORT; THE_WINDOW :WINDOW )		return CONTROL;	--| (1)
  procedure DISPOSE_CONTROL		( THE_CONTROL :in out CONTROL );				--| (2)
  procedure KILL_CONTROLS		( OF_WINDOW :WINDOW );				--| (3)

-- CONTROL DISPLAY

  procedure SET_C_TITLE		( THE_CONTROL :CONTROL; TITLE :STRING );			--| (4)
  procedure GET_C_TITLE		( THE_CONTROL :CONTROL; TITLE :in out STR255 );			--| (5)
  procedure HIDE_CONTROL		( THE_CONTROL :CONTROL );				--| (6)
  procedure SHOW_CONTROL		( THE_CONTROL :CONTROL );				--| (7)
  procedure DRAW_CONTROLS		( OF_WINDOW :WINDOW );				--| (8)
  procedure HILITE_CONTROL		( THE_CONTROL :CONTROL; PART :CONTROL_PART:= WHOLE );			--| (9)

-- MOUSE LOCATION

  procedure FIND_CONTROL		( LOCAL_POINT :POINT; THE_WINDOW :WINDOW;			--| (10)
 				  WHICH_CONTROL :out CONTROL; PART :out CONTROL_PART );
  function  TRACK_CONTROL		( THE_CONTROL :CONTROL; START_PT : POINT;			--| (11)
 				  ACTION_PROC :ADDRESS:= NULL_ADDRESS )			return CONTROL_PART;
  function  TEST_CONTROL		( THE_CONTROL :CONTROL; LOCAL_POINT :POINT)		return CONTROL_PART;--| (12)

-- CONTROL MOVEMENT AND SIZING

  procedure MOVE_CONTROL		( THE_CONTROL :CONTROL; LOCAL_VECTOR :POINT );			--| (13)
  procedure DRAG_CONTROL		( THE_CONTROL :CONTROL; START_PT :POINT;			--| (14)
				  LIMIT_RECT, SLOP_RECT :RECT; AXE :CONSTRAINT );
  procedure SIZE_CONTROL		( THE_CONTROL :CONTROL; WIDTH, HEIGHT :SHORT );			--| (15)

-- CONTROL SETTING AND RANGE

  procedure SET_CTL_VALUE		( OF_CONTROL :CONTROL; TO :SHORT );				--| (16)
  function  GET_CTL_VALUE		( OF_CONTROL :CONTROL )			return SHORT;	--| (17)
  procedure SET_CTL_MIN		( OF_CONTROL :CONTROL; TO :SHORT );				--| (18)
  function  GET_CTL_MIN		( OF_CONTROL :CONTROL )			return SHORT;	--| (19)
  procedure SET_CTL_MAX		( OF_CONTROL :CONTROL; TO :SHORT );				--| (20)
  function  GET_CTL_MAX		( OF_CONTROL :CONTROL )			return SHORT;	--| (21)

-- MISCELLANEOUS ROUTINES

  procedure SET_C_REF_CON		( THE_CONTROL :CONTROL; DATA :LONG );				--| (22)
  function  GET_C_REF_CON		( THE_CONTROL :CONTROL )			return LONG;	--| (23)
  procedure SET_CTL_ACTION		( THE_CONTROL :CONTROL; ACTION_PROC :ADDRESS );			--| (24)
  function  GET_CTL_ACTION		( THE_CONTROL :CONTROL )			return ADDRESS;	--| (25)
--  procedure SET_CONTROL_LIST_OF	( THE_WINDOW :WINDOW; TO :CONTROL );				--| (26)
--  function  CONTROL_LIST_OF		( THE_WINDOW :WINDOW )			return CONTROL;	--| (27)
  function  NEXT_OF			( THE_CONTROL :CONTROL )			return CONTROL;	--| (26)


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

  STANDARD_CDEF_HDL	: CDEFS.HDL	:= CDEFS.NEW_HANDLE ( 0 );
   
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
begin DRAW_PROC ( C, CP ); end;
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
procedure CALL_THUMB ( C :CONTROL; STARTPT :POINT; TC :THUMBCONSTRAINTS ) is
  OFS	: OFFSETS renames C.all.all.O.DEF_PROC.all.all.E;
  procedure THUMB_PROC ( C :CONTROL; STARTPT :POINT; TC :THUMBCONSTRAINTS );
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
procedure CALL_ACTION ( C :CONTROL; CP :CONTROL_PART ) is
  CREC	: CONTROL_REC renames C.all.all.O;
  procedure ACTION_PROC ( C :CONTROL; CP :CONTROL_PART );
  pragma INTERFACE ( ADA, ACTION_PROC );
  for ACTION_PROC use at CREC.ACTION;
begin ACTION_PROC ( C, CP ); end;
--|-------------------------------------------------------------------------------------------------
   
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_INIT_PROC
procedure STD_INIT_PROC ( C :CONTROL ) is
  CTL	: CONTROL_REC	renames C.all.all.O;
begin
  if CTL.VAR_CODE = SCROLL_BAR then							--| CAS DE "CDEF.STANDARD/SCROLLBAR"
    declare
      THUMBRGN	: RGN_HDL	:= NEW_RGN;
      AMPLITUDE	: SHORT	:= CTL.MAX - CTL.MIN;					--| TOUJOURS POSITIVE (CONTROLE PAR LES ROUTINES MIN ET MAX
      HAUTLARG	: POINT	:= CTL.BOUNDS.BOT_RIGHT - CTL.BOUNDS.TOP_LEFT;				--| LARGEUR ET HAUTEUR POUR SAVOIR SI LA BARRE EST VERTICALE
      POSTHUMB	: SHORT;
      DYNAMIQUEPIX	: SHORT;
      function TO_LONG is new UNCHECKED_CONVERSION ( RGN_HDL, LONG );
    begin
      if HAUTLARG.V > HAUTLARG.H then							--| BARRE VERTICALE
        DYNAMIQUEPIX := CTL.BOUNDS.BOT_RIGHT.V - CTL.BOUNDS.TOP_LEFT.V - 3*SCROLLER_WIDTH;
        POSTHUMB := SCROLLER_WIDTH + CTL.VAL * DYNAMIQUEPIX / AMPLITUDE;					--| POSITION DU COTE HAUT DU CURSEUR EN PROPORTION
        RECT_RGN ( THUMBRGN,
 	( (V=> POSTHUMB, H=> 1), (V=> POSTHUMB+SCROLLER_WIDTH, H=> SCROLLER_WIDTH-1) )				--| RGN_HDL RECTANGULAIRE DU CURSEUR
	);
      else								--| BARRE HORIZONTALE
        DYNAMIQUEPIX := CTL.BOUNDS.BOT_RIGHT.H - CTL.BOUNDS.TOP_LEFT.H - 3*SCROLLER_WIDTH;				--| LIMITES GAUCHE ET DROITE POUR LE COTE GAUCHE DU CURSEUR	}
        POSTHUMB:= SCROLLER_WIDTH + CTL.VAL * DYNAMIQUEPIX / AMPLITUDE;					--| POSITION DU COTE GAUCHE DU CURSEUR
        RECT_RGN ( THUMBRGN,
	( (V=> 1, H=> POSTHUMB), (V=> SCROLLER_WIDTH-1, H=> POSTHUMB+SCROLLER_WIDTH) )				--| RGN_HDL RECTANGULAIRE DU CURSEUR
                      );
      end if;
      CTL.DATA := TO_LONG( THUMBRGN );
    end;
  end if;

end	STD_INIT_PROC;
	--------------------------------------------------------------------------------------------------------------
					----------
	function				TO_RGN_HDL

is	new UNCHECKED_CONVERSION ( LONG, RGN_HDL );
	--------------------------------------------------------------------------------------------------------------


					--------------
	procedure				STD_FINAL_PROC			( C :CONTROL )

is
  CREC		: CONTROL_REC		renames C.all.all.O;
begin
  if CREC.VAR_CODE = SCROLL_BAR then
    declare
      RG		: RGN_HDL			:= TO_RGN_HDL( CREC.DATA );
    begin
      DISPOSE_RGN( RG );
    end;
  end if;

end	STD_FINAL_PROC;
	--------------------------------------------------------------------------------------------------------------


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
      if DVDH.V > DVDH.H then							--| BARRE VERTICALE
        SLIDERRECT := (
	(V=> CREC.BOUNDS.TOP_LEFT.V  + SCROLLER_WIDTH -1, H=> CREC.BOUNDS.TOP_LEFT.H),
	(V=> CREC.BOUNDS.BOT_RIGHT.V - SCROLLER_WIDTH +1, H=> CREC.BOUNDS.BOT_RIGHT.H)
	);
      else								--| BARRE HORIZONTALE
        SLIDERRECT:= (
	(V=> CREC.BOUNDS.TOP_LEFT.V,  H=> CREC.BOUNDS.TOP_LEFT.H  + SCROLLER_WIDTH -1),
	(V=> CREC.BOUNDS.BOT_RIGHT.V, H=> CREC.BOUNDS.BOT_RIGHT.H - SCROLLER_WIDTH +1)
	);
      end if;
         --|	TRACE DE LA BARRE DANS SON ENSEMBLE SAUF LE CURSEUR
      if CP /= THUMB then							--| ON NE DEMANDE PAS A NE TRACER QUE LE CURSEUR
            --|	TRACER LES FLECHES ET CONTOURER LA GLISSIERE
        if DVDH.V > DVDH.H then							--| BARRE VERTICALE
          if HILITED /= UP_ARROW then							--| SI ELLE N'EST PAS ALLUMEE
            PTFLECHE := CREC.BOUNDS.TOP_LEFT;
            TRACE_FLECHE ( UP_ARROW_BITS'ADDRESS, PTFLECHE );					--| TRACER LA FLECHE DU HAUT
          end if;
          if HILITED /= DOWN_ARROW then							--| SI ELLE N'EST PAS ALLUMEE
            PTFLECHE.V := CREC.BOUNDS.BOT_RIGHT.V - SCROLLER_WIDTH;
            TRACE_FLECHE ( DOWN_ARROW_BITS'ADDRESS, PTFLECHE );					--| TRACER LA FLECHE DU BAS
          end if;
        else								--| BARRE HORIZONTALE
          if HILITED /= UP_ARROW then							--| SI ELLE N'EST PAS ALLUMEE
            PTFLECHE := CREC.BOUNDS.TOP_LEFT;
            TRACE_FLECHE ( LEFT_ARROW_BITS'ADDRESS, PTFLECHE );					--| TRACER LA FLECHE DE GAUCHE
          end if;
          if HILITED /= DOWN_ARROW then							--| SI ELLE N'EST PAS ALLUMEE
            PTFLECHE.H := CREC.BOUNDS.BOT_RIGHT.H-SCROLLER_WIDTH;
            TRACE_FLECHE ( RIGHT_ARROW_BITS'ADDRESS, PTFLECHE );					--| TRACER LA FLECHE DE DROITE
          end if;
        end if;
        FRAME_RECT ( SLIDERRECT );							--| ENCADREMENT DE LA GLISSERE
            --|	EFFACEMENT DE LA GLISSIERE
        if HILITED = INACTIVE then							--| SI LA BARRE EST INACTIVE, PAS DE GRISE NI DE CURSEUR	}
          OFFSET_RECT ( SLIDERRECT, (1,1) );						--| RENTRER LE CONTOUR POUR FAIRE LE CONTENU DE GLISSIERE	}
          ERASE_RECT ( SLIDERRECT );							--| EFFACER LA GLISSIERE
          goto FIN;								--| TERMINER		
        end if;
      end if;
         --|	TRACE DU FOND DE GLISSIERE ET DU CURSEUR
      INSET_RECT ( SLIDERRECT, (1,1) );							--| RENTRER LE CONTOUR POUR FAIRE LE CONTENU
      FILL_RECT ( SLIDERRECT, PAT_LTGRAY );						--| FOND GRIS DE LA BARRE DE DEFILEMENT
      declare
        CURSRGN	: RGN_HDL	:= TO_RGN_HDL ( CREC.DATA );					--| POINTER LA REGION CURSEUR
        begin
          if DVDH.V > DVDH.H then							--| BARRE VERTICALE
            RECT_RGN ( CURSRGN,( (V=> SCROLLER_WIDTH, H=> 1),
	(V=> 2*SCROLLER_WIDTH, H=> SCROLLER_WIDTH) ) );					--| REMETTRE LA REGION RECTANGULAIRE DU CURSEUR A SON ZERO
          else
            RECT_RGN ( CURSRGN,( (V=> 1, H=> SCROLLER_WIDTH),
	(V=> SCROLLER_WIDTH, H=> 2*SCROLLER_WIDTH) ) );					--| REMETTRE LA REGION RECTANGULAIRE DU CURSEUR A SON ZERO
          end if;
        end;
       declare
         AMPLITUDE			: SHORT		:= CREC.MAX - CREC.MIN;
         DYNAMIQUEPIX		: SHORT;
       begin
        if AMPLITUDE /= 0 then
          if DVDH.V > DVDH.H then							--| BARRE VERTICALE
            DYNAMIQUEPIX := CREC.BOUNDS.BOT_RIGHT.V - CREC.BOUNDS.TOP_LEFT.V
	- 3*SCROLLER_WIDTH;
	OFFSET_RGN ( CURSRGN,						--| REPLACER LA REGION CURSEUR QUI EST STOCKEE RELATIVEMENT AU TOPLEFT DU CONTROLRECT
	  (V=>SHORT( LONG(DYNAMIQUEPIX) * LONG(CREC.VAL) / LONG(AMPLITUDE) ), H=>0)
	  );
          else								--| BARRE HORIZONTALE
            DYNAMIQUEPIX := CREC.BOUNDS.BOT_RIGHT.H - CREC.BOUNDS.TOP_LEFT.H
	- 3*SCROLLER_WIDTH;
	OFFSET_RGN ( CURSRGN,						--| REPLACER LA REGION CURSEUR QUI EST STOCKEE RELATIVEMENT AU TOPLEFT DU CONTROLRECT
	  (V=> 0, H=> SHORT( LONG(DYNAMIQUEPIX) * LONG(CREC.VAL) / LONG(AMPLITUDE) ) )
	  );
          end if;
        end if;
        OFFSET_RGN( CURSRGN, CREC.BOUNDS.TOP_LEFT );						--| METTRE EN COORDONNEES LOCALES
        ERASE_RGN ( CURSRGN ); FRAME_RGN( CURSRGN );						--| TRACER LE CURSEUR
        OFFSET_RGN( CURSRGN, -CREC.BOUNDS.TOP_LEFT );						--| REMETTRE EN COORDONNEES RELATIVES AU TOPLEFT DU CONTROLRECT
      end;
               
      if HILITED = UP_ARROW then HILITE_UP_BUTTON;						--| SI LA FLECHE HAUTE/GAUCHE EST ALLUMEE, L'ETEINDRE
        return;
      end if;
      if HILITED = DOWN_ARROW then HILITE_DOWN_BUTTON;						--| SI LA FLECHE BASSE/DROITE EST ALLUMEE, L'ETEINDRE
        return;
      end if;
    end SCROLL_BAR_DRAWING;
            
  else
CHECK_PUSH_RADIO:
    declare
      BOXSIZE	: constant SHORT	:= 12;
      TITLERECT, BOXRECT: RECT;
               
      procedure TRACE_TITRE ( PUSHBUTTON :BOOLEAN := FALSE) is
        L_TITRE			: SHORT		:= SHORT(CREC.TITLE.all.all.E);					--| LONGUEUR DU TITRE;
        WIDAVAIL			: SHORT		:= TITLERECT.BOT_RIGHT.H - TITLERECT.TOP_LEFT.H;				--| PLACE POUR LE TITRE;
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
            if TITLEWID > WIDAVAIL then TITLEWID:= WIDAVAIL; end if;					--| LE TITRE DEPASSE
            FI := GET_FONT_INFO;
            STARTV := (TITLERECT.BOT_RIGHT.V + TITLERECT.TOP_LEFT.V + FI.ASCENT - FI.DESCENT) / 2;
                        
            if PUSHBUTTON then							--| LE TITRE EST CENTRE DANS LE BOUTON
              HALFTITLEWID := TITLEWID / 2;
              CENTERH := (TITLERECT.BOT_RIGHT.H + TITLERECT.TOP_LEFT.H) / 2;
              STARTH := CENTERH - HALFTITLEWID;
            else
              STARTH := TITLERECT.TOP_LEFT.H + 16;   						--| LE TITRE EST A DROITE DE LA CASE
            end if;
            MOVE_TO ( (V=> STARTV, H=> STARTH) );						--| ALLER AU DEPART DE TEXTE
            declare
              SAVE_CLIP	: RGN_HDL;						--| FAIRE UNE RECOPIE DE LA DECOUPE POUR RESTITUTION
              TITLERGN	: RGN_HDL	:= NEW_RGN;
            begin
              GET_CLIP ( SAVE_CLIP );
              RECT_RGN ( TITLERGN, TITLERECT );						--| FAIRE UNE REGION DE TITRE
              SECT_RGN ( TITLERGN, SAVE_CLIP, TITLERGN );						--| REDUIRE LA REGION DE TITRE PAR LA DECOUPE
              SET_CLIP ( TITLERGN ); DISPOSE_RGN ( TITLERGN );					--| CHANGER LA DECOUPE PAR RECOPIE ET DETRUIRE LA REGION DEVENUE INUTILE
              declare
                TITLE	:STR255;
              begin
                GET_C_TITLE( C, TITLE );
                DRAW_STRING( TITLE.S( 1 .. POSITIVE( TITLE.LEN ) ) );						--| DESSINER LE TITRE
              end;
              SET_CLIP( SAVE_CLIP ); DISPOSE_RGN( SAVE_CLIP );					--| REMETTRE LA DECOUPE AVEC LA RECOPIE DE SAUVEGARDE ET DETRUIRE LA COPIE DE SAUVEGARDE
            end;
          end;
        end if;
      end;
               
    begin
      ERASE_RECT ( CREC.BOUNDS );							--| EFFACER L'EMPLACEMENT DU CONTROLE
      TITLERECT := CREC.BOUNDS;							--| PRENDRE EN RECOPIE LE CADRE COMME RECTANGLE DE TITRE DU BOUTON
      CLIP_RECT ( CREC.BOUNDS );							--| DECOUPE SUR LE CADRE
               
      if CREC.VAR_CODE = PUSH_BUTTON then						--| POUSSOIR
        FRAME_RECT ( TITLERECT );							--| TRACER LE CONTOUR DU BOUTON
        INSET_RECT ( TITLERECT, (3,3) );						--| RENTRER LE RECTANGLE DE TITRE
        TRACE_TITRE( TRUE );
        if CREC.HILITE = BUTTON_OR_BOX then INVERT_RECT ( CREC.BOUNDS ); end if;				--| INVERSER LE BOUTON SI EXERGUE DE CELUI-CI
               
      elsif CREC.VAR_CODE = CHECK_BOX then						--| CASE A COCHER
        BOXRECT := (TITLERECT.TOP_LEFT, TITLERECT.TOP_LEFT+(BOXSIZE,BOXSIZE));
        FRAME_RECT ( BOXRECT );							--| CADRE DE LA CASE A COCHER
        if CREC.VAL /= 0  and CREC.HILITE /= INACTIVE then						--| VALEUR NON NULLE POUR UNE CASE A COCHER ACTIVE (FAIRE UN CROIX DEDANS)
          MOVE_TO ( BOXRECT.TOP_LEFT );
          LINE_TO ( BOXRECT.BOT_RIGHT );
          MOVE_TO ( (V=> BOXRECT.TOP_LEFT.V,  H=> BOXRECT.BOT_RIGHT.H) );
          LINE_TO ( (V=> BOXRECT.BOT_RIGHT.V, H=> BOXRECT.TOP_LEFT.H ) );
        end if;
        if CREC.HILITE = BUTTON_OR_BOX then						--| SI EXERGUE DE LA CASE A COCHER
          INSET_RECT ( BOXRECT, (1, 1) );						--| RENTRER UN PEU DANS LE CONTOUR
          FRAME_RECT ( BOXRECT );							--| POUR LA CASE A COCHER, TRACER UN SOUS RECTANGLE D'EPAISSISSEMENT
        end if;
        TITLERECT.TOP_LEFT.H := TITLERECT.TOP_LEFT.H + BOXSIZE + 4;					--| DECALER LE BORD GAUCHE DU RECTANGLE DE TITRE 4 PIXELS AU DELA DE LA CASE A COCHER
        if TITLERECT.BOT_RIGHT.H <= TITLERECT.TOP_LEFT.H then					--| SI LE RECTANGLE DEVIENT VIDE
          TITLERECT:= ((0,0),(0,0));
        else
          TRACE_TITRE;
        end if;
                  
      elsif CREC.VAR_CODE = RADIO_BUTTON then						--| RADIO
        BOXRECT := (TITLERECT.TOP_LEFT, TITLERECT.TOP_LEFT+(BOXSIZE,BOXSIZE));
        FRAME_OVAL ( BOXRECT );
        if (CREC.VAL /= 0) and (CREC.HILITE /= INACTIVE) then					--| ETAT ENFONCE D'UN BOUTON ACTIF
          INSET_RECT ( BOXRECT, (2, 2) );
          FILL_OVAL ( BOXRECT, PAT_BLACK );
        end if;
        if CREC.HILITE = BUTTON_OR_BOX then 
          INSET_RECT ( BOXRECT, (1, 1) );						--| RENTRER UN PEU DANS LE CONTOUR
          FRAME_OVAL ( BOXRECT );							--| POUR LA CASE A COCHER, TRACER UN SOUS RECTANGLE D'EPAISSISSEMENT
        end if;
        TITLERECT.TOP_LEFT.H := TITLERECT.TOP_LEFT.H + BOXSIZE + 4;					--| DECALER LE BORD GAUCHE DU RECTANGLE DE TITRE 4 PIXELS AU DELA DE LA CASE A COCHER
        if TITLERECT.BOT_RIGHT.H <= TITLERECT.TOP_LEFT.H then					--| SI LE RECTANGLE DEVIENT VIDE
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
	--------------------------------------------------------------------------------------------------------------


					-------------
	function				STD_TEST_PROC			( C	:CONTROL;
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
      HAUTLARG : POINT	:= CREC.BOUNDS.BOT_RIGHT - CREC.BOUNDS.TOP_LEFT;				--| LARGEUR ET HAUTEUR DE LA BARRE
      DIVISION : SHORT;
    begin
      if HAUTLARG.V > HAUTLARG.H then							--| BARRE VERTICALE
        DIVISION := CREC.BOUNDS.TOP_LEFT.V + SCROLLER_WIDTH;					--| SEPARATION ENTRE LA FLECHE HAUTE ET LE PAGE UP
        if PT.V < DIVISION then							--| AU DESSUS DE LA SEPARATION RENDRE ENFLECHEMONTE
          return UP_ARROW;
        end if;
        DIVISION := CREC.BOUNDS.TOP_LEFT.V + TO_RGN_HDL ( CREC.DATA ).all.all.E.TOP_LEFT.V;				--| SEPARATION SUR LE BAS DU PAGE UP
        if PT.V < DIVISION then							--| AU DESSUS DE LA SEPARATION RENDRE ENPAGEMONTE
          return PAGE_UP;
        end if;
        DIVISION := DIVISION + SCROLLER_WIDTH - 2;						--| SEPARATION SUR LE BAS DU CURSEUR
        if PT.V < DIVISION then 
          return THUMB;
        end if;								--| AU DESSUS DE LA SEPARATION RENDRE INTHUMB
        DIVISION := CREC.BOUNDS.BOT_RIGHT.V - SCROLLER_WIDTH;					--| SEPARATION ENTRE LA FLECHE BASSE ET LE PAGE DOWN
        if PT.V < DIVISION then							--| AU DESSUS DE LA SEPARATION RENDRE ENPAGEDESCEND
          return PAGE_DOWN;
        else 
          return DOWN_ARROW;							--| AU DESSOUS RENDRE ENFLECHEDESCEND
        end if;
      else								--| BARRE HORIZONTALE
        DIVISION := CREC.BOUNDS.TOP_LEFT.H + SCROLLER_WIDTH;					--| SEPARATION ENTRE LA FLECHE GAUCHE ET LE PAGE UP
        if PT.H < DIVISION then 
          return UP_ARROW; end if;							--| AU DESSUS DE LA SEPARATION RENDRE ENFLECHEMONTE
        DIVISION := CREC.BOUNDS.TOP_LEFT.H + TO_RGN_HDL ( CREC.DATA ).all.all.E.TOP_LEFT.H;				--| SEPARATION SUR LE BAS DU PAGE UP
        if PT.H < DIVISION then 
          return PAGE_UP;  end if;							--| AU DESSUS DE LA SEPARATION RENDRE ENPAGEMONTE
        DIVISION:= DIVISION + SCROLLER_WIDTH - 2;						--| SEPARATION SUR LE BAS DU CURSEUR
        if PT.H < DIVISION then 
          return THUMB; end if;							--| AU DESSUS DE LA SEPARATION RENDRE INTHUMB
        DIVISION:= CREC.BOUNDS.BOT_RIGHT.H - SCROLLER_WIDTH;					--| SEPARATION ENTRE LA FLECHE BASSE ET LE PAGE DOWN
        if PT.H < DIVISION then 
          return PAGE_DOWN;							--| AU DESSUS DE LA SEPARATION RENDRE ENPAGEDESCEND
        else 
          return DOWN_ARROW;							--| AU DESSOUS RENDRE ENFLECHEDESCEND
        end if;
      end if;
    end;
  else
    if CREC.VAR_CODE = PUSH_BUTTON
	or CREC.VAR_CODE = CHECK_BOX
	or CREC.VAR_CODE = RADIO_BUTTON then
      if PT_IN_RECT ( PT, CREC.BOUNDS ) then						--| ON EST DANS LE CONTROLE
        if CREC.HILITE = INACTIVE then 
          return INACTIVE;							--| SI LE CONTROLE EST INACTIF, DIRE QUE L'ON EST DANS UN INACTIF
        else 
          return BUTTON_OR_BOX;							--| SINON LE CONTROLE EST ACTIF
        end if;
      else 
        return NOTHING;
      end if;
    end if;
  end if;
  return NOTHING;
end STD_TEST_PROC;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_CALC_PROC
procedure STD_CALC_PROC ( C :CONTROL; CP :CONTROL_PART; RG :in out RGN_HDL ) is
begin null;
end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_DRAG_PROC
procedure STD_DRAG_PROC ( C :CONTROL; CP :CONTROL_PART ) is
begin null;
end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_POSITION_PROC
procedure STD_POSITION_PROC ( C :CONTROL; OFFSET :POINT ) is
begin null;
end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_THUMB_PROC
procedure STD_THUMB_PROC ( C :CONTROL; STARTPT :POINT; TC :THUMBCONSTRAINTS ) is
begin null;
end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_TRACK_PROC
procedure STD_TRACK_PROC ( C :CONTROL; CP :CONTROL_PART ) is
begin null;
end;
   
   
   
   
   
   
  use CTRLS;
   
--|-------------------------------------------------------------------------------------------------
--|	INITIALIZATION AND ALLOCATION
--|-------------------------------------------------------------------------------------------------
   
   
--|#################################################################################################
--|	FUNCTION NEW_CONTROL
function NEW_CONTROL ( THE_WINDOW :WINDOW; BOUNDS_RECT :RECT; TITLE :STRING; PROC_ID :SHORT;
         		  VISIBLE :BOOLEAN := TRUE;
       		  VALUE :SHORT := 0; MIN :SHORT := 0; MAX :SHORT := 1;
          		  REF_CON :MEMORY.HDL := null ) return CONTROL is
  C	: CTRLS.HDL	:= CTRLS.NEW_HANDLE;					--| ALLOCATION DU CONTROLE
  CREC	: CONTROL_REC	renames C.all.all.O;
begin 
  C.all.all := (
	NEXT => CTRLS.HDL( CONTROLS.CONTROL_LIST_OF( THE_WINDOW ) ),
	O    =>	(
	FAMILY	=> FAMILY_ID(PROC_ID / 256),
	VAR_CODE	=> VARIANT'VAL( PROC_ID mod 16 ),
 	VISIBLE	=> VISIBLE,
	HILITE	=> NOTHING,
	OWNER	=> THE_WINDOW,
	BOUNDS	=> BOUNDS_RECT,
	DEF_PROC	=> STANDARD_CDEF_HDL,
	DATA	=> 0,
	ACTION	=> NULL_ADDRESS,
	REF_CON	=> REF_CON,
	VAL	=> VALUE,
	MIN	=> MIN,
	MAX	=> MAX,
	TITLE	=> TOOL_UTILS.NEW_STRING ( TITLE )
	)
	);
      
  if VALUE > MAX then CREC.VAL := MAX; end if; 
  if VALUE < MIN then CREC.VAL := MIN; end if;						--| CONTROLER ET LIMITER VAL
  CALL_INIT ( CONTROL(C) );							--| APPEL D'INIT
  if VISIBLE then CALL_DRAW ( CONTROL(C), WHOLE ); end if;						--| DESSIN COMPLET SI VISIBLE
  SET_CONTROL_LIST_OF ( THE_WINDOW, CONTROL(C) );						--| CHAINAGE
  return CONTROL(C);
end;
--|#################################################################################################
--|	FUNCTION GET_NEW_CONTROL
function GET_NEW_CONTROL ( CONTROL_ID :SHORT; THE_WINDOW :WINDOW ) return CONTROL is
  function TO_CONTROL is new UNCHECKED_CONVERSION ( MEMORY.HDL, CTRLS.HDL );
  C	: CTRLS.HDL	:= TO_CONTROL( KALINDA.RESOURCES.GET_RESOURCE( ('C','N','T','L'), CONTROL_ID ) );
begin
      --  C:= NOUVEAUCONTROL( AMC.ALL.GENRE, F, AMC.ALL.CADRE, CHAINES32.TO_STRING( AMC.ALL.TITRE ),
      -- 	AMC.ALL.VALEUR, AMC.ALL.MIN, AMC.ALL.MAX,
      --	AMC.ALL.VISIBLE, FALSE,
      --	AMC.ALL.DONNEE);							--| CONSTRUIRE LE CONTOLE AVEC LES INDICATIONS DU MODELE
  return CONTROL(C);
end;
--|#################################################################################################
--|	PROCEDURE DISPOSE_CONTROL
procedure DISPOSE_CONTROL ( THE_CONTROL :in out CONTROL ) is
  CREC	: CONTROL_REC	renames THE_CONTROL.all.all.O;
  W	: WINDOW	renames CREC.OWNER;
  PRECCTL	: CTRLS.HDL	:= null;
  CUR_CTL	: CTRLS.HDL	:= CTRLS.HDL( CONTROLS.CONTROL_LIST_OF( W ) );
begin
  HIDE_CONTROL( THE_CONTROL );							--| CACHER LE CONTROLE
  loop								--| CHERCHER LE CONTROLE CONCERNE
    if CUR_CTL = null then 
      return;
    end if;
    exit when CONTROL(CUR_CTL) /= THE_CONTROL;
    PRECCTL := CUR_CTL; CUR_CTL := CTRLS.HDL(NEXT_OF ( CONTROL(CUR_CTL) ));
  end loop;
      
  if PRECCTL = null then
    SET_CONTROL_LIST_OF ( W, CONTROL(CUR_CTL.all.all.NEXT) );						--| ON RETIRE LE PREMIER CONTROLE
  else PRECCTL.all.all.NEXT := CUR_CTL.all.all.NEXT;						--| SINON CONTOURNER LE CONTROLE RETIRE
  end if;
  CALL_FINAL ( THE_CONTROL );							--| ACTIONS EVENTUELLES DE RELACHE
end;
--|#################################################################################################
--|	PROCEDURE KILL_CONTROLS
procedure KILL_CONTROLS ( OF_WINDOW :WINDOW ) is
  C	: CONTROL	:= CONTROL_LIST_OF ( OF_WINDOW );
begin
  while C /= null loop
    declare
      TMP	: CONTROL	:= C;
    begin
      C := NEXT_OF ( C );
      DISPOSE_CONTROL ( TMP );
    end;
  end loop;
end;
--|#################################################################################################
   
   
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
--|#################################################################################################
--|	FUNCTION TRACK_CONTROL
function TRACK_CONTROL ( THE_CONTROL :CONTROL; START_PT : POINT; ACTION_PROC :ADDRESS := NULL_ADDRESS ) return CONTROL_PART is
  CREC		: CONTROL_REC	renames THE_CONTROL.all.all.O;
  CODEPARTIEINITIAL	: CONTROL_PART	:= NOTHING;
  CODEPARTIECOURANT	: CONTROL_PART;
  HOT_POINT		: POINT	:= START_PT;
  ALLUME		: BOOLEAN	:= FALSE;
begin 
  if CREC.HILITE = INACTIVE then							--| NE RIEN FAIRE SI LE CONTROLE EST INACTIF
    return INACTIVE;
  end if;
         
  CODEPARTIEINITIAL := CALL_TEST ( THE_CONTROL, HOT_POINT );					--| AU CAS OÙ L'ON APPELLERAIT EN ETANT HORS DU CONTROL, TERMINER
  if CODEPARTIEINITIAL = NOTHING then 
    return NOTHING;
  end if;
      
  if CODEPARTIEINITIAL /= THUMB then							--| ON NE TIRE PAS L'INDICATEUR
    loop
      if CREC.ACTION /= NULL_ADDRESS then						--| S'IL Y A UNE ACTION
        CALL_ACTION ( THE_CONTROL, CODEPARTIEINITIAL );						--| LA POSER
      end if;
      if ALLUME = FALSE then							--| SI LA PARTIE INITIALE EST ETEINTE
        HILITE_CONTROL ( THE_CONTROL, CODEPARTIEINITIAL );						--| L'ALLUMER
        ALLUME := TRUE;							--| CONSERVER UN INDICATEUR DE CET ETAT
      end if;
 <<TEST_IF_DOWN>>
      exit when not EVENTS.WAIT_MOUSE_UP;						--| SORTIR AU RELACHE DE SOURIS
      HOT_POINT := EVENTS.GET_MOUSE;							--| LIEU DE LA SOURIS
      HOT_POINT := GLOBAL_TO_LOCAL ( HOT_POINT );						--| LE METTRE EN COORDONNEES LOCALES
      CODEPARTIECOURANT := CALL_TEST ( THE_CONTROL, HOT_POINT );					--| DEMANDER LA ZONE TOUCHEE
      if CODEPARTIECOURANT /= CODEPARTIEINITIAL then						--| SI L'ON EST SUR UNE AUTRE PARTIE QUE CELLE INITIALE
        if ALLUME = TRUE then							--|   SI LA PARTIE INITIALE EST ALLUMEE
          HILITE_CONTROL ( THE_CONTROL, NOTHING );						--|     ETEINDRE TOUTE PARTIE DU CONTROL
          ALLUME := FALSE;							--|     CONSERVER UN INDICATEUR DE CET ETAT
        end if;
        goto TEST_IF_DOWN;							--| RETOURNER AU TEST DU RELACHE
      end if;
    end loop;
    if CODEPARTIECOURANT /= CODEPARTIEINITIAL then						--| SI L'ON EST DANS UNE AUTRE PARTIE QUE LA PARTIE INITIALE
      CODEPARTIEINITIAL := NOTHING;							--| LE CODE "NOTHING" SERA RENDU
    end if;
    if ALLUME = TRUE then
      HILITE_CONTROL ( THE_CONTROL, NOTHING );						--| ETEINDRE LA PARTIE ALLUMEE
    end if;
    return CODEPARTIEINITIAL;							--| OK C'EST FINI
         
  else								--| CAS DU CURSEUR
    declare
      CREC		: CONTROL_REC	renames THE_CONTROL.all.all.O;
      CURS_RGN		: RGN_HDL	:= TO_RGN_HDL ( CREC.DATA );
      CURS_DRAG		: RGN_HDL	:= null;
      CRECT		: RECT	renames CREC.BOUNDS;
      WID			: SHORT	:= CRECT.BOT_RIGHT.H - CRECT.TOP_LEFT.H;
      HEI 		: SHORT	:= CRECT.BOT_RIGHT.V - CRECT.TOP_LEFT.V;			--| LARGEUR ET HAUTEUR DE LA BARRE POUR SAVOIR SI ELLE EST VERTICALE OU HORIZONTALE
      AXIS		: CONSTRAINT;
      DECALDANSCURS		: POINT;
      SAVE_CLIP		: RGN_HDL;
      OFFS		: POINT;
      LIMIT_RECT, SLOP_RECT	: RECT;
    begin
      COPY_RGN ( CURS_RGN, CURS_DRAG );							--| COPIER LA REGION DU CURSEUR EN COORDONNEES RELATIVES AU TOPLEFT DU CONTROLRECT
      OFFSET_RGN ( CURS_DRAG, CREC.BOUNDS.TOP_LEFT );						--| METTRE LA REGION DU CURSEUR EN COORDONNEES LOCALES DU PORT
      DECALDANSCURS := HOT_POINT - (	H=> CURS_DRAG.all.all.E.TOP_LEFT.H,					--| POSITION DU POINTE DANS LE CURSEUR
                  			V=> CURS_DRAG.all.all.E.TOP_LEFT.V );
      if HEI > WID then							--| BARRE VERTICALE
        LIMIT_RECT := (							--| REDUIRE LE RECTANGLE DE TIRE
	TOP_LEFT=> (	V=> CRECT.TOP_LEFT.V + SCROLLER_WIDTH + DECALDANSCURS.V,				--| EN HAUT POUR EVITER DE TIRER LE CURSEUR AU DELA DE LA GLISSIERE
		H=> CRECT.TOP_LEFT.H
                     	),
	BOT_RIGHT=> (	V=> CRECT.TOP_LEFT.V - 2*SCROLLER_WIDTH + DECALDANSCURS.V +1,			--| ET EN BAS POUR LA MEME RAISON
		H=> CRECT.BOT_RIGHT.H
		)
	);
        SLOP_RECT := (
	TOP_LEFT=> (	V=> LIMIT_RECT.TOP_LEFT.V - 8*SCROLLER_WIDTH,
		H=> LIMIT_RECT.TOP_LEFT.H - 2*SCROLLER_WIDTH
                     	),
	BOT_RIGHT=> (	V=> LIMIT_RECT.BOT_RIGHT.V + 8*SCROLLER_WIDTH,
		H=> LIMIT_RECT.BOT_RIGHT.H + 2*SCROLLER_WIDTH
                     	)
	);
        AXIS := V_AXIS_ONLY;
      else								--| BARRE HORIZONTALE
        LIMIT_RECT := (							--| REDUIRE LE RECTANGLE DE TIRE
	TOP_LEFT=> (	V=> CRECT.TOP_LEFT.V,
		H=> CRECT.TOP_LEFT.H + SCROLLER_WIDTH + DECALDANSCURS.H				--| A GAUCHE POUR EVITER DE TIRER LE CURSEUR AU DELA DE LA GLISSIERE
                     	),
	BOT_RIGHT=> (	V=> CRECT.TOP_LEFT.V,
		H=> CRECT.BOT_RIGHT.H - 2*SCROLLER_WIDTH + DECALDANSCURS.H +1			--| ET A DROITE POUR LA MEME RAISON
                     	)
                     );
        SLOP_RECT := (
	TOP_LEFT=> (	V=> LIMIT_RECT.TOP_LEFT.V - 2*SCROLLER_WIDTH,
		H=> LIMIT_RECT.TOP_LEFT.H - 8*SCROLLER_WIDTH
                     	),
	BOT_RIGHT=> (	V=> LIMIT_RECT.BOT_RIGHT.V + 2*SCROLLER_WIDTH,
                     	H=> LIMIT_RECT.BOT_RIGHT.H + 8*SCROLLER_WIDTH
		)
	);
        AXIS := H_AXIS_ONLY;
      end if;
            
      GET_CLIP ( SAVE_CLIP );							--| CONSERVER LA DECOUPE ACTUELLE
      SET_CLIP ( NEW_RGN );
      CLIP_RECT ( CRECT );							--| LA REMPLACER PAR UNE DECOUPE SUR LE CONTROL RECT
      GLOBALES.DRAG_PATTERN := PAT_LTGRAY;
      OFFS := WINDOWS.DRAG_GRAY_RGN ( CURS_DRAG, HOT_POINT, LIMIT_RECT, SLOP_RECT, AXIS, NULL_ADDRESS );			--| TIRER LA REGION DU CURSEUR
      GLOBALES.DRAG_PATTERN := PAT_GRAY;
            
      declare
        DYNAMIQUE_PIXELS, POS_THUMB: SHORT;
      begin
        if OFFS /= (-32768,-32768) then							--| S'IL Y A EU DEPLACEMENT
          if HEI > WID then							--| BARRE VERTICALE
            DYNAMIQUE_PIXELS := CRECT.BOT_RIGHT.V - CRECT.TOP_LEFT.V - 3*SCROLLER_WIDTH;				--| NOMBRE DE PIXELS POUR LA DYNAMIQUE DE BARRE
            POS_THUMB := CURS_RGN.all.all.E.TOP_LEFT.V + OFFS.V;					--| HAUT DE L'INDICATEUR RELATIVEMENT AU TOPLEFT DU CONTROLRECT
          else
            DYNAMIQUE_PIXELS := CRECT.BOT_RIGHT.H - CRECT.TOP_LEFT.H - 3*SCROLLER_WIDTH;				--| NOMBRE DE PIXELS POUR LA DYNAMIQUE DE BARRE
            POS_THUMB := CURS_RGN.all.all.E.TOP_LEFT.H + OFFS.H;					--| GAUCHE DE L'INDICATEUR RELATIVEMENT AU TOPLEFT DU CONTROLRECT
          end if;
          POS_THUMB := POS_THUMB - SCROLLER_WIDTH;						--| METTRE EN RELATIF A LA GLISSIERE
          if POS_THUMB < 0 then							--| LIMITER L'EXCURSION DUE A L'OFFSET VERS LE BAS
            POS_THUMB := 0;
          end if;
          if POS_THUMB > DYNAMIQUE_PIXELS then						--| LIMITER L'EXCURSION DUE A L'OFFSET VERS LE HAUT
            POS_THUMB := DYNAMIQUE_PIXELS;
          end if;
          SET_CTL_VALUE ( THE_CONTROL, SHORT( LONG(CREC.MAX - CREC.MIN) * LONG(POS_THUMB) / LONG(DYNAMIQUE_PIXELS)) );			--| AJUSTER LE CONTROL
        else CODEPARTIEINITIAL := NOTHING;						--| IL N'Y A PAS EU DEPLACEMENT OU BIEN ON A TERMINE LOIN DU CURSEUR
        end if;
      end;
      declare
        TMP	: RGN_HDL;
      begin
        GET_CLIP ( TMP );
        DISPOSE_RGN ( TMP );
        SET_CLIP ( SAVE_CLIP );							--| RESTAURER LA DECOUPE ANTERIEURE
      end;
      DISPOSE_RGN ( CURS_DRAG );							--| LIBERER LA COPIE DE REGION DU CURSEUR
    end;
  end if;
  return CODEPARTIEINITIAL;
end TRACK_CONTROL;
--|#################################################################################################
--|	FUNCTION TEST_CONTROL
function TEST_CONTROL ( THE_CONTROL :CONTROL; LOCAL_POINT :POINT ) return CONTROL_PART is
  CREC	: CONTROL_REC	renames THE_CONTROL.all.all.O;
  ZC	: CONTROL_PART	:= NOTHING;
begin 
  if PT_IN_RECT ( LOCAL_POINT, CREC.BOUNDS ) then						--| LE POINT DOIT D'ABORD ETRE DANS LE RECTANGLE DU CONTROL
    if CREC.HILITE = NOTHING then ZC := NOTHING;						--| SI LE CONTROL EST INACTIF, RENDRE NONACTIVE
    elsif CREC.VISIBLE then							--| SI LE CONTROL EST VISIBLE
      ZC := CALL_TEST ( THE_CONTROL, LOCAL_POINT );
    end if;
  end if;
  return ZC;
end;
--|#################################################################################################
   
   
--|-------------------------------------------------------------------------------------------------
--|	DEPLACEMENT ET RETAILLE DES CONTROLS
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	FUNCTION MOVE_CONTROL
procedure MOVE_CONTROL ( THE_CONTROL :CONTROL; LOCAL_VECTOR :POINT ) is
  CREC	: CONTROL_REC	renames THE_CONTROL.all.all.O;
  VISIBLE	: BOOLEAN	:= CREC.VISIBLE;
begin
  if VISIBLE then HIDE_CONTROL ( THE_CONTROL ); end if;						--| SI LE CONTROL EST VISIBLE, ON LE CACHE
  OFFSET_RECT ( CREC.BOUNDS, LOCAL_VECTOR );						--| ON CHANGE SON EMPLACEMENT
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
        if OFFSET /= (-32768,-32768) and then ((OFFSET.H /= 0) and (OFFSET.V /= 0)) then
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
  if VAL /= CREC.VAL then							--| SI CHANGEMENT
    CREC.VAL := VAL; CALL_DRAW ( OF_CONTROL, THUMB );						--| CHANGER LE VAL ET PEINDRE L'INDICATEUR DU CONTROLE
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
    if CREC.VAL > CREC.MAX then							--| BAISSER C.VAL AU BESOIN
      CREC.VAL := CREC.MAX;
    end if;
    CALL_DRAW ( OF_CONTROL, THUMB );							--| CHANGER LE MAX ET PEINDRE L'INDICATEUR DU CONTROLE
  end if;
end;
--|#################################################################################################
--|	FUNCTION GET_CTL_MAX
function GET_CTL_MAX ( OF_CONTROL :CONTROL ) return SHORT is
begin 
  return OF_CONTROL.all.all.O.MAX;
end;
--|#################################################################################################
   
   
--|-------------------------------------------------------------------------------------------------
--|	DIVERS
--|-------------------------------------------------------------------------------------------------
   
--|#################################################################################################
--|	PROCEDURE SET_C_REF_CON
procedure SET_C_REF_CON ( THE_CONTROL :CONTROL; DATA :LONG ) is
begin
  THE_CONTROL.all.all.O.DATA := DATA;
end;
--|#################################################################################################
--|	FUNCTION GET_C_REF_CON
function GET_C_REF_CON ( THE_CONTROL :CONTROL ) return LONG is
begin 
  return THE_CONTROL.all.all.O.DATA;
end;
--|#################################################################################################
--|	PROCEDURE SET_CTL_ACTION
procedure SET_CTL_ACTION ( THE_CONTROL :CONTROL; ACTION_PROC :ADDRESS ) is
begin
  THE_CONTROL.all.all.O.ACTION := ACTION_PROC;
end;
--|#################################################################################################
--|	FUNCTION GET_CTL_ACTION
function GET_CTL_ACTION ( THE_CONTROL :CONTROL ) return ADDRESS is
begin 
  return THE_CONTROL.all.all.O.ACTION;
end;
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

  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_CONTROLS ) := CONTROLS_TOC'ADDRESS;				--| PORTER L'ADRESSE DE TOC CONTROLS DANS LA TABLE DES TOCS DU SYSTEME
  end if;
--======================================================================================================================
end IMPL;
