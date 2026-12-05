--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
--|-------------------------------------------------------------------------------------------------
--|		KALINDA.WINDOWS
--|-------------------------------------------------------------------------------------------------
separate ( KALINDA )
package body WINDOWS is
--|-------------------------------------------------------------------------------------------------

  subtype WINDOWS_TOC	is DISPATCH.TOC ( 0..42 );		--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE WINDOWS

--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE WINDOWS.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

-- INITIALIZATION AND ALLOCATION

--|#################################################################################################
--|		FUNCTION GET_W_MGR_PORT		(0)
function GET_W_MGR_PORT return GRAF_PORT is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  function JMP_GET_W_MGR_PORT return GRAF_PORT;
  pragma INTERFACE ( ADA, JMP_GET_W_MGR_PORT ); for JMP_GET_W_MGR_PORT use at JMP_TBL( 0 );

begin return JMP_GET_W_MGR_PORT; end GET_W_MGR_PORT;
pragma INLINE( GET_W_MGR_PORT );
--|#################################################################################################
--|		FUNCTION NEW_WINDOW			(1)
function NEW_WINDOW ( BOUNDS_RECT :RECT; TITLE :STRING; VISIBLE :BOOLEAN:= TRUE;
 	  PROC_ID :SHORT:= 0; BEHIND :WINDOW:= NO_WINDOW;
 	  GO_AWAY_FLAG :BOOLEAN:= TRUE; REF_CON :MEMORY.HDL:= null ) return WINDOW is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  function JMP_NEW_WINDOW ( BOUNDS_RECT :RECT; TITLE :STRING; VISIBLE :BOOLEAN:= TRUE;
 	        PROC_ID :SHORT:= 0; BEHIND :WINDOW:= null;
 	        GO_AWAY_FLAG :BOOLEAN:= TRUE; REF_CON :MEMORY.HDL:= null ) return WINDOW;
  pragma INTERFACE ( ADA, JMP_NEW_WINDOW ); for JMP_NEW_WINDOW use at JMP_TBL( 1 );

begin return JMP_NEW_WINDOW ( BOUNDS_RECT, TITLE, VISIBLE, PROC_ID, BEHIND, GO_AWAY_FLAG, REF_CON ); end NEW_WINDOW;
pragma INLINE( NEW_WINDOW );
--|#################################################################################################
--|		FUNCTION GET_NEW_WINDOW		(2)
function GET_NEW_WINDOW ( WINDOW_ID :SHORT; BEHIND :WINDOW ) return WINDOW is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  function JMP_GET_NEW_WINDOW ( WINDOW_ID :SHORT; BEHIND :WINDOW ) return WINDOW;
  pragma INTERFACE ( ADA, JMP_GET_NEW_WINDOW ); for JMP_GET_NEW_WINDOW use at JMP_TBL( 2 );

