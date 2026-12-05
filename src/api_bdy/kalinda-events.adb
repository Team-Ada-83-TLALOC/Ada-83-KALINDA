
separate( KALINDA )
--======================================================================================================================

		package body			EVENTS			is

--======================================================================================================================

  subtype EVENTS_TOC	is DISPATCH.TOC ( 0..16 );							--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE EVENTS


--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE EVENTS.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

--|#################################################################################################
--|		FUNCTION CLOCK			(0)
function CLOCK return CALENDAR.TIME is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  function JMP_CLOCK return CALENDAR.TIME;
  pragma INTERFACE ( ADA, JMP_CLOCK ); for JMP_CLOCK use at JMP_TBL( 0 );

begin return JMP_CLOCK; end CLOCK;
pragma INLINE( CLOCK );
--|#################################################################################################

-- ACCESSING EVENTS

--|#################################################################################################
--|		PROCEDURE GET_NEXT_EVENT		(1)
procedure GET_NEXT_EVENT ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD ) is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  procedure JMP_GET_NEXT_EVENT ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD );
  pragma INTERFACE ( ADA, JMP_GET_NEXT_EVENT ); for JMP_GET_NEXT_EVENT use at JMP_TBL( 1 );

begin JMP_GET_NEXT_EVENT ( MASK, THE_EVENT ); end GET_NEXT_EVENT;
pragma INLINE( GET_NEXT_EVENT );
--|#################################################################################################
--|		PROCEDURE EVENT_AVAIL		(2)
procedure EVENT_AVAIL ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD ) is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  procedure JMP_EVENT_AVAIL ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD );
  pragma INTERFACE ( ADA, JMP_EVENT_AVAIL ); for JMP_EVENT_AVAIL use at JMP_TBL( 2 );

begin JMP_EVENT_AVAIL ( MASK, THE_EVENT ); end EVENT_AVAIL;
pragma INLINE( EVENT_AVAIL );
--|#################################################################################################

-- READING THE MOUSE

--|#################################################################################################
--|		FUNCTION GET_MOUSE			(3)
function GET_MOUSE return DRAW.POINT is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  function JMP_GET_MOUSE return DRAW.POINT;
  pragma INTERFACE ( ADA, JMP_GET_MOUSE ); for JMP_GET_MOUSE use at JMP_TBL( 3 );

begin return JMP_GET_MOUSE; end GET_MOUSE;
pragma INLINE( GET_MOUSE );
--|#################################################################################################
--|		FUNCTION BUTTON			(4)
function BUTTON return BOOLEAN is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  function JMP_BUTTON return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_BUTTON ); for JMP_BUTTON use at JMP_TBL( 4 );

begin return JMP_BUTTON; end BUTTON;
pragma INLINE( BUTTON );
--|#################################################################################################
--|		FUNCTION STILL_DOWN			(5)
function STILL_DOWN return BOOLEAN is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  function JMP_STILL_DOWN return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_STILL_DOWN ); for JMP_STILL_DOWN use at JMP_TBL( 5 );

begin return JMP_STILL_DOWN; end STILL_DOWN;
pragma INLINE( STILL_DOWN );
--|#################################################################################################
--|		FUNCTION WAIT_MOUSE_UP		(6)
function WAIT_MOUSE_UP return BOOLEAN is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  function JMP_WAIT_MOUSE_UP return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_WAIT_MOUSE_UP ); for JMP_WAIT_MOUSE_UP use at JMP_TBL( 6 );

begin return JMP_WAIT_MOUSE_UP; end WAIT_MOUSE_UP;
pragma INLINE( WAIT_MOUSE_UP );
--|#################################################################################################

-- READING THE KEYBOARD AND KEYPAD

--|#################################################################################################
--|		PROCEDURE GET_KEYS			(7)
procedure GET_KEYS ( THE_KEYS :out KEY_MAP ) is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  procedure JMP_GET_KEYS ( THE_KEYS :out KEY_MAP );
  pragma INTERFACE ( ADA, JMP_GET_KEYS ); for JMP_GET_KEYS use at JMP_TBL( 7 );

begin JMP_GET_KEYS ( THE_KEYS ); end GET_KEYS;
pragma INLINE( GET_KEYS );
--|#################################################################################################

-- MISCELLANEOUS ROUTINES

--|#################################################################################################
--|		FUNCTION TICK_COUNT			(8)
function TICK_COUNT return CALENDAR.TIME is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  function JMP_TICK_COUNT return CALENDAR.TIME;
  pragma INTERFACE ( ADA, JMP_TICK_COUNT ); for JMP_TICK_COUNT use at JMP_TBL( 8 );

begin return JMP_TICK_COUNT; end TICK_COUNT;
pragma INLINE( TICK_COUNT );
--|#################################################################################################
--|		FUNCTION GET_DBL_TIME		(9)
function GET_DBL_TIME return DURATION is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  function JMP_GET_DBL_TIME return DURATION;
  pragma INTERFACE ( ADA, JMP_GET_DBL_TIME ); for JMP_GET_DBL_TIME use at JMP_TBL( 9 );

begin return JMP_GET_DBL_TIME; end GET_DBL_TIME;
pragma INLINE( GET_DBL_TIME );
--|#################################################################################################
--|		FUNCTION GET_CARET_TIME		(10)
function GET_CARET_TIME return DURATION is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  function JMP_GET_CARET_TIME return DURATION;
  pragma INTERFACE ( ADA, JMP_GET_CARET_TIME ); for JMP_GET_CARET_TIME use at JMP_TBL( 10 );

