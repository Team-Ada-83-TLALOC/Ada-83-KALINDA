--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
--|-------------------------------------------------------------------------------------------------
--|		KALINDA.CONTROLS
--|-------------------------------------------------------------------------------------------------
separate ( KALINDA )
package body CONTROLS is
--|-------------------------------------------------------------------------------------------------

  subtype CONTROLS_TOC	is DISPATCH.TOC ( 0..26 );		--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE CONTROLS

--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE CONTROLS.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

-- INITIALIZATION AND ALLOCATION

--|#################################################################################################
--|		FUNCTION NEW_CONTROL		(0)
function NEW_CONTROL ( THE_WINDOW :WINDOW; BOUNDS_RECT :RECT; TITLE :STRING; PROC_ID :SHORT;
 		  VISIBLE :BOOLEAN := TRUE;
 		  VALUE :SHORT := 0; MIN :SHORT := 0; MAX :SHORT:= 1;
 		  REF_CON :MEMORY.HDL := null ) return CONTROL is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  function JMP_NEW_CONTROL ( THE_WINDOW :WINDOW; BOUNDS_RECT :RECT; TITLE :STRING; PROC_ID :SHORT;
 		  VISIBLE :BOOLEAN := TRUE;
 		  VALUE :SHORT := 0; MIN :SHORT := 0; MAX :SHORT:= 1;
 		  REF_CON :MEMORY.HDL := null ) return CONTROL;
  pragma INTERFACE ( ADA, JMP_NEW_CONTROL ); for JMP_NEW_CONTROL use at JMP_TBL( 0 );

begin return JMP_NEW_CONTROL ( THE_WINDOW, BOUNDS_RECT, TITLE, PROC_ID, VISIBLE, VALUE, MIN, MAX,
 		  REF_CON ); end NEW_CONTROL;
pragma INLINE( NEW_CONTROL );

--|#################################################################################################
--|		FUNCTION GET_NEW_CONTROL		(1)
function GET_NEW_CONTROL ( CONTROL_ID :SHORT; THE_WINDOW :WINDOW ) return CONTROL is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  function JMP_GET_NEW_CONTROL ( CONTROL_ID :SHORT; THE_WINDOW :WINDOW ) return CONTROL;
  pragma INTERFACE ( ADA, JMP_GET_NEW_CONTROL ); for JMP_GET_NEW_CONTROL use at JMP_TBL( 1 );

