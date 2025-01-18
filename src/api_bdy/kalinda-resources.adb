
--|-------------------------------------------------------------------------------------------------
--|		KALINDA.RESOURCES
--|-------------------------------------------------------------------------------------------------
separate( KALINDA )
package body RESOURCES is
--|-------------------------------------------------------------------------------------------------

  subtype RESOURCES_TOC	is DISPATCH.TOC ( 0..31 );		--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE RESOURCES

--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE RESOURCES.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;


-- INITIALIZATION

--|#################################################################################################
--|		FUNCTION INIT_RESOURCES		(0)
function INIT_RESOURCES return SHORT is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  function JMP_INIT_RESOURCES return SHORT;
  pragma INTERFACE ( ADA, JMP_INIT_RESOURCES ); for JMP_INIT_RESOURCES use at JMP_TBL( 0 );

begin return JMP_INIT_RESOURCES; end INIT_RESOURCES;
pragma INLINE( INIT_RESOURCES );
--|#################################################################################################
--|		PROCEDURE RSRC_ZONE_INIT		(1)
procedure RSRC_ZONE_INIT is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_RSRC_ZONE_INIT;
  pragma INTERFACE ( ADA, JMP_RSRC_ZONE_INIT ); for JMP_RSRC_ZONE_INIT use at JMP_TBL( 1 );

begin JMP_RSRC_ZONE_INIT; end RSRC_ZONE_INIT;
pragma INLINE( RSRC_ZONE_INIT );
--|#################################################################################################

-- OPENING AND CLOSING RESOURCE FILES

