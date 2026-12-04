
with DISPATCH;

separate( KALINDA )
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--|				NOYAU
package body NOYAU is
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

  subtype NOYAU_TOC	is DISPATCH.TOC ( 0..23 );			--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE NOYAU


--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE NOYAU.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

-- INITIALISATION
  
--|#################################################################################################
--|		PROCEDURE GO			(0)
procedure GO ( NOM :STRING; HEAP_SIZE, STK_SIZE :SBYTES; STK_LIMIT, CODE :ADDRESS ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_GO ( NOM :STRING; HEAP_SIZE, STK_SIZE :SBYTES; STK_LIMIT, CODE :ADDRESS );
  pragma INTERFACE ( ADA, JMP_GO ); for JMP_GO use at JMP_TBL( 0 );

begin JMP_GO ( NOM, HEAP_SIZE, STK_SIZE, STK_LIMIT, CODE ); end GO;
pragma INLINE( GO );
--|#################################################################################################

-- GESTION DES PROGRAMMES
  
--|#################################################################################################
--|		FUNCTION SYSTEM_PROG		(1)
function SYSTEM_PROG return PROG is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_SYSTEM_PROG return PROG;
  pragma INTERFACE ( ADA, JMP_SYSTEM_PROG ); for JMP_SYSTEM_PROG use at JMP_TBL( 1 );

begin return JMP_SYSTEM_PROG; end SYSTEM_PROG;
pragma INLINE( SYSTEM_PROG );
--|#################################################################################################
--|		FUNCTION NEW_PROG			(2)
function NEW_PROG ( NOM :STRING; PROG_ZONE :ZONE; GLOBS :ADDRESS; MEM_SIZE :SBYTES ) return PROG is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_NEW_PROG ( NOM :STRING; PROG_ZONE :ZONE; GLOBS :ADDRESS; MEM_SIZE :SBYTES) return PROG;
  pragma INTERFACE ( ADA, JMP_NEW_PROG ); for JMP_NEW_PROG use at JMP_TBL( 2 );

begin return JMP_NEW_PROG ( NOM, PROG_ZONE, GLOBS, MEM_SIZE ); end NEW_PROG;
pragma INLINE( NEW_PROG );
--|#################################################################################################
--|		FUNCTION FIND_PROG			(3)
function FIND_PROG ( SIGNATURE :OS_TYPE ) return PROG is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_FIND_PROG ( SIGNATURE: OS_TYPE ) return PROG;
  pragma INTERFACE ( ADA, JMP_FIND_PROG ); for JMP_FIND_PROG use at JMP_TBL( 3 );

begin return JMP_FIND_PROG ( SIGNATURE ); end FIND_PROG;
pragma INLINE( FIND_PROG );
--|#################################################################################################
--|		PROCEDURE DISPOSE_PROG		(4)
procedure DISPOSE_PROG ( THE_PROG :PROG ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_DISPOSE_PROG ( THE_PROG :PROG );
  pragma INTERFACE ( ADA, JMP_DISPOSE_PROG ); for JMP_DISPOSE_PROG use at JMP_TBL( 4 );

begin JMP_DISPOSE_PROG ( THE_PROG ); end DISPOSE_PROG;
pragma INLINE( DISPOSE_PROG );
--|#################################################################################################
     
-- GESTION DES TACHES
  
--|#################################################################################################
--|		FUNCTION NEW_TSK			(5)
function NEW_TSK ( PRIORITY :PRIO; DEBUG: BOOLEAN; STK_LIMIT, CODE :ADDRESS;
		  STK_SIZE :SBYTES; TSK_INFO :LONG; P :PROG ) return TSK is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_NEW_TSK ( PRIORITY :PRIO; DEBUG: BOOLEAN; STK_LIMIT, CODE :ADDRESS;
		  STK_SIZE :SBYTES; TSK_INFO :LONG; P :PROG ) return TSK;
  pragma INTERFACE ( ADA, JMP_NEW_TSK ); for JMP_NEW_TSK use at JMP_TBL( 5 );

begin return JMP_NEW_TSK ( PRIORITY, DEBUG, STK_LIMIT, CODE, STK_SIZE,TSK_INFO, P ); end NEW_TSK;
pragma INLINE( NEW_TSK );
--|#################################################################################################
--|		FUNCTION NEW_SUB_TSK		(6)
function NEW_SUB_TSK ( PRIORITY :PRIO; DEBUG :BOOLEAN; STK_LIMIT, CODE :ADDRESS;
		  STK_SIZE :SBYTES; TSK_INFO :LONG ) return TSK is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_NEW_SUB_TSK ( PRIORITY :PRIO; DEBUG :BOOLEAN; STK_LIMIT, CODE :ADDRESS;
		  STK_SIZE :SBYTES; TSK_INFO :LONG ) return TSK;
  pragma INTERFACE ( ADA, JMP_NEW_SUB_TSK ); for JMP_NEW_SUB_TSK use at JMP_TBL( 6 );

begin return JMP_NEW_SUB_TSK ( PRIORITY, DEBUG, STK_LIMIT, CODE, STK_SIZE, TSK_INFO ); end NEW_SUB_TSK;
pragma INLINE( NEW_SUB_TSK );
--|#################################################################################################
--|		PROCEDURE ACTIVATE			(20)	RAJOUTEE
procedure ACTIVATE ( T :TSK ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_ACTIVATE ( T :TSK );
  pragma INTERFACE ( ADA, JMP_ACTIVATE ); for JMP_ACTIVATE use at JMP_TBL( 20 );

begin JMP_ACTIVATE ( T ); end ACTIVATE;
pragma INLINE( ACTIVATE );
--|#################################################################################################
--|		FUNCTION CUR_TSK			(7)
function CUR_TSK return TSK is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_CUR_TSK return TSK;
  pragma INTERFACE ( ADA, JMP_CUR_TSK ); for JMP_CUR_TSK use at JMP_TBL( 7 );

begin return JMP_CUR_TSK; end CUR_TSK;
pragma INLINE( CUR_TSK );
--|#################################################################################################
--|		PROCEDURE SET_GADR			(8)
procedure SET_GADR ( T :TSK; A :ADDRESS ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_SET_GADR ( T :TSK; A :ADDRESS );
  pragma INTERFACE ( ADA, JMP_SET_GADR ); for JMP_SET_GADR use at JMP_TBL( 8 );

begin JMP_SET_GADR ( T, A ); end SET_GADR;
pragma INLINE( SET_GADR );
--|#################################################################################################
--|		FUNCTION GADR			(9)
function GADR ( T :TSK ) return ADDRESS is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_GADR ( T :TSK ) return ADDRESS;
  pragma INTERFACE ( ADA, JMP_GADR ); for JMP_GADR use at JMP_TBL( 9 );

begin return JMP_GADR ( T ); end GADR;
pragma INLINE( GADR );
--|#################################################################################################
--|		FUNCTION GET_TSK_INFO		(21)	RAJOUTEE
function GET_TSK_INFO ( T :TSK ) return LONG is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_GET_TSK_INFO ( T :TSK ) return LONG;
  pragma INTERFACE ( ADA, JMP_GET_TSK_INFO ); for JMP_GET_TSK_INFO use at JMP_TBL( 21 );

begin return JMP_GET_TSK_INFO ( T ); end GET_TSK_INFO;
pragma INLINE( GET_TSK_INFO );
--|#################################################################################################
--|		PROCEDURE END_TSK			(10)
procedure END_TSK ( T :in out TSK ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_END_TSK ( T :in out TSK );
  pragma INTERFACE ( ADA, JMP_END_TSK ); for JMP_END_TSK use at JMP_TBL( 10 );

begin JMP_END_TSK ( T ); end END_TSK;
pragma INLINE( END_TSK );
--|#################################################################################################
--|		PROCEDURE DISPOSE_TSK		(11)
procedure DISPOSE_TSK ( T :in out TSK ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_DISPOSE_TSK ( T :in out TSK );
  pragma INTERFACE ( ADA, JMP_DISPOSE_TSK ); for JMP_DISPOSE_TSK use at JMP_TBL( 11 );

begin JMP_DISPOSE_TSK ( T ); end DISPOSE_TSK;
pragma INLINE( DISPOSE_TSK );
--|#################################################################################################

-- ALLOCATION ET LIBERATION DES ENTREES DE TACHE
   
--|#################################################################################################
--|		FUNCTION NEW_NTRY			(12)
function NEW_NTRY ( T :TSK ) return NTRY is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_NEW_NTRY ( T :TSK ) return NTRY;
  pragma INTERFACE ( ADA, JMP_NEW_NTRY ); for JMP_NEW_NTRY use at JMP_TBL( 12 );

begin return JMP_NEW_NTRY ( T ); end NEW_NTRY;
pragma INLINE( NEW_NTRY );
--|#################################################################################################
--|		PROCEDURE DISPOSE_NTRY		(13)
procedure DISPOSE_NTRY ( N :in out NTRY ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_DISPOSE_NTRY ( N :in out NTRY );
  pragma INTERFACE ( ADA, JMP_DISPOSE_NTRY ); for JMP_DISPOSE_NTRY use at JMP_TBL( 13 );

begin JMP_DISPOSE_NTRY ( N ); end DISPOSE_NTRY;
pragma INLINE( DISPOSE_NTRY );
--|#################################################################################################

-- COMMUNICATION ENTRE TACHES
   
--|#################################################################################################
--|		PROCEDURE IT_CALL			(14)
procedure IT_CALL ( N :NTRY; M :MESSAGE ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_IT_CALL ( N :NTRY; M :MESSAGE );
  pragma INTERFACE ( ADA, JMP_IT_CALL ); for JMP_IT_CALL use at JMP_TBL( 14 );

begin JMP_IT_CALL ( N, M ); end IT_CALL;
pragma INLINE( IT_CALL );
--|#################################################################################################
--|		PROCEDURE CALL_RDV			(15)
procedure CALL_RDV ( N :NTRY; M :MESSAGE ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_CALL_RDV ( N :NTRY; M :MESSAGE );
  pragma INTERFACE ( ADA, JMP_CALL_RDV ); for JMP_CALL_RDV use at JMP_TBL( 15 );

begin JMP_CALL_RDV ( N, M ); end CALL_RDV;
pragma INLINE( CALL_RDV );
--|#################################################################################################
--|		PROCEDURE CALL_RDV_WAIT		(16)
procedure CALL_RDV_WAIT ( N :NTRY; M :MESSAGE; WAIT :DURATION ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_CALL_RDV_WAIT ( N :NTRY; M :MESSAGE; WAIT :DURATION );
  pragma INTERFACE ( ADA, JMP_CALL_RDV_WAIT ); for JMP_CALL_RDV_WAIT use at JMP_TBL( 16 );

begin JMP_CALL_RDV_WAIT ( N, M, WAIT ); end CALL_RDV_WAIT;
pragma INLINE( CALL_RDV_WAIT );
--|#################################################################################################
--|		PROCEDURE ACCEPT_RDV		(17)
procedure ACCEPT_RDV ( N :NTRY; M :out MESSAGE; WAITER :out TSK ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_ACCEPT_RDV ( N :NTRY; M :out MESSAGE; WAITER :out TSK );
  pragma INTERFACE ( ADA, JMP_ACCEPT_RDV ); for JMP_ACCEPT_RDV use at JMP_TBL( 17 );

begin JMP_ACCEPT_RDV ( N, M, WAITER ); end ACCEPT_RDV;
pragma INLINE( ACCEPT_RDV );
--|#################################################################################################
--|		PROCEDURE ACCEPT_RDV_WAIT		(18)
procedure ACCEPT_RDV_WAIT ( N: NTRY; M :out MESSAGE; WAITER :out TSK; WAIT :DURATION ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_ACCEPT_RDV_WAIT ( N: NTRY; M :out MESSAGE; WAITER :out TSK; WAIT :DURATION );
  pragma INTERFACE ( ADA, JMP_ACCEPT_RDV_WAIT ); for JMP_ACCEPT_RDV_WAIT use at JMP_TBL( 18 );

begin JMP_ACCEPT_RDV_WAIT ( N,  M, WAITER, WAIT ); end ACCEPT_RDV_WAIT;
pragma INLINE( ACCEPT_RDV_WAIT );
--|#################################################################################################
--|		PROCEDURE END_RDV			(19)
procedure END_RDV ( WAITER :TSK ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_END_RDV ( WAITER :TSK );
  pragma INTERFACE ( ADA, JMP_END_RDV ); for JMP_END_RDV use at JMP_TBL( 19 );

begin JMP_END_RDV ( WAITER ); end END_RDV;
pragma INLINE( END_RDV );
--|#################################################################################################
--|		FUNCTION DECLARE_TSK			(22)
function DECLARE_TSK ( P :PROG; GLOBS :ADDRESS ) return TSK is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_DECLARE_TSK ( P :PROG; GLOBS :ADDRESS ) return TSK;
  pragma INTERFACE ( ADA, JMP_DECLARE_TSK ); for JMP_DECLARE_TSK use at JMP_TBL( 22 );

begin return JMP_DECLARE_TSK ( P, GLOBS ); end DECLARE_TSK;
pragma INLINE( DECLARE_TSK );
--|#################################################################################################
--|		PROCEDURE SET_CUR_TSK			(23)
procedure SET_CUR_TSK ( T :TSK ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_SET_CUR_TSK ( T :TSK );
  pragma INTERFACE ( ADA, JMP_SET_CUR_TSK ); for JMP_SET_CUR_TSK use at JMP_TBL( 23 );

begin JMP_SET_CUR_TSK ( T ); end SET_CUR_TSK;
pragma INLINE( SET_CUR_TSK );





--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
end NOYAU;