begin return JMP_GET_NEW_WINDOW ( WINDOW_ID, BEHIND ); end GET_NEW_WINDOW;
pragma INLINE( GET_NEW_WINDOW );
--|#################################################################################################
--|		PROCEDURE CLOSE_WINDOW		(3)
procedure CLOSE_WINDOW ( THE_WINDOW :in out WINDOW ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_CLOSE_WINDOW ( THE_WINDOW :in out WINDOW );
  pragma INTERFACE ( ADA, JMP_CLOSE_WINDOW ); for JMP_CLOSE_WINDOW use at JMP_TBL( 3 );

begin JMP_CLOSE_WINDOW ( THE_WINDOW ); end CLOSE_WINDOW;
pragma INLINE( CLOSE_WINDOW );
--|#################################################################################################
--|		PROCEDURE DISPOSE_WINDOW		(4)
procedure DISPOSE_WINDOW ( THE_WINDOW :in out WINDOW ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_DISPOSE_WINDOW ( THE_WINDOW :in out WINDOW );
  pragma INTERFACE ( ADA, JMP_DISPOSE_WINDOW ); for JMP_DISPOSE_WINDOW use at JMP_TBL( 4 );

begin JMP_DISPOSE_WINDOW ( THE_WINDOW ); end DISPOSE_WINDOW;
pragma INLINE( DISPOSE_WINDOW );
--|#################################################################################################

-- WINDOW_DISPLAY

--|#################################################################################################
--|		PROCEDURE SET_W_TITLE		(5)
procedure SET_W_TITLE ( THE_WINDOW :WINDOW; TITLE :STRING ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_SET_W_TITLE ( THE_WINDOW :WINDOW; TITLE :STRING );
  pragma INTERFACE ( ADA, JMP_SET_W_TITLE ); for JMP_SET_W_TITLE use at JMP_TBL( 5 );

begin JMP_SET_W_TITLE ( THE_WINDOW, TITLE ); end SET_W_TITLE;
pragma INLINE( SET_W_TITLE );
--|#################################################################################################
--|		PROCEDURE GET_W_TITLE		(6)
procedure GET_W_TITLE ( THE_WINDOW :WINDOW; TITLE :out STRING ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_GET_W_TITLE ( THE_WINDOW :WINDOW; TITLE :out STRING );
  pragma INTERFACE ( ADA, JMP_GET_W_TITLE ); for JMP_GET_W_TITLE use at JMP_TBL( 6 );

begin JMP_GET_W_TITLE ( THE_WINDOW, TITLE ); end GET_W_TITLE;
pragma INLINE( GET_W_TITLE );
--|#################################################################################################
--|		PROCEDURE SELECT_WINDOW		(7)
procedure SELECT_WINDOW ( THE_WINDOW :WINDOW ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_SELECT_WINDOW ( THE_WINDOW :WINDOW );
  pragma INTERFACE ( ADA, JMP_SELECT_WINDOW ); for JMP_SELECT_WINDOW use at JMP_TBL( 7 );

begin JMP_SELECT_WINDOW ( THE_WINDOW ); end SELECT_WINDOW;
pragma INLINE( SELECT_WINDOW );
--|#################################################################################################
--|		PROCEDURE HIDE_WINDOW		(8)
procedure HIDE_WINDOW ( THE_WINDOW :WINDOW ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_HIDE_WINDOW ( THE_WINDOW :WINDOW );
  pragma INTERFACE ( ADA, JMP_HIDE_WINDOW ); for JMP_HIDE_WINDOW use at JMP_TBL( 8 );

begin JMP_HIDE_WINDOW ( THE_WINDOW ); end HIDE_WINDOW;
pragma INLINE( HIDE_WINDOW );
--|#################################################################################################
--|		PROCEDURE SHOW_WINDOW		(9)
procedure SHOW_WINDOW ( THE_WINDOW :WINDOW ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_SHOW_WINDOW ( THE_WINDOW :WINDOW );
  pragma INTERFACE ( ADA, JMP_SHOW_WINDOW ); for JMP_SHOW_WINDOW use at JMP_TBL( 9 );

begin JMP_SHOW_WINDOW ( THE_WINDOW ); end SHOW_WINDOW;
pragma INLINE( SHOW_WINDOW );
--|#################################################################################################
--|		PROCEDURE SHOW_HIDE			(10)
procedure SHOW_HIDE ( THE_WINDOW :WINDOW; SHOW_FLAG :BOOLEAN ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_SHOW_HIDE ( THE_WINDOW :WINDOW; SHOW_FLAG :BOOLEAN );
  pragma INTERFACE ( ADA, JMP_SHOW_HIDE ); for JMP_SHOW_HIDE use at JMP_TBL( 10 );

begin JMP_SHOW_HIDE ( THE_WINDOW, SHOW_FLAG ); end SHOW_HIDE;
pragma INLINE( SHOW_HIDE );
--|#################################################################################################
--|		PROCEDURE HILITE_WINDOW		(11)
procedure HILITE_WINDOW ( THE_WINDOW :WINDOW; F_HILITE :BOOLEAN ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_HILITE_WINDOW ( THE_WINDOW :WINDOW; F_HILITE :BOOLEAN );
  pragma INTERFACE ( ADA, JMP_HILITE_WINDOW ); for JMP_HILITE_WINDOW use at JMP_TBL( 11 );

begin JMP_HILITE_WINDOW ( THE_WINDOW, F_HILITE ); end HILITE_WINDOW;
pragma INLINE( HILITE_WINDOW );
--|#################################################################################################
--|		PROCEDURE BRING_TO_FRONT		(12)
procedure BRING_TO_FRONT ( THE_WINDOW :WINDOW ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_BRING_TO_FRONT ( THE_WINDOW :WINDOW );
  pragma INTERFACE ( ADA, JMP_BRING_TO_FRONT ); for JMP_BRING_TO_FRONT use at JMP_TBL( 12 );

begin JMP_BRING_TO_FRONT ( THE_WINDOW ); end BRING_TO_FRONT;
pragma INLINE( BRING_TO_FRONT );
--|#################################################################################################
--|		PROCEDURE SEND_BEHIND		(13)
procedure SEND_BEHIND ( THE_WINDOW, BEHIND_WINDOW :WINDOW ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_SEND_BEHIND ( THE_WINDOW, BEHIND_WINDOW :WINDOW );
  pragma INTERFACE ( ADA, JMP_SEND_BEHIND ); for JMP_SEND_BEHIND use at JMP_TBL( 13 );

begin JMP_SEND_BEHIND ( THE_WINDOW, BEHIND_WINDOW ); end SEND_BEHIND;
pragma INLINE( SEND_BEHIND );
--|#################################################################################################
--|		FUNCTION FRONT_WINDOW		(14)
function FRONT_WINDOW return WINDOW is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  function JMP_FRONT_WINDOW return WINDOW;
  pragma INTERFACE ( ADA, JMP_FRONT_WINDOW ); for JMP_FRONT_WINDOW use at JMP_TBL( 14 );

begin return JMP_FRONT_WINDOW; end FRONT_WINDOW;
pragma INLINE( FRONT_WINDOW );
--|#################################################################################################
--|		PROCEDURE DRAW_GROW_ICON		(15)
procedure DRAW_GROW_ICON ( THE_WINDOW :WINDOW ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_DRAW_GROW_ICON ( THE_WINDOW :WINDOW );
  pragma INTERFACE ( ADA, JMP_DRAW_GROW_ICON ); for JMP_DRAW_GROW_ICON use at JMP_TBL( 15 );

begin JMP_DRAW_GROW_ICON ( THE_WINDOW ); end DRAW_GROW_ICON;
pragma INLINE( DRAW_GROW_ICON );
--|#################################################################################################

-- MOUSE LOCATION

--|#################################################################################################
--|		PROCEDURE FIND_WINDOW		(16)
procedure FIND_WINDOW ( THE_PT :POINT; WHICH_WINDOW :out WINDOW; PART :out WIN_ZONE ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_FIND_WINDOW ( THE_PT :POINT; WHICH_WINDOW :out WINDOW; PART :out WIN_ZONE );
  pragma INTERFACE ( ADA, JMP_FIND_WINDOW ); for JMP_FIND_WINDOW use at JMP_TBL( 16 );

begin JMP_FIND_WINDOW ( THE_PT, WHICH_WINDOW, PART ); end FIND_WINDOW;
pragma INLINE( FIND_WINDOW );
--|#################################################################################################
--|		FUNCTION TRACK_GO_AWAY		(17)
function TRACK_GO_AWAY ( THE_WINDOW :WINDOW; THE_PT :POINT ) return BOOLEAN is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  function JMP_TRACK_GO_AWAY ( THE_WINDOW :WINDOW; THE_PT :POINT ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_TRACK_GO_AWAY ); for JMP_TRACK_GO_AWAY use at JMP_TBL( 17 );

begin return JMP_TRACK_GO_AWAY ( THE_WINDOW, THE_PT ); end TRACK_GO_AWAY;
pragma INLINE( TRACK_GO_AWAY );
--|#################################################################################################

-- WINDOW MOVEMENT AND SIZING

--|#################################################################################################
--|		PROCEDURE MOVE_WINDOW		(18)
procedure MOVE_WINDOW ( THE_WINDOW :WINDOW; PT_GLOBAL :POINT; FRONT :BOOLEAN ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_MOVE_WINDOW ( THE_WINDOW :WINDOW; PT_GLOBAL :POINT; FRONT :BOOLEAN );
  pragma INTERFACE ( ADA, JMP_MOVE_WINDOW ); for JMP_MOVE_WINDOW use at JMP_TBL( 18 );

begin JMP_MOVE_WINDOW ( THE_WINDOW, PT_GLOBAL, FRONT ); end MOVE_WINDOW;
pragma INLINE( MOVE_WINDOW );
--|#################################################################################################
--|		PROCEDURE DRAG_WINDOW		(19)
procedure DRAG_WINDOW ( THE_WINDOW :WINDOW; START_PT :POINT; BOUNDS_RECT :RECT ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_DRAG_WINDOW ( THE_WINDOW :WINDOW; START_PT :POINT; BOUNDS_RECT :RECT );
  pragma INTERFACE ( ADA, JMP_DRAG_WINDOW ); for JMP_DRAG_WINDOW use at JMP_TBL( 19 );

begin JMP_DRAG_WINDOW ( THE_WINDOW, START_PT, BOUNDS_RECT ); end DRAG_WINDOW;
pragma INLINE( DRAG_WINDOW );
--|#################################################################################################
--|		FUNCTION GROW_WINDOW		(20)
function GROW_WINDOW ( THE_WINDOW :WINDOW; START_PT :POINT; SIZE_RECT :RECT ) return POINT is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  function JMP_GROW_WINDOW ( THE_WINDOW :WINDOW; START_PT :POINT; SIZE_RECT :RECT ) return POINT;
  pragma INTERFACE ( ADA, JMP_GROW_WINDOW ); for JMP_GROW_WINDOW use at JMP_TBL( 20 );

begin return JMP_GROW_WINDOW ( THE_WINDOW, START_PT, SIZE_RECT ); end GROW_WINDOW;
pragma INLINE( GROW_WINDOW );
--|#################################################################################################
--|		PROCEDURE SIZE_WINDOW		(21)
procedure SIZE_WINDOW ( THE_WINDOW :WINDOW; WIDTH_HEIGHT :POINT; F_UPDATE :BOOLEAN ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_SIZE_WINDOW ( THE_WINDOW :WINDOW; WIDTH_HEIGHT :POINT; F_UPDATE :BOOLEAN );
  pragma INTERFACE ( ADA, JMP_SIZE_WINDOW ); for JMP_SIZE_WINDOW use at JMP_TBL( 21 );

begin JMP_SIZE_WINDOW ( THE_WINDOW, WIDTH_HEIGHT, F_UPDATE ); end SIZE_WINDOW;
pragma INLINE( SIZE_WINDOW );
--|#################################################################################################

-- UPDATE REGION MAINTENANCE

--|#################################################################################################
--|		PROCEDURE INVAL_RECT		(22)
procedure INVAL_RECT ( BAD_RECT :RECT ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_INVAL_RECT ( BAD_RECT :RECT );
  pragma INTERFACE ( ADA, JMP_INVAL_RECT ); for JMP_INVAL_RECT use at JMP_TBL( 22 );

begin JMP_INVAL_RECT ( BAD_RECT ); end INVAL_RECT;
pragma INLINE( INVAL_RECT );
--|#################################################################################################
--|		PROCEDURE INVAL_RGN			(23)
procedure INVAL_RGN ( BAD_RGN :RGN_HDL ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_INVAL_RGN ( BAD_RGN :RGN_HDL );
  pragma INTERFACE ( ADA, JMP_INVAL_RGN ); for JMP_INVAL_RGN use at JMP_TBL( 23 );

begin JMP_INVAL_RGN ( BAD_RGN ); end INVAL_RGN;
pragma INLINE( INVAL_RGN );
--|#################################################################################################
--|		PROCEDURE VALID_RECT		(24)
procedure VALID_RECT ( GOOD_RECT :RECT ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_VALID_RECT ( GOOD_RECT :RECT );
  pragma INTERFACE ( ADA, JMP_VALID_RECT ); for JMP_VALID_RECT use at JMP_TBL( 24 );

begin JMP_VALID_RECT ( GOOD_RECT ); end VALID_RECT;
pragma INLINE( VALID_RECT );
--|#################################################################################################
--|		PROCEDURE VALID_RGN			(25)
procedure VALID_RGN ( GOOD_RGN :RGN_HDL ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_VALID_RGN ( GOOD_RGN :RGN_HDL );
  pragma INTERFACE ( ADA, JMP_VALID_RGN ); for JMP_VALID_RGN use at JMP_TBL( 25 );

begin JMP_VALID_RGN ( GOOD_RGN ); end VALID_RGN;
pragma INLINE( VALID_RGN );
--|#################################################################################################
--|		PROCEDURE BEGIN_UPDATE		(26)
procedure BEGIN_UPDATE ( THE_WINDOW :WINDOW ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_BEGIN_UPDATE ( THE_WINDOW :WINDOW );
  pragma INTERFACE ( ADA, JMP_BEGIN_UPDATE ); for JMP_BEGIN_UPDATE use at JMP_TBL( 26 );

begin JMP_BEGIN_UPDATE ( THE_WINDOW ); end BEGIN_UPDATE;
pragma INLINE( BEGIN_UPDATE );
--|#################################################################################################
--|		PROCEDURE END_UPDATE		(27)
procedure END_UPDATE ( THE_WINDOW :WINDOW ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_END_UPDATE ( THE_WINDOW :WINDOW );
  pragma INTERFACE ( ADA, JMP_END_UPDATE ); for JMP_END_UPDATE use at JMP_TBL( 27 );

begin JMP_END_UPDATE ( THE_WINDOW ); end END_UPDATE;
pragma INLINE( END_UPDATE );
--|#################################################################################################

-- MISCELLANEOUS ROUTINES

--|#################################################################################################
--|		PROCEDURE SET_W_REF_CON		(28)
procedure SET_W_REF_CON ( THE_WINDOW :WINDOW; DATA :MEMORY.HDL ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_SET_W_REF_CON ( THE_WINDOW :WINDOW; DATA :MEMORY.HDL );
  pragma INTERFACE ( ADA, JMP_SET_W_REF_CON ); for JMP_SET_W_REF_CON use at JMP_TBL( 28 );

begin JMP_SET_W_REF_CON ( THE_WINDOW, DATA ); end SET_W_REF_CON;
pragma INLINE( SET_W_REF_CON );
--|#################################################################################################
--|		FUNCTION GET_W_REF_CON		(29)
function GET_W_REF_CON ( THE_WINDOW :WINDOW ) return MEMORY.HDL is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  function JMP_GET_W_REF_CON ( THE_WINDOW :WINDOW ) return MEMORY.HDL;
  pragma INTERFACE ( ADA, JMP_GET_W_REF_CON ); for JMP_GET_W_REF_CON use at JMP_TBL( 29 );

begin return JMP_GET_W_REF_CON ( THE_WINDOW ); end GET_W_REF_CON;
pragma INLINE( GET_W_REF_CON );
--|#################################################################################################
--|		PROCEDURE SET_WINDOW_PIC		(30)
procedure SET_WINDOW_PIC ( THE_WINDOW :WINDOW; PIC : PIC_HDL ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_SET_WINDOW_PIC ( THE_WINDOW :WINDOW; PIC : PIC_HDL );
  pragma INTERFACE ( ADA, JMP_SET_WINDOW_PIC ); for JMP_SET_WINDOW_PIC use at JMP_TBL( 30 );

begin JMP_SET_WINDOW_PIC ( THE_WINDOW, PIC ); end SET_WINDOW_PIC;
pragma INLINE( SET_WINDOW_PIC );
--|#################################################################################################
--|		FUNCTION GET_WINDOW_PIC		(31)
function GET_WINDOW_PIC ( THE_WINDOW :WINDOW ) return PIC_HDL is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  function JMP_GET_WINDOW_PIC ( THE_WINDOW :WINDOW ) return PIC_HDL;
  pragma INTERFACE ( ADA, JMP_GET_WINDOW_PIC ); for JMP_GET_WINDOW_PIC use at JMP_TBL( 31 );

begin return JMP_GET_WINDOW_PIC ( THE_WINDOW ); end GET_WINDOW_PIC;
pragma INLINE( GET_WINDOW_PIC );
--|#################################################################################################
--|		FUNCTION PIN_RECT			(32)
function PIN_RECT ( R :RECT; PT :POINT ) return POINT is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  function JMP_PIN_RECT ( R :RECT; PT :POINT ) return POINT;
  pragma INTERFACE ( ADA, JMP_PIN_RECT ); for JMP_PIN_RECT use at JMP_TBL( 32 );

begin return JMP_PIN_RECT ( R, PT ); end PIN_RECT;
pragma INLINE( PIN_RECT );
--|#################################################################################################
--|		FUNCTION DRAG_GRAY_RGN		(33)
function DRAG_GRAY_RGN ( THE_RGN :RGN_HDL; START_PT :POINT; LIMIT_RECT, SLOP_RECT :RECT;
 		  AXIS :CONSTRAINT; ACTION_PROC :ADDRESS ) return POINT is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  function JMP_DRAG_GRAY_RGN ( THE_RGN :RGN_HDL; START_PT :POINT; LIMIT_RECT, SLOP_RECT :RECT;
 		  AXIS :CONSTRAINT; ACTION_PROC :ADDRESS ) return POINT;
  pragma INTERFACE ( ADA, JMP_DRAG_GRAY_RGN ); for JMP_DRAG_GRAY_RGN use at JMP_TBL( 33 );

begin return JMP_DRAG_GRAY_RGN ( THE_RGN, START_PT, LIMIT_RECT, SLOP_RECT,
 		  AXIS, ACTION_PROC ); end DRAG_GRAY_RGN;
pragma INLINE( DRAG_GRAY_RGN );
--|#################################################################################################

-- LOW LEVEL ROUTINES

--|#################################################################################################
--|		PROCEDURE CHECK_UPDATE		(34)
procedure CHECK_UPDATE ( THE_EVENT :out EVENT_RECORD ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_CHECK_UPDATE ( THE_EVENT :out EVENT_RECORD );
  pragma INTERFACE ( ADA, JMP_CHECK_UPDATE ); for JMP_CHECK_UPDATE use at JMP_TBL( 34 );

begin JMP_CHECK_UPDATE ( THE_EVENT ); end CHECK_UPDATE;
pragma INLINE( CHECK_UPDATE );
--|#################################################################################################
--|		PROCEDURE CLIP_ABOVE		(35)
procedure CLIP_ABOVE ( THE_WINDOW :WINDOW ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_CLIP_ABOVE ( THE_WINDOW :WINDOW );
  pragma INTERFACE ( ADA, JMP_CLIP_ABOVE ); for JMP_CLIP_ABOVE use at JMP_TBL( 35 );

begin JMP_CLIP_ABOVE ( THE_WINDOW ); end CLIP_ABOVE;
pragma INLINE( CLIP_ABOVE );
--|#################################################################################################
--|		PROCEDURE SAVE_OLD			(36)
procedure SAVE_OLD ( THE_WINDOW :WINDOW ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_SAVE_OLD ( THE_WINDOW :WINDOW );
  pragma INTERFACE ( ADA, JMP_SAVE_OLD ); for JMP_SAVE_OLD use at JMP_TBL( 36 );

begin JMP_SAVE_OLD ( THE_WINDOW ); end SAVE_OLD;
pragma INLINE( SAVE_OLD );
--|#################################################################################################
--|		PROCEDURE DRAW_NEW			(37)
procedure DRAW_NEW ( THE_WINDOW :WINDOW; UPDATE :BOOLEAN ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_DRAW_NEW ( THE_WINDOW :WINDOW; UPDATE :BOOLEAN );
  pragma INTERFACE ( ADA, JMP_DRAW_NEW ); for JMP_DRAW_NEW use at JMP_TBL( 37 );

begin JMP_DRAW_NEW ( THE_WINDOW, UPDATE ); end DRAW_NEW;
pragma INLINE( DRAW_NEW );
--|#################################################################################################
--|		PROCEDURE PAINT_ONE			(38)
procedure PAINT_ONE ( THE_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_PAINT_ONE ( THE_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL );
  pragma INTERFACE ( ADA, JMP_PAINT_ONE ); for JMP_PAINT_ONE use at JMP_TBL( 38 );

begin JMP_PAINT_ONE ( THE_WINDOW, CLOBBERED_RGN ); end PAINT_ONE;
pragma INLINE( PAINT_ONE );
--|#################################################################################################
--|		PROCEDURE PAINT_BEHIND		(39)
procedure PAINT_BEHIND ( START_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_PAINT_BEHIND ( START_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL );
  pragma INTERFACE ( ADA, JMP_PAINT_BEHIND ); for JMP_PAINT_BEHIND use at JMP_TBL( 39 );

begin JMP_PAINT_BEHIND ( START_WINDOW, CLOBBERED_RGN ); end PAINT_BEHIND;
pragma INLINE( PAINT_BEHIND );
--|#################################################################################################
--|		PROCEDURE CALC_VIS			(40)
procedure CALC_VIS ( THE_WINDOW :WINDOW ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_CALC_VIS ( THE_WINDOW :WINDOW );
  pragma INTERFACE ( ADA, JMP_CALC_VIS ); for JMP_CALC_VIS use at JMP_TBL( 40 );

begin JMP_CALC_VIS ( THE_WINDOW ); end CALC_VIS;
pragma INLINE( CALC_VIS );
--|#################################################################################################
--|		PROCEDURE CALC_VIS_BEHIND		(41)
procedure CALC_VIS_BEHIND ( START_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL ) is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_CALC_VIS_BEHIND ( START_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL );
  pragma INTERFACE ( ADA, JMP_CALC_VIS_BEHIND ); for JMP_CALC_VIS_BEHIND use at JMP_TBL( 41 );

begin JMP_CALC_VIS_BEHIND ( START_WINDOW, CLOBBERED_RGN ); end CALC_VIS_BEHIND;
pragma INLINE( CALC_VIS_BEHIND );
--|#################################################################################################
--|		PROCEDURE INTERACTIVE_TSK_WINS_IN_FRONT		(42)
procedure INTERACTIVE_TSK_WINS_IN_FRONT is

  JMP_TBL	: WINDOWS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_WINDOWS );

  procedure JMP_INTERACTIVE_TSK_WINS_IN_FRONT;
  pragma INTERFACE ( ADA, JMP_INTERACTIVE_TSK_WINS_IN_FRONT ); for JMP_INTERACTIVE_TSK_WINS_IN_FRONT use at JMP_TBL( 42 );

begin JMP_INTERACTIVE_TSK_WINS_IN_FRONT; end INTERACTIVE_TSK_WINS_IN_FRONT;
pragma INLINE( INTERACTIVE_TSK_WINS_IN_FRONT );

--|#################################################################################################
--|	PROCEDURE SET_CONTROL_LIST_OF			
procedure SET_CONTROL_LIST_OF ( THE_WINDOW :WINDOW; DATA :MEMORY.HDL ) is
begin
  THE_WINDOW.all.all.O.CONTROL_LIST := DATA;
end SET_CONTROL_LIST_OF;
pragma INLINE( SET_CONTROL_LIST_OF );
--|#################################################################################################
--|	FUNCTION CONTROL_LIST_OF			
function CONTROL_LIST_OF ( THE_WINDOW :WINDOW ) return MEMORY.HDL is
begin
  return THE_WINDOW.all.all.O.CONTROL_LIST;
end CONTROL_LIST_OF;
pragma INLINE( CONTROL_LIST_OF );
--|#################################################################################################
--|	FUNCTION PORT_OF			
function PORT_OF ( THE_WINDOW :WINDOW ) return GRAF_PORT is
begin
  return THE_WINDOW.all.all.O.PORT;
end PORT_OF;
--|#################################################################################################
--|	FUNCTION HILITED			
function HILITED ( THE_WINDOW :WINDOW ) return BOOLEAN is
begin
  return THE_WINDOW.all.all.O.HILITED;
end HILITED;
--|#################################################################################################
--|	FUNCTION NEXT_OF			
function NEXT_OF ( THE_WINDOW :WINDOW ) return WINDOW is
begin
  return WINDOW ( THE_WINDOW.all.all.NEXT );
end NEXT_OF;

--|#################################################################################################
--|	PROCEDURE SET_W_KIND			
procedure SET_W_KIND ( THE_WINDOW :WINDOW; KIND :SBYTE ) is
begin
  THE_WINDOW.all.all.O.KIND := KIND;
end SET_W_KIND;
--|#################################################################################################
--|	FUNCTION GET_W_KIND			
function GET_W_KIND ( THE_WINDOW :WINDOW ) return SBYTE is
begin
  return THE_WINDOW.all.all.O.KIND;
end GET_W_KIND;
--|#################################################################################################
--|	FUNCTION VISIBLE			
function VISIBLE ( THE_WINDOW :WINDOW ) return BOOLEAN is
begin
  return THE_WINDOW.all.all.O.VISIBLE;
end VISIBLE;
--|#################################################################################################
--|	FUNCTION GET_W_STRUC_RGN			
function GET_W_STRUC_RGN ( THE_WINDOW :WINDOW ) return RGN_HDL is
begin
  return THE_WINDOW.all.all.O.STRUC_RGN;
end GET_W_STRUC_RGN;





--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|-------------------------------------------------------------------------------------------------
end WINDOWS;