--|#################################################################################################
--|		PROCEDURE CREATE_RES_FILE		(2)
procedure CREATE_RES_FILE ( FILE_NAME :STRING; IN_FOLDER :FOLDER := NO_FOLDER ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_CREATE_RES_FILE ( FILE_NAME :STRING; IN_FOLDER :FOLDER := NO_FOLDER );
  pragma INTERFACE ( ADA, JMP_CREATE_RES_FILE ); for JMP_CREATE_RES_FILE use at JMP_TBL( 2 );

begin JMP_CREATE_RES_FILE ( FILE_NAME, IN_FOLDER ); end CREATE_RES_FILE;
pragma INLINE( CREATE_RES_FILE );
--|#################################################################################################
--|		PROCEDURE OPEN_RES_FILE		(3)
procedure OPEN_RES_FILE ( FILE :in out FILE_TYPE; FILE_NAME :STRING; IN_FOLDER :FOLDER := NO_FOLDER ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_OPEN_RES_FILE ( FILE :in out FILE_TYPE; FILE_NAME :STRING; IN_FOLDER :FOLDER := NO_FOLDER );
  pragma INTERFACE ( ADA, JMP_OPEN_RES_FILE ); for JMP_OPEN_RES_FILE use at JMP_TBL( 3 );

begin JMP_OPEN_RES_FILE ( FILE, FILE_NAME, IN_FOLDER ); end OPEN_RES_FILE;
pragma INLINE( OPEN_RES_FILE );
--|#################################################################################################
--|		PROCEDURE CLOSE_RES_FILE		(4)
procedure CLOSE_RES_FILE ( FILE :in out FILE_TYPE ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_CLOSE_RES_FILE ( FILE :in out FILE_TYPE );
  pragma INTERFACE ( ADA, JMP_CLOSE_RES_FILE ); for JMP_CLOSE_RES_FILE use at JMP_TBL( 4 );

begin JMP_CLOSE_RES_FILE ( FILE ); end CLOSE_RES_FILE;
pragma INLINE( CLOSE_RES_FILE );
--|#################################################################################################

-- SETTING THE CURRENT RESOURCE FILE

--|#################################################################################################
--|		FUNCTION CUR_RES_FILE		(5)
function CUR_RES_FILE return FILE_TYPE is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  function JMP_CUR_RES_FILE return FILE_TYPE;
  pragma INTERFACE ( ADA, JMP_CUR_RES_FILE ); for JMP_CUR_RES_FILE use at JMP_TBL( 5 );

begin return JMP_CUR_RES_FILE; end CUR_RES_FILE;
pragma INLINE( CUR_RES_FILE );

--|#################################################################################################
--|		FUNCTION HOME_RES_FILE		(6)
function HOME_RES_FILE ( THE_RESOURCE :HDL ) return FILE_TYPE is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  function JMP_HOME_RES_FILE ( THE_RESOURCE :HDL ) return FILE_TYPE;
  pragma INTERFACE ( ADA, JMP_HOME_RES_FILE ); for JMP_HOME_RES_FILE use at JMP_TBL( 6 );

begin return JMP_HOME_RES_FILE ( THE_RESOURCE ); end HOME_RES_FILE;
pragma INLINE( HOME_RES_FILE );
--|#################################################################################################
--|		PROCEDURE USE_RES_FILE		(7)
procedure USE_RES_FILE ( FILE :FILE_TYPE ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_USE_RES_FILE ( FILE :FILE_TYPE );
  pragma INTERFACE ( ADA, JMP_USE_RES_FILE ); for JMP_USE_RES_FILE use at JMP_TBL( 7 );

begin JMP_USE_RES_FILE ( FILE ); end USE_RES_FILE;
pragma INLINE( USE_RES_FILE );
--|#################################################################################################

-- GETTING RESOURCE TYPES

--|#################################################################################################
--|		FUNCTION COUNT_TYPES		(8)
function COUNT_TYPES return SHORT is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  function JMP_COUNT_TYPES return SHORT;
  pragma INTERFACE ( ADA, JMP_COUNT_TYPES ); for JMP_COUNT_TYPES use at JMP_TBL( 8 );

begin return JMP_COUNT_TYPES; end COUNT_TYPES;
pragma INLINE( COUNT_TYPES );

--|#################################################################################################
--|		PROCEDURE GET_IND_TYPE		(9)
procedure GET_IND_TYPE ( THE_TYPE :out RES_TYPE; INDEX :SHORT ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_GET_IND_TYPE ( THE_TYPE :out RES_TYPE; INDEX :SHORT );
  pragma INTERFACE ( ADA, JMP_GET_IND_TYPE ); for JMP_GET_IND_TYPE use at JMP_TBL( 9 );

begin JMP_GET_IND_TYPE ( THE_TYPE, INDEX ); end GET_IND_TYPE;
pragma INLINE( GET_IND_TYPE );
--|#################################################################################################

-- GETTING AND DISPOSING OF RESOURCES

--|#################################################################################################
--|		PROCEDURE SET_RES_LOAD		(10)
procedure SET_RES_LOAD ( LOAD :BOOLEAN ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_SET_RES_LOAD ( LOAD :BOOLEAN );
  pragma INTERFACE ( ADA, JMP_SET_RES_LOAD ); for JMP_SET_RES_LOAD use at JMP_TBL( 10 );

begin JMP_SET_RES_LOAD ( LOAD ); end SET_RES_LOAD;
pragma INLINE( SET_RES_LOAD );
--|#################################################################################################
--|		FUNCTION COUNT_RESOURCES		(11)
function COUNT_RESOURCES ( THE_TYPE :RES_TYPE ) return SHORT is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  function JMP_COUNT_RESOURCES ( THE_TYPE :RES_TYPE ) return SHORT;
  pragma INTERFACE ( ADA, JMP_COUNT_RESOURCES ); for JMP_COUNT_RESOURCES use at JMP_TBL( 11 );

begin return JMP_COUNT_RESOURCES ( THE_TYPE ); end COUNT_RESOURCES;
pragma INLINE( COUNT_RESOURCES );
--|#################################################################################################
--|		FUNCTION GET_RESOURCE		(12)
function GET_RESOURCE ( THE_TYPE :RES_TYPE; THE_ID :SHORT ) return HDL is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  function JMP_GET_RESOURCE ( THE_TYPE :RES_TYPE; THE_ID :SHORT ) return HDL;
  pragma INTERFACE ( ADA, JMP_GET_RESOURCE ); for JMP_GET_RESOURCE use at JMP_TBL( 12 );

begin return JMP_GET_RESOURCE ( THE_TYPE, THE_ID ); end GET_RESOURCE;
pragma INLINE( GET_RESOURCE );
--|#################################################################################################
--|		FUNCTION GET_IND_RESOURCE		(13)
function GET_IND_RESOURCE ( THE_TYPE :RES_TYPE; INDEX :RES_IDX ) return HDL is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  function JMP_GET_IND_RESOURCE ( THE_TYPE :RES_TYPE; INDEX :RES_IDX ) return HDL;
  pragma INTERFACE ( ADA, JMP_GET_IND_RESOURCE ); for JMP_GET_IND_RESOURCE use at JMP_TBL( 13 );

begin return JMP_GET_IND_RESOURCE ( THE_TYPE, INDEX ); end GET_IND_RESOURCE;
pragma INLINE( GET_IND_RESOURCE );
--|#################################################################################################
--|		FUNCTION GET_NAMED_RESOURCE		(14)
function GET_NAMED_RESOURCE ( THE_TYPE :RES_TYPE; NAME :STRING ) return HDL is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  function JMP_GET_NAMED_RESOURCE ( THE_TYPE :RES_TYPE; NAME :STRING ) return HDL;
  pragma INTERFACE ( ADA, JMP_GET_NAMED_RESOURCE ); for JMP_GET_NAMED_RESOURCE use at JMP_TBL( 14 );

begin return JMP_GET_NAMED_RESOURCE ( THE_TYPE, NAME ); end GET_NAMED_RESOURCE;
pragma INLINE( GET_NAMED_RESOURCE );
--|#################################################################################################
--|		PROCEDURE LOAD_RESOURCE		(15)
procedure LOAD_RESOURCE ( THE_RESOURCE :HDL ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_LOAD_RESOURCE ( THE_RESOURCE :HDL );
  pragma INTERFACE ( ADA, JMP_LOAD_RESOURCE ); for JMP_LOAD_RESOURCE use at JMP_TBL( 15 );

begin JMP_LOAD_RESOURCE ( THE_RESOURCE ); end LOAD_RESOURCE;
pragma INLINE( LOAD_RESOURCE );
--|#################################################################################################
--|		PROCEDURE RELEASE_RESOURCE		(16)
procedure RELEASE_RESOURCE ( THE_RESOURCE :HDL ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_RELEASE_RESOURCE ( THE_RESOURCE :HDL );
  pragma INTERFACE ( ADA, JMP_RELEASE_RESOURCE ); for JMP_RELEASE_RESOURCE use at JMP_TBL( 16 );

begin JMP_RELEASE_RESOURCE ( THE_RESOURCE ); end RELEASE_RESOURCE;
pragma INLINE( RELEASE_RESOURCE );
--|#################################################################################################
--|		PROCEDURE DETACH_RESOURCE		(17)
procedure DETACH_RESOURCE ( THE_RESOURCE :HDL ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_DETACH_RESOURCE ( THE_RESOURCE :HDL );
  pragma INTERFACE ( ADA, JMP_DETACH_RESOURCE ); for JMP_DETACH_RESOURCE use at JMP_TBL( 17 );

begin JMP_DETACH_RESOURCE ( THE_RESOURCE ); end DETACH_RESOURCE;
pragma INLINE( DETACH_RESOURCE );
--|#################################################################################################

-- GETTING RESOURCE INFORMATION

--|#################################################################################################
--|		FUNCTION UNIQUE_ID			(18)
function UNIQUE_ID ( THE_TYPE :RES_TYPE ) return SHORT is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  function JMP_UNIQUE_ID ( THE_TYPE :RES_TYPE ) return SHORT;
  pragma INTERFACE ( ADA, JMP_UNIQUE_ID ); for JMP_UNIQUE_ID use at JMP_TBL( 18 );

begin return JMP_UNIQUE_ID ( THE_TYPE ); end UNIQUE_ID;
pragma INLINE( UNIQUE_ID );
--|#################################################################################################
--|		PROCEDURE GET_RES_INFO		(19)
procedure GET_RES_INFO ( THE_RESOURCE :HDL; THE_ID :out SHORT; THE_TYPE :out RES_TYPE; NAME :out STRING ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_GET_RES_INFO ( THE_RESOURCE :HDL; THE_ID :out SHORT; THE_TYPE :out RES_TYPE; NAME :out STRING );
  pragma INTERFACE ( ADA, JMP_GET_RES_INFO ); for JMP_GET_RES_INFO use at JMP_TBL( 19 );

begin JMP_GET_RES_INFO ( THE_RESOURCE, THE_ID, THE_TYPE, NAME ); end GET_RES_INFO;
pragma INLINE( GET_RES_INFO );
--|#################################################################################################
--|		FUNCTION GET_RES_ATTRS		(20)
function GET_RES_ATTRS ( THE_RESOURCE :HDL ) return RES_ATTRS is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  function JMP_GET_RES_ATTRS ( THE_RESOURCE :HDL ) return RES_ATTRS;
  pragma INTERFACE ( ADA, JMP_GET_RES_ATTRS ); for JMP_GET_RES_ATTRS use at JMP_TBL( 20 );

begin return JMP_GET_RES_ATTRS ( THE_RESOURCE ); end GET_RES_ATTRS;
pragma INLINE( GET_RES_ATTRS );
--|#################################################################################################
--|		FUNCTION SIZE_RESOURCE		(21)
function SIZE_RESOURCE ( THE_RESOURCE :HDL ) return NATURAL_LONG is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  function JMP_SIZE_RESOURCE ( THE_RESOURCE :HDL ) return NATURAL_LONG;
  pragma INTERFACE ( ADA, JMP_SIZE_RESOURCE ); for JMP_SIZE_RESOURCE use at JMP_TBL( 21 );

begin return JMP_SIZE_RESOURCE ( THE_RESOURCE ); end SIZE_RESOURCE;
pragma INLINE( SIZE_RESOURCE );
--|#################################################################################################

-- MODIFYING RESOURCES

--|#################################################################################################
--|		PROCEDURE SET_RES_INFO		(22)
procedure SET_RES_INFO ( THE_RESOURCE :HDL; THE_ID :SHORT; NAME :STRING ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_SET_RES_INFO ( THE_RESOURCE :HDL; THE_ID :SHORT; NAME :STRING );
  pragma INTERFACE ( ADA, JMP_SET_RES_INFO ); for JMP_SET_RES_INFO use at JMP_TBL( 22 );

begin JMP_SET_RES_INFO ( THE_RESOURCE, THE_ID, NAME ); end SET_RES_INFO;
pragma INLINE( SET_RES_INFO );
--|#################################################################################################
--|		PROCEDURE SET_RES_ATTRS		(23)
procedure SET_RES_ATTRS ( THE_RESOURCE :HDL; ATTRS :RES_ATTRS ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_SET_RES_ATTRS ( THE_RESOURCE :HDL; ATTRS :RES_ATTRS );
  pragma INTERFACE ( ADA, JMP_SET_RES_ATTRS ); for JMP_SET_RES_ATTRS use at JMP_TBL( 23 );

begin JMP_SET_RES_ATTRS ( THE_RESOURCE, ATTRS ); end SET_RES_ATTRS;
pragma INLINE( SET_RES_ATTRS );
--|#################################################################################################
--|		PROCEDURE CHANGED_RESOURCE		(24)
procedure CHANGED_RESOURCE ( THE_RESOURCE :HDL ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_CHANGED_RESOURCE ( THE_RESOURCE :HDL );
  pragma INTERFACE ( ADA, JMP_CHANGED_RESOURCE ); for JMP_CHANGED_RESOURCE use at JMP_TBL( 24 );

begin JMP_CHANGED_RESOURCE ( THE_RESOURCE ); end CHANGED_RESOURCE;
pragma INLINE( CHANGED_RESOURCE );
--|#################################################################################################
--|		PROCEDURE ADD_RESOURCE		(25)
procedure ADD_RESOURCE ( THE_DATA :HDL; THE_TYPE :RES_TYPE; THE_ID :SHORT; NAME :STRING ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_ADD_RESOURCE ( THE_DATA :HDL; THE_TYPE :RES_TYPE; THE_ID :SHORT; NAME :STRING );
  pragma INTERFACE ( ADA, JMP_ADD_RESOURCE ); for JMP_ADD_RESOURCE use at JMP_TBL( 25 );

begin JMP_ADD_RESOURCE ( THE_DATA, THE_TYPE, THE_ID, NAME ); end ADD_RESOURCE;
pragma INLINE( ADD_RESOURCE );
--|#################################################################################################
--|		PROCEDURE RMVE_RESOURCE		(26)
procedure RMVE_RESOURCE ( THE_RESOURCE :HDL ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_RMVE_RESOURCE ( THE_RESOURCE :HDL );
  pragma INTERFACE ( ADA, JMP_RMVE_RESOURCE ); for JMP_RMVE_RESOURCE use at JMP_TBL( 26 );

begin JMP_RMVE_RESOURCE ( THE_RESOURCE ); end RMVE_RESOURCE;
pragma INLINE( RMVE_RESOURCE );
--|#################################################################################################
--|		PROCEDURE UPDATE_RES_FILE		(27)
procedure UPDATE_RES_FILE ( FILE :in out FILE_TYPE ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_UPDATE_RES_FILE ( FILE :in out FILE_TYPE );
  pragma INTERFACE ( ADA, JMP_UPDATE_RES_FILE ); for JMP_UPDATE_RES_FILE use at JMP_TBL( 27 );

begin JMP_UPDATE_RES_FILE ( FILE ); end UPDATE_RES_FILE;
pragma INLINE( UPDATE_RES_FILE );
--|#################################################################################################
--|		PROCEDURE WRITE_RESOURCE		(28)
procedure WRITE_RESOURCE ( THE_RESOURCE :HDL ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_WRITE_RESOURCE ( THE_RESOURCE :HDL );
  pragma INTERFACE ( ADA, JMP_WRITE_RESOURCE ); for JMP_WRITE_RESOURCE use at JMP_TBL( 28 );

begin JMP_WRITE_RESOURCE ( THE_RESOURCE ); end WRITE_RESOURCE;
pragma INLINE( WRITE_RESOURCE );
--|#################################################################################################
--|		PROCEDURE SET_RES_PURGE		(29)
procedure SET_RES_PURGE ( INSTALL :BOOLEAN ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_SET_RES_PURGE ( INSTALL :BOOLEAN );
  pragma INTERFACE ( ADA, JMP_SET_RES_PURGE ); for JMP_SET_RES_PURGE use at JMP_TBL( 29 );

begin JMP_SET_RES_PURGE ( INSTALL ); end SET_RES_PURGE;
pragma INLINE( SET_RES_PURGE );
--|#################################################################################################

-- ADVANCED ROUTINES

--|#################################################################################################
--|		FUNCTION GET_RES_FILE_ATTRS		(30)
function GET_RES_FILE_ATTRS ( FILE :FILE_TYPE ) return RES_FILE_ATTRS is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  function JMP_GET_RES_FILE_ATTRS ( FILE :FILE_TYPE ) return RES_FILE_ATTRS;
  pragma INTERFACE ( ADA, JMP_GET_RES_FILE_ATTRS ); for JMP_GET_RES_FILE_ATTRS use at JMP_TBL( 30 );

begin return JMP_GET_RES_FILE_ATTRS ( FILE ); end GET_RES_FILE_ATTRS;
pragma INLINE( GET_RES_FILE_ATTRS );
--|#################################################################################################
--|		PROCEDURE SET_RES_FILE_ATTRS		(31)
procedure SET_RES_FILE_ATTRS ( FILE :in out FILE_TYPE; ATTRS :RES_FILE_ATTRS ) is

  JMP_TBL	: RESOURCES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_RESOURCES );

  procedure JMP_SET_RES_FILE_ATTRS ( FILE :in out FILE_TYPE; ATTRS :RES_FILE_ATTRS );
  pragma INTERFACE ( ADA, JMP_SET_RES_FILE_ATTRS ); for JMP_SET_RES_FILE_ATTRS use at JMP_TBL( 31 );

begin JMP_SET_RES_FILE_ATTRS ( FILE, ATTRS ); end SET_RES_FILE_ATTRS;
pragma INLINE( SET_RES_FILE_ATTRS );





--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|-------------------------------------------------------------------------------------------------
end RESOURCES;