begin return JMP_GET_NEW_CONTROL ( CONTROL_ID, THE_WINDOW ); end GET_NEW_CONTROL;
pragma INLINE( GET_NEW_CONTROL );
--|#################################################################################################
--|		PROCEDURE DISPOSE_CONTROL		(2)
procedure DISPOSE_CONTROL ( THE_CONTROL :in out CONTROL ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_DISPOSE_CONTROL ( THE_CONTROL :in out CONTROL );
  pragma INTERFACE ( ADA, JMP_DISPOSE_CONTROL ); for JMP_DISPOSE_CONTROL use at JMP_TBL( 2 );

begin JMP_DISPOSE_CONTROL ( THE_CONTROL ); end DISPOSE_CONTROL;
pragma INLINE( DISPOSE_CONTROL );
--|#################################################################################################
--|		PROCEDURE KILL_CONTROLS		(3)
procedure KILL_CONTROLS ( OF_WINDOW :WINDOW ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_KILL_CONTROLS ( OF_WINDOW :WINDOW );
  pragma INTERFACE ( ADA, JMP_KILL_CONTROLS ); for JMP_KILL_CONTROLS use at JMP_TBL( 3 );

begin JMP_KILL_CONTROLS ( OF_WINDOW ); end KILL_CONTROLS;
pragma INLINE( KILL_CONTROLS );
--|#################################################################################################

-- CONTROL DISPLAY

--|#################################################################################################
--|		PROCEDURE SET_C_TITLE		(4)
procedure SET_C_TITLE ( THE_CONTROL :CONTROL; TITLE :STRING ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_SET_C_TITLE ( THE_CONTROL :CONTROL; TITLE :STRING );
  pragma INTERFACE ( ADA, JMP_SET_C_TITLE ); for JMP_SET_C_TITLE use at JMP_TBL( 4 );

begin JMP_SET_C_TITLE ( THE_CONTROL, TITLE ); end SET_C_TITLE;
pragma INLINE( SET_C_TITLE );
--|#################################################################################################
--|		PROCEDURE GET_C_TITLE		(5)
procedure GET_C_TITLE ( THE_CONTROL :CONTROL; TITLE :in out STR255 ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_GET_C_TITLE ( THE_CONTROL :CONTROL; TITLE :in out STR255 );
  pragma INTERFACE ( ADA, JMP_GET_C_TITLE ); for JMP_GET_C_TITLE use at JMP_TBL( 5 );

begin JMP_GET_C_TITLE ( THE_CONTROL, TITLE ); end GET_C_TITLE;
pragma INLINE( GET_C_TITLE );
--|#################################################################################################
--|		PROCEDURE HIDE_CONTROL		(6)
procedure HIDE_CONTROL ( THE_CONTROL :CONTROL ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_HIDE_CONTROL ( THE_CONTROL :CONTROL );
  pragma INTERFACE ( ADA, JMP_HIDE_CONTROL ); for JMP_HIDE_CONTROL use at JMP_TBL( 6 );

begin JMP_HIDE_CONTROL ( THE_CONTROL ); end HIDE_CONTROL;
pragma INLINE( HIDE_CONTROL );
--|#################################################################################################
--|		PROCEDURE SHOW_CONTROL		(7)
procedure SHOW_CONTROL ( THE_CONTROL :CONTROL ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_SHOW_CONTROL ( THE_CONTROL :CONTROL );
  pragma INTERFACE ( ADA, JMP_SHOW_CONTROL ); for JMP_SHOW_CONTROL use at JMP_TBL( 7 );

begin JMP_SHOW_CONTROL ( THE_CONTROL ); end SHOW_CONTROL;
pragma INLINE( SHOW_CONTROL );
--|#################################################################################################
--|		PROCEDURE DRAW_CONTROLS		(8)
procedure DRAW_CONTROLS ( OF_WINDOW :WINDOW ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_DRAW_CONTROLS ( OF_WINDOW :WINDOW );
  pragma INTERFACE ( ADA, JMP_DRAW_CONTROLS ); for JMP_DRAW_CONTROLS use at JMP_TBL( 8 );

begin JMP_DRAW_CONTROLS ( OF_WINDOW ); end DRAW_CONTROLS;
pragma INLINE( DRAW_CONTROLS );
--|#################################################################################################
--|		PROCEDURE HILITE_CONTROL		(9)
procedure HILITE_CONTROL ( THE_CONTROL :CONTROL; PART :CONTROL_PART:= WHOLE ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_HILITE_CONTROL ( THE_CONTROL :CONTROL; PART :CONTROL_PART:= WHOLE );
  pragma INTERFACE ( ADA, JMP_HILITE_CONTROL ); for JMP_HILITE_CONTROL use at JMP_TBL( 9 );

begin JMP_HILITE_CONTROL ( THE_CONTROL, PART ); end HILITE_CONTROL;
pragma INLINE( HILITE_CONTROL );
--|#################################################################################################

-- MOUSE LOCATION

--|#################################################################################################
--|		PROCEDURE FIND_CONTROL		(10)
procedure FIND_CONTROL ( LOCAL_POINT :POINT; THE_WINDOW :WINDOW;
 		  WHICH_CONTROL :out CONTROL; PART :out CONTROL_PART ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_FIND_CONTROL ( LOCAL_POINT :POINT; THE_WINDOW :WINDOW;
 		  WHICH_CONTROL :out CONTROL; PART :out CONTROL_PART );
  pragma INTERFACE ( ADA, JMP_FIND_CONTROL ); for JMP_FIND_CONTROL use at JMP_TBL( 10 );

begin JMP_FIND_CONTROL ( LOCAL_POINT, THE_WINDOW, WHICH_CONTROL, PART ); end FIND_CONTROL;
pragma INLINE( FIND_CONTROL );
--|#################################################################################################
--|		FUNCTION TRACK_CONTROL		(11)
function TRACK_CONTROL ( THE_CONTROL :CONTROL; START_PT :POINT;
 		  ACTION_PROC :ADDRESS:= NULL_ADDRESS ) return CONTROL_PART is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  function JMP_TRACK_CONTROL ( THE_CONTROL :CONTROL; START_PT :POINT;
 		  ACTION_PROC :ADDRESS:= NULL_ADDRESS ) return CONTROL_PART;
  pragma INTERFACE ( ADA, JMP_TRACK_CONTROL ); for JMP_TRACK_CONTROL use at JMP_TBL( 11 );

begin return JMP_TRACK_CONTROL ( THE_CONTROL, START_PT, ACTION_PROC ); end TRACK_CONTROL;
pragma INLINE( TRACK_CONTROL );
--|#################################################################################################
--|		FUNCTION TEST_CONTROL		(12)
function TEST_CONTROL ( THE_CONTROL :CONTROL; LOCAL_POINT :POINT ) return CONTROL_PART is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  function JMP_TEST_CONTROL ( THE_CONTROL :CONTROL; LOCAL_POINT :POINT ) return CONTROL_PART;
  pragma INTERFACE ( ADA, JMP_TEST_CONTROL ); for JMP_TEST_CONTROL use at JMP_TBL( 12 );

begin return JMP_TEST_CONTROL ( THE_CONTROL, LOCAL_POINT ); end TEST_CONTROL;
pragma INLINE( TEST_CONTROL );
--|#################################################################################################

-- CONTROL MOVEMENT AND SIZING

--|#################################################################################################
--|		PROCEDURE MOVE_CONTROL		(13)
procedure MOVE_CONTROL ( THE_CONTROL :CONTROL; LOCAL_VECTOR :POINT ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_MOVE_CONTROL ( THE_CONTROL :CONTROL; LOCAL_VECTOR :POINT );
  pragma INTERFACE ( ADA, JMP_MOVE_CONTROL ); for JMP_MOVE_CONTROL use at JMP_TBL( 13 );

begin JMP_MOVE_CONTROL ( THE_CONTROL, LOCAL_VECTOR ); end MOVE_CONTROL;
pragma INLINE( MOVE_CONTROL );
--|#################################################################################################
--|		PROCEDURE DRAG_CONTROL		(14)
procedure DRAG_CONTROL ( THE_CONTROL :CONTROL; START_PT :POINT; LIMIT_RECT, SLOP_RECT :RECT; AXE :CONSTRAINT ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_DRAG_CONTROL ( THE_CONTROL :CONTROL; START_PT :POINT; LIMIT_RECT, SLOP_RECT :RECT; AXE :CONSTRAINT );
  pragma INTERFACE ( ADA, JMP_DRAG_CONTROL ); for JMP_DRAG_CONTROL use at JMP_TBL( 14 );

begin JMP_DRAG_CONTROL ( THE_CONTROL, START_PT, LIMIT_RECT, SLOP_RECT, AXE ); end DRAG_CONTROL;
pragma INLINE( DRAG_CONTROL );
--|#################################################################################################
--|		PROCEDURE SIZE_CONTROL		(15)
procedure SIZE_CONTROL ( THE_CONTROL :CONTROL; WIDTH, HEIGHT :SHORT ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_SIZE_CONTROL ( THE_CONTROL :CONTROL; WIDTH, HEIGHT :SHORT );
  pragma INTERFACE ( ADA, JMP_SIZE_CONTROL ); for JMP_SIZE_CONTROL use at JMP_TBL( 15 );

begin JMP_SIZE_CONTROL ( THE_CONTROL, WIDTH, HEIGHT ); end SIZE_CONTROL;
pragma INLINE( SIZE_CONTROL );
--|#################################################################################################

-- CONTROL SETTING AND RANGE

--|#################################################################################################
--|		PROCEDURE SET_CTL_VALUE		(16)
procedure SET_CTL_VALUE ( OF_CONTROL :CONTROL; TO :SHORT ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_SET_CTL_VALUE ( OF_CONTROL :CONTROL; TO :SHORT );
  pragma INTERFACE ( ADA, JMP_SET_CTL_VALUE ); for JMP_SET_CTL_VALUE use at JMP_TBL( 16 );

begin JMP_SET_CTL_VALUE ( OF_CONTROL, TO ); end SET_CTL_VALUE;
pragma INLINE( SET_CTL_VALUE );
--|#################################################################################################
--|		FUNCTION GET_CTL_VALUE		(17)
function GET_CTL_VALUE ( OF_CONTROL :CONTROL ) return SHORT is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  function JMP_GET_CTL_VALUE ( OF_CONTROL :CONTROL ) return SHORT;
  pragma INTERFACE ( ADA, JMP_GET_CTL_VALUE ); for JMP_GET_CTL_VALUE use at JMP_TBL( 17 );

begin return JMP_GET_CTL_VALUE ( OF_CONTROL ); end GET_CTL_VALUE;
pragma INLINE( GET_CTL_VALUE );
--|#################################################################################################
--|		PROCEDURE SET_CTL_MIN		(18)
procedure SET_CTL_MIN ( OF_CONTROL :CONTROL; TO :SHORT ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_SET_CTL_MIN ( OF_CONTROL :CONTROL; TO :SHORT );
  pragma INTERFACE ( ADA, JMP_SET_CTL_MIN ); for JMP_SET_CTL_MIN use at JMP_TBL( 18 );

begin JMP_SET_CTL_MIN ( OF_CONTROL, TO ); end SET_CTL_MIN;
pragma INLINE( SET_CTL_MIN );
--|#################################################################################################
--|		FUNCTION GET_CTL_MIN		(19)
function GET_CTL_MIN ( OF_CONTROL :CONTROL ) return SHORT is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  function JMP_GET_CTL_MIN ( OF_CONTROL :CONTROL ) return SHORT;
  pragma INTERFACE ( ADA, JMP_GET_CTL_MIN ); for JMP_GET_CTL_MIN use at JMP_TBL( 19 );

begin return JMP_GET_CTL_MIN ( OF_CONTROL ); end GET_CTL_MIN;
pragma INLINE( GET_CTL_MIN );
--|#################################################################################################
--|		PROCEDURE SET_CTL_MAX		(20)
procedure SET_CTL_MAX ( OF_CONTROL :CONTROL; TO :SHORT ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_SET_CTL_MAX ( OF_CONTROL :CONTROL; TO :SHORT );
  pragma INTERFACE ( ADA, JMP_SET_CTL_MAX ); for JMP_SET_CTL_MAX use at JMP_TBL( 20 );

begin JMP_SET_CTL_MAX ( OF_CONTROL, TO ); end SET_CTL_MAX;
pragma INLINE( SET_CTL_MAX );
--|#################################################################################################
--|		FUNCTION GET_CTL_MAX		(21)
function GET_CTL_MAX ( OF_CONTROL :CONTROL ) return SHORT is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  function JMP_GET_CTL_MAX ( OF_CONTROL :CONTROL ) return SHORT;
  pragma INTERFACE ( ADA, JMP_GET_CTL_MAX ); for JMP_GET_CTL_MAX use at JMP_TBL( 21 );

begin return JMP_GET_CTL_MAX ( OF_CONTROL ); end GET_CTL_MAX;
pragma INLINE( GET_CTL_MAX );
--|#################################################################################################

-- MISCELLANEOUS ROUTINES

--|#################################################################################################
--|		PROCEDURE SET_C_REF_CON		(22)
procedure SET_C_REF_CON ( THE_CONTROL :CONTROL; DATA :LONG ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_SET_C_REF_CON ( THE_CONTROL :CONTROL; DATA :LONG );
  pragma INTERFACE ( ADA, JMP_SET_C_REF_CON ); for JMP_SET_C_REF_CON use at JMP_TBL( 22 );

begin JMP_SET_C_REF_CON ( THE_CONTROL, DATA ); end SET_C_REF_CON;
pragma INLINE( SET_C_REF_CON );
--|#################################################################################################
--|		FUNCTION GET_C_REF_CON		(23)
function GET_C_REF_CON ( THE_CONTROL :CONTROL ) return LONG is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  function JMP_GET_C_REF_CON ( THE_CONTROL :CONTROL ) return LONG;
  pragma INTERFACE ( ADA, JMP_GET_C_REF_CON ); for JMP_GET_C_REF_CON use at JMP_TBL( 23 );

begin return JMP_GET_C_REF_CON ( THE_CONTROL ); end GET_C_REF_CON;
pragma INLINE( GET_C_REF_CON );
--|#################################################################################################
--|		PROCEDURE SET_CTL_ACTION		(24)
procedure SET_CTL_ACTION ( THE_CONTROL :CONTROL; ACTION_PROC :ADDRESS ) is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  procedure JMP_SET_CTL_ACTION ( THE_CONTROL :CONTROL; ACTION_PROC :ADDRESS );
  pragma INTERFACE ( ADA, JMP_SET_CTL_ACTION ); for JMP_SET_CTL_ACTION use at JMP_TBL( 24 );

begin JMP_SET_CTL_ACTION ( THE_CONTROL, ACTION_PROC ); end SET_CTL_ACTION;
pragma INLINE( SET_CTL_ACTION );
--|#################################################################################################
--|		FUNCTION GET_CTL_ACTION		(25)
function GET_CTL_ACTION ( THE_CONTROL :CONTROL ) return ADDRESS is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  function JMP_GET_CTL_ACTION ( THE_CONTROL :CONTROL ) return ADDRESS;
  pragma INTERFACE ( ADA, JMP_GET_CTL_ACTION ); for JMP_GET_CTL_ACTION use at JMP_TBL( 25 );

begin return JMP_GET_CTL_ACTION ( THE_CONTROL ); end GET_CTL_ACTION;
pragma INLINE( GET_CTL_ACTION );
-- --|#################################################################################################
-- --|		PROCEDURE SET_CONTROL_LIST		(26)
-- procedure SET_CONTROL_LIST_OF ( THE_WINDOW :WINDOW; TO :CONTROL ) is
-- pragma INLINE( SET_CONTROL_LIST_OF );
-- 
--   JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );
-- 
--   procedure JMP_SET_CONTROL_LIST_OF ( THE_WINDOW :WINDOW; TO :CONTROL );
--   pragma INTERFACE ( ADA, JMP_SET_CONTROL_LIST_OF ); for JMP_SET_CONTROL_LIST_OF use at JMP_TBL( 26 );
-- 
-- begin JMP_SET_CONTROL_LIST_OF ( THE_WINDOW, TO ); end SET_CONTROL_LIST_OF;
-- --|#################################################################################################
-- --|		FUNCTION CONTROL_LIST		(27)
-- function CONTROL_LIST_OF ( THE_WINDOW :WINDOW ) return CONTROL is
-- pragma INLINE( CONTROL_LIST_OF );
-- 
--   JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );
-- 
--   function JMP_CONTROL_LIST_OF ( THE_WINDOW :WINDOW ) return CONTROL;
--   pragma INTERFACE ( ADA, JMP_CONTROL_LIST_OF ); for JMP_CONTROL_LIST_OF use at JMP_TBL( 27 );
-- 
-- begin return JMP_CONTROL_LIST_OF ( THE_WINDOW ); end CONTROL_LIST_OF;
--|#################################################################################################
--|		FUNCTION NEXT_OF			(28)
function NEXT_OF ( THE_CONTROL :CONTROL ) return CONTROL is

  JMP_TBL	: CONTROLS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_CONTROLS );

  function JMP_NEXT_OF ( THE_CONTROL :CONTROL ) return CONTROL;
  pragma INTERFACE ( ADA, JMP_NEXT_OF ); for JMP_NEXT_OF use at JMP_TBL( 26 );

begin return JMP_NEXT_OF ( THE_CONTROL ); end NEXT_OF;
pragma INLINE( NEXT_OF );


--|#################################################################################################
--|	PROCEDURE SET_CONTROL_LIST_OF
procedure SET_CONTROL_LIST_OF ( THE_WINDOW :WINDOW; TO :CONTROL ) is
begin WINDOWS.SET_CONTROL_LIST_OF ( THE_WINDOW, TO_HDL( TO ) ); end;						
--|#################################################################################################
--|	FUNCTION CONTROL_LIST_OF
function CONTROL_LIST_OF ( THE_WINDOW :WINDOW ) return CONTROL is
begin 
return TO_HDL ( WINDOWS.CONTROL_LIST_OF ( THE_WINDOW ) ); end;						--| DEBUT DE LISTE DES CONTROLES

--|#################################################################################################
--|	FUNCTION BOX_OF
function BOX_OF ( THE_CONTROL :CONTROL ) return RECT is
begin 
  return THE_CONTROL.all.all.O.BOUNDS;
end BOX_OF;
--|#################################################################################################
--|	FUNCTION WINDOW_OF
function WINDOW_OF ( THE_CONTROL :CONTROL ) return WINDOW is
begin 
  return THE_CONTROL.all.all.O.OWNER;
end WINDOW_OF;





--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|-------------------------------------------------------------------------------------------------
end CONTROLS;