begin return JMP_GET_CARET_TIME; end GET_CARET_TIME;
pragma INLINE( GET_CARET_TIME );
--|#################################################################################################
--|	FUNCTION "+"
function "+" ( T1, T2: EVENT_TYPE ) return EVENT_MASK is
  E	: EVENT_MASK	:= NONE;
begin E(T1):= TRUE; E(T2):= TRUE; 
  return E;
end;
--|#################################################################################################
--|	FUNCTION "+"
function "+" ( M :EVENT_MASK; T :EVENT_TYPE ) return EVENT_MASK is
  E	: EVENT_MASK	:= M;
begin E(T) := TRUE; 
  return E;
end;
--|#################################################################################################
--|	FUNCTION "-"
function "-" ( M :EVENT_MASK; T :EVENT_TYPE ) return EVENT_MASK is
  E	: EVENT_MASK	:= M;
begin E(T) := FALSE; 
  return E;
end;
--|#################################################################################################
--|	FUNCTION "-"
function "-" ( M1 :EVENT_MASK; M2 :EVENT_MASK ) return EVENT_MASK is
begin 
  return M1 and not M2;
end;
--|#################################################################################################
--|	FUNCTION "/"
function "/" ( T :EVENT_TYPE; M :EVENT_MASK ) return BOOLEAN is		--| FONCTION APPARTENANCE
begin 
  return M(T) = TRUE;
end;
--|#################################################################################################

-- OS EVENTS

--|#################################################################################################
--|		PROCEDURE POST_EVENT		(11)
procedure POST_EVENT ( T :EVENT_TYPE; VAL :LONG; MESSAGE :MEMORY.HDL ) is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  procedure JMP_POST_EVENT ( T :EVENT_TYPE; VAL :LONG; MESSAGE :MEMORY.HDL );
  pragma INTERFACE ( ADA, JMP_POST_EVENT ); for JMP_POST_EVENT use at JMP_TBL( 11 );

begin JMP_POST_EVENT ( T, VAL, MESSAGE ); end POST_EVENT;
pragma INLINE( POST_EVENT );
--|#################################################################################################
--|		PROCEDURE FLUSH_EVENTS		(12)
procedure FLUSH_EVENTS ( FLUSH_MASK, STOP_MASK :EVENT_MASK ) is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  procedure JMP_FLUSH_EVENTS ( FLUSH_MASK, STOP_MASK :EVENT_MASK );
  pragma INTERFACE ( ADA, JMP_FLUSH_EVENTS ); for JMP_FLUSH_EVENTS use at JMP_TBL( 12 );

begin JMP_FLUSH_EVENTS ( FLUSH_MASK, STOP_MASK ); end FLUSH_EVENTS;
pragma INLINE( FLUSH_EVENTS );
--|#################################################################################################
--|		PROCEDURE GET_OS_EVENT		(13)
procedure GET_OS_EVENT ( M :EVENT_MASK; E :out EVENT_RECORD ) is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  procedure JMP_GET_OS_EVENT ( M :EVENT_MASK; E :out EVENT_RECORD );
  pragma INTERFACE ( ADA, JMP_GET_OS_EVENT ); for JMP_GET_OS_EVENT use at JMP_TBL( 13 );

begin JMP_GET_OS_EVENT ( M, E ); end GET_OS_EVENT;
pragma INLINE( GET_OS_EVENT );
--|#################################################################################################
--|		PROCEDURE OS_EVENT_AVAIL		(14)
procedure OS_EVENT_AVAIL ( M :EVENT_MASK; E :out EVENT_RECORD ) is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  procedure JMP_OS_EVENT_AVAIL ( M :EVENT_MASK; E :out EVENT_RECORD );
  pragma INTERFACE ( ADA, JMP_OS_EVENT_AVAIL ); for JMP_OS_EVENT_AVAIL use at JMP_TBL( 14 );

begin JMP_OS_EVENT_AVAIL ( M, E ); end OS_EVENT_AVAIL;
pragma INLINE( OS_EVENT_AVAIL );
--|#################################################################################################
--|		PROCEDURE SET_EVENT_MASK		(15)
procedure SET_EVENT_MASK ( M :EVENT_MASK ) is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  procedure JMP_SET_EVENT_MASK ( M :EVENT_MASK );
  pragma INTERFACE ( ADA, JMP_SET_EVENT_MASK ); for JMP_SET_EVENT_MASK use at JMP_TBL( 15 );

begin JMP_SET_EVENT_MASK ( M ); end SET_EVENT_MASK;
pragma INLINE( SET_EVENT_MASK );
--|#################################################################################################
--|		PROCEDURE WAIT_NEXT_EVENT		(16)							--| LOT 5B
procedure WAIT_NEXT_EVENT ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD; SLEEP :DURATION; MOUSE_RGN :DRAW.RGN_HDL := null ) is

  JMP_TBL	: EVENTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_EVENTS );

  procedure JMP_WAIT_NEXT_EVENT ( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD; SLEEP :DURATION; MOUSE_RGN :DRAW.RGN_HDL );
  pragma INTERFACE ( ADA, JMP_WAIT_NEXT_EVENT ); for JMP_WAIT_NEXT_EVENT use at JMP_TBL( 16 );

begin JMP_WAIT_NEXT_EVENT ( MASK, THE_EVENT, SLEEP, MOUSE_RGN ); end WAIT_NEXT_EVENT;
pragma INLINE( WAIT_NEXT_EVENT );





--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|-------------------------------------------------------------------------------------------------
end EVENTS;

