with SYSTEM, UNCHECKED_CONVERSION, IO_EXCEPTIONS;
with DISPATCH, TYPES, KALINDA, GLOBALES, MOUSE_DRVR, KEYBOARD_DRVR, FLOPPY_DRVR;
use KALINDA.NOYAU;

separate( KALINDA.RESOURCES )
--======================================================================================================================

		package body		IMPL		is

--======================================================================================================================

-- INITIALIZATION

  function  INIT_RESOURCES								return SHORT;	--| (0)
  procedure RSRC_ZONE_INIT;										--| (1)

-- OPENING AND CLOSING RESOURCE FILES

  procedure CREATE_RES_FILE		( FILE_NAME :STRING; IN_FOLDER :FOLDER := NO_FOLDER );			--| (2)
  procedure OPEN_RES_FILE		( FILE :in out FILE_TYPE; FILE_NAME :STRING; IN_FOLDER :FOLDER := NO_FOLDER );	--| (3)
  procedure CLOSE_RES_FILE		( FILE :in out FILE_TYPE );						--| (4)

-- SETTING THE CURRENT RESOURCE FILE

  function  CUR_RES_FILE								return FILE_TYPE;	--| (5)
  function  HOME_RES_FILE		( THE_RESOURCE :HDL )				return FILE_TYPE;	--| (6)
  procedure USE_RES_FILE		( FILE :FILE_TYPE );						--| (7)

-- GETTING RESOURCE TYPES

  function  COUNT_TYPES								return SHORT;	--| (8)
  procedure GET_IND_TYPE		( THE_TYPE :out RES_TYPE; INDEX :SHORT );				--| (9)

-- GETTING AND DISPOSING OF RESOURCES

  procedure SET_RES_LOAD		( LOAD :BOOLEAN );							--| (10)
  function  COUNT_RESOURCES		( THE_TYPE :RES_TYPE )				return SHORT;	--| (11)
 
  function  GET_RESOURCE		( THE_TYPE :RES_TYPE; THE_ID :SHORT )			return HDL;	--| (12)
  function  GET_IND_RESOURCE		( THE_TYPE :RES_TYPE; INDEX :RES_IDX )			return HDL;	--| (13)
  function  GET_NAMED_RESOURCE	( THE_TYPE :RES_TYPE; NAME :STRING )			return HDL;	--| (14)
 
  procedure LOAD_RESOURCE		( THE_RESOURCE :HDL );						--| (15)
  procedure RELEASE_RESOURCE		( THE_RESOURCE :HDL );						--| (16)
  procedure DETACH_RESOURCE		( THE_RESOURCE :HDL );						--| (17)

-- GETTING RESOURCE INFORMATION

  function  UNIQUE_ID		( THE_TYPE :RES_TYPE )				return SHORT;	--| (18)
  procedure GET_RES_INFO		( THE_RESOURCE :HDL;						--| (19)
 	 			  THE_ID :out SHORT; THE_TYPE :out RES_TYPE; NAME :out STRING );
  function  GET_RES_ATTRS		( THE_RESOURCE :HDL )				return RES_ATTRS;	--| (20)
  function  SIZE_RESOURCE		( THE_RESOURCE :HDL )				return NATURAL_LONG;--| (21)

--| MODIFYING RESOURCES

  procedure SET_RES_INFO		( THE_RESOURCE :HDL; THE_ID :SHORT; NAME :STRING );			--| (22)
  procedure SET_RES_ATTRS		( THE_RESOURCE :HDL; ATTRS :RES_ATTRS );				--| (23)
  procedure CHANGED_RESOURCE		( THE_RESOURCE :HDL );						--| (24)
  procedure ADD_RESOURCE		( THE_DATA :HDL; THE_TYPE :RES_TYPE; THE_ID :SHORT; NAME :STRING );		--| (25)
  procedure RMVE_RESOURCE		( THE_RESOURCE :HDL );						--| (26)
  procedure UPDATE_RES_FILE		( FILE :in out FILE_TYPE );						--| (27)
  procedure WRITE_RESOURCE		( THE_RESOURCE :HDL );						--| (28)
  procedure SET_RES_PURGE		( INSTALL :BOOLEAN );						--| (29)

-- ADVANCED ROUTINES

  function  GET_RES_FILE_ATTRS	( FILE :FILE_TYPE )				return RES_FILE_ATTRS;	--| (30)
  procedure SET_RES_FILE_ATTRS	( FILE :in out FILE_TYPE; ATTRS :RES_FILE_ATTRS );			--| (31)
 
  RESOURCES_TOC		: constant DISPATCH.TOC( 0..31 ) := (						--| LA TABLE DE SAUT
		 0 => IMPL.INIT_RESOURCES'ADDRESS,		 1 => IMPL.RSRC_ZONE_INIT'ADDRESS,
		 2 => IMPL.CREATE_RES_FILE'ADDRESS,		 3 => IMPL.OPEN_RES_FILE'ADDRESS,
		 4 => IMPL.CLOSE_RES_FILE'ADDRESS,		 5 => IMPL.CUR_RES_FILE'ADDRESS,
		 6 => IMPL.HOME_RES_FILE'ADDRESS,		 7 => IMPL.USE_RES_FILE'ADDRESS,
		 8 => IMPL.COUNT_TYPES'ADDRESS,		 9 => IMPL.GET_IND_TYPE'ADDRESS,
		10 => IMPL.SET_RES_LOAD'ADDRESS,		11 => IMPL.COUNT_RESOURCES'ADDRESS,
		12 => IMPL.GET_RESOURCE'ADDRESS,		13 => IMPL.GET_IND_RESOURCE'ADDRESS,
		14 => IMPL.GET_NAMED_RESOURCE'ADDRESS,		15 => IMPL.LOAD_RESOURCE'ADDRESS, 
		16 => IMPL.RELEASE_RESOURCE'ADDRESS,		17 => IMPL.DETACH_RESOURCE'ADDRESS,
		18 => IMPL.UNIQUE_ID'ADDRESS,			19 => IMPL.GET_RES_INFO'ADDRESS,
		20 => IMPL.GET_RES_ATTRS'ADDRESS,		21 => IMPL.SIZE_RESOURCE'ADDRESS,
		22 => IMPL.SET_RES_INFO'ADDRESS,		23 => IMPL.SET_RES_ATTRS'ADDRESS,
		24 => IMPL.CHANGED_RESOURCE'ADDRESS,		25 => IMPL.ADD_RESOURCE'ADDRESS,
		26 => IMPL.RMVE_RESOURCE'ADDRESS,		27 => IMPL.UPDATE_RES_FILE'ADDRESS,
		28 => IMPL.WRITE_RESOURCE'ADDRESS,		29 => IMPL.SET_RES_PURGE'ADDRESS,
		30 => IMPL.GET_RES_FILE_ATTRS'ADDRESS,		31 => IMPL.SET_RES_FILE_ATTRS'ADDRESS
		);


  use SYSTEM, DRAW, WINDOWS, DIALOGS, GLOBALES;
   
   --|#################################################################################################################
   --|	ROM RESOURCE FILE
   --|#################################################################################################################
   
  subtype PAT_LIST_5		is TOOL_UTILS.PAT_LIST ( 5 );
  subtype TFONT_REC_CHICAGO_12	is FONTS.FONT_REC( CHAR'VAL( 0), CHAR'VAL( 253), 645, 15 );			--| LOT 6L : 253 EST LE SYMBOLE MANQUANT (IL ETAIT COLLE AU U TREMA 252)
  subtype TFONT_REC_GENEVA_9		is FONTS.FONT_REC( CHAR'VAL( 0), CHAR'VAL( 253), 460, 12 );
  subtype TFONT_REC_MONACO_9		is FONTS.FONT_REC( CHAR'VAL( 0), CHAR'VAL( 253), 478, 11 );
  subtype TDLOG_ST_OK		is DIALOGS.DLOGS.OBJET  ( 1, 2 );					--| DLOG -1 : SIMPLE ALRT (STAT TEXT + OK)
  subtype TDLOG_ST_OK_CANCEL		is DIALOGS.DLOGS.OBJET  ( 1, 3 );					--| DLOG -2 : DLOG (STAT TEXT OK CANCEL)
  subtype TDLOG_ST_ED_IC_OK		is DIALOGS.DLOGS.OBJET  ( 1, 4 );					--| DLOG -3 : DLOG (ICON + STAT TEXT + EDIT + OK)
  subtype TDLOG_SF_OPEN		is DIALOGS.DLOGS.OBJET  ( 1, 7 );					--| DLOG -4 : STANDARD FILE OPEN
  subtype TDLOG_SF_SAVE		is DIALOGS.DLOGS.OBJET  ( 1, 9 );					--| DLOG -5 : STANDARD FILE SAVE
  subtype TSTRL_NO_1		is TOOL_UTILS.STRS.OBJET(1,37);
  subtype TSTRL_NO_2		is TOOL_UTILS.STRS.OBJET(1,56);
  subtype TDRVR			is DEVICES.DRVRS.OBJET  (1,1);
      
  type SCHEMA_ROM_DATA is record
            T_0		: LONG;
            PAT_LST_0	: PAT_LIST_5;
            T_1		: LONG;
            CURS_ARROW	: CURSOR_REC;
            T_2		: LONG;
            CURS_IBEAM	: CURSOR_REC;
            T_3		: LONG;
            CURS_CROSS	: CURSOR_REC;
            T_4		: LONG;
            CURS_PLUS	: CURSOR_REC;
            T_5		: LONG;
            CURS_WATCH	: CURSOR_REC;
            T_6		: LONG;
            ICON_DISK	: TOOL_UTILS.ICON;
            T_7		: LONG;
            ICON_TRASH	: TOOL_UTILS.ICON;
            T_8		: LONG;
            ICON_FOLDER	: TOOL_UTILS.ICON;
            T_9		: LONG;
            ICON_FILE	: TOOL_UTILS.ICON;
            T_10		: LONG;
            ICON_APPL	: TOOL_UTILS.ICON;
            T_11		: LONG;
            ICON_STOP	: TOOL_UTILS.ICON;
            T_12		: LONG;
            ICON_CAUTION	: TOOL_UTILS.ICON;
            T_13		: LONG;
            ICON_NOTE	: TOOL_UTILS.ICON;
            T_14		: LONG;
            FONT_REC_CHICAGO_12	: TFONT_REC_CHICAGO_12;
            T_15		: LONG;
            FONT_REC_GENEVA_9	: TFONT_REC_GENEVA_9;
            T_16		: LONG;
            FONT_REC_MONACO_9	: TFONT_REC_MONACO_9;
            T_17		: LONG;
            DRVR_MOUSE	: TDRVR;
            T_18		: LONG;
            DRVR_KEYBOARD	: TDRVR;
            T_19		: LONG;
            DRVR_DISK	: TDRVR;
            T_20		: LONG;
            DLG_ST_OK	: TDLOG_ST_OK;
            T_21		: LONG;
            DLG_ST_OK_CANCEL	: TDLOG_ST_OK_CANCEL;
            T_22		: LONG;
            DLG_ST_ED_IC_OK	: TDLOG_ST_ED_IC_OK;
            T_23		: LONG;
            DLG_SF_OPEN	: TDLOG_SF_OPEN;
            T_24		: LONG;
            DLG_SF_SAVE	: TDLOG_SF_SAVE;
            T_25		: LONG;
            STRL_NO_1	: TSTRL_NO_1;
            T_26		: LONG;
            STRL_NO_2	: TSTRL_NO_2;
            T_27		: LONG;
            ICON_TRASH_FULL	: TOOL_UTILS.ICON;								--| LOT 5H : LA CORBEILLE PLEINE
            MAP		: SBYTE;
	end record;
 pragma PACK( SCHEMA_ROM_DATA );
    
  ROM_HEADER	: constant RES_FILE_HEADER	:= ( IDX_DATA => 100, IDX_MAP => 100, MAP_LAST => 2, NAMES_LENGTH => 0 );
  ROM_DATA	: constant SCHEMA_ROM_DATA	:= (
  T_0	=> (PAT_LIST_5'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
  PAT_LST_0	=> (
	NB_OF_PATS	=> 5,
 	PATS	=> (
		1 => (	( N,N,N,N,N,N,N,N ),
         			( N,N,N,N,N,N,N,N ),
         			( N,N,N,N,N,N,N,N ),
         			( N,N,N,N,N,N,N,N ),
         			( N,N,N,N,N,N,N,N ),
         			( N,N,N,N,N,N,N,N ),
         			( N,N,N,N,N,N,N,N ),
         			( N,N,N,N,N,N,N,N )		),
       
      		2 => (	( O,N,N,N,O,N,N,N ),
       	  		( N,N,O,N,N,N,O,N ),
       	  		( O,N,N,N,O,N,N,N ),
        	 		( N,N,O,N,N,N,O,N ),
         			( O,N,N,N,O,N,N,N ),
         			( N,N,O,N,N,N,O,N ),
         			( O,N,N,N,O,N,N,N ),
         			( N,N,O,N,N,N,O,N )		),
      		
         		3 => (	( N,O,N,O,N,O,N,O ),
         			( O,N,O,N,O,N,O,N ),
         			( N,O,N,O,N,O,N,O ),
         			( O,N,O,N,O,N,O,N ),
         			( N,O,N,O,N,O,N,O ),
         			( O,N,O,N,O,N,O,N ),
         			( N,O,N,O,N,O,N,O ),
         			( O,N,O,N,O,N,O,N )		),
      		
         		4 => (	( N,O,O,O,N,O,O,O ),
         			( O,O,N,O,O,O,N,O ),
         			( N,O,O,O,N,O,O,O ),
         			( O,O,N,O,O,O,N,O ),
         			( N,O,O,O,N,O,O,O ),
         			( O,O,N,O,O,O,N,O ),
         			( N,O,O,O,N,O,O,O ),
         			( O,O,N,O,O,O,N,O )		),
      		
         		5 => (	( O,O,O,O,O,O,O,O ),
         			( O,O,O,O,O,O,O,O ),
         			( O,O,O,O,O,O,O,O ),
         			( O,O,O,O,O,O,O,O ),
         			( O,O,O,O,O,O,O,O ),
         			( O,O,O,O,O,O,O,O ),
         			( O,O,O,O,O,O,O,O ),
         			( O,O,O,O,O,O,O,O )		)
      
      		)
      	),
  T_1	=> ( CURSOR_REC'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
  CURS_ARROW	=> (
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
         ),
  T_2	=> ( CURSOR_REC'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
         CURS_IBEAM	=> (
         	DATA=>  (	( O,O,O,O,N,N,O,O,O,N,N,O,O,O,O,O ),
         		( O,O,O,O,O,O,N,O,N,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,N,O,N,O,O,O,O,O,O,O ),
         		( O,O,O,O,N,N,O,O,O,N,N,O,O,O,O,O )
         	),
         	MASK =>(	( O,O,O,O,N,N,O,O,O,N,N,O,O,O,O,O ),
         		( O,O,O,O,O,O,N,O,N,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,N,O,N,O,O,O,O,O,O,O ),
         		( O,O,O,O,N,N,O,O,O,N,N,O,O,O,O,O )
         	),
         	HOT_SPOT	=> ( 7, 7 )
         ),
  T_3	=> ( CURSOR_REC'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
         CURS_CROSS	=> (
         	DATA=>  (	( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O )
         	),
         	MASK =>(	( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O ),
         		( O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O )
         	),
         	HOT_SPOT	=> ( 7, 7 )
         ),
  T_4	=> ( CURSOR_REC'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
         CURS_PLUS	=> (
         	DATA=>  (	( O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O ),
         		( O,O,O,O,O,N,O,O,O,N,O,O,O,O,O,O ),
         		( O,O,O,O,O,N,O,O,O,N,O,O,O,O,O,O ),
         		( O,O,O,O,O,N,O,O,O,N,O,O,O,O,O,O ),
         		( O,O,O,O,O,N,O,O,O,N,O,O,O,O,O,O ),
         		( O,N,N,N,N,N,O,O,O,N,N,N,N,N,N,O ),
         		( N,O,O,O,O,O,N,N,N,O,O,O,O,O,N,N ),
         		( N,O,O,O,O,O,N,O,N,O,O,O,O,O,N,N ),
         		( N,O,O,O,O,O,N,N,N,O,O,O,O,O,N,N ),
         		( N,N,N,N,N,N,O,O,O,N,N,N,N,N,N,N ),
         		( O,N,N,N,N,N,O,O,O,N,N,N,N,N,N,N ),
         		( O,O,O,O,O,N,O,O,O,N,N,O,O,O,O,O ),
         		( O,O,O,O,O,N,O,O,O,N,N,O,O,O,O,O ),
         		( O,O,O,O,O,N,O,O,O,N,N,O,O,O,O,O ),
         		( O,O,O,O,O,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O )
         	),
         	MASK =>(	( O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O ),
         		( O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O ),
         		( O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O ),
         		( O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O ),
         		( O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O ),
         		( N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O ),
         		( N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N ),
         		( N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N ),
         		( N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N ),
         		( N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N ),
         		( O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N ),
         		( O,O,O,O,O,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,O,O,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,O,O,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,O,O,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O )
         	),
         	HOT_SPOT	=> ( 7, 7 )
         ),
  T_5	=> ( CURSOR_REC'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
         CURS_WATCH	=> (
         	DATA=>  (	( O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,N,N,N,N,N,N,N,N,N,O,O,O,O ),
         		( O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O ),
         		( O,N,O,O,O,O,O,N,O,O,O,O,O,N,O,O ),
         		( O,N,O,O,O,O,O,N,O,O,O,O,O,N,O,O ),
         		( O,N,O,O,O,O,O,N,O,O,O,O,O,N,N,O ),
         		( O,N,O,O,O,N,N,N,O,O,O,O,O,N,N,O ),
         		( O,N,O,O,O,O,O,O,O,O,O,O,O,N,O,O ),
         		( O,N,O,O,O,O,O,O,O,O,O,O,O,N,O,O ),
         		( O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O ),
         		( O,O,O,N,N,N,N,N,N,N,N,N,O,O,O,O ),
         		( O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O )
         	),
         	MASK =>(	( O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,N,N,N,N,N,N,N,N,N,O,O,O,O ),
         		( O,O,N,N,N,N,N,N,N,N,N,N,N,O,O,O ),
         		( O,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O ),
         		( O,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O ),
         		( O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O ),
         		( O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O ),
         		( O,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O ),
         		( O,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O ),
         		( O,O,N,N,N,N,N,N,N,N,N,N,N,O,O,O ),
         		( O,O,O,N,N,N,N,N,N,N,N,N,O,O,O,O ),
         		( O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O ),
         		( O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O )
         	),
         	HOT_SPOT	=> ( 7, 7 )
         ),
  T_6	=> ( TOOL_UTILS.ICON'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      ICON_DISK	=> (
         	D=> (
         (O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,N,O,O,O),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,N,O,O,O,O,O,N,O,O),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N),
         (N,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N),
         (O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O)
         ),
         	MSK=> (
         (O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O)
         )
         ),
  T_7	=> ( TOOL_UTILS.ICON'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
       ICON_TRASH      => (
                D => (
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O),
        (O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
        (O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
        (O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
        (O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
        (O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
        (O,O,O,O,O,O,N,N,N,O,N,O,O,N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O),
        (O,O,O,O,O,O,N,N,N,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O),
        (O,O,O,O,O,O,N,N,N,O,N,O,O,N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O),
        (O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O),
        (O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O),
        (O,O,O,O,O,O,O,N,N,N,N,O,O,N,O,O,N,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O),
        (O,O,O,O,O,O,O,N,N,O,N,O,O,N,O,O,N,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O),
        (O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O)
        ),
                MSK=> (
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O),
        (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
        (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
        (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
        (O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O),
        (O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O),
        (O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O),
        (O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O),
        (O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O),
        (O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O),
        (O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O),
        (O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O)
        )
        ),
  T_8	=> ( TOOL_UTILS.ICON'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
         ICON_FOLDER	=> (
         	D => (
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,N,O,O),
         (O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O)
         ),
         	MSK=> (
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O),
         (O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O)
         )
         ),
  T_9	=> ( TOOL_UTILS.ICON'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
         ICON_FILE	=> (
         	D=> (
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,N,O,O,O,O,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,N,O,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O)
         ),
         	MSK=> (
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O)
         )
         ),
  T_10	=> ( TOOL_UTILS.ICON'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
         ICON_APPL	=> (
         	D=>(
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O),
         (O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
         (O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O),
         (O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,O,O,O,O,O,N,O,O),
         (N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,N,O,O,O,O,O,N,O),
         (O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,N),
         (O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,N,O,O,O,O,O,O,N,O,O,O,N,O),
         (O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,N,O,O,O,O,O,O,N,O,N,O,O),
         (O,O,O,O,N,O,O,O,O,O,O,O,N,N,N,O,O,N,N,N,N,N,N,N,N,O,O,O,N,N,N,N),
         (O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,N,O,N,N,N),
         (O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,N,N,N),
         (O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,N,N,N),
         (O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,N,O,O,O,O,N,N,N),
         (O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,O,O,N,N,N),
         (O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,N,N,N,N,N),
         (O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N,N,N),
         (O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O)
         ),
         	MSK =>(
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
         (O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O),
         (O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
         (O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O),
         (O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,N,N,N,N,N),
         (O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,N,N,N),
         (O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
         (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O)
         )
         ),
  T_11	=> ( TOOL_UTILS.ICON'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
         ICON_STOP	=> (
         	D=> (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,O,O,O,O,O,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,N,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N),
         (N,O,O,O,O,N,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N),
         (N,O,O,O,O,N,O,O,O,N,N,N,N,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N),
         (N,O,O,O,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N)
         ),
         	MSK=> (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N)
         )
         ),
  T_12	=> ( TOOL_UTILS.ICON'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
         ICON_CAUTION	=> (
         	D=> (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,O,O,O,O,O,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,N,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N),
         (N,O,O,O,O,N,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N),
         (N,O,O,O,O,N,O,O,O,N,N,N,N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,N,N,N,O,N,N,O,N,N,N,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,N,N,N,N,N,N,N,N,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,N,N,N,N,N,N,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,N,N,N,N,N,N,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,N,N,N,N,N,N,N,N,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,N,N,N,O,N,N,O,N,N,N,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,N,N,O,O,N,N,O,O,N,N,O,O,O,O,N,N,N),
         (N,O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N),
         (N,O,O,O,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N)
         ),
         	MSK=> (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N)
         )
         ),
  T_13	=> ( TOOL_UTILS.ICON'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
         ICON_NOTE	=> (
         	D=> (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,O,O,O,O,O,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,N,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N),
         (N,O,O,O,O,N,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N),
         (N,O,O,O,O,N,O,O,O,N,N,N,N,O,O,O,O,O,O,N,N,N,N,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,O,O,O,O,O,N,N,N,N,N,N,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,N,O,O,O,O,N,N,N,N,N,N,N,N,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,N,N,N,O,O,O,O,N,N,N,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,N,N,N,O,O,O,O,N,N,N,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N),
         (N,O,O,O,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N)
         ),
         	MSK=> (
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N),
         (N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N)
         )
         ),
  T_14	=> ( TFONT_REC_CHICAGO_12'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      FONT_REC_CHICAGO_12	=> (
      FIRST_CHAR	=> CHAR'VAL( 0 ),
      LAST_CHAR	=> CHAR'VAL( 253 ),
      COL		=>  645, 
      F_RECT_HEIGHT	=>  15, 
      FNT_TYPE	=> FONTS.PROPORTIONNELLE,
      WID_MAX	=>  12,
      KERN_MAX	=>  0,
      F_RECT_WIDTH	=>  10,
      ASCENT	=>  12,
      DESCENT	=>  3,
      LEADING	=>  1,
      BIT_IMAGE	=> (
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
      
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
      
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,N,O,O,N,O,O,N,N,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,N,O,O,O,O,O,O,N,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,
      O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
      
      (O,N,N,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,N,N,N,N,O,N,O,O,O,N,O,O,N,O,N,O,O,N,O,O,N,O,O,O,N,N,N,N,O,O,O,N,O,N,O,O,
      N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,N,N,N,N,
      O,O,N,N,O,N,N,N,N,O,N,N,N,N,N,N,O,O,O,O,N,N,O,N,N,N,N,N,N,O,O,N,N,N,O,N,N,N,N,N,N,O,N,N,N,N,O,O,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,O,N,N,N,N,N,O,
      O,N,N,N,N,O,N,N,N,N,N,O,N,N,N,N,N,N,N,N,N,N,O,N,N,N,N,O,N,N,O,O,N,N,N,N,O,O,O,O,N,N,N,N,O,O,O,N,N,N,N,O,O,O,N,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O
      ,N,O,N,N,N,N,O,N,N,N,N,N,O,O,N,N,N,N,O,N,N,N,N,N,O,O,N,N,N,O,
      N,N,N,N,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,N,N,N,N,N,N,O,N,O,O,O,O,O,N,N,O,O,N,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,
      O,N,N,N,O,O,O,O,O,O,N,N,O,O,O,O,N,N,O,O,O,N,N,N,N,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,N,O,N,O,O,O,O,O,O,O,N,O,O,O,N,O,N,N,O,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,N,O,O,O,O,N,O,O,O,O,N,O,O,N,O,O,N,O,O,N,O,N,O,O,N,N,O,O,
      N,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,N,O,O,N,O,O,N,O,O,N,N,N,N,N,N,N,N,O),
      
      (N,O,O,N,O,N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,O,O,O,O,O,N,N,O,N,N,N,N,N,O,N,O,N,N,N,N,N,N,N,N,O,O,N,O,N,O,O,O,N,N,O,O,N,N,O,O,N,N,N,O,O,
      N,N,N,O,N,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,N,N,O,O,N,
      N,N,N,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,N,N,N,O,N,N,O,O,O,O,O,N,N,O,O,O,O,O,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N,N
      ,O,O,O,N,O,O,O,N,N,O,O,N,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,
      N,N,O,O,O,N,N,N,O,O,N,N,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,N,O,O,N,N,N,N,O,O,O,O,N,N,N,N,O,O,N,N,O,N,N,O,O,O,N,N,O,O,O,O,O,O,N,N,N,N,O,O,O,O
      ,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,
      O,O,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,O,O,N,N,N,N,O,O,N,O,O,O,O,N,N,O,N,O,N,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,
      N,N,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,N,O,N,O,O,O,O,O,O,O,N,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,N,O),
      
      (N,O,O,N,O,N,O,O,N,O,O,O,O,O,O,O,N,N,O,O,N,N,N,O,O,O,O,O,N,N,O,N,O,O,N,N,N,O,N,O,O,N,O,O,N,O,O,O,N,N,O,O,N,O,O,O,N,N,O,O,N,N,O,N,N,N,N,O,O,
      N,N,O,N,N,N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,N,N,O,O,N,
      N,O,N,N,O,O,O,O,N,N,O,O,N,N,O,O,O,O,N,O,N,N,O,N,N,O,O,O,O,N,N,O,O,O,O,O,O,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,N,N,O,O,N,N,O,O,O,O,O,O,O,O,N
      ,N,O,O,O,O,O,O,N,N,O,N,O,O,O,O,O,N,O,N,N,O,O,N,N,N,N,O,O,N,N,
      N,N,O,O,O,O,N,N,O,O,N,N,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,N,N,O,O,N,N,N,N,O,O,O,O,N,N,N,N,O,N,N,O,O,N,N,O,O,O,N,N,N,O,O,O,O,N,N,N,N,N,N,O,O,O
      ,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O,
      O,O,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,O,O,N,N,N,N,O,O,N,O,O,O,O,N,N,N,O,O,O,N,O,O,O,O,O,O,O,O
      ,O,N,N,N,N,O,N,N,N,N,N,O,O,N,N,N,O,O,N,N,N,N,N,O,N,N,N,N,O,N,
      N,N,N,O,O,N,N,N,N,N,N,N,N,N,N,O,N,N,O,O,O,N,N,N,N,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,O,N,N,N,N,N,O,O,N,N,N,N,O,N,N,N,N,N,O,O,N,N,N,N,N,N,N,O,N,N
      ,O,N,N,N,O,N,N,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,
      N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,N,N,N,N,O,N,O,N,O,N,O,O,N,N,O,O,N,O,N,N,O,O,N,O,O,N,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,N,N,N,N,O,O,N,N,N,N,O,O
      ,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,
      O,O,N,N,N,N,O,O,N,N,N,N,N,N,N,N,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,N,O,O,O,O,O,O,N,O),
      
      (O,N,N,N,N,N,N,N,O,O,O,O,O,O,O,N,N,O,O,N,N,N,N,N,O,O,O,O,N,O,N,N,N,O,N,N,O,O,O,O,O,N,O,O,N,O,O,O,O,O,O,N,O,O,O,O,O,N,N,O,O,O,O,N,O,N,N,O,O,
      N,N,N,O,N,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,N,O,O,N,
      N,O,N,N,O,O,O,O,N,N,O,N,N,N,N,O,O,N,O,O,N,N,O,N,N,N,N,N,O,N,N,N,N,N,O,O,O,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,N,N,O,N,N,O,O,N,N,N,N,N,N,O,O
      ,N,N,O,O,O,O,N,N,O,N,O,O,N,N,N,O,O,N,N,N,O,O,N,N,N,N,O,O,N,N,
      N,N,O,O,O,O,N,N,O,O,N,N,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,N,N,O,O,N,N,N,N,O,O,O,O,N,N,N,N,N,N,O,O,O,N,N,O,O,O,N,N,N,N,O,O,N,N,N,N,N,N,N,N,O,O
      ,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,N,O,O,
      O,O,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,O,N,N,O,N,N,O,O,O,N,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,N,O,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,O,O,N,N,N,N,O,O,N,N,O,
      N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O,N,N,N,N,O,N,N,O,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,N,O,O
      ,N,N,O,O,N,O,N,N,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,
      N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,O,O,N,N,O,N,O,N,O,N,O,N,O,O,N,N,O,N,O,N,N,O,O,N,N,O,N,O,O,O,N,N,N,O,O,O,N,N,N,O,O,O,N,N,O,O,N,N,N,N,O,O,O,N,N
      ,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,N,N,O,O,N,N,
      O,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,N,O,O,O,O,O,O,N,O),
      
      (O,O,O,N,O,N,O,O,O,O,O,O,O,O,N,N,O,O,N,N,N,N,N,N,N,O,O,N,O,N,N,N,O,O,N,N,O,O,O,N,N,N,N,N,N,N,O,O,O,O,O,N,O,O,O,O,N,N,O,O,N,N,N,O,O,N,N,O,O,
      N,N,O,O,N,O,O,N,N,N,N,N,O,O,N,N,N,N,N,O,O,O,O,N,O,O,N,N,O,O,N,
      N,O,N,N,O,O,O,N,N,O,O,O,O,O,N,N,N,O,O,O,N,N,O,O,O,O,O,N,N,N,N,O,O,N,N,O,O,O,N,N,O,O,N,N,N,N,O,N,N,O,O,N,N,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O
      ,O,N,N,O,O,N,N,O,O,N,O,N,O,O,N,O,O,N,N,N,N,N,N,N,N,N,N,N,N,O,
      N,N,O,O,O,O,N,N,O,O,N,N,N,N,N,N,O,N,N,N,N,O,N,N,O,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,N,N,N,N,N,O,O,O,O,N,N,O,O,O,N,O,N,N,N,N,N,O,N,N,N,O,N,N,N,O
      ,N,N,N,O,O,N,N,N,N,N,N,N,O,N,N,O,O,N,N,N,N,N,N,N,O,O,N,N,N,O,
      O,O,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,O,N,N,N,N,O,O,N,N,N,N,O,O,O,N,N,O,O,N,N,O,O,O,N,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,N,N,N,N,N,N,N,O,O,N,N,N,N,O,O,O,N,N,O,O,N,N,N,N,O,O,N,N,O,
      N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O,N,N,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O
      ,N,N,N,O,O,O,N,N,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,
      N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,O,N,N,O,N,O,O,N,O,O,N,O,O,O,O,O,O,N,O,O,N,N,O,O,O,O,O,N,N,N,N,N,O,N,N,N,N,N,O,N,N,N,N,N,O,O,N,N,N,N,O,O,O,O,N
      ,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,N,N,O,O,N,N,
      O,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,N,O,O,O,O,O,O,N,O),
      
      (O,N,N,N,N,N,N,N,O,N,O,O,O,N,N,O,O,O,O,N,N,N,N,N,O,O,O,N,O,N,N,O,O,O,N,N,O,O,O,O,N,O,O,N,O,O,O,O,O,O,N,O,O,N,N,O,N,N,O,O,N,N,O,O,O,N,N,O,O,
      N,N,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N,N,O,O,N,
      N,O,N,N,O,O,N,N,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,O,O,O,O,N,N,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,N,N,N,N,N,O,O,O,O,O,N,N,O,O,N,N,N,N,N,N,O,O
      ,N,N,O,O,O,N,N,O,O,N,O,N,O,O,N,O,O,N,N,N,O,O,N,N,N,N,O,O,N,N,
      N,N,O,O,O,O,N,N,O,O,N,N,N,N,O,O,O,N,N,O,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,N,N,O,O,N,N,N,N,N,N,O,O,O,N,N,O,O,O,N,O,O,N,N,N,O,O,N,N,N,O,O,N,N,N
      ,N,N,N,O,O,N,N,N,N,O,O,O,O,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,N,
      O,O,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,N,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O,N,N,O,O,N,N,N,N,N,N,N,N,O,
      N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O,N,N,N,N,N,O,O,O,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O
      ,O,N,N,N,O,O,N,N,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,
      N,O,N,N,N,N,O,N,N,O,O,N,N,O,O,N,N,O,O,O,N,O,N,O,N,O,O,O,O,O,O,O,N,N,O,O,N,O,O,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,N,N,N,N,O,O,O,O,N
      ,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,N,N,O,O,N,N,
      O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,N,O,O,O,O,O,O,N,O),
      
      (N,O,O,N,O,N,O,O,N,N,N,O,N,N,O,O,O,O,O,O,N,N,N,O,O,O,N,O,N,N,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,O,O,O,O,N,O,N,O,O,N,N,N,O,O,N,N,O,O,O,N,N,O,O,
      N,N,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N,N,O,O,N,
      N,O,N,N,O,N,N,O,O,O,O,O,O,O,N,N,O,O,O,O,N,N,O,O,O,O,O,N,N,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,O,O,N,N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,N
      ,N,O,O,O,O,O,O,O,O,N,O,O,N,N,O,N,N,O,N,N,O,O,N,N,N,N,O,O,N,N,
      N,N,O,O,O,O,N,N,O,O,N,N,N,N,O,O,O,N,N,O,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,N,N,O,O,N,N,N,N,O,N,N,O,O,N,N,O,O,O,N,O,O,O,N,O,O,O,N,N,N,O,O,O,N,N
      ,N,N,N,O,O,N,N,N,N,O,O,O,O,N,N,O,O,N,N,N,N,O,O,N,N,O,O,O,N,N,
      O,O,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,O,O,N,N,O,O,O,O,N,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O,N,N,O,O,N,N,N,N,O,O,O,O,O,
      N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O,N,N,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O
      ,O,O,N,N,N,O,N,N,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,
      N,N,N,O,O,N,N,N,N,O,O,N,N,O,N,N,O,O,O,O,N,O,N,O,N,O,O,O,O,O,O,O,O,N,N,O,N,O,O,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,O,O,N,N,O,O,O,O,N
      ,N,O,O,O,O,N,N,O,O,O,O,N,N,O,O,O,O,N,N,O,O,O,O,O,N,N,O,O,N,N,
      O,N,N,O,O,N,N,N,N,O,O,N,N,O,O,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,N,O,O,O,O,O,O,N,O),
      
      (N,O,O,N,O,N,O,O,N,O,N,N,N,O,O,O,O,O,O,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,N,N,N,O,O,N,N,O,O,O,N,N,O,O,
      N,N,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,N,N,N,O,O,O,O,N,N,O,O,N,
      N,O,N,N,N,N,O,O,O,O,N,O,O,O,N,N,O,O,O,O,N,N,O,N,O,O,O,N,N,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,O,N,N,O,N,N,N,N,O,O,O,N,N,O,O,O,O,O,O,N,N
      ,O,O,O,O,O,N,N,O,O,O,N,O,O,O,O,O,O,O,N,N,O,O,N,N,N,N,O,O,N,N,
      N,N,O,O,O,N,N,N,O,O,N,N,N,N,O,O,O,N,N,O,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,N,N,O,O,O,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,N
      ,N,N,N,O,O,N,N,N,N,O,O,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,O,O,N,N,
      O,O,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,O,N,N,O,O,N,N,O,O,N,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,O,O,N,N,O,O,O,O,O,N,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,O,O,N,N,N,N,O,O,O,N,O,
      N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O,N,N,N,N,O,N,N,O,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O
      ,N,O,O,N,N,O,N,N,O,N,N,O,O,N,N,N,N,O,O,N,O,N,N,O,O,N,N,O,O,N,
      O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O,O,O,N,O,N,O,N,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,O,N,N,N,O,O,O,N,N
      ,N,O,O,O,N,N,N,O,O,O,N,N,N,O,O,O,N,N,N,O,O,O,N,O,N,N,O,O,N,N,
      O,N,N,O,O,N,N,N,N,O,O,N,N,O,O,O,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,N,O,O,O,O,O,O,N,O),
      
      (O,N,N,O,O,O,N,N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N,N,O,O,N,N,N,N,O,O,O,O,O,N,O,O,
      N,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,N,N,N,O,O,O,O,O,N,N,N,N,
      O,O,N,N,N,N,N,N,N,N,O,N,N,N,N,O,O,O,O,O,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,O,N,N,O,O,O,N,N,N,N,O,O,N,N,N,O,O,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,N,N,O,O,O,O,N,N,N,N,N,O,O,N,N,O,O,N,N,N,N,N,N,N,O,
      O,N,N,N,N,O,N,N,N,N,N,O,N,N,N,N,N,N,N,O,O,O,O,N,N,N,N,O,N,N,O,O,N,N,N,N,O,N,N,N,N,O,N,N,O,O,O,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O
      ,N,O,N,N,N,N,O,N,N,O,O,O,O,O,N,N,N,N,O,N,N,O,O,N,N,O,N,N,N,O,
      O,O,N,N,O,O,O,N,N,N,N,O,N,N,N,N,O,O,N,N,N,N,N,N,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,N,N,N,N,N,N,O,O,O,O,O,N,O,N,N,O,O,O,O,O,N,N,N,N,N,N,N,N
      ,O,N,N,N,N,N,N,N,N,N,N,O,O,N,N,N,O,O,N,N,N,N,N,O,N,N,N,N,O,O,
      N,N,O,O,O,N,N,N,N,N,N,N,O,O,N,N,N,N,O,O,O,N,N,N,N,O,O,N,N,N,N,N,N,O,O,N,N,O,O,N,N,N,N,O,O,N,N,O,N,N,N,N,O,N,N,N,N,N,O,O,N,N,N,N,N,N,N,O,O,O
      ,O,N,N,N,O,O,O,N,N,O,N,N,N,N,N,N,N,N,N,O,O,N,N,N,N,N,N,N,N,O,
      O,N,N,O,O,N,N,O,N,N,N,N,N,N,N,N,N,N,N,O,N,O,N,O,N,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,N,N,N,N,N,O,N,N,N,N,N,O,N,N,N,N,N,N,N,N,O,O,N,N,N,N,O,O
      ,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,N,N,O,O,N,N,O,O,N,N,
      O,O,N,N,N,N,O,O,N,N,N,N,N,N,N,N,O,O,N,N,N,N,N,O,N,N,N,N,N,O,N,N,N,N,N,O,N,O,O,O,O,O,O,N,O),
      
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,
      O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O
      
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,O),
      
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,N,O,O,O,N,N,O,O,O,O,O,O,O,O,N,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,N,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
      
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,N,N,N,N,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,N,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O)
      ),
      LOC_TABLE	=> (
        0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
        0,     0,     9,    18,    25,    34,    34,    34,    34,    34,    34,    34,    34,    34,    34,    34,
       34,    34,    36,    39,    47,    47,    56,    64,    65,    68,    71,    76,    81,    83,    88,    90,
       95,   101,   104,   110,   116,   123,   129,   135,   141,   147,   153,   155,   157,   162,   168,   173,
      179,   188,   194,   200,   206,   212,   217,   222,   228,   234,   236,   242,   249,   254,   264,   271,
      277,   283,   289,   295,   300,   306,   312,   318,   328,   334,   340,   346,   349,   354,   357,   362,
      370,   370,   376,   382,   387,   393,   399,   404,   410,   416,   418,   423,   429,   431,   441,   447,
      453,   459,   465,   470,   475,   479,   485,   491,   501,   507,   513,   519,   522,   523,   526,   532,
      532,   532,   532,   532,   532,   532,   532,   532,   532,   532,   532,   532,   532,   532,   532,   532,
      532,   532,   532,   532,   532,   532,   532,   532,   532,   532,   532,   532,   532,   532,   532,   532,
      532,   532,   532,   532,   532,   532,   532,   532,   537,   537,   537,   537,   537,   537,   537,   537,
      537,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,
      541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,
      541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,   541,
      541,   547,   547,   553,   553,   553,   553,   563,   569,   575,   581,   587,   593,   593,   593,   597,
      601,   601,   601,   601,   601,   607,   617,   617,   617,   617,   623,   623,   629,   636
      ),
      OW_TABLE	=> (
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  8,  8),( -1, -1),( -1, -1),( -1, -1),(  0,  0),( -1, -1),( -1, -1),
      ( -1, -1),(  1, 11),(  1, 11),(  1,  9),(  1, 11),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      (  4,  4),(  2,  6),(  2,  7),(  1, 10),( -1, -1),(  1, 11),(  1, 10),(  1,  3),(  1,  5),(  1,  5),(  1,  7),(  1,  7),(  1,  4),(  1,  7),(  1,  4),(  1,  7),
      (  1,  8),(  2,  8),(  1,  8),(  1,  8),(  1,  8),(  1,  8),(  1,  8),(  1,  8),(  1,  8),(  1,  8),(  1,  4),(  1,  4),(  0,  6),(  1,  8),(  0,  6),(  1,  8),
      (  1, 11),(  1,  8),(  1,  8),(  1,  8),(  1,  8),(  1,  7),(  1,  7),(  1,  8),(  1,  8),(  1,  4),(  0,  7),(  1,  9),(  1,  7),(  1, 12),(  1,  9),(  1,  8),
      (  1,  8),(  1,  8),(  1,  8),(  1,  7),(  0,  6),(  1,  8),(  1,  8),(  1, 12),(  1,  8),(  1,  8),(  1,  8),(  1,  5),(  1,  7),(  1,  5),(  2,  8),(  0,  8),
      ( -1, -1),(  1,  8),(  1,  8),(  1,  7),(  1,  8),(  1,  8),(  1,  6),(  1,  8),(  1,  8),(  1,  4),( -1,  5),(  1,  8),(  1,  4),(  1, 12),(  1,  8),(  1,  8),
      (  1,  8),(  1,  8),(  1,  6),(  1,  7),(  1,  6),(  1,  8),(  1,  8),(  1, 12),(  1,  8),(  1,  8),(  1,  8),(  1,  5),(  2,  5),(  1,  5),(  1,  8),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  1,  7),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      (  1,  6),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      (  1,  8),( -1, -1),(  1,  8),( -1, -1),( -1, -1),( -1, -1),(  1, 12),(  1,  8),(  1,  8),(  1,  8),(  1,  8),(  1,  8),( -1, -1),( -1, -1),(  1,  6),(  1,  6),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  1,  8),(  1, 12),( -1, -1),( -1, -1),( -1, -1),(  1,  8),( -1, -1),(  1,  8),(  1,  8),(  1, 10)
      )
      ),
  T_15	=> ( TFONT_REC_GENEVA_9'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      FONT_REC_GENEVA_9	=> (
      FIRST_CHAR	=> CHAR'VAL( 0 ),
      LAST_CHAR	=> CHAR'VAL( 253 ),
      COL		=>  460, 
      F_RECT_HEIGHT	=>  12, 
      FNT_TYPE	=> FONTS.PROPORTIONNELLE,
      WID_MAX	=>  9,
      KERN_MAX	=>  0,
      F_RECT_WIDTH	=>  8,
      ASCENT	=>  10,
      DESCENT	=>  2,
      LEADING	=>  0,
      BIT_IMAGE	=> (
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
      (O,O,O,O,O,N,O,N,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,N,N,N,O,O,O,N,N,N,O,O,N,N,O,O,N,O,O,O,O,N,O,O,O,O,
      O,O,O,O,O,O,O,O,O,N,O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,N,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O),
      (N,N,O,N,N,N,N,N,N,O,N,N,N,N,N,N,N,O,N,O,O,N,O,O,N,O,N,O,O,N,O,O,N,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,N,N,N,O,O,N,O,N,N,N,O,N,N,N,N,N,
      O,O,O,N,O,N,N,N,N,N,O,O,N,N,O,N,N,N,N,N,O,N,N,N,O,O,N,N,N,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,N,N,N,O,O,O,O,N,O,O,N,N,N,N,O,O,N,N,N,O,N,N,N,O,O,N,N,N,N,N,N,N,N,O,N,N,N,O,N,O,O,O,N,N,O,O,O,O,N,N,O
      ,O,O,N,N,O,O,O,N,O,O,O,O,O,N,N,N,O,O,N,O,N,N,N,O,N,N,N,N,O,O,
      N,N,N,O,N,N,N,N,O,O,N,N,N,O,N,N,N,N,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,N,N,N,N,O,N,O,O,O,O,N,O,N,O,O,O,O,O,O,O,O,O,O
      ,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,N,N,O,O,O,O,N,O,O,O,O,
      N,O,O,N,N,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,N,O,N,O,N,O,N,O,O,O,N,N,O,O,N,O,O,N,O,O,N,O,N,O,O,O,
      O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,N,O,N,O,N,O,O,N,N,O,N,N,O,N,N,O,N,O,O,O,O,O,O,O,O,O,O,N,O,N,O,N,O,N,O,O,N,N,N,N,N,N,N,O),
      (N,N,O,N,O,N,O,N,O,N,O,O,N,O,O,N,O,O,N,O,N,O,O,O,N,N,O,O,O,O,N,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,N,O,N,O,O,O,N,N,N,N,O,O,O,N,O,O,O,N,O,
      O,O,N,N,O,N,O,O,O,O,O,N,O,O,O,O,O,O,O,N,N,O,O,O,N,N,O,O,O,N,O,
      O,O,O,O,N,O,O,O,O,O,N,O,O,N,O,O,N,O,N,O,O,O,N,O,O,O,N,O,O,N,O,O,O,N,N,O,O,O,N,N,O,O,N,O,N,O,O,O,N,O,O,O,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,N,N,O
      ,O,N,O,N,O,O,O,N,N,O,O,O,N,N,N,N,O,O,N,N,O,O,O,N,N,O,O,O,N,N,
      O,O,O,N,N,O,O,O,N,N,O,O,O,N,O,O,N,O,O,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,O,N,N,O,O,O,N,N,O,O,O,N,O,O,O,N,N,O,O,N,O,O,O,N,N,O,N,O,O,O,O,O,O,O,O,O
      ,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,N,O,O,O,O,O,O,N,O,O,O,O,
      O,O,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,N,O,N,O,N,O,N,O,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,N,O),
      (N,O,O,O,N,N,N,N,N,N,O,O,N,O,N,O,O,O,O,N,O,O,O,O,O,N,O,O,O,O,N,N,N,N,N,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,N,O,N,O,O,O,N,O,N,O,O,O,O,N,O,O,N,O,O,
      O,N,O,N,O,N,N,N,N,O,N,O,O,O,O,O,O,O,N,O,N,O,O,O,N,N,O,O,O,N,N,
      O,N,O,N,O,N,N,N,N,N,O,N,O,O,O,O,N,N,O,O,N,N,O,N,O,N,O,N,O,N,O,O,O,N,N,O,O,O,O,N,O,O,O,N,N,O,O,O,N,O,O,O,N,O,O,O,O,N,O,O,O,N,N,O,O,O,O,N,N,O
      ,N,O,O,N,O,O,O,N,O,N,O,N,O,N,N,O,N,O,N,N,O,O,O,N,N,O,O,O,N,N,
      O,O,O,N,N,O,O,O,N,N,O,O,O,O,O,O,N,O,O,N,O,O,O,N,N,O,O,O,N,O,N,O,N,O,N,O,O,N,O,N,O,O,N,O,N,O,O,O,N,O,N,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,N
      ,O,N,N,N,O,O,N,N,O,O,N,N,N,O,N,N,O,N,N,N,O,O,N,N,N,N,N,N,O,N,
      N,O,N,N,N,O,O,N,O,N,N,N,N,O,N,N,O,N,N,N,O,O,N,N,O,N,N,N,O,O,N,N,N,N,O,N,N,O,N,N,N,N,N,N,N,O,O,N,N,O,O,O,N,N,O,O,O,O,O,N,N,O,O,O,N,N,O,O,N,N
      ,N,N,N,O,N,O,N,O,N,O,O,N,N,N,O,O,N,N,O,O,N,N,N,O,N,N,N,O,N,N,
      N,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,N,N,O,N,N,O,O,N,N,O,O,N,N,O,N,N,O,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,O,O,N,O),
      (N,O,O,O,O,N,O,N,O,O,N,N,O,N,N,N,O,O,N,O,N,O,N,O,O,N,O,O,O,O,N,O,O,N,O,O,N,N,N,N,N,O,O,N,N,N,N,O,O,N,O,O,N,O,O,O,N,O,N,O,O,O,N,O,O,N,N,N,O,
      N,O,O,N,O,O,O,O,O,N,N,N,N,N,O,O,O,O,N,O,O,N,N,N,O,O,N,N,N,N,O,
      O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,N,O,N,O,N,O,N,O,N,O,N,O,N,O,N,N,N,N,O,N,O,O,O,O,N,O,O,O,N,N,N,N,O,N,N,N,O,N,O,O,N,N,N,N,N,N,N,N,O,O,O,O,N,N,N
      ,O,O,O,N,O,O,O,N,O,O,N,O,O,N,N,O,N,O,N,N,O,O,O,N,N,N,N,N,O,N,
      O,O,O,N,N,N,N,N,O,O,N,N,N,O,O,O,N,O,O,N,O,O,O,N,O,N,O,N,O,O,N,O,N,O,N,O,O,O,N,O,O,O,O,N,O,O,O,N,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O
      ,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,O,N,O,O,N,O,O,N,N,O,O,N,O,
      N,O,O,N,N,O,N,O,O,N,N,O,O,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,N,O,O,N,O,O,O,O,N,O,N,O,O,N,O,N,O,N,O,O,N,O,N,O,N,O,O,N,O,N,O,N,O,O,N,O
      ,O,N,O,N,O,O,N,O,O,N,N,O,O,O,N,O,O,O,O,N,O,O,N,N,O,O,N,N,O,O,
      N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,O,N,O,O,N,O,N,O,O,N,N,O,O,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,O,O,N,O),
      (N,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,N,N,O,O,O,N,O,O,O,N,O,O,O,O,N,O,N,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,O,N,O,N,O,O,N,O,O,O,O,O,O,N,
      N,N,N,N,N,O,O,O,O,N,N,O,O,O,N,O,O,N,O,O,N,O,O,O,N,O,O,O,O,N,O,
      O,O,O,N,O,N,N,N,N,N,O,N,O,O,N,O,O,N,O,N,O,N,O,N,N,N,N,N,N,N,O,O,O,N,N,O,O,O,O,N,O,O,O,N,N,O,O,O,N,O,O,O,N,O,O,O,N,N,O,O,O,N,N,N,O,O,O,N,N,O
      ,N,O,O,N,O,O,O,N,O,O,O,O,O,N,N,O,O,N,N,N,O,O,O,N,N,O,O,O,O,N,
      O,O,O,N,N,O,N,O,O,O,O,O,O,N,O,O,N,O,O,N,O,O,O,N,O,N,O,N,O,O,O,N,O,N,O,O,O,N,O,N,O,O,O,N,O,O,N,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,N,N
      ,N,N,O,O,N,N,O,O,O,N,O,O,N,N,N,N,N,O,N,O,O,N,O,O,N,N,O,O,N,O,
      N,O,O,N,N,N,O,O,O,N,N,O,O,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,O,O,N,N,O,O,N,O,N,O,O,N,O,N,O,N,O,O,N,O,N,O,N,O,O,O,N,O,O,N,O,O,N,O
      ,N,O,O,O,N,O,N,O,N,O,O,N,N,N,O,O,O,O,O,N,O,O,N,N,O,O,N,N,O,O,
      N,N,N,N,N,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,N,O,O,N,O,N,O,O,N,N,O,O,N,N,N,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,O,O,N,O),
      (O,O,O,O,O,O,O,O,O,O,O,N,O,N,O,O,N,N,O,O,N,O,N,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,O,N,O,N,O,N,O,O,O,N,O,O,O,N,
      O,O,O,N,O,N,O,O,O,N,N,O,O,O,N,O,O,N,O,O,N,O,O,O,N,O,O,O,N,O,O,
      O,O,O,O,N,O,O,O,O,O,N,O,O,O,O,O,O,N,O,O,N,N,N,O,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,N,O,N,O,O,O,N,O,O,O,N,O,O,O,N,N,O,O,O,N,N,N,O,O,O,N,N,O
      ,O,N,O,N,O,O,O,N,O,O,O,O,O,N,N,O,O,N,N,N,O,O,O,N,N,O,O,O,O,N,
      O,N,O,N,N,O,O,N,O,N,O,O,O,N,O,O,N,O,O,N,O,O,O,N,O,O,N,O,O,O,O,N,O,N,O,O,N,O,O,O,N,O,O,N,O,O,N,O,O,O,N,O,O,O,O,N,O,N,O,O,O,O,O,O,O,O,O,N,O,O
      ,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,O,O,N,O,O,N,O,O,N,N,O,O,N,O,
      N,O,O,N,N,O,N,O,O,N,N,O,O,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,O,O,O,O,N,O,N,O,N,O,O,N,O,O,N,O,O,O,O,N,O,N,O,O,O,N,O,N,O,N,O,O,N,N
      ,O,O,O,O,N,O,N,O,N,O,O,O,O,O,N,O,O,O,O,N,O,O,N,N,O,O,N,N,O,O,
      N,O,O,O,N,O,O,N,N,O,O,O,N,O,O,O,N,O,O,O,N,O,O,O,O,N,O,O,N,O,N,O,O,N,N,O,O,N,O,O,O,N,O,O,N,N,O,O,N,N,O,O,N,N,O,O,O,O,N,O),
      (N,O,O,O,O,O,O,O,O,O,N,O,O,O,N,N,O,O,N,N,O,O,O,N,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,N,N,O,O,O,O,N,N,N,O,O,N,N,N,N,N,N,O,N,N,N,O,
      O,O,O,N,O,O,N,N,N,O,O,N,N,N,O,O,O,N,O,O,O,N,N,N,O,O,N,N,O,O,N,
      O,N,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N,O,O,O,O,O,N,O,O,O,N,N,N,N,N,O,O,N,N,N,O,N,N,N,O,O,N,N,N,N,N,O,O,O,O,N,N,N,O,N,O,O,O,N,N,O,N,N,N,O,N,O
      ,O,O,N,N,N,N,N,N,O,O,O,O,O,N,N,O,O,O,N,O,N,N,N,O,N,O,O,O,O,O,
      N,N,N,O,N,O,O,O,N,O,N,N,N,O,O,O,N,O,O,O,N,N,N,O,O,O,N,O,O,O,O,N,O,N,O,O,N,O,O,O,N,O,O,N,O,O,N,N,N,N,N,O,O,O,O,N,O,N,O,O,O,N,N,N,N,N,N,O,N,N
      ,N,N,N,N,O,O,N,N,O,O,N,N,N,O,N,N,O,O,N,O,O,O,N,N,N,N,O,O,N,O,
      N,O,O,N,N,O,O,N,O,N,N,O,O,N,O,O,N,N,O,O,N,O,N,N,O,N,N,N,O,O,N,N,N,N,O,O,O,N,N,N,O,O,O,N,O,N,N,N,O,O,N,O,O,O,O,N,O,N,O,O,N,O,O,O,N,O,N,N,N,N
      ,N,N,N,O,N,O,N,O,N,O,N,O,O,O,N,O,O,O,O,O,N,N,N,O,N,N,N,O,N,N,
      N,N,N,O,O,N,N,O,O,N,N,O,O,N,N,N,O,N,N,O,O,N,N,N,O,N,O,O,N,O,O,N,N,O,O,N,N,N,N,N,O,O,N,N,N,O,N,N,N,O,N,N,N,N,N,N,N,N,N,O),
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,
      O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O
      ,O,O,O,O,O,N,N,N,O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,O,O,O,
      O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O)
      ),
      LOC_TABLE	=> (
        0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
        0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
        0,     0,     1,     4,     9,     9,    17,    24,    25,    28,    31,    36,    41,    43,    47,    48,
       52,    57,    59,    64,    69,    74,    79,    84,    89,    94,    99,   100,   102,   105,   110,   113,
      117,   124,   129,   134,   139,   144,   148,   152,   157,   162,   163,   168,   173,   177,   184,   189,
      194,   199,   204,   209,   214,   219,   224,   229,   236,   241,   246,   250,   252,   256,   258,   261,
      267,   267,   271,   275,   279,   283,   287,   291,   295,   299,   301,   304,   308,   310,   317,   321,
      325,   329,   333,   337,   341,   344,   348,   353,   360,   365,   369,   373,   376,   377,   380,   380,
      380,   380,   380,   380,   380,   380,   380,   380,   380,   380,   380,   380,   380,   380,   380,   380,
      380,   380,   380,   380,   380,   380,   380,   380,   380,   380,   380,   380,   380,   380,   380,   380,
      380,   380,   380,   380,   380,   380,   380,   380,   385,   385,   385,   385,   385,   385,   385,   385,
      385,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,
      389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,
      389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,   389,
      389,   393,   393,   397,   397,   397,   397,   404,   408,   412,   416,   420,   424,   424,   424,   427,
      430,   430,   430,   430,   430,   434,   441,   441,   441,   441,   445,   445,   449,   453
      ),
      OW_TABLE	=> (
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      (  6,  6),(  1,  3),(  1,  5),(  1,  7),( -1, -1),(  0,  9),(  0,  8),(  1,  3),(  0,  4),(  0,  4),(  1,  7),(  0,  6),(  1,  4),(  0,  5),(  1,  3),(  1,  6),
      (  0,  6),(  1,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  2,  4),(  1,  4),(  1,  5),(  0,  6),(  1,  5),(  1,  6),
      (  0,  8),(  1,  7),(  0,  6),(  0,  6),(  0,  6),(  0,  5),(  0,  5),(  0,  6),(  0,  6),(  1,  3),(  0,  6),(  0,  6),(  0,  5),(  0,  8),(  0,  6),(  0,  6),
      (  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  8),(  0,  6),(  0,  6),(  0,  5),(  1,  4),(  1,  6),(  1,  4),(  0,  4),(  0,  6),
      ( -1, -1),(  0,  5),(  0,  5),(  0,  5),(  0,  5),(  0,  5),(  0,  4),(  0,  5),(  0,  5),(  0,  3),(  0,  4),(  0,  5),(  0,  3),(  0,  8),(  0,  5),(  0,  5),
      (  0,  5),(  0,  5),(  0,  5),(  0,  5),(  0,  4),(  0,  5),(  0,  6),(  0,  8),(  0,  6),(  0,  6),(  0,  5),(  0,  4),(  0,  2),(  0,  4),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  0,  6),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      (  0,  5),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      (  0,  5),( -1, -1),(  0,  5),( -1, -1),( -1, -1),( -1, -1),(  1,  9),(  0,  5),(  0,  5),(  0,  5),(  0,  5),(  0,  5),( -1, -1),( -1, -1),(  0,  4),(  0,  4),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  0,  5),(  0,  8),( -1, -1),( -1, -1),( -1, -1),(  0,  5),( -1, -1),(  0,  5),(  0,  5),(  0,  7)
      )
      ),
      
  T_16	=> ( TFONT_REC_MONACO_9'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      FONT_REC_MONACO_9	=> (
      FIRST_CHAR	=> CHAR'VAL( 0 ),
      LAST_CHAR	=> CHAR'VAL( 253 ),
      COL		=>  478, 
      F_RECT_HEIGHT	=>  11, 
      FNT_TYPE	=> FONTS.LARGEURFIXE,
      WID_MAX	=>  6,
      KERN_MAX	=>  0,
      F_RECT_WIDTH	=>  6,
      ASCENT	=>  9,
      DESCENT	=>  2,
      LEADING	=>  0,
      BIT_IMAGE	=> (
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,N,O,O,O,N,O,N,N,
      O,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,
      O,O),
      (N,N,O,N,O,N,O,N,O,O,N,N,N,N,O,N,N,O,O,N,O,O,N,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,N,N,N,O,O,N,O,N,N,N,O,O,N,N,N,O,O,O,O,N,O,N,N,N,N,N,O
      ,N,N,N,O,N,N,N,N,N,O,N,N,N,O,O,N,N,N,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,N,N,N,O,O,N,N,N,O,N,N,N,N,O,O,N,N,N,O,N,N,N,N,O,N,N,N,N,N,N,N,N,N,N,O,N,N,N,O,N,O,O,O,N,N,O,O,O,O,N,N,O,O,O,N,N,O,O,O,O,N,
      O,O,O,N,N,O,O,O,N,O,N,N,N,O,N,N,N,N,O,O,N,N,N,O,
      N,N,N,N,O,O,N,N,N,O,N,N,N,N,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,N,N,N,N,N,N,N,O,O,O,N,N,O,N,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,
      O,O,O,O,O,N,O,O,O,O,O,O,O,N,N,O,O,O,O,O,N,O,O,O,
      O,N,O,O,N,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,N,O,N,O,N,O,O,N,N,O,N,O,N,O,O,N,N,O,O,
      N,O,O,O,N,O,O,N,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,N,O,O,O,N,O,N,O,O,N,O,N,O,N,O,N,N,O,N,O,N,O,N,O,O,O,O,O,O,O,O,N,O,O,O,N,O,N,O,O,N,O,N,O,O,N,N,N,N,O),
      (N,N,O,N,N,N,N,N,N,N,O,N,O,N,N,O,O,N,O,N,O,N,O,O,N,O,N,O,N,O,N,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O,N,N,N,N,O,O,O,N,N,O,O,O,N,O,O,N,N,O,N,O,O,O,O,N
      ,O,O,O,O,O,O,O,O,N,N,O,O,O,N,N,O,O,O,N,O,O,O,O,O,
      N,O,O,O,O,O,N,O,O,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,N,O,O,O,O,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,N,N,O,O,N,O,N,O,O,O,O,N,
      N,O,N,N,N,N,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,
      N,O,O,O,N,N,O,O,O,N,O,O,N,O,O,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,O,N,O,N,O,N,O,O,O,N,O,O,O,O,N,N,O,N,O,O,O,O,N,N,O,N,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,
      O,O,O,O,O,N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,N,O,O,O,
      O,O,O,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,N,O,N,O,N,O,N,O,N,N,O,N,O,N,O,O,N,O,O,
      N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O),
      (N,O,O,O,O,N,O,N,O,N,O,N,N,O,N,O,N,O,O,O,N,O,O,O,O,N,O,N,N,N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,N,O,N,O,O,O,N,O,N,O,O,O,O,N,O,O,O,O,N,O,N,O,N,O,N,N,N,N,O,N
      ,N,N,N,O,O,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,N,O,N,
      O,N,N,N,N,N,O,N,O,O,O,O,O,N,N,N,N,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,N,O,O,O,N,N,O,O,O,O,N,O,O,O,O,N,O,O,O,O,N,O,O,O,N,N,O,O,O,O,N,N,O,N,O,O,N,O,O,O,O,N,
      O,N,O,N,N,O,N,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,
      N,O,O,O,N,N,O,O,O,O,O,O,N,O,O,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,O,O,N,O,O,N,O,O,O,N,O,O,O,N,O,N,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,O,O,N,N,N,
      O,O,N,N,N,N,O,N,N,N,O,N,N,N,O,O,N,N,N,N,N,N,N,N,
      O,N,O,O,N,N,O,O,N,O,N,N,N,N,N,O,N,O,N,N,O,O,N,N,N,O,N,N,N,N,O,O,N,N,N,N,N,O,N,N,O,O,N,N,N,N,N,N,N,O,N,O,O,O,N,N,O,O,O,N,N,O,N,O,N,N,O,O,O,N,N,O,O,O,N,N,
      N,N,N,N,O,N,O,N,O,N,O,O,O,O,O,O,N,O,O,N,O,O,N,N,
      O,O,N,N,N,N,O,N,N,N,N,O,N,N,N,O,O,N,N,N,O,O,N,N,N,O,O,N,N,N,O,O,N,N,N,O,O,N,N,N,O,O,N,O,O,N,O,O,N,N,N,O,O,N,O,N,O,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,O,N,O,O,N,O),
      (N,O,O,O,N,N,N,N,N,O,N,O,N,O,O,N,O,O,O,O,N,O,O,O,O,N,N,O,N,O,N,N,N,N,N,N,O,O,N,N,N,N,N,O,O,O,N,O,N,O,O,O,N,O,N,O,O,O,N,O,O,O,N,N,O,N,O,O,N,O,O,O,O,O,N,N
      ,O,O,O,N,O,O,O,N,O,O,N,N,N,O,N,O,O,O,N,O,O,O,N,O,
      O,O,O,O,O,O,O,O,N,O,O,O,N,O,N,O,N,O,N,N,N,N,N,N,N,N,N,N,O,N,O,O,O,O,N,O,O,O,N,N,N,N,N,O,N,N,N,N,O,N,O,O,N,N,N,N,N,N,N,N,O,O,O,O,N,N,N,O,O,O,N,O,O,O,O,N,
      O,O,O,N,N,O,O,N,N,N,O,O,O,N,N,N,N,N,O,N,O,O,O,N,
      N,N,N,N,O,O,N,N,N,O,O,O,N,O,O,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,O,O,N,O,O,O,N,O,N,O,O,O,N,O,O,N,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,N,N,O,O,O,N,N,O,O,O,
      N,N,O,O,O,N,N,O,O,O,N,O,N,O,O,N,O,O,O,N,N,O,O,O,
      N,N,O,O,N,N,O,N,O,O,N,N,O,N,O,N,N,N,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,N,O,O,N,N,O,O,O,O,O,N,O,O,N,O,O,O,N,N,O,O,O,N,N,O,N,O,N,O,N,O,N,O,N,O,O,O,N,O,
      O,O,N,O,N,O,O,N,O,O,N,O,O,O,O,O,O,N,O,O,N,O,O,O,
      O,N,O,O,O,N,N,O,O,O,N,N,O,N,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,O,N,O,O,N,O,N,O,O,O,N,N,O,N,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,O,N,O,O,N,O),
      (N,O,O,O,O,N,O,N,O,O,N,N,O,N,N,O,N,O,N,O,N,O,O,O,O,N,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,O,N,O,N,O,O,N,O,O,O,O,O,O,N,N,N,N,N,N,O,O,O,O,N,N
      ,O,O,O,N,O,O,N,O,O,N,O,O,O,N,O,N,N,N,N,O,O,O,O,N,
      O,N,N,N,N,N,O,N,O,O,O,N,O,O,N,N,N,N,O,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,N,O,O,O,N,N,O,O,O,O,N,O,O,O,O,N,O,O,O,N,N,O,O,O,N,N,N,O,O,O,N,N,O,N,O,O,N,O,O,O,O,N,
      O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,N,O,O,O,N,
      N,O,O,O,N,O,O,O,O,N,O,O,N,O,O,N,O,O,O,N,N,O,O,O,N,N,O,N,O,N,O,O,N,O,O,O,O,N,O,O,O,N,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,N,N,O,O,O,N,N,O,O,O,
      O,N,O,O,O,N,N,N,N,N,N,O,N,O,O,N,O,O,O,N,N,O,O,O,
      N,N,O,O,N,N,N,N,O,O,N,N,O,N,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,O,N,N,N,O,O,N,O,O,N,O,O,O,N,N,O,O,O,N,N,O,N,O,N,O,O,N,O,O,N,O,O,O,N,O,
      O,N,O,O,O,N,O,N,O,N,O,O,O,O,O,O,O,O,N,O,N,O,O,O,
      O,N,O,O,O,N,N,O,O,O,N,N,O,N,N,N,N,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,N,O,O,N,O,N,O,O,O,N,N,O,N,N,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,O,N,O,O,N,O),
      (O,O,O,O,O,O,O,O,O,N,O,N,O,N,N,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,N,O,O,N,O,O,O,N,O,N,O,N,O,O,O,N,O,O,O,N,O,O,O,N,O,N,O,O,O,N,N
      ,O,O,O,N,O,O,N,O,O,N,O,O,O,N,O,O,O,O,N,O,O,O,O,O,
      N,O,O,O,O,O,N,O,O,O,O,O,O,O,N,O,O,O,O,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,N,O,O,O,O,N,O,O,O,N,N,O,O,O,N,N,N,O,O,O,N,N,O,O,N,O,N,O,O,O,O,N,
      O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,N,O,O,O,N,
      N,O,O,O,N,N,O,O,O,N,O,O,N,O,O,N,O,O,O,N,O,N,O,N,O,N,N,O,N,N,O,N,O,N,O,O,O,N,O,O,N,O,O,O,O,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,N,N,N,O,O,O,N,N,O,O,O,
      O,N,O,O,O,N,N,O,O,O,O,O,N,O,O,N,O,O,O,N,N,O,O,O,
      N,N,O,O,N,N,O,O,N,O,N,N,O,N,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,N,N,O,O,O,O,O,O,O,O,N,O,N,O,O,N,O,O,N,N,O,N,O,N,O,N,O,N,O,N,O,N,O,N,O,N,O,O,O,N,O,
      N,O,O,O,O,N,O,N,O,N,O,O,O,O,O,O,N,O,O,N,O,O,O,O,
      O,N,O,O,N,N,N,O,O,N,N,N,O,N,O,O,N,O,O,O,O,N,O,O,O,O,N,O,O,O,O,N,O,O,O,O,N,O,O,O,O,O,N,O,O,N,O,N,O,O,O,N,N,O,N,O,O,N,O,O,N,N,N,O,O,N,N,N,O,O,N,N,O,N,O,O,N,O),
      (N,O,O,O,O,O,O,O,O,N,O,O,N,O,O,N,N,O,N,O,O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,N,N,O,O,O,O,N,N,N,O,O,N,N,N,N,N,N,O,N,N,N,O,O,O,O,N,O,O,N,N,N,O,O
      ,N,N,N,O,O,O,N,O,O,O,N,N,N,O,O,N,N,N,O,N,O,N,O,O,
      O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,N,N,N,O,N,O,O,O,N,N,N,N,N,O,O,N,N,N,O,N,N,N,N,O,N,N,N,N,N,N,O,O,O,O,O,N,N,N,O,N,O,O,O,N,N,O,N,N,N,O,N,O,O,O,N,N,N,N,N,N,N,
      O,O,O,N,N,O,O,O,N,O,N,N,N,O,N,O,O,O,O,O,N,N,N,O,
      N,O,O,O,N,O,N,N,N,O,O,O,N,O,O,O,N,N,N,O,O,O,N,O,O,N,O,O,O,N,N,O,O,O,N,O,O,N,O,O,N,N,N,N,N,N,N,O,O,O,N,N,N,O,O,O,N,N,N,N,N,N,O,N,N,O,N,N,N,N,N,O,O,N,N,N,
      N,O,N,N,N,N,O,N,N,N,N,O,N,O,O,O,N,N,N,N,N,O,O,O,
      N,N,O,O,N,N,O,O,O,N,N,N,O,N,O,N,N,O,O,O,N,O,N,N,N,O,N,N,N,N,O,O,N,N,N,N,N,O,O,O,O,N,N,N,N,O,O,O,N,N,O,N,N,O,N,O,O,N,O,O,O,N,O,N,O,N,O,O,O,N,O,N,N,N,N,N,
      N,N,N,N,O,N,O,N,O,N,O,O,O,O,O,O,N,O,O,O,N,O,O,O,
      O,O,N,N,O,N,O,N,N,O,N,O,N,N,N,N,O,N,N,N,N,O,N,N,N,N,O,N,N,N,N,O,N,N,N,N,O,N,N,N,N,O,N,O,O,N,O,O,N,N,N,O,O,N,O,N,N,O,N,N,O,N,O,N,N,O,N,O,N,N,O,N,O,N,N,N,N,O),
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,
      O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,
      O,O,O,O,O,O,N,N,N,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O),
      (O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
      ,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,O,O,O,
      O,O,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,N,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,
      O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O)
      ),
      LOC_TABLE	=> (
        0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
        0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
        0,     0,     1,     4,     9,     9,    14,    19,    20,    23,    26,    31,    36,    38,    43,    44,
       48,    53,    55,    60,    65,    70,    75,    80,    85,    90,    95,    96,    98,   101,   106,   109,
      114,   119,   124,   129,   134,   139,   144,   149,   154,   159,   160,   165,   170,   175,   180,   185,
      190,   195,   200,   205,   210,   215,   220,   225,   230,   235,   240,   245,   247,   251,   253,   256,
      262,   262,   267,   272,   277,   282,   287,   291,   296,   301,   302,   305,   310,   311,   316,   321,
      326,   331,   336,   341,   346,   350,   355,   360,   365,   370,   375,   380,   383,   384,   387,   392,
      392,   392,   392,   392,   392,   392,   392,   392,   392,   392,   392,   392,   392,   392,   392,   392,
      392,   392,   392,   392,   392,   392,   392,   392,   392,   392,   392,   392,   392,   392,   392,   392,
      392,   392,   392,   392,   392,   392,   392,   392,   397,   397,   397,   397,   397,   397,   397,   397,
      397,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,
      401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,
      401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,   401,
      401,   406,   406,   411,   411,   411,   411,   416,   421,   426,   431,   436,   441,   441,   441,   444,
      447,   447,   447,   447,   447,   452,   457,   457,   457,   457,   462,   462,   467,   473
      ),
      OW_TABLE	=> (
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      (  6,  6),(  2,  6),(  1,  6),(  0,  6),( -1, -1),(  0,  6),(  0,  6),(  2,  6),(  1,  6),(  2,  6),(  0,  6),(  0,  6),(  1,  6),(  0,  6),(  2,  6),(  1,  6),
      (  0,  6),(  2,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  2,  6),(  1,  6),(  1,  6),(  0,  6),(  1,  6),(  0,  6),
      (  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  2,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),
      (  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  2,  6),(  1,  6),(  2,  6),(  1,  6),(  0,  6),
      ( -1, -1),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  1,  6),(  0,  6),(  0,  6),(  2,  6),(  0,  6),(  0,  6),(  2,  6),(  0,  6),(  0,  6),(  0,  6),
      (  0,  6),(  0,  6),(  0,  6),(  0,  6),(  1,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  2,  6),(  2,  6),(  1,  6),(  0,  6),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  0,  6),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      (  1,  6),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),( -1, -1),
      (  0,  6),( -1, -1),(  0,  6),( -1, -1),( -1, -1),( -1, -1),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),(  0,  6),( -1, -1),( -1, -1),(  1,  6),(  1,  6),
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  0,  6),(  0,  6),( -1, -1),( -1, -1),( -1, -1),(  0,  6),( -1, -1),(  0,  6),(  0,  6),(  1,  6)
      )
      ),
  T_17	=> ( TDRVR'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      DRVR_MOUSE	=> (
            	PREMIER => 1, DERNIER => 1,
      	E =>	(
      		DO_OPEN	=> MOUSE_DRVR.MOUSE_OPEN'ADDRESS,
      		DO_CLOSE	=> MOUSE_DRVR.MOUSE_CLOSE'ADDRESS,
      		DO_READ	=> NULL_ADDRESS,
      		DO_WRITE	=> NULL_ADDRESS,
      		DO_CONTROL	=> NULL_ADDRESS,
      		DO_STATUS	=> MOUSE_DRVR.MOUSE_STATUS'ADDRESS,
		CAN	=> DEVICES.DRVR_CAPS'( DEVICES.STATE => TRUE, others => FALSE ),	--| LOT 6S
      		NAME	=> ( CHAR'VAL(6) & "#MOUSE                         " )
      	),
      	NEXT =>	null,
      	T =>	(others => 0)
      	),
  T_18	=> ( TDRVR'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      DRVR_KEYBOARD	=> (
            	PREMIER => 1, DERNIER => 1,
      	E =>	(
      		DO_OPEN	=> KEYBOARD_DRVR.KEYBOARD_OPEN'ADDRESS,
      		DO_CLOSE	=> KEYBOARD_DRVR.KEYBOARD_CLOSE'ADDRESS,
      		DO_READ	=> NULL_ADDRESS,
      		DO_WRITE	=> NULL_ADDRESS,
      		DO_CONTROL	=> NULL_ADDRESS,
      		DO_STATUS	=> KEYBOARD_DRVR.KEYBOARD_STATUS'ADDRESS,
		CAN	=> DEVICES.DRVR_CAPS'( DEVICES.STATE => TRUE, others => FALSE ),	--| LOT 6S
      		NAME	=> ( CHAR'VAL(6) & "#KEYBOARD                      " )
      	),
      	NEXT =>	null,
      	T =>	(others => 0)
      	),
  T_19	=> ( TDRVR'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      DRVR_DISK	=> (
            	PREMIER => 1, DERNIER => 1,
      	E =>	(
      		DO_OPEN	=> FLOPPY_DRVR.FLOPPY_OPEN'ADDRESS,
      		DO_CLOSE	=> FLOPPY_DRVR.FLOPPY_CLOSE'ADDRESS,
      		DO_READ	=> FLOPPY_DRVR.FLOPPY_READ'ADDRESS,
      		DO_WRITE	=> FLOPPY_DRVR.FLOPPY_WRITE'ADDRESS,
      		DO_CONTROL	=> FLOPPY_DRVR.FLOPPY_CONTROL'ADDRESS,
      		DO_STATUS	=> FLOPPY_DRVR.FLOPPY_STATUS'ADDRESS,
		CAN	=> DEVICES.DRVR_CAPS'( DEVICES.READ .. DEVICES.STATE => TRUE, others => FALSE ),	--| LOT 6S
      		NAME	=> ( CHAR'VAL(5) & "#DISK                          " )
      	),
      	NEXT =>	null,
      	T =>	(others => 0)
      	),
      
  T_20	=> ( TDLOG_ST_OK'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      DLG_ST_OK => (									--| ALRT SIMPLE STAT_TEXT + OK
      	PREMIER => 1,
      	DERNIER => 2,
               	E => (
               		TITLE_IDX	=> -1,							--| INDIQUE UNE ALERTE (LES STAGES SONT PRIS EN COMPTE)
               		STRS_ID	=> -1,							--| LA STR# CONTENANT LES CHAINES STANDARD
               		BOUNDS	=> ( (H=> 325, V=> 200) , (H=> 699, V=> 308) ),	--| LOT 5E : CENTREE, AU TIERS HAUT DE L'ECRAN
               		PROC_ID	=> WINDOWS.ALERT_FRAME,					--| CADRE ALERTE
               		VISIBLE	=> TRUE,							--| VISIBLE
               		GO_AWAY	=> FALSE,							--| PAS DE FERMETURE
      		STAGES	=> (
      			0=> (TRUE, TRUE, 1),							--| LA BOITE DES LA PREMIERE FOIS (AU STADE 0, L'ALERTE NE FAISAIT
												--| QUE BIPER : "CE NOM EST DEJA PRIS" RESTAIT MUET)
      			1=> (TRUE, TRUE, 1),
      			2=> (TRUE, TRUE, 1),
      			3=> (TRUE, TRUE, 1)
      		),
      		REF_CON	=> null
               	),
               	NEXT => null,
               	T => (
               	   1=> (
               		KIND	=> BUTTON,
               		ENABLED	=> TRUE,
               		ID	=> 1,							--| INDICE DANS LA STR# -1 CHAINE "OK"
               		BOUNDS	=> ( (H=> 20, V=> 78) , (H=> 64,V=> 98) )
               		),
               	   2=> (
               		KIND	=> STATIC_TEXT,
               		ENABLED	=> TRUE,
               		ID	=> 2,							--| INDICE DANS LA STR# -2 CHAINE "^0"
               		BOUNDS	=> ( (H=> 62, V=> 10) , (H=> 375, V=> 70) )
               		)
               	)
      ),
      	
  T_21	=> ( TDLOG_ST_OK_CANCEL'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      DLG_ST_OK_CANCEL => (									--| DLOG SIMPLE STAT_TEXT + OK + CANCEL
      	PREMIER => 1,
      	DERNIER => 3,
               	E => (
               		TITLE_IDX	=> 0,							--| INDIQUE UN DIALOGUE MODAL SANS TITRE
               		STRS_ID	=> -1,							--| LA STR# CONTENANT LES CHAINES STANDARD
               		BOUNDS	=> ( (H=> 325, V=> 200) , (H=> 699, V=> 308) ),	--| LOT 5E : CENTREE, AU TIERS HAUT DE L'ECRAN
               		PROC_ID	=> WINDOWS.ALERT_FRAME,					--| CADRE ALERTE
               		VISIBLE	=> TRUE,							--| VISIBLE
               		GO_AWAY	=> FALSE,							--| PAS DE FERMETURE
      		STAGES	=> (
      			0=> (FALSE, FALSE, 0),
      			1=> (FALSE, FALSE, 0),
      			2=> (FALSE, FALSE, 0),
      			3=> (FALSE, FALSE, 0)
      		),
      		REF_CON	=> null
               	),
               	NEXT => null,
               	T => (
               	   1=> (
               		KIND	=> BUTTON,
               		ENABLED	=> TRUE,
               		ID	=> 1,							--| INDICE DANS LA STR# -1 CHAINE "OK"
               		BOUNDS	=> ( (H=> 20, V=> 78) , (H=> 84,V=> 98) )
               		),
               	   2=> (
               		KIND	=> BUTTON,
               		ENABLED	=> TRUE,
               		ID	=> 3,							--| INDICE DANS LA STR# -1 CHAINE "ANNULER"
               		BOUNDS	=> ( (H=> 114, V=> 78) , (H=> 178,V=> 98) )
               		),
               	   3=> (
               		KIND	=> STATIC_TEXT,
               		ENABLED	=> TRUE,
               		ID	=> 2,							--| INDICE DANS LA STR# -1 CHAINE "^0"
               		BOUNDS	=> ( (H=> 62, V=> 10) , (H=> 375, V=> 70) )
               		)
               	)
      ),
      
  T_22	=> ( TDLOG_ST_ED_IC_OK'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      DLG_ST_ED_IC_OK => (									--| DLOG SIMPLE ICONE + STAT_TEXT + EDIT_TEXT + OK
      	PREMIER => 1,
      	DERNIER => 4,
               	E => (
               		TITLE_IDX	=> 0,							--| INDIQUE UN DIALOGUE MODAL SANS TITRE
               		STRS_ID	=> -1,							--| LA STR# CONTENANT LES CHAINES STANDARD
               		BOUNDS	=> ( (H=> 325, V=> 200) , (H=> 699, V=> 308) ),	--| LOT 5E : CENTREE, AU TIERS HAUT DE L'ECRAN
               		PROC_ID	=> WINDOWS.ALERT_FRAME,					--| CADRE ALERTE
               		VISIBLE	=> TRUE,							--| VISIBLE
               		GO_AWAY	=> FALSE,							--| PAS DE FERMETURE
      		STAGES	=> (
      			0=> (FALSE, FALSE, 0),
      			1=> (FALSE, FALSE, 0),
      			2=> (FALSE, FALSE, 0),
      			3=> (FALSE, FALSE, 0)
      		),
      		REF_CON	=> null
               	),
               	NEXT => null,
               	T => (
               	   1=> (
               		KIND	=> BUTTON,
               		ENABLED	=> TRUE,
               		ID	=> 1,							--| INDICE DANS LA STR# -1 CHAINE "OK"
               		BOUNDS	=> ( (H=> 20, V=> 78) , (H=> 64,V=> 98) )
               		),
               	   2=> (
               		KIND	=> EDIT_TEXT,
               		ENABLED	=> FALSE,
               		ID	=> 4,							--| INDICE DANS LA STR# -1 CHAINE "SANS TITRE"
               		BOUNDS	=> ( (H=> 62, V=> 50) , (H=> 324,V=> 65) )
               		),
               	   3=> (
               		KIND	=> STATIC_TEXT,
               		ENABLED	=> TRUE,
               		ID	=> 2,							--| INDICE DANS LA STR# -1 CHAINE "^0"
               		BOUNDS	=> ( (H=> 62, V=> 10) , (H=> 354, V=> 30) )
               		),
               	   4=> (
               		KIND	=> ICON_ITEM,
               		ENABLED	=> TRUE,
               		ID	=> TOOL_UTILS.DISK_ICON_ID,	--| 
               		BOUNDS	=> ( (H=> 20, V=> 10) , (H=> 52, V=> 42) )
               		)
               	)
      ),
      
  T_23	=> ( TDLOG_SF_OPEN'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      DLG_SF_OPEN => (									--| DLOG -4 : STANDARD FILE, OUVRIR (LOTS 5D, 5E)
      	PREMIER => 1,
      	DERNIER => 7,
               	E => (
               		TITLE_IDX	=> 0,							--| INDIQUE UN DIALOGUE MODAL SANS TITRE
               		STRS_ID	=> -2,							--| LA STR# CONTENANT LES CHAINES DU STANDARD FILE
               		BOUNDS	=> ( (H=> 277, V=> 150) , (H=> 747, V=> 440) ),
               		PROC_ID	=> WINDOWS.ALERT_FRAME,					--| CADRE ALERTE
               		VISIBLE	=> FALSE,							--| MONTRE PAR STANDARD_FILE UNE FOIS PLACE (LOT 5E)
               		GO_AWAY	=> FALSE,							--| PAS DE FERMETURE
      		STAGES	=> (
      			0=> (FALSE, FALSE, 0),
      			1=> (FALSE, FALSE, 0),
      			2=> (FALSE, FALSE, 0),
      			3=> (FALSE, FALSE, 0)
      		),
      		REF_CON	=> null
               	),
               	NEXT => null,
               	T => (
               	   1=> (
               		KIND	=> BUTTON,
               		ENABLED	=> TRUE,
               		ID	=> 1,							--| CHAINE 1 "OUVRIR"
               		BOUNDS	=> ( (H=> 362, V=> 214) , (H=> 454, V=> 234) )
               		),
               	   2=> (
               		KIND	=> BUTTON,
               		ENABLED	=> TRUE,
               		ID	=> 2,							--| CHAINE 2 "ANNULER"
               		BOUNDS	=> ( (H=> 362, V=> 246) , (H=> 454, V=> 266) )
               		),
               	   3=> (
               		KIND	=> USER_ITEM,
               		ENABLED	=> FALSE,
               		ID	=> 0,							--| LE CHEMIN (MENU DE REMONTEE), TRACE PAR STANDARD_FILE
               		BOUNDS	=> ( (H=> 16, V=> 12) , (H=> 340, V=> 32) )
               		),
               	   4=> (
               		KIND	=> USER_ITEM,
               		ENABLED	=> FALSE,
               		ID	=> 0,							--| LES DOSSIERS, 8 LIGNES (BARRE DE DEFILEMENT A DROITE)
               		BOUNDS	=> ( (H=> 16, V=> 44) , (H=> 160, V=> 174) )
               		),
               	   5=> (
               		KIND	=> USER_ITEM,
               		ENABLED	=> FALSE,
               		ID	=> 0,							--| LES FICHIERS, 14 LIGNES (BARRE A DROITE)
               		BOUNDS	=> ( (H=> 190, V=> 44) , (H=> 334, V=> 270) )
               		),
               	   6=> (
               		KIND	=> BUTTON,
               		ENABLED	=> TRUE,
               		ID	=> 3,							--| CHAINE 3 "BUREAU"
               		BOUNDS	=> ( (H=> 362, V=> 44) , (H=> 454, V=> 64) )
               		),
               	   7=> (
               		KIND	=> BUTTON,
               		ENABLED	=> TRUE,
               		ID	=> 7,							--| CHAINE 7 "EJECTER" (LOT 5E)
               		BOUNDS	=> ( (H=> 362, V=> 76) , (H=> 454, V=> 96) )
               		)
               	)
      	),
      
  T_24	=> ( TDLOG_SF_SAVE'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      DLG_SF_SAVE => (									--| DLOG -5 : STANDARD FILE, ENREGISTRER (LOTS 5D, 5E)
      	PREMIER => 1,
      	DERNIER => 9,
               	E => (
               		TITLE_IDX	=> 0,							--| INDIQUE UN DIALOGUE MODAL SANS TITRE
               		STRS_ID	=> -2,							--| LA STR# CONTENANT LES CHAINES DU STANDARD FILE
               		BOUNDS	=> ( (H=> 277, V=> 150) , (H=> 747, V=> 440) ),
               		PROC_ID	=> WINDOWS.ALERT_FRAME,					--| CADRE ALERTE
               		VISIBLE	=> FALSE,							--| MONTRE PAR STANDARD_FILE UNE FOIS PLACE (LOT 5E)
               		GO_AWAY	=> FALSE,							--| PAS DE FERMETURE
      		STAGES	=> (
      			0=> (FALSE, FALSE, 0),
      			1=> (FALSE, FALSE, 0),
      			2=> (FALSE, FALSE, 0),
      			3=> (FALSE, FALSE, 0)
      		),
      		REF_CON	=> null
               	),
               	NEXT => null,
               	T => (
               	   1=> (
               		KIND	=> BUTTON,
               		ENABLED	=> TRUE,
               		ID	=> 4,							--| CHAINE 4 "ENREGISTRER"
               		BOUNDS	=> ( (H=> 362, V=> 214) , (H=> 454, V=> 234) )
               		),
               	   2=> (
               		KIND	=> BUTTON,
               		ENABLED	=> TRUE,
               		ID	=> 2,							--| CHAINE 2 "ANNULER"
               		BOUNDS	=> ( (H=> 362, V=> 246) , (H=> 454, V=> 266) )
               		),
               	   3=> (
               		KIND	=> USER_ITEM,
               		ENABLED	=> FALSE,
               		ID	=> 0,							--| LE CHEMIN (MENU DE REMONTEE), TRACE PAR STANDARD_FILE
               		BOUNDS	=> ( (H=> 16, V=> 12) , (H=> 340, V=> 32) )
               		),
               	   4=> (
               		KIND	=> USER_ITEM,
               		ENABLED	=> FALSE,
               		ID	=> 0,							--| LES DOSSIERS, 8 LIGNES (BARRE DE DEFILEMENT A DROITE)
               		BOUNDS	=> ( (H=> 16, V=> 44) , (H=> 160, V=> 174) )
               		),
               	   5=> (
               		KIND	=> USER_ITEM,
               		ENABLED	=> FALSE,
               		ID	=> 0,							--| LES FICHIERS, 14 LIGNES (BARRE A DROITE)
               		BOUNDS	=> ( (H=> 190, V=> 44) , (H=> 334, V=> 270) )
               		),
               	   6=> (
               		KIND	=> BUTTON,
               		ENABLED	=> TRUE,
               		ID	=> 3,							--| CHAINE 3 "BUREAU"
               		BOUNDS	=> ( (H=> 362, V=> 44) , (H=> 454, V=> 64) )
               		),
               	   7=> (
               		KIND	=> BUTTON,
               		ENABLED	=> TRUE,
               		ID	=> 7,							--| CHAINE 7 "EJECTER" (LOT 5E)
               		BOUNDS	=> ( (H=> 362, V=> 76) , (H=> 454, V=> 96) )
               		),
               	   8=> (
               		KIND	=> STATIC_TEXT,
               		ENABLED	=> FALSE,
               		ID	=> 5,							--| CHAINE 5 "^0" : L'INVITE (PARAM_TEXT)
               		BOUNDS	=> ( (H=> 16, V=> 186) , (H=> 176, V=> 222) )
               		),
               	   9=> (
               		KIND	=> EDIT_TEXT,
               		ENABLED	=> TRUE,
               		ID	=> 6,							--| CHAINE 6 "SANS TITRE", REMPLACEE PAR ORIG_NAME
               		BOUNDS	=> ( (H=> 19, V=> 236) , (H=> 173, V=> 252) )
               		)
               	)
      	),
      
  T_25	=> ( TSTRL_NO_1'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      STRL_NO_1	=> (
      	PREMIER => 1,
      	DERNIER => 37,
      	E => 37,
      	NEXT => null,
      	T => (	CHAR'VAL(2),  'O','K',
      		CHAR'VAL(2),  '^','0',
      		CHAR'VAL(7),  'A','N','N','U','L','E','R',
      		CHAR'VAL(10), 'S','A','N','S',' ','T','I','T','R','E',
       		CHAR'VAL(11), 'I','N','I','T','I','A','L','I','S','E','R'
     		)
      	),	
  T_26	=> ( TSTRL_NO_2'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      STRL_NO_2	=> (
      	PREMIER => 1,
      	DERNIER => 56,
      	E => 56,
      	NEXT => null,
      	T => (	CHAR'VAL(6), 'O', 'u', 'v', 'r', 'i', 'r',
      		CHAR'VAL(7), 'A', 'n', 'n', 'u', 'l', 'e', 'r',
      		CHAR'VAL(6), 'B', 'u', 'r', 'e', 'a', 'u',
      		CHAR'VAL(11), 'E', 'n', 'r', 'e', 'g', 'i', 's', 't', 'r', 'e', 'r',
      		CHAR'VAL(2), '^', '0',
      		CHAR'VAL(10), 'S', 'a', 'n', 's', ' ', 't', 'i', 't', 'r', 'e',
      		CHAR'VAL(7), 'E', 'j', 'e', 'c', 't', 'e', 'r'
      		)
      	),
  T_27	=> ( TOOL_UTILS.ICON'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,			--| LOT 5H : LA CORBEILLE PLEINE (LE COUVERCLE
       ICON_TRASH_FULL	=> (										--| SOULEVE PAR LES PAPIERS)
		D => (
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,N,N,N,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,N,N,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,O,O,O,N,N,N,N,O,O,O,O,O,O,O,N,N,N,N,N,O,O,O,O,O,O,O,O,O),
	(O,O,O,O,O,N,N,O,O,O,O,N,O,O,N,O,N,N,O,O,O,O,O,N,N,O,O,N,N,O,O,O),
	(O,O,O,O,N,O,O,N,N,O,O,O,N,N,O,N,O,O,O,N,N,O,O,O,O,N,N,O,O,N,O,O),
	(O,O,O,N,O,O,O,O,O,N,O,O,N,O,O,O,N,O,N,O,O,N,O,O,N,O,O,N,O,O,N,O),
	(O,O,O,O,N,O,O,N,N,O,O,N,O,O,O,O,O,N,O,O,O,O,N,N,O,O,N,O,O,N,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
	(O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
	(O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
	(O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,O,N,O,O,O,O,O,O,O,O,O,O,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
	(O,O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
	(O,O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
	(O,O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
	(O,O,O,O,O,N,N,N,O,N,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
	(O,O,O,O,O,N,N,N,N,O,O,O,N,O,O,O,N,O,O,O,O,O,O,O,O,O,N,O,O,O,O,O),
	(O,O,O,O,O,O,N,N,N,O,N,O,O,N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O),
	(O,O,O,O,O,O,N,N,N,N,O,O,O,N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O),
	(O,O,O,O,O,O,N,N,N,O,N,O,O,N,O,O,N,O,O,O,O,O,O,O,O,N,O,O,O,O,O,O),
	(O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O),
	(O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O),
	(O,O,O,O,O,O,O,N,N,N,N,O,O,N,O,O,N,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O),
	(O,O,O,O,O,O,O,N,N,O,N,O,O,N,O,O,N,O,O,O,O,O,O,O,N,O,O,O,O,O,O,O),
	(O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O)
	),
		MSK=> (
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O,O),
	(O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O),
	(O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O),
	(O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
	(O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
	(O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
	(O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
	(O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
	(O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O),
	(O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O),
	(O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O),
	(O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O),
	(O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O),
	(O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O),
	(O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O),
	(O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O),
	(O,O,O,O,O,O,O,O,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,N,O,O,O,O,O,O,O,O)
	)
	),
      MAP	=> 0
      );
   
   	
     
   
  use FILES;
   
  SYS_MAP_HDL	: MAPS.HDL	:= null;
  SYS_RES_FILE	: FILES.FILE_TYPE;				--| INITIALISE PAR DEFAUT
  RMAP			: constant LONG	:= 16#524D4150#;						--| MARQUE "RMAP" DU POINTEUR DE CARTE (LOT 4B)
   

                                                  --  INITIALIZATION

--|#####################################################################################################################
--|
--|       LOT 6J : REVUE DE RESOURCES. CE QUI SUIT, JUSQU'A LA TABLE DE LA "ROM", A ETE RECRIT.
--|
--|       LA CARTE (MAPS.OBJET) D'UN FICHIER DE RESSOURCES
--|         - T( 1 .. NT ) : LES TYPES ; T( NT + 1 .. N ) : LES REFERENCES. NT = E.FIRST_RES_REF - 1 (0 SI N = 0, OU
--|           E.FIRST_RES_REF VAUT 2). LES REFERENCES D'UN TYPE SONT CONTIGUES (I_FIRST_REF .. I_LAST_REF), DANS L'ORDRE
--|           DES TYPES ; UN TYPE SANS REFERENCE N'EXISTE QUE DANS LA "ROM".
--|         - LA CARTE EST UN BLOC RELOGEABLE QUI N'EST PAS VERROUILLE : ON NE GARDE NI RENOMMAGE NI REFERENCE A UN DE
--|           SES ELEMENTS A TRAVERS UN APPEL QUI ALLOUE. LES ROUTINES INTERNES RECOIVENT LA CARTE ET UN INDICE.
--|         - LES CARTES D'UN PROGRAMME SONT CHAINEES DE LA PLUS RECENTE (TOP_MAP) A CELLE DE LA "ROM", QUI EST
--|           COMMUNE A TOUS LES PROGRAMMES : SES POIGNEES SONT DANS LA ZONE DU SYSTEME.
--|
--|       LE FICHIER
--|         - OCTET 0 : RES_FILE_HEADER (IDX_DATA = 257 LE RECONNAIT) ; OCTET 257 : LE POINTEUR DE CARTE, TROIS LONG
--|           ("RMAP", L'OCTET DE LA CARTE, SON NOMBRE D'ELEMENTS) ; A PARTIR DE L'OCTET 269 : LES DONNEES, CHACUNE
--|           PRECEDEE DE SA TAILLE (LONG) ; PUIS LA CARTE, IMAGE DU BLOC SANS SES ADRESSES ; PUIS LE BLOC DES NOMS, QUI
--|           FINIT LE FICHIER. UN FICHIER SANS POINTEUR (CEUX D'AVANT CE LOT, QUAND ILS ETAIENT NEUFS) EST VIDE.
--|         - UNE DONNEE NOUVELLE, OU QUI A GRANDI, EST ECRITE A LA FIN DU FICHIER, APRES LES NOMS : LE FICHIER RESTE
--|           LISIBLE AVEC SON ANCIENNE CARTE TANT QUE UPDATE_RES_FILE N'A PAS ABOUTI. UPDATE_RES_FILE RESERVE D'ABORD
--|           LA PLACE QUI MANQUE (LE SEUL MOMENT OU LE VOLUME PEUT ETRE PLEIN), PUIS TASSE LES DONNEES VERS LE BAS,
--|           ECRIT LA CARTE A LEUR SUITE, LES NOMS, LE POINTEUR, ET COUPE LE FICHIER : APRES ELLE, PLUS DE TROU.
--|
--|       LES NOMS (COMME DANS LA VERSION PASCAL DE 2009, Resources_Corps.p)
--|         - LE BLOC DES NOMS (E.NAMES, E.NAMES_SIZE OCTETS ; NULL S'IL EST VIDE) EST UNE SUITE DE CHAINES DE STYLE
--|           PASCAL : UN OCTET DE LONGUEUR, PUIS LES CARACTERES. C'EST UNE POIGNEE A PART, ATTACHEE A LA CARTE (LA
--|           CARTE EST UNE TABLE D'ELEMENTS, ELLE NE PEUT PAS PORTER D'OCTETS LIBRES A SA SUITE).
--|         - T( R ).OFS_IN_NAME EST LE RANG DANS CE BLOC DE L'OCTET DE LONGUEUR DU NOM DE LA REFERENCE R (A PARTIR DE
--|           0), OU -1 SI ELLE N'A PAS DE NOM. CHAQUE NOM DU BLOC APPARTIENT A UNE REFERENCE ET UNE SEULE : UN NOM
--|           RETIRE EST OTE DU BLOC, ET LES DECALAGES DES NOMS QUI LE SUIVAIENT SONT CORRIGES.
--|         - UN NOM EST RANGE SANS SES BLANCS DE FIN, 255 CARACTERES AU PLUS (CONSTRAINT_ERROR AU-DELA) ; UN NOM VIDE
--|           OU TOUT A BLANC VEUT DIRE "PAS DE NOM". LES NOMS SE COMPARENT SANS LA CASSE, COMME CEUX DES FICHIERS
--|           (LOT 6H) ; DEUX RESSOURCES PEUVENT PORTER LE MEME : LA RECHERCHE REND LA PREMIERE.
--|
--|       LES ERREURS
--|         - CE SONT DES EXCEPTIONS, DECLAREES DANS LA SPECIFICATION : RES_NOT_FOUND (LA POIGNEE DONNEE N'EST PAS UNE
--|           RESSOURCE), RES_F_NOT_FOUND (LE FICHIER DONNE N'EST PAS UN FICHIER DE RESSOURCES OUVERT PAR LE
--|           PROGRAMME), ADD_RES_FAILED, RMV_RES_FAILED, RES_ATTR_ERR (UN ATTRIBUT INTERDIT L'OPERATION). UNE
--|           OPERATION REFUSEE NE CHANGE RIEN.
--|         - SEULES LES RECHERCHES (GET_RESOURCE, GET_IND_RESOURCE, GET_NAMED_RESOURCE) RENDENT NULL POUR UNE
--|           RESSOURCE QUI N'EXISTE PAS : LE SYSTEME S'EN SERT POUR SAVOIR SI ELLE EXISTE.
--|         - LES EXCEPTIONS DE FILES (USE_ERROR POUR UN VOLUME PLEIN) ET STORAGE_ERROR SONT PROPAGEES, L'OPERATION
--|           DEFAITE. UN FICHIER QUI N'A PAS LA FORME D'UN FICHIER DE RESSOURCES : USE_ERROR A L'OUVERTURE.
--|         - UNE RESSOURCE MODIFIEE (CHANGED_RESOURCE) N'EST PLUS PURGEABLE JUSQU'A SON ECRITURE : ELLE NE PEUT PAS
--|           ETRE PERDUE. UNE POIGNEE VIDE N'EST JAMAIS ECRITE.
--|
--|#####################################################################################################################

  function  "="		  ( A, B :MAPS.HDL ) return BOOLEAN renames MAPS."=";

  PREMIERE_DONNEE		  : constant		  := 269;						--| 257 + LE POINTEUR DE CARTE (3 LONG)
  OCTETS_LONG		  : constant		  := LONG'SIZE / SYSTEM.STORAGE_UNIT;
  MAX_FICHIER		  : constant		  := 2**24 - 1;					--| OFS_IN_DATA TIENT SUR 24 BITS
  MAX_NOM			  : constant		  := 255;						--| UN OCTET DE LONGUEUR
  PAS_DE_TYPE		  : constant RES_TYPE	  := ( others => CHAR'VAL( 0 ) );

  procedure OUTPUT_RES_FILE_HEADER is new FILES.OUTPUT ( RES_FILE_HEADER );
  procedure OUTPUT_LONG	     is new FILES.OUTPUT ( LONG );
  procedure INPUT_RES_FILE_HEADER  is new FILES.INPUT  ( RES_FILE_HEADER );
  procedure INPUT_LONG	     is new FILES.INPUT  ( LONG );

--______________________________________________________________________________________________________________________
          function		INIT_RESOURCES		return SHORT is
begin
  return 0;
end;
--|#####################################################################################################################
                                        --        OUTILS INTERNES
--______________________________________________________________________________________________________________________
          function		NB_ELTS		( HMAP :MAPS.HDL ) return SHORT is				--| ELEMENTS DE LA CARTE (TYPES ET REFERENCES)
begin
  return SHORT( MAPS.GET_HANDLE_SIZE( HMAP ) );
end	NB_ELTS;
--______________________________________________________________________________________________________________________
          function		NB_TYPES		( HMAP :MAPS.HDL ) return SHORT is				--| TYPES DE LA CARTE : T( 1 .. NB_TYPES )
begin
  if MAPS.GET_HANDLE_SIZE( HMAP ) = 0 then
    return 0;
  end if;
  return HMAP.all.all.E.FIRST_RES_REF - 1;
end	NB_TYPES;
--______________________________________________________________________________________________________________________
          function		EST_ROM		( HMAP :MAPS.HDL ) return BOOLEAN is
begin
  return HMAP.all.all.E.RF_ATTRS( ROM_FILE );
end	EST_ROM;
--______________________________________________________________________________________________________________________
          procedure		CHANGEMENT	is							--| LOT 6L : LES RESSOURCES QU'UN PROGRAMME
begin												--| VOIT VONT PEUT-ETRE CHANGER (FONTS GARDE
  if GLOBALES.VERSION_RESSOURCES = NATURAL'LAST then							--| SON CACHE TANT QUE LE COMPTE NE BOUGE PAS)
    GLOBALES.VERSION_RESSOURCES := 0;
  else
    GLOBALES.VERSION_RESSOURCES := GLOBALES.VERSION_RESSOURCES + 1;
  end if;
end	CHANGEMENT;
--______________________________________________________________________________________________________________________
          function		OCTETS_CARTE	( N :SHORT ) return NATURAL is				--| TAILLE DANS LE FICHIER D'UNE CARTE DE N ELEMENTS
  subtype VIDE		  is MAPS.OBJET( 2, 1 );
  subtype UNITE		  is MAPS.OBJET( 1, 1 );
begin
  return ( VIDE'SIZE + NATURAL( N ) * ( UNITE'SIZE - VIDE'SIZE ) ) / SYSTEM.STORAGE_UNIT;
end	OCTETS_CARTE;
--______________________________________________________________________________________________________________________
          function		IDX_OF_RES_TYPE	( HMAP :MAPS.HDL; THE_TYPE :RES_TYPE ) return SHORT is		--| L'INDICE DU TYPE DANS LA CARTE, OU 0
begin
  for I in SHORT range 1 .. NB_TYPES( HMAP ) loop
    if HMAP.all.all.T( I ).R_TYP = THE_TYPE then
      return I;
    end if;
  end loop;
  return 0;
end	IDX_OF_RES_TYPE;
--______________________________________________________________________________________________________________________
          function		TYPE_DE		( HMAP :MAPS.HDL; R :SHORT ) return SHORT is			--| L'INDICE DU TYPE DE LA REFERENCE R, OU 0
begin
  for I in SHORT range 1 .. NB_TYPES( HMAP ) loop
    if R >= HMAP.all.all.T( I ).I_FIRST_REF and R <= HMAP.all.all.T( I ).I_LAST_REF then
      return I;
    end if;
  end loop;
  return 0;
end	TYPE_DE;
--______________________________________________________________________________________________________________________
          procedure		CHERCHE_REF	( THE_RESOURCE :HDL; THE_MAP :out MAPS.HDL; R_INDEX :out SHORT ) is	--| LA CARTE ET LA REFERENCE D'UNE POIGNEE DE RESSOURCE,
												--| DANS TOUTES LES CARTES DU PROGRAMME ; NULL ET 0 SI
  HMAP			  : MAPS.HDL		  := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;	--| CE N'EN EST PAS UNE (ON TROUVAIT, POUR UNE POIGNEE
begin												--| NULLE, LA PREMIERE RESSOURCE PAS ENCORE CHARGEE, ET
  THE_MAP := null; R_INDEX := 0;									--| LES PARAMETRES N'ETAIENT PAS RENDUS SINON)
  if THE_RESOURCE = null then
    return;
  end if;
  while HMAP /= null loop
    for R in SHORT range NB_TYPES( HMAP ) + 1 .. NB_ELTS( HMAP ) loop
      if HMAP.all.all.T( R ).H = THE_RESOURCE then
        THE_MAP := HMAP; R_INDEX := R;
        return;
      end if;
    end loop;
    HMAP := HMAP.all.all.NEXT;
  end loop;
end	CHERCHE_REF;
--______________________________________________________________________________________________________________________
          function		CARTE_DE		( FILE :FILE_TYPE ) return MAPS.HDL is				--| LA CARTE DU FICHIER DE RESSOURCES OUVERT FILE, OU
												--| NULL. LA CARTE DE LA "ROM" N'A PAS DE FICHIER : ELLE
  HMAP			  : MAPS.HDL		  := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;	--| N'EST JAMAIS RENDUE (UN FICHIER FERME LA DESIGNAIT,
begin												--| ET CLOSE_RES_FILE LA DETRUISAIT)
  while HMAP /= null loop
    if not EST_ROM( HMAP ) and then HMAP.all.all.E.R_FILE = FILE then
      return HMAP;
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  return null;
end	CARTE_DE;
--______________________________________________________________________________________________________________________
          function		TAILLE_DISQUE	( HMAP :MAPS.HDL; R :SHORT ) return NATURAL is			--| LA TAILLE ECRITE DEVANT LA DONNEE DE LA REFERENCE R ;
												--| USE_ERROR SI ELLE SORT DU FICHIER
  FILE			  : constant FILE_TYPE	  := HMAP.all.all.E.R_FILE;
  OFS			  : constant NATURAL	  := NATURAL( HMAP.all.all.T( R ).OFS_IN_DATA );
  FIN			  : constant NATURAL	  := FILES.SIZE( FILE );
  T			  : LONG;
begin
  if OFS < PREMIERE_DONNEE or OFS + OCTETS_LONG > FIN then
    raise IO_EXCEPTIONS.USE_ERROR;
  end if;
  SET_INDEX( FILE, OFS );
  INPUT_LONG( FILE, T );
  if T < 0 or else LONG( OFS ) + OCTETS_LONG + T > LONG( FIN ) then
    raise IO_EXCEPTIONS.USE_ERROR;
  end if;
  return NATURAL( T );
end	TAILLE_DISQUE;
--______________________________________________________________________________________________________________________
          procedure		LIT_CORPS		( FILE :FILE_TYPE; OFS :NATURAL; H :HDL; TAILLE :NATURAL ) is	--| LES OCTETS D'UNE DONNEE, LUS DANS LE BLOC DE H, QUI
												--| EST VERROUILLE LE TEMPS DE LA LECTURE
  subtype B_ARRAY		  is UBYTE_ARRAY( 1 .. TAILLE );
  procedure INPUT_B_ARRAY	  is new FILES.INPUT( B_ARRAY );
  ETAT			  : constant HDL_ATTRS	  := H_GET_STATE( H );
begin
  if TAILLE = 0 then
    return;
  end if;
  HLOCK( H );
  declare
    B			  : B_ARRAY;
                                  for B use at H.all;
  begin
    SET_INDEX( FILE, OFS + OCTETS_LONG );
    INPUT_B_ARRAY( FILE, B );
  exception
    when others =>
      H_SET_STATE( H, ETAT );
      raise;
  end;
  H_SET_STATE( H, ETAT );
end	LIT_CORPS;
--______________________________________________________________________________________________________________________
          procedure		ECRIT_CORPS	( FILE :FILE_TYPE; OFS :NATURAL; H :HDL; TAILLE :NATURAL ) is	--| ECRIT UNE DONNEE A OFS : SA TAILLE (LONG) PUIS SES
												--| OCTETS (AUCUN POUR UNE TAILLE NULLE : FILES N'ECRIT
  subtype B_ARRAY		  is UBYTE_ARRAY( 1 .. TAILLE );						--| PAS ZERO OCTET)
  procedure OUTPUT_B_ARRAY	  is new FILES.OUTPUT( B_ARRAY );
  ETAT			  : constant HDL_ATTRS	  := H_GET_STATE( H );
begin
  SET_INDEX( FILE, OFS );
  OUTPUT_LONG( FILE, LONG( TAILLE ) );
  if TAILLE = 0 then
    return;
  end if;
  HLOCK( H );
  declare
    B			  : B_ARRAY;
                                  for B use at H.all;
  begin
    OUTPUT_B_ARRAY( FILE, B );
  exception
    when others =>
      H_SET_STATE( H, ETAT );
      raise;
  end;
  H_SET_STATE( H, ETAT );
end	ECRIT_CORPS;
--______________________________________________________________________________________________________________________
          procedure		RAMENE		( FILE :FILE_TYPE; FIN :NATURAL ) is				--| RAMENE LA FIN DU FICHIER APRES UN AJOUT MANQUE
begin
  if FILES.SIZE( FILE ) > FIN then
    FILES.SET_SIZE( FILE, FIN );
  end if;
exception
  when others => null;
end	RAMENE;
--______________________________________________________________________________________________________________________
          procedure		AJOUTE_CORPS	( HMAP :MAPS.HDL; H :HDL; TAILLE :NATURAL; OFS :out NATURAL ) is	--| ECRIT UNE DONNEE A LA FIN DU FICHIER, APRES LA CARTE
												--| QUI Y EST (ELLE RESTE VALIDE) ; REND SA PLACE. SI
  FILE			  : constant FILE_TYPE	  := HMAP.all.all.E.R_FILE;				--| L'ECRITURE ECHOUE, LE FICHIER GARDE SA FIN
  AVANT			  : constant NATURAL	  := FILES.SIZE( FILE );
  OU			  : NATURAL		  := AVANT;
begin
  if OU < PREMIERE_DONNEE then
    OU := PREMIERE_DONNEE;
  end if;
  if OU + OCTETS_LONG + TAILLE > MAX_FICHIER then
    raise IO_EXCEPTIONS.USE_ERROR;
  end if;
  begin
    ECRIT_CORPS( FILE, OU, H, TAILLE );
  exception
    when others =>
      RAMENE( FILE, AVANT );
      raise;
  end;
  OFS := OU;
end	AJOUTE_CORPS;
--______________________________________________________________________________________________________________________
          procedure		DEPLACE		( FILE :FILE_TYPE; DE, VERS, NB :NATURAL ) is			--| RECOPIE NB OCTETS DE DE A VERS (VERS < DE), PAR
												--| MORCEAUX, DU DEBUT A LA FIN
  FAIT			  : NATURAL		  := 0;
  K			  : NATURAL;
begin
  while FAIT < NB loop
    K := NB - FAIT;
    if K > 512 then
      K := 512;
    end if;
    declare
      subtype MORCEAU	  is UBYTE_ARRAY( 1 .. K );
      procedure LIT		  is new FILES.INPUT( MORCEAU );
      procedure ECRIT	  is new FILES.OUTPUT( MORCEAU );
      B			  : MORCEAU;
    begin
      SET_INDEX( FILE, DE + FAIT );
      LIT( FILE, B );
      SET_INDEX( FILE, VERS + FAIT );
      ECRIT( FILE, B );
    end;
    FAIT := FAIT + K;
  end loop;
end	DEPLACE;
--|#####################################################################################################################
                                        --        LES NOMS
--______________________________________________________________________________________________________________________
          function		MAJUSCULE		( C :CHARACTER ) return CHARACTER is				--| LA MAJUSCULE D'UNE LETTRE, LETTRES ACCENTUEES DU
  K			  : constant NATURAL	  := CHARACTER'POS( C );				--| LATIN-1 COMPRISES (LA REGLE DE FILES, LOT 6H)
begin
  if ( K >= 97 and K <= 122 ) or ( K >= 224 and K <= 254 and K /= 247 ) then
    return CHARACTER'VAL( K - 32 );
  end if;
  return C;
end	MAJUSCULE;
--______________________________________________________________________________________________________________________
          function		SANS_BLANCS	( NAME :STRING ) return NATURAL is				--| LA LONGUEUR DU NOM SANS SES BLANCS DE FIN
  L			  : NATURAL		  := NAME'LENGTH;
begin
  while L > 0 and then NAME( NAME'FIRST + L - 1 ) = ' ' loop
    L := L - 1;
  end loop;
  return L;
end	SANS_BLANCS;
--______________________________________________________________________________________________________________________
          function		OCTET_NOM		( HMAP :MAPS.HDL; K :LONG ) return NATURAL is			--| L'OCTET DE RANG K (A PARTIR DE 0) DU BLOC DES NOMS
  B			  : UBYTE;
                                  for B use at OFFSET_ADDRESS( HMAP.all.all.E.NAMES.all, INT( K ) );
begin
  return NATURAL( B );
end	OCTET_NOM;
--______________________________________________________________________________________________________________________
          function		LONG_NOM		( HMAP :MAPS.HDL; R :SHORT ) return NATURAL is			--| LA LONGUEUR DU NOM DE LA REFERENCE R ; 0 SI ELLE N'A
begin												--| PAS DE NOM
  if HMAP.all.all.T( R ).OFS_IN_NAME < 0 or else HMAP.all.all.E.NAMES = null then
    return 0;
  end if;
  return OCTET_NOM( HMAP, HMAP.all.all.T( R ).OFS_IN_NAME );
end	LONG_NOM;
--______________________________________________________________________________________________________________________
          function		CAR_NOM		( HMAP :MAPS.HDL; R :SHORT; I :NATURAL ) return CHARACTER is	--| LE I-EME CARACTERE DU NOM DE LA REFERENCE R
begin
  return CHARACTER'VAL( OCTET_NOM( HMAP, HMAP.all.all.T( R ).OFS_IN_NAME + LONG( I ) ) );
end	CAR_NOM;
--______________________________________________________________________________________________________________________
          function		PORTE_LE_NOM	( HMAP :MAPS.HDL; R :SHORT; NAME :STRING ) return BOOLEAN is	--| LA REFERENCE R PORTE-T-ELLE CE NOM (DEJA SANS BLANCS
begin												--| DE FIN, NON VIDE), A LA CASSE PRES
  if LONG_NOM( HMAP, R ) /= NAME'LENGTH then
    return FALSE;
  end if;
  for I in 1 .. NAME'LENGTH loop
    if MAJUSCULE( CAR_NOM( HMAP, R, I ) ) /= MAJUSCULE( NAME( NAME'FIRST + I - 1 ) ) then
      return FALSE;
    end if;
  end loop;
  return TRUE;
end	PORTE_LE_NOM;
--______________________________________________________________________________________________________________________
          procedure		AJOUTE_NOM	( HMAP :MAPS.HDL; NAME :STRING; OFS :out LONG ) is		--| RANGE UN NOM (DEJA SANS BLANCS DE FIN) A LA FIN DU
												--| BLOC DES NOMS, ET REND SON DECALAGE ; -1 POUR UN NOM
  L			  : constant NATURAL	  := NAME'LENGTH;					--| VIDE. LE BLOC EST ALLOUE AU PREMIER NOM. SI LA PLACE
  AVANT			  : constant NATURAL	  := NATURAL( HMAP.all.all.E.NAMES_SIZE );		--| MANQUE (STORAGE_ERROR), RIEN N'EST CHANGE
  H			  : HDL			  := HMAP.all.all.E.NAMES;
begin
  if L = 0 then
    OFS := -1;
    return;
  end if;
  if H = null then
    H := NEW_HANDLE( LONG( L + 1 ) * SYSTEM.STORAGE_UNIT );
    HMAP.all.all.E.NAMES := H;									--| LA CARTE A PU BOUGER PENDANT L'ALLOCATION
  else
    SET_HANDLE_SIZE( H, LONG( AVANT + L + 1 ) * SYSTEM.STORAGE_UNIT );
  end if;
  declare
    B			  : UBYTE_ARRAY( 0 .. L );
                                  for B use at OFFSET_ADDRESS( H.all, INT( AVANT ) );
  begin
    B( 0 ) := UBYTE( L );
    for I in 1 .. L loop
      B( I ) := UBYTE( CHARACTER'POS( NAME( NAME'FIRST + I - 1 ) ) );
    end loop;
  end;
  HMAP.all.all.E.NAMES_SIZE := LONG( AVANT + L + 1 );
  OFS := LONG( AVANT );
end	AJOUTE_NOM;
--______________________________________________________________________________________________________________________
          procedure		RETIRE_NOM	( HMAP :MAPS.HDL; OFS :LONG ) is				--| OTE DU BLOC LE NOM RANGE A OFS (PLUS AUCUNE REFERENCE
												--| NE DOIT LE DESIGNER) : LES NOMS QUI LE SUIVENT
  TOTAL			  : constant NATURAL	  := NATURAL( HMAP.all.all.E.NAMES_SIZE );		--| GLISSENT A SA PLACE, ET LES DECALAGES DES REFERENCES
  H			  : HDL			  := HMAP.all.all.E.NAMES;				--| QUI LES PORTENT SONT CORRIGES (LA VERSION DE 2009 NE
  L			  : NATURAL;								--| RETIRAIT PAS LE NOM D'UNE RESSOURCE RETIREE : LE BLOC
begin												--| NE FAISAIT QUE GRANDIR). SANS EFFET POUR OFS = -1
  if OFS < 0 or else H = null then
    return;
  end if;
  L := OCTET_NOM( HMAP, OFS ) + 1;
  declare
    B			  : UBYTE_ARRAY( 0 .. TOTAL - 1 );
                                  for B use at H.all;
  begin
    for I in NATURAL( OFS ) .. TOTAL - L - 1 loop
      B( I ) := B( I + L );
    end loop;
  end;
  for R in SHORT range NB_TYPES( HMAP ) + 1 .. NB_ELTS( HMAP ) loop
    if HMAP.all.all.T( R ).OFS_IN_NAME > OFS then
      HMAP.all.all.T( R ).OFS_IN_NAME := HMAP.all.all.T( R ).OFS_IN_NAME - LONG( L );
    end if;
  end loop;
  HMAP.all.all.E.NAMES_SIZE := LONG( TOTAL - L );
  begin												--| LE BLOC EST RENDU S'IL EST VIDE, RACCOURCI SINON ;
    if TOTAL = L then										--| S'IL NE PEUT PAS L'ETRE, IL GARDE DES OCTETS EN TROP
      HMAP.all.all.E.NAMES := null;									--| QUE NAMES_SIZE NE COMPTE PAS
      DISPOS_HANDLE( H );
    else
      SET_HANDLE_SIZE( H, LONG( TOTAL - L ) * SYSTEM.STORAGE_UNIT );
    end if;
  exception
    when others => null;
  end;
end	RETIRE_NOM;
--______________________________________________________________________________________________________________________
          procedure		LIT_NOMS		( FILE :FILE_TYPE; OU :NATURAL; H :HDL; TAILLE :NATURAL ) is	--| LIT LE BLOC DES NOMS (TAILLE > 0) DANS LE BLOC DE H,
												--| VERROUILLE LE TEMPS DE LA LECTURE
  subtype B_ARRAY		  is UBYTE_ARRAY( 1 .. TAILLE );
  procedure INPUT_B_ARRAY	  is new FILES.INPUT( B_ARRAY );
  ETAT			  : constant HDL_ATTRS	  := H_GET_STATE( H );
begin
  HLOCK( H );
  declare
    B			  : B_ARRAY;
                                  for B use at H.all;
  begin
    SET_INDEX( FILE, OU );
    INPUT_B_ARRAY( FILE, B );
  exception
    when others =>
      H_SET_STATE( H, ETAT );
      raise;
  end;
  H_SET_STATE( H, ETAT );
end	LIT_NOMS;
--______________________________________________________________________________________________________________________
          procedure		ECRIT_NOMS	( FILE :FILE_TYPE; OU :NATURAL; H :HDL; TAILLE :NATURAL ) is	--| ECRIT LE BLOC DES NOMS (TAILLE > 0) A OU
  subtype B_ARRAY		  is UBYTE_ARRAY( 1 .. TAILLE );
  procedure OUTPUT_B_ARRAY	  is new FILES.OUTPUT( B_ARRAY );
  ETAT			  : constant HDL_ATTRS	  := H_GET_STATE( H );
begin
  HLOCK( H );
  declare
    B			  : B_ARRAY;
                                  for B use at H.all;
  begin
    SET_INDEX( FILE, OU );
    OUTPUT_B_ARRAY( FILE, B );
  exception
    when others =>
      H_SET_STATE( H, ETAT );
      raise;
  end;
  H_SET_STATE( H, ETAT );
end	ECRIT_NOMS;
--|#####################################################################################################################
                                        --        CHARGEMENT
--______________________________________________________________________________________________________________________
          procedure		CHARGE_ROM	( HMAP :MAPS.HDL; R :SHORT ) is				--| UNE RESSOURCE DE LA "ROM" : SA POIGNEE DESIGNE LES
												--| DONNEES LA OU ELLES SONT. ELLE EST TOUJOURS PRISE
  Z			  : constant ZONE		  := GET_ZONE;					--| DANS LA ZONE DU SYSTEME : LA CARTE DE LA "ROM" SERT
  H			  : HDL			  := HMAP.all.all.T( R ).H;				--| A TOUS LES PROGRAMMES, ET UNE POIGNEE PRISE DANS LA
  FLAGS			  : HDL_ATTRS;								--| ZONE D'UNE APPLICATION Y RESTAIT APRES SA FIN
begin
  if H = null then
    SET_ZONE( SYSTEM_ZONE );
    begin
      H := NEW_EMPTY_HANDLE;
    exception
      when others =>
        SET_ZONE( Z );
        raise;
    end;
    SET_ZONE( Z );
    HMAP.all.all.T( R ).H := H;
  end if;
  H.all := OFFSET_ADDRESS( ROM_DATA'ADDRESS, INT( HMAP.all.all.T( R ).OFS_IN_DATA ) + OCTETS_LONG );
  FLAGS := H_GET_STATE( H );
  FLAGS( INROM )	:= TRUE;										--| CE N'EST PAS UN BLOC DU TAS
  FLAGS( RESOURCE ) := TRUE;
  H_SET_STATE( H, FLAGS );
end	CHARGE_ROM;
--______________________________________________________________________________________________________________________
          procedure		CHARGE_FICHIER	( HMAP :MAPS.HDL; R :SHORT ) is				--| LIT UNE RESSOURCE DE SON FICHIER. UNE POIGNEE VIDE
												--| (RESSOURCE PURGEE, OU DEMANDEE SANS CHARGEMENT) EST
  FILE			  : constant FILE_TYPE	  := HMAP.all.all.E.R_FILE;				--| REGARNIE : C'EST CELLE QUE LE PROGRAMME DETIENT (ON
  OFS			  : constant NATURAL	  := NATURAL( HMAP.all.all.T( R ).OFS_IN_DATA );		--| EN ALLOUAIT UNE AUTRE). LES ATTRIBUTS RES_LOCKED,
  ATTRS			  : constant RES_ATTRS	  := HMAP.all.all.T( R ).ATTRS;			--| RES_PURGEABLE ET RES_SYS_HEAP SONT APPLIQUES A
  ANCIENNE		  : constant HDL		  := HMAP.all.all.T( R ).H;				--| CHAQUE CHARGEMENT
  TAILLE			  : constant NATURAL	  := TAILLE_DISQUE( HMAP, R );
  Z			  : constant ZONE		  := GET_ZONE;
  H			  : HDL			  := ANCIENNE;
begin
  if ATTRS( RES_SYS_HEAP ) then
    SET_ZONE( SYSTEM_ZONE );
  end if;
  begin
    if H = null then
      H := NEW_HANDLE( LONG( TAILLE ) * SYSTEM.STORAGE_UNIT );
    else
      SET_HANDLE_SIZE( H, LONG( TAILLE ) * SYSTEM.STORAGE_UNIT );						--| GARNIT UNE POIGNEE VIDE EN GARDANT SES ATTRIBUTS (LOT 6A)
    end if;
  exception
    when others =>
      SET_ZONE( Z );
      raise;
  end;
  SET_ZONE( Z );
  begin
    LIT_CORPS( FILE, OFS, H, TAILLE );
  exception
    when others =>
      if ANCIENNE = null then
        DISPOS_HANDLE( H );
      else
        EMPTY_HANDLE( H );
      end if;
      raise;
  end;
  HMAP.all.all.T( R ).H := H;										--| LA CARTE A PU BOUGER PENDANT L'ALLOCATION
  H_SET_R_BIT( H );
  if ATTRS( RES_LOCKED ) then
    HLOCK( H );
  end if;
  if ATTRS( RES_PURGEABLE ) and not ATTRS( RES_CHANGED ) then
    HPURGE( H );
  end if;
end	CHARGE_FICHIER;
--______________________________________________________________________________________________________________________
          procedure		CHARGE		( HMAP :MAPS.HDL; R :SHORT ) is				--| CHARGE LA RESSOURCE SI ELLE NE L'EST PAS
begin
  if HMAP.all.all.T( R ).H /= null and then HMAP.all.all.T( R ).H.all /= NULL_ADDRESS then
    return;
  end if;
  if EST_ROM( HMAP ) then
    CHARGE_ROM( HMAP, R );
  else
    CHARGE_FICHIER( HMAP, R );
  end if;
end	CHARGE;
--______________________________________________________________________________________________________________________
          function		AMENE		( HMAP :MAPS.HDL; R :SHORT ) return HDL is			--| LA POIGNEE DE LA REFERENCE R, CHARGEE SI SET_RES_LOAD
												--| LE PERMET ; SINON UNE POIGNEE VIDE, QUE LOAD_RESOURCE
  Z			  : constant ZONE		  := GET_ZONE;					--| GARNIRA (ON RENDAIT NULL)
  H			  : HDL;
begin
  if GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.RES_LOAD then
    CHARGE( HMAP, R );
  elsif HMAP.all.all.T( R ).H = null then
    if EST_ROM( HMAP ) or else HMAP.all.all.T( R ).ATTRS( RES_SYS_HEAP ) then
      SET_ZONE( SYSTEM_ZONE );
    end if;
    begin
      H := NEW_EMPTY_HANDLE;
    exception
      when others =>
        SET_ZONE( Z );
        raise;
    end;
    SET_ZONE( Z );
    H_SET_R_BIT( H );
    HMAP.all.all.T( R ).H := H;
  end if;
  return HMAP.all.all.T( R ).H;
end	AMENE;
--|#####################################################################################################################
                                        --        OPENING AND CLOSING RESOURCE FILES
--______________________________________________________________________________________________________________________
          procedure		CREATE_RES_FILE	( FILE_NAME :STRING; IN_FOLDER :FOLDER := NO_FOLDER ) is		--| CREE UN FICHIER DE RESSOURCES VIDE : L'EN-TETE, LE
												--| POINTEUR DE CARTE, UNE CARTE VIDE A L'OCTET 269 (LA
  RF			  : FILE_TYPE;								--| CARTE ETAIT A L'OCTET 257, SANS POINTEUR). SI SON
  F_NAME			  : STRING( 1 .. FILE_NAME'LENGTH + 1 );					--| ECRITURE ECHOUE (VOLUME PLEIN), LE FICHIER EST DETRUIT
  RF_H			  : constant RES_FILE_HEADER	  := ( IDX_DATA => 257, IDX_MAP => PREMIERE_DONNEE,	--| F_NAME : VARIABLE INTERMEDIAIRE POUR EVITER UN APPEL
                                                                   MAP_LAST => 0, NAMES_LENGTH => 0 );		--| SYSTEM_CONCAT DU COMPILATEUR
  DOSSIER			  : FOLDER		  := IN_FOLDER;
begin
  F_NAME( 1 ) := '#'; F_NAME( 2 .. F_NAME'LAST ) := FILE_NAME;						--| LE "#" DESIGNE LA PARTIE RESSOURCES
  FILES.CREATE( F_NAME, IN_FOLDER );
  begin
    FILES.OPEN( RF, INOUT_FILE, F_NAME, FROM_FOLDER => IN_FOLDER );
    OUTPUT_RES_FILE_HEADER( RF, RF_H );									--| LE CONTENU COMMENCE APRES 256 OCTETS
    FILES.SET_INDEX( RF, 257 );
    OUTPUT_LONG( RF, RMAP );
    OUTPUT_LONG( RF, PREMIERE_DONNEE );
    OUTPUT_LONG( RF, 0 );
    declare
      subtype A_MAP		  is MAPS.OBJET( 2, 1 );							--| CARTE VIDE (BORNES INVERSEES)
      procedure OUTPUT_RES_MAP  is new FILES.OUTPUT( A_MAP );
      AM			  : A_MAP;
    begin
      AM.E.RH_COPY	     := RF_H;
      AM.E.R_FILE	     := SYS_RES_FILE;								--| UN FICHIER FERME (LE CHAMP N'ETAIT PAS INITIALISE)
      AM.E.RF_ATTRS	     := ( others => FALSE );
      AM.E.FIRST_RES_REF := 2;
      AM.E.NAMES	     := null;
      AM.E.NAMES_SIZE    := 0;
      AM.NEXT	     := null;
      OUTPUT_RES_MAP( RF, AM );
    end;
    FILES.CLOSE( RF );
  exception
    when others =>
      begin
        if FILES.IS_OPEN( RF ) then
          FILES.CLOSE( RF );
        end if;
        FILES.CAT_DELETE( F_NAME, DOSSIER );
      exception
        when others => null;
      end;
      raise;
  end;
end	CREATE_RES_FILE;
--______________________________________________________________________________________________________________________
          function		VALIDE		( HMAP :MAPS.HDL; FIN :NATURAL ) return BOOLEAN is		--| LA CARTE LUE A-T-ELLE LA FORME D'UNE CARTE : LES TYPES
												--| PUIS LES REFERENCES, CELLES DE CHAQUE TYPE CONTIGUES
  N			  : constant SHORT		  := NB_ELTS( HMAP );				--| ET A LA SUITE, LES DONNEES DANS LE FICHIER ; ET LE
  TN			  : constant LONG		  := HMAP.all.all.E.NAMES_SIZE;			--| BLOC DES NOMS (DEJA LU) : UNE SUITE DE CHAINES QUI LE
  NT			  : SHORT;								--| REMPLIT, CHACUNE DESIGNEE PAR UNE REFERENCE ET UNE
  SUIVANTE		  : SHORT;								--| SEULE
  K			  : LONG			  := 0;
  NB			  : NATURAL;
begin
  if N = 0 then
    return TN = 0;
  end if;
  NT := HMAP.all.all.E.FIRST_RES_REF - 1;
  if NT < 1 or NT >= N then
    return FALSE;
  end if;
  SUIVANTE := NT + 1;
  for I in SHORT range 1 .. NT loop
    if HMAP.all.all.T( I ).ELT_TYP /= RES_TYP
       or else HMAP.all.all.T( I ).I_FIRST_REF /= SUIVANTE
       or else HMAP.all.all.T( I ).I_LAST_REF < SUIVANTE
       or else HMAP.all.all.T( I ).I_LAST_REF > N then
      return FALSE;
    end if;
    SUIVANTE := HMAP.all.all.T( I ).I_LAST_REF + 1;
  end loop;
  if SUIVANTE /= N + 1 then
    return FALSE;
  end if;
  for R in SHORT range NT + 1 .. N loop
    if HMAP.all.all.T( R ).ELT_TYP /= RES_REF
       or else NATURAL( HMAP.all.all.T( R ).OFS_IN_DATA ) < PREMIERE_DONNEE
       or else NATURAL( HMAP.all.all.T( R ).OFS_IN_DATA ) + OCTETS_LONG > FIN
       or else HMAP.all.all.T( R ).OFS_IN_NAME < -1
       or else HMAP.all.all.T( R ).OFS_IN_NAME >= TN then
      return FALSE;
    end if;
  end loop;
  while K < TN loop											--| CHAQUE CHAINE DU BLOC : NON VIDE, DANS LE BLOC, ET
    if OCTET_NOM( HMAP, K ) = 0 or else K + LONG( OCTET_NOM( HMAP, K ) ) >= TN then				--| DESIGNEE UNE FOIS
      return FALSE;
    end if;
    NB := 0;
    for R in SHORT range NT + 1 .. N loop
      if HMAP.all.all.T( R ).OFS_IN_NAME = K then
        NB := NB + 1;
      end if;
    end loop;
    if NB /= 1 then
      return FALSE;
    end if;
    K := K + LONG( OCTET_NOM( HMAP, K ) ) + 1;
  end loop;
  for R in SHORT range NT + 1 .. N loop									--| ET CHAQUE DECALAGE EST LE DEBUT D'UNE CHAINE
    if HMAP.all.all.T( R ).OFS_IN_NAME >= 0 then
      K := 0;
      while K < HMAP.all.all.T( R ).OFS_IN_NAME loop
        K := K + LONG( OCTET_NOM( HMAP, K ) ) + 1;
      end loop;
      if K /= HMAP.all.all.T( R ).OFS_IN_NAME then
        return FALSE;
      end if;
    end if;
  end loop;
  return TRUE;
exception
  when CONSTRAINT_ERROR =>
    return FALSE;
end	VALIDE;
--______________________________________________________________________________________________________________________
          procedure		FERME_CARTE	( HMAP :MAPS.HDL ) is					--| LIBERE LES POIGNEES DES RESSOURCES D'UNE CARTE ET SON
												--| BLOC DES NOMS, LA RETIRE DE LA CHAINE DU PROGRAMME ET
												--| LA DETRUIT
  AGLOBS			  : constant APROG_TASK_GLOBS	  := GLOBS( GADR( CUR_TSK ) );
  PREC			  : MAPS.HDL		  := AGLOBS.all.RES_GLOBS.TOP_MAP;
  LA			  : MAPS.HDL		  := HMAP;
  H			  : HDL;
begin
  CHANGEMENT;											--| LOT 6L
  H := HMAP.all.all.E.NAMES;										--| LE BLOC DES NOMS
  HMAP.all.all.E.NAMES      := null;
  HMAP.all.all.E.NAMES_SIZE := 0;
  if H /= null then
    DISPOS_HANDLE( H );
  end if;
  for R in SHORT range NB_TYPES( HMAP ) + 1 .. NB_ELTS( HMAP ) loop
    H := HMAP.all.all.T( R ).H;
    HMAP.all.all.T( R ).H := null;
    if H /= null then
      begin
        DISPOS_HANDLE( H );
      exception
        when CONSTRAINT_ERROR => null;									--| UNE POIGNEE QUE LE PROGRAMME A DEJA DETRUITE
      end;
    end if;
  end loop;
  if PREC = HMAP then
    AGLOBS.all.RES_GLOBS.TOP_MAP := HMAP.all.all.NEXT;
  else
    while PREC /= null and then PREC.all.all.NEXT /= HMAP loop
      PREC := PREC.all.all.NEXT;
    end loop;
    if PREC /= null then
      PREC.all.all.NEXT := HMAP.all.all.NEXT;
    end if;
  end if;
  if AGLOBS.all.RES_GLOBS.CUR_MAP = HMAP then								--| LE FICHIER COURANT DEVIENT CELUI OUVERT AVANT LUI
    AGLOBS.all.RES_GLOBS.CUR_MAP := HMAP.all.all.NEXT;
  end if;
  MAPS.DISPOS_HANDLE( LA );
end	FERME_CARTE;
--______________________________________________________________________________________________________________________
          procedure		OPEN_RES_FILE	( FILE :in out FILE_TYPE; FILE_NAME :STRING;			--| OUVRE UN FICHIER DE RESSOURCES, QUI DEVIENT LE FICHIER
                                                    IN_FOLDER :FOLDER := NO_FOLDER ) is				--| COURANT. S'IL EST DEJA OUVERT PAR LE PROGRAMME, SON
												--| FILE_TYPE EST RENDU ET LE FICHIER COURANT NE CHANGE
  type BORNES		  is record								--| PAS (OpenResFile ; ON AVAIT DEUX CARTES POUR UN MEME
                                    PREMIER, DERNIER	  : SHORT;					--| FICHIER). EN CAS D'ECHEC, LE FICHIER EST REFERME ET
                                  end record;								--| FILE N'EST PAS TOUCHE : NAME_ERROR S'IL N'EXISTE PAS,
  procedure INPUT_BORNES	  is new FILES.INPUT( BORNES );						--| END_ERROR S'IL EST TROP COURT, USE_ERROR S'IL N'A PAS
  AGLOBS			  : constant APROG_TASK_GLOBS	  := GLOBS( GADR( CUR_TSK ) );			--| LA FORME D'UN FICHIER DE RESSOURCES
  F			  : FILE_TYPE;
  F_NAME			  : STRING( 1 .. FILE_NAME'LENGTH + 1 );
  RF_H			  : RES_FILE_HEADER;
  MARQUE, IDX, NB, TN	  : LONG;
  B			  : BORNES;
  FIN			  : NATURAL;
  HMAP			  : MAPS.HDL		  := AGLOBS.all.RES_GLOBS.TOP_MAP;
  NOMS			  : HDL;
  COURANTE		  : constant MAPS.HDL	  := AGLOBS.all.RES_GLOBS.CUR_MAP;
  CHAINEE			  : BOOLEAN		  := FALSE;
begin
  CHANGEMENT;											--| LOT 6L
  F_NAME( 1 ) := '#'; F_NAME( 2 .. F_NAME'LAST ) := FILE_NAME;
  FILES.OPEN( F, INOUT_FILE, F_NAME, FROM_FOLDER => IN_FOLDER );
  while HMAP /= null loop										--| DEJA OUVERT ?
    if not EST_ROM( HMAP ) and then FILES.SAME_FILE( HMAP.all.all.E.R_FILE, F ) then
      FILES.CLOSE( F );
      FILE := HMAP.all.all.E.R_FILE;
      return;
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  begin
    FIN := FILES.SIZE( F );
    INPUT_RES_FILE_HEADER( F, RF_H );
    if RF_H.IDX_DATA /= 257 then
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    FILES.SET_INDEX( F, 257 );									--| LA CARTE EST OU LE DIT LE POINTEUR "RMAP"
    INPUT_LONG( F, MARQUE );
    if MARQUE /= RMAP then										--| SANS POINTEUR : UN FICHIER D'AVANT CE LOT, RESTE VIDE
      HMAP := MAPS.NEW_HANDLE( 0 );									--| DEPUIS SA CREATION (CELUI DU VOLUME FA.xz). SA CARTE,
      IDX := 257; NB := 0; TN := 0;									--| D'UNE AUTRE DISPOSITION, N'EST PAS LUE
      HMAP.all.all.E.RF_ATTRS	  := ( others => FALSE );
      HMAP.all.all.E.NAMES	  := null;
      HMAP.all.all.E.NAMES_SIZE := 0;
    else
      INPUT_LONG( F, IDX );
      INPUT_LONG( F, NB );
      if NB < 0 or else NB > LONG( SHORT'LAST ) or else IDX < PREMIERE_DONNEE or else IDX > LONG( FIN )
         or else IDX + LONG( OCTETS_CARTE( SHORT( NB ) ) ) > LONG( FIN ) then
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      FILES.SET_INDEX( F, NATURAL( IDX ) );								--| LES BORNES ECRITES EN TETE DE LA CARTE DOIVENT ETRE
      INPUT_BORNES( F, B );										--| CELLES DU BLOC QUI VA LA RECEVOIR
      if ( NB = 0 and ( B.PREMIER /= 2 or B.DERNIER /= 1 ) )
         or ( NB > 0 and ( B.PREMIER /= 1 or LONG( B.DERNIER ) /= NB ) ) then
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      HMAP := MAPS.NEW_HANDLE( NATURAL( NB ) );
      FILES.SET_INDEX( F, NATURAL( IDX ) );
      declare
        subtype A_MAP	  is MAPS.OBJET( HMAP.all.all.PREMIER, HMAP.all.all.DERNIER );
        procedure INPUT_RES_MAP is new FILES.INPUT( A_MAP );
      begin
        HLOCK( MAPS.TO_HDL( HMAP ) );
        INPUT_RES_MAP( F, HMAP.all.all );
        HUNLOCK( MAPS.TO_HDL( HMAP ) );
      end;
      TN := HMAP.all.all.E.NAMES_SIZE;									--| LE BLOC DES NOMS SUIT LA CARTE ; LA POIGNEE ECRITE
      HMAP.all.all.E.NAMES	  := null;								--| DANS LA CARTE N'A PAS DE SENS
      HMAP.all.all.E.NAMES_SIZE := 0;
      if TN < 0 or else TN > LONG( MAX_FICHIER )
         or else IDX + LONG( OCTETS_CARTE( SHORT( NB ) ) ) + TN > LONG( FIN ) then
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      if TN > 0 then
        NOMS := NEW_HANDLE( TN * SYSTEM.STORAGE_UNIT );
        HMAP.all.all.E.NAMES	    := NOMS;
        HMAP.all.all.E.NAMES_SIZE := TN;
        LIT_NOMS( F, NATURAL( IDX ) + OCTETS_CARTE( SHORT( NB ) ), NOMS, NATURAL( TN ) );
      end if;
    end if;
    if NB = 0 then
      HMAP.all.all.E.FIRST_RES_REF := 2;
    end if;
    if not VALIDE( HMAP, FIN ) then
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    for R in SHORT range NB_TYPES( HMAP ) + 1 .. NB_ELTS( HMAP ) loop						--| CE QUI N'A DE SENS QU'EN MEMOIRE
      HMAP.all.all.T( R ).H := null;
      HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) := FALSE;
    end loop;
    HMAP.all.all.E.R_FILE   := F;
    HMAP.all.all.E.RH_COPY  := ( IDX_DATA => 257, IDX_MAP => IDX, MAP_LAST => SHORT( NB ), NAMES_LENGTH => TN );
    HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := FALSE;
    HMAP.all.all.E.RF_ATTRS( ROM_FILE )	   := FALSE;
    HMAP.all.all.NEXT := AGLOBS.all.RES_GLOBS.TOP_MAP;
    AGLOBS.all.RES_GLOBS.TOP_MAP := HMAP;
    AGLOBS.all.RES_GLOBS.CUR_MAP := HMAP;
    CHAINEE := TRUE;
    for R in SHORT range NB_TYPES( HMAP ) + 1 .. NB_ELTS( HMAP ) loop						--| LES RESSOURCES A PRECHARGER
      if HMAP.all.all.T( R ).ATTRS( RES_PRELOAD ) then
        CHARGE( HMAP, R );
      end if;
    end loop;
  exception
    when others =>
      if CHAINEE then										--| UN PRECHARGEMENT A ECHOUE : LA CARTE QUITTE LA CHAINE,
        FERME_CARTE( HMAP );										--| ET LE FICHIER COURANT REDEVIENT CELUI D'AVANT
        AGLOBS.all.RES_GLOBS.CUR_MAP := COURANTE;
      elsif HMAP /= null then
        if NOMS /= null then
          DISPOS_HANDLE( NOMS );
        end if;
        MAPS.DISPOS_HANDLE( HMAP );
      end if;
      FILES.CLOSE( F );
      raise;
  end;
  FILE := F;
end	OPEN_RES_FILE;
--______________________________________________________________________________________________________________________
          procedure		CLOSE_RES_FILE	( FILE :in out FILE_TYPE ) is					--| MET LE FICHIER A JOUR, LIBERE SES RESSOURCES ET LE
												--| FERME. SI LA MISE A JOUR ECHOUE, IL EST FERME QUAND
  HMAP			  : constant MAPS.HDL	  := CARTE_DE( FILE );				--| MEME (IL RESTE LISIBLE, DANS SON ETAT D'AVANT) ET
begin												--| L'EXCEPTION EST PROPAGEE (LA VARIABLE DE L'APPELANT,
  if HMAP = null then										--| COPIEE, GARDE ALORS SON ANCIENNE VALEUR, QUI NE DESIGNE
    raise RES_F_NOT_FOUND;										--| PLUS UN FICHIER OUVERT)
  end if;
  begin
    UPDATE_RES_FILE( FILE );
  exception
    when others =>											--| CE QUI A ETE AJOUTE APRES LA CARTE DU FICHIER, ET
      RAMENE( FILE, NATURAL( HMAP.all.all.E.RH_COPY.IDX_MAP )						--| QU'ELLE NE CONNAIT PAS, EST RENDU
                    + OCTETS_CARTE( HMAP.all.all.E.RH_COPY.MAP_LAST )
                    + NATURAL( HMAP.all.all.E.RH_COPY.NAMES_LENGTH ) );
      FERME_CARTE( HMAP );
      FILES.CLOSE( FILE );
      raise;
  end;
  FERME_CARTE( HMAP );
  FILES.CLOSE( FILE );
end	CLOSE_RES_FILE;
--______________________________________________________________________________________________________________________
          procedure		RSRC_ZONE_INIT	is							--| LOT 6K (RsrcZoneInit, INSIDE MACINTOSH I-114 ; ELLE NE
												--| FAISAIT RIEN) : MET A JOUR ET FERME TOUS LES FICHIERS DE
  AGLOBS			  : constant APROG_TASK_GLOBS	  := GLOBS( GADR( CUR_TSK ) );			--| RESSOURCES DU PROGRAMME, DU PLUS RECENT AU PLUS ANCIEN ;
  HMAP			  : MAPS.HDL;								--| IL NE LUI RESTE QUE LA "ROM", FICHIER COURANT. LE SEGMENT
  F			  : FILE_TYPE;								--| LOADER L'APPELLE A LA FIN D'UN PROGRAMME. UN FICHIER DONT
begin												--| LA MISE A JOUR ECHOUE EST FERME QUAND MEME (CLOSE_RES_FILE)
  loop												--| ET RESTE LISIBLE, DANS SON ETAT D'AVANT ; LES AUTRES SONT
    HMAP := AGLOBS.all.RES_GLOBS.TOP_MAP;								--| TRAITES. AUCUNE EXCEPTION N'EN SORT
    exit when HMAP = null or else EST_ROM( HMAP );
    F := HMAP.all.all.E.R_FILE;
    begin
      CLOSE_RES_FILE( F );
    exception
      when others => null;
    end;
    if AGLOBS.all.RES_GLOBS.TOP_MAP = HMAP then								--| LA CARTE EST RESTEE (SON FICHIER N'EST PLUS UN FICHIER
      begin											--| OUVERT) : ELLE EST RETIREE SANS RIEN ECRIRE
        FERME_CARTE( HMAP );
      exception
        when others =>
          AGLOBS.all.RES_GLOBS.TOP_MAP := HMAP.all.all.NEXT;
      end;
    end if;
  end loop;
  AGLOBS.all.RES_GLOBS.CUR_MAP  := AGLOBS.all.RES_GLOBS.TOP_MAP;
  AGLOBS.all.RES_GLOBS.RES_LOAD := TRUE;
end	RSRC_ZONE_INIT;
--|#####################################################################################################################
                                        --        SETTING THE CURRENT RESOURCE FILE
--______________________________________________________________________________________________________________________
          function		CUR_RES_FILE	return FILE_TYPE is						--| LE FICHIER COURANT ; UN FICHIER FERME SI C'EST LA "ROM"
begin
  return GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP.all.all.E.R_FILE;
end	CUR_RES_FILE;
--______________________________________________________________________________________________________________________
          function		HOME_RES_FILE	( THE_RESOURCE :HDL ) return FILE_TYPE is			--| LE FICHIER D'UNE RESSOURCE ; UN FICHIER FERME POUR LA
												--| "ROM" ; RES_NOT_FOUND SI CE N'EST PAS UNE RESSOURCE
  HMAP			  : MAPS.HDL;
  R			  : SHORT;
begin
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  return HMAP.all.all.E.R_FILE;
end	HOME_RES_FILE;
--______________________________________________________________________________________________________________________
          procedure		USE_RES_FILE	( FILE :FILE_TYPE ) is					--| CHOISIT LE FICHIER COURANT, D'OU PARTENT LES RECHERCHES
												--| DE GET_RESOURCE ; UN FICHIER FERME CHOISIT LA "ROM",
												--| UN FICHIER OUVERT QUI N'EST PAS UN FICHIER DE
												--| RESSOURCES DU PROGRAMME LEVE RES_F_NOT_FOUND
  AGLOBS			  : constant APROG_TASK_GLOBS	  := GLOBS( GADR( CUR_TSK ) );
  HMAP			  : MAPS.HDL		  := AGLOBS.all.RES_GLOBS.TOP_MAP;
begin
  CHANGEMENT;											--| LOT 6L
  while HMAP /= null loop
    if ( EST_ROM( HMAP ) and not FILES.IS_OPEN( FILE ) )
       or else ( not EST_ROM( HMAP ) and then HMAP.all.all.E.R_FILE = FILE ) then
      AGLOBS.all.RES_GLOBS.CUR_MAP := HMAP;
      return;
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  raise RES_F_NOT_FOUND;
end	USE_RES_FILE;
--|#####################################################################################################################
                                        --        GETTING RESOURCE TYPES
--______________________________________________________________________________________________________________________
          procedure		PARCOURS_TYPES	( STOP :SHORT; NB_TYPES_VUS :out SHORT; THE_TYPE :out RES_TYPE ) is	--| COMPTE LES TYPES DISTINCTS DE TOUS LES FICHIERS OUVERTS
												--| (ON PARTAIT DU FICHIER COURANT), OU S'ARRETE AU STOP-
  HMAP			  : MAPS.HDL		  := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;	--| IEME. UN TYPE EST COMPTE LA PREMIERE FOIS QU'IL EST
  NBT			  : SHORT			  := 0;						--| RENCONTRE, SANS LISTE ALLOUEE
  function  DEJA_VU		  ( JUSQUA :MAPS.HDL; I :SHORT ) return BOOLEAN is
    M			  : MAPS.HDL		  := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;
  begin
    while M /= JUSQUA loop
      if IDX_OF_RES_TYPE( M, JUSQUA.all.all.T( I ).R_TYP ) /= 0 then
        return TRUE;
      end if;
      M := M.all.all.NEXT;
    end loop;
    for K in SHORT range 1 .. I - 1 loop
      if JUSQUA.all.all.T( K ).R_TYP = JUSQUA.all.all.T( I ).R_TYP then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end DEJA_VU;
begin
  THE_TYPE := PAS_DE_TYPE;
  NB_TYPES_VUS := 0;
  while HMAP /= null loop
    for I in SHORT range 1 .. NB_TYPES( HMAP ) loop
      if not DEJA_VU( HMAP, I ) then
        NBT := NBT + 1;
        if NBT = STOP then
          THE_TYPE := HMAP.all.all.T( I ).R_TYP;
          NB_TYPES_VUS := NBT;
          return;
        end if;
      end if;
    end loop;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  NB_TYPES_VUS := NBT;
end	PARCOURS_TYPES;
--______________________________________________________________________________________________________________________
          function		COUNT_TYPES	return SHORT is
  NB			  : SHORT;
  THE_TYPE		  : RES_TYPE;
begin
  PARCOURS_TYPES( SHORT'LAST, NB, THE_TYPE );
  return NB;
end	COUNT_TYPES;
--______________________________________________________________________________________________________________________
          procedure		GET_IND_TYPE	( THE_TYPE :out RES_TYPE; INDEX :SHORT ) is			--| LE TYPE DE RANG INDEX ; QUATRE CARACTERES NULS HORS
  NB			  : SHORT;								--| DE 1 .. COUNT_TYPES (LE PARAMETRE N'ETAIT PAS RENDU)
  RT			  : RES_TYPE		  := PAS_DE_TYPE;
begin
  if INDEX >= 1 then
    PARCOURS_TYPES( INDEX, NB, RT );
  end if;
  THE_TYPE := RT;
end	GET_IND_TYPE;
--|#####################################################################################################################
                                        --        GETTING AND DISPOSING OF RESOURCES
--______________________________________________________________________________________________________________________
          procedure		SET_RES_LOAD	( LOAD :BOOLEAN ) is
begin
  GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.RES_LOAD := LOAD;
end	SET_RES_LOAD;
--______________________________________________________________________________________________________________________
          function		COUNT_RESOURCES	( THE_TYPE :RES_TYPE ) return SHORT is				--| LES RESSOURCES DU TYPE DANS TOUS LES FICHIERS OUVERTS
  HMAP			  : MAPS.HDL		  := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;
  NB_RES			  : SHORT			  := 0;
  I			  : SHORT;
begin
  while HMAP /= null loop
    I := IDX_OF_RES_TYPE( HMAP, THE_TYPE );
    if I > 0 then
      NB_RES := NB_RES + ( HMAP.all.all.T( I ).I_LAST_REF - HMAP.all.all.T( I ).I_FIRST_REF + 1 );
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  return NB_RES;
end	COUNT_RESOURCES;
--______________________________________________________________________________________________________________________
          function		GET_RESOURCE	( THE_TYPE :RES_TYPE; THE_ID :SHORT ) return HDL is		--| LA RESSOURCE DE CE TYPE ET DE CET ID, CHERCHEE DU
  HMAP			  : MAPS.HDL		  := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP;	--| FICHIER COURANT VERS LA "ROM" ; NULL SI ELLE N'EXISTE
  I			  : SHORT;								--| PAS
begin
  while HMAP /= null loop
    I := IDX_OF_RES_TYPE( HMAP, THE_TYPE );
    if I > 0 then
      for R in SHORT range HMAP.all.all.T( I ).I_FIRST_REF .. HMAP.all.all.T( I ).I_LAST_REF loop
        if HMAP.all.all.T( R ).ID = THE_ID then
          return AMENE( HMAP, R );
        end if;
      end loop;
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  return null;
end	GET_RESOURCE;
--______________________________________________________________________________________________________________________
          function		GET_IND_RESOURCE	( THE_TYPE :RES_TYPE; INDEX :RES_IDX ) return HDL is		--| LA RESSOURCE DE RANG INDEX PARMI CELLES DU TYPE, DANS
  HMAP			  : MAPS.HDL		  := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;	--| TOUS LES FICHIERS OUVERTS (1 .. COUNT_RESOURCES)
  NB_SEEN			  : SHORT			  := 0;
  I, NB			  : SHORT;
begin
  while HMAP /= null loop
    I := IDX_OF_RES_TYPE( HMAP, THE_TYPE );
    if I > 0 then
      NB := HMAP.all.all.T( I ).I_LAST_REF - HMAP.all.all.T( I ).I_FIRST_REF + 1;
      if NB_SEEN + NB >= INDEX then
        return AMENE( HMAP, HMAP.all.all.T( I ).I_FIRST_REF + ( INDEX - NB_SEEN - 1 ) );
      end if;
      NB_SEEN := NB_SEEN + NB;
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  return null;
end	GET_IND_RESOURCE;
--______________________________________________________________________________________________________________________
          function		GET_NAMED_RESOURCE	( THE_TYPE :RES_TYPE; NAME :STRING ) return HDL is		--| LA PREMIERE RESSOURCE DE CE TYPE QUI PORTE CE NOM (SANS
  HMAP			  : MAPS.HDL		  := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP;	--| SES BLANCS DE FIN, A LA CASSE PRES), CHERCHEE DU FICHIER
  L			  : constant NATURAL	  := SANS_BLANCS( NAME );				--| COURANT VERS LA "ROM", DONT LES RESSOURCES N'ONT PAS DE
  I			  : SHORT;								--| NOM ; NULL SI ELLE N'EXISTE PAS, OU POUR UN NOM VIDE
begin												--| (ON RENDAIT LA PREMIERE RESSOURCE DU TYPE DANS LA "ROM")
  if L = 0 or L > MAX_NOM then
    return null;
  end if;
  while HMAP /= null loop
    I := IDX_OF_RES_TYPE( HMAP, THE_TYPE );
    if I > 0 then
      for R in SHORT range HMAP.all.all.T( I ).I_FIRST_REF .. HMAP.all.all.T( I ).I_LAST_REF loop
        if PORTE_LE_NOM( HMAP, R, NAME( NAME'FIRST .. NAME'FIRST + L - 1 ) ) then
          return AMENE( HMAP, R );
        end if;
      end loop;
    end if;
    HMAP := HMAP.all.all.NEXT;
  end loop;
  return null;
end	GET_NAMED_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure		LOAD_RESOURCE	( THE_RESOURCE :HDL ) is					--| GARNIT UNE POIGNEE DE RESSOURCE VIDE (PURGEE, OU
  HMAP			  : MAPS.HDL;								--| OBTENUE SANS CHARGEMENT), QUOI QUE DISE SET_RES_LOAD
  R			  : SHORT;								--| (ELLE NE CHARGEAIT QUE SI LA POIGNEE ETAIT NULLE)
begin
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  CHARGE( HMAP, R );
end	LOAD_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure		RELEASE_RESOURCE	( THE_RESOURCE :HDL ) is					--| LIBERE LA POIGNEE D'UNE RESSOURCE, QUI SERA RELUE A
  HMAP			  : MAPS.HDL;								--| LA PROCHAINE DEMANDE (LA CARTE GARDAIT LA POIGNEE
  R			  : SHORT;								--| DETRUITE). SES MODIFICATIONS NON ECRITES SONT PERDUES.
  H			  : HDL			  := THE_RESOURCE;					--| UNE RESSOURCE DE LA "ROM" N'EST PAS LIBEREE : SA
begin												--| POIGNEE SERT A TOUS LES PROGRAMMES
  CHANGEMENT;											--| LOT 6L
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if EST_ROM( HMAP ) then
    return;
  end if;
  HMAP.all.all.T( R ).H := null;
  HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) := FALSE;
  DISPOS_HANDLE( H );
end	RELEASE_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure		DETACH_RESOURCE	( THE_RESOURCE :HDL ) is					--| LA POIGNEE N'EST PLUS UNE RESSOURCE : ELLE EST AU
  HMAP			  : MAPS.HDL;								--| PROGRAMME, ET LA RESSOURCE SERA RELUE A LA PROCHAINE
  R			  : SHORT;								--| DEMANDE. REFUSE SI LA RESSOURCE EST MODIFIEE ET PAS
begin												--| ENCORE ECRITE (DetachResource) : RES_ATTR_ERR
  CHANGEMENT;											--| LOT 6L
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) then
    raise RES_ATTR_ERR;
  end if;
  H_CLR_R_BIT( THE_RESOURCE );
  HMAP.all.all.T( R ).H := null;
end	DETACH_RESOURCE;
--|#####################################################################################################################
                                        --        GETTING RESOURCE INFORMATION
--______________________________________________________________________________________________________________________
          function		UNIQUE_ID		( THE_TYPE :RES_TYPE ) return SHORT is				--| UN ID QU'AUCUNE RESSOURCE DE CE TYPE NE PORTE DANS LES
												--| FICHIERS OUVERTS (LOT 4C) ; A PARTIR DE 128, LES PLUS
  function  PRIS		  ( ID :SHORT ) return BOOLEAN is						--| PETITS ETANT RESERVES AU SYSTEME (INSIDE MACINTOSH I-121)
    HMAP			  : MAPS.HDL		  := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;
    I			  : SHORT;
  begin
    while HMAP /= null loop
      I := IDX_OF_RES_TYPE( HMAP, THE_TYPE );
      if I > 0 then
        for R in SHORT range HMAP.all.all.T( I ).I_FIRST_REF .. HMAP.all.all.T( I ).I_LAST_REF loop
          if HMAP.all.all.T( R ).ID = ID then
            return TRUE;
          end if;
        end loop;
      end if;
      HMAP := HMAP.all.all.NEXT;
    end loop;
    return FALSE;
  end PRIS;
begin
  for ID in SHORT range 128 .. SHORT'LAST loop
    if not PRIS( ID ) then
      return ID;
    end if;
  end loop;
  return 0;
end	UNIQUE_ID;
--______________________________________________________________________________________________________________________
          procedure		GET_RES_INFO	( THE_RESOURCE :HDL; THE_ID :out SHORT;				--| L'ID, LE TYPE ET LE NOM D'UNE RESSOURCE. LE NOM EST
                                                    THE_TYPE :out RES_TYPE; NAME :out STRING ) is			--| COMPLETE A BLANC (TOUT A BLANC SI ELLE N'EN A PAS),
  HMAP			  : MAPS.HDL;								--| COUPE S'IL EST PLUS LONG QUE NAME
  R, I			  : SHORT;
  L			  : NATURAL;
begin
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  THE_ID	 := HMAP.all.all.T( R ).ID;
  THE_TYPE := PAS_DE_TYPE;
  I := TYPE_DE( HMAP, R );
  if I > 0 then
    THE_TYPE := HMAP.all.all.T( I ).R_TYP;
  end if;
  NAME := ( others => ' ' );
  L := LONG_NOM( HMAP, R );
  if L > NAME'LENGTH then
    L := NAME'LENGTH;
  end if;
  for K in 1 .. L loop
    NAME( NAME'FIRST + K - 1 ) := CAR_NOM( HMAP, R, K );
  end loop;
end	GET_RES_INFO;
--______________________________________________________________________________________________________________________
          function		GET_RES_ATTRS	( THE_RESOURCE :HDL ) return RES_ATTRS is
  HMAP			  : MAPS.HDL;
  R			  : SHORT;
begin
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  return HMAP.all.all.T( R ).ATTRS;
end	GET_RES_ATTRS;
--______________________________________________________________________________________________________________________
          function		SIZE_RESOURCE	( THE_RESOURCE :HDL ) return NATURAL_LONG is			--| LA TAILLE D'UNE RESSOURCE : CELLE DE SON BLOC SI ELLE
  HMAP			  : MAPS.HDL;								--| EST CHARGEE, SINON CELLE DU FICHIER OU DE LA "ROM" (UNE
  R			  : SHORT;								--| RESSOURCE PURGEE AVAIT UNE TAILLE NULLE, ET ON LISAIT
begin												--| LE FICHIER POUR UNE RESSOURCE DE LA "ROM")
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if THE_RESOURCE.all /= NULL_ADDRESS then
    return NATURAL_LONG( GET_HANDLE_SIZE( THE_RESOURCE ) );
  end if;
  if EST_ROM( HMAP ) then
    declare
      LONGUEUR		  : LONG;
                                  for LONGUEUR use at OFFSET_ADDRESS( ROM_DATA'ADDRESS, INT( HMAP.all.all.T( R ).OFS_IN_DATA ) );
    begin
      return NATURAL_LONG( LONGUEUR );
    end;
  end if;
  return NATURAL_LONG( TAILLE_DISQUE( HMAP, R ) );
end	SIZE_RESOURCE;
--|#####################################################################################################################
                                        --        MODIFYING RESOURCES
--______________________________________________________________________________________________________________________
          function		MODIFIABLE	( HMAP :MAPS.HDL ) return BOOLEAN is				--| UNE CARTE QUE L'ON PEUT CHANGER : NI LA "ROM", NI UN
begin												--| FICHIER EN LECTURE SEULE (MAP_READ_ONLY)
  return HMAP /= null and then not EST_ROM( HMAP ) and then not HMAP.all.all.E.RF_ATTRS( MAP_READ_ONLY );
end	MODIFIABLE;
--______________________________________________________________________________________________________________________
          procedure		SET_RES_INFO	( THE_RESOURCE :HDL; THE_ID :SHORT; NAME :STRING ) is		--| CHANGE L'ID ET LE NOM D'UNE RESSOURCE (LA ROUTINE ETAIT
  HMAP			  : MAPS.HDL;								--| VIDE) ; UN NOM VIDE OU A BLANC LUI OTE LE SIEN. LE
  R			  : SHORT;								--| NOUVEAU NOM EST RANGE A LA FIN DU BLOC, PUIS L'ANCIEN
  L			  : constant NATURAL	  := SANS_BLANCS( NAME );				--| EN EST OTE : SI LA PLACE MANQUE (STORAGE_ERROR), RIEN
  ANCIEN, NOUVEAU		  : LONG;									--| N'EST CHANGE. REFUSE (RES_ATTR_ERR) POUR LA "ROM", UN
  MEME			  : BOOLEAN;								--| FICHIER EN LECTURE SEULE, UNE RESSOURCE PROTEGEE
begin
  CHANGEMENT;											--| LOT 6L
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if not MODIFIABLE( HMAP ) or else HMAP.all.all.T( R ).ATTRS( RES_PROTECTED ) then
    raise RES_ATTR_ERR;
  end if;
  if L > MAX_NOM then
    raise CONSTRAINT_ERROR;
  end if;
  MEME := LONG_NOM( HMAP, R ) = L;									--| LE MEME NOM, CARACTERE POUR CARACTERE : LE BLOC NE
  if MEME then											--| CHANGE PAS
    for K in 1 .. L loop
      if CAR_NOM( HMAP, R, K ) /= NAME( NAME'FIRST + K - 1 ) then
        MEME := FALSE;
      end if;
    end loop;
  end if;
  if not MEME then
    ANCIEN := HMAP.all.all.T( R ).OFS_IN_NAME;
    AJOUTE_NOM( HMAP, NAME( NAME'FIRST .. NAME'FIRST + L - 1 ), NOUVEAU );
    HMAP.all.all.T( R ).OFS_IN_NAME := NOUVEAU;
    RETIRE_NOM( HMAP, ANCIEN );									--| CORRIGE AUSSI LE DECALAGE DU NOUVEAU NOM
  end if;
  HMAP.all.all.T( R ).ID := THE_ID;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;
end	SET_RES_INFO;
--______________________________________________________________________________________________________________________
          procedure		SET_RES_ATTRS	( THE_RESOURCE :HDL; ATTRS :RES_ATTRS ) is			--| CHANGE LES ATTRIBUTS D'UNE RESSOURCE, SAUF RES_CHANGED
  HMAP			  : MAPS.HDL;								--| (C'EST CHANGED_RESOURCE QUI LE POSE). ILS SERONT ECRITS
  R			  : SHORT;								--| PAR UPDATE_RES_FILE, ET APPLIQUES A LA POIGNEE AU
  MODIFIEE		  : BOOLEAN;								--| PROCHAIN CHARGEMENT. RES_ATTR_ERR POUR LA "ROM"
begin
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if not MODIFIABLE( HMAP ) then
    raise RES_ATTR_ERR;
  end if;
  MODIFIEE := HMAP.all.all.T( R ).ATTRS( RES_CHANGED );
  HMAP.all.all.T( R ).ATTRS := ATTRS;
  HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) := MODIFIEE;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;
end	SET_RES_ATTRS;
--______________________________________________________________________________________________________________________
          procedure		CHANGED_RESOURCE	( THE_RESOURCE :HDL ) is					--| LA RESSOURCE A ETE MODIFIEE EN MEMOIRE : ELLE SERA
  HMAP			  : MAPS.HDL;								--| ECRITE PAR UPDATE_RES_FILE OU WRITE_RESOURCE. D'ICI LA
  R			  : SHORT;								--| ELLE N'EST PLUS PURGEABLE : MEMORY N'AVERTIT PAS D'UNE
begin												--| PURGE, ET LA RESSOURCE PURGEE ETAIT ECRITE AVEC UNE
  CHERCHE_REF( THE_RESOURCE, HMAP, R );									--| TAILLE NULLE. RES_ATTR_ERR POUR LA "ROM", UNE RESSOURCE
  if HMAP = null then										--| PROTEGEE, UNE POIGNEE VIDE
    raise RES_NOT_FOUND;
  end if;
  if not MODIFIABLE( HMAP ) or else HMAP.all.all.T( R ).ATTRS( RES_PROTECTED )
     or else THE_RESOURCE.all = NULL_ADDRESS then
    raise RES_ATTR_ERR;
  end if;
  HNO_PURGE( THE_RESOURCE );
  HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) := TRUE;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED )   := TRUE;							--| (LOT 4C ; INSIDE MACINTOSH I-123)
end	CHANGED_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure		ADD_REF		( THE_MAP :MAPS.HDL; TYP :RES_TYPE; NAME :STRING;			--| AJOUTE UNE REFERENCE DE RESSOURCE DU TYPE TYP A LA CARTE.
                                                    R_INDEX :out SHORT ) is					--| UN TYPE NOUVEAU EST AJOUTE AUX TYPES, SA REFERENCE A
												--| LA FIN ; SINON LA REFERENCE SUIT CELLES DE SON TYPE.
  N			  : constant NATURAL	  := MAPS.GET_HANDLE_SIZE( THE_MAP );			--| SON NOM (DEJA SANS BLANCS DE FIN) EST RANGE A LA FIN
  NT			  : NATURAL		  := NATURAL( NB_TYPES( THE_MAP ) );			--| DU BLOC DES NOMS, ET SON DECALAGE NOTE DANS LA
  IT			  : NATURAL		  := 0;						--| REFERENCE (-1 SANS NOM), COMME EN 2009. LA CARTE EST
  AJOUT			  : NATURAL;								--| RECONSTRUITE A COTE, PUIS RECOPIEE APRES RETAILLE (LE
  R			  : NATURAL;								--| BLOC PEUT BOUGER) ; SI LA PLACE MANQUE (STORAGE_ERROR),
  OFS_NOM			  : LONG;									--| LA CARTE ET LE BLOC DES NOMS SONT INTACTS
  NOUVELLE_REF		  : MAP_ELT		  := ( ELT_TYP => RES_REF, ID => 0, OFS_IN_NAME => -1,
                                                                   ATTRS => ( others => FALSE ), OFS_IN_DATA => 0, H => null );
begin
  AJOUTE_NOM( THE_MAP, NAME, OFS_NOM );
  NOUVELLE_REF.OFS_IN_NAME := OFS_NOM;
  for I in 1 .. NT loop
    if THE_MAP.all.all.T( SHORT( I ) ).R_TYP = TYP then
      IT := I;
    end if;
  end loop;
  if IT = 0 then AJOUT := 2; else AJOUT := 1; end if;
  declare
    ANCIEN		  : MAP_ELTS_ARRAY( 1 .. SHORT( N ) );
    NOUVEAU		  : MAP_ELTS_ARRAY( 1 .. SHORT( N + AJOUT ) );
  begin
    for I in ANCIEN'RANGE loop
      ANCIEN( I ) := THE_MAP.all.all.T( I );
    end loop;
    if IT = 0 then											--| UN TYPE DE PLUS, APRES LES AUTRES : TOUTES LES
      for I in 1 .. NT loop										--| REFERENCES RECULENT D'UN RANG
        NOUVEAU( SHORT( I ) ) := ANCIEN( SHORT( I ) );
        NOUVEAU( SHORT( I ) ).I_FIRST_REF := NOUVEAU( SHORT( I ) ).I_FIRST_REF + 1;
        NOUVEAU( SHORT( I ) ).I_LAST_REF  := NOUVEAU( SHORT( I ) ).I_LAST_REF + 1;
      end loop;
      R := N + 2;
      NOUVEAU( SHORT( NT + 1 ) ) := ( ELT_TYP => RES_TYP, R_TYP => TYP,
                                      I_FIRST_REF => RES_IDX( R ), I_LAST_REF => RES_IDX( R ) );
      for I in NT + 1 .. N loop
        NOUVEAU( SHORT( I + 1 ) ) := ANCIEN( SHORT( I ) );
      end loop;
      NOUVEAU( SHORT( R ) ) := NOUVELLE_REF;
      NT := NT + 1;
    else												--| UNE REFERENCE DE PLUS APRES CELLES DE SON TYPE
      R := NATURAL( ANCIEN( SHORT( IT ) ).I_LAST_REF ) + 1;
      for I in 1 .. NT loop
        NOUVEAU( SHORT( I ) ) := ANCIEN( SHORT( I ) );
        if I = IT then
          NOUVEAU( SHORT( I ) ).I_LAST_REF := RES_IDX( R );
        elsif NATURAL( NOUVEAU( SHORT( I ) ).I_FIRST_REF ) >= R then
          NOUVEAU( SHORT( I ) ).I_FIRST_REF := NOUVEAU( SHORT( I ) ).I_FIRST_REF + 1;
          NOUVEAU( SHORT( I ) ).I_LAST_REF  := NOUVEAU( SHORT( I ) ).I_LAST_REF + 1;
        end if;
      end loop;
      for I in NT + 1 .. R - 1 loop
        NOUVEAU( SHORT( I ) ) := ANCIEN( SHORT( I ) );
      end loop;
      NOUVEAU( SHORT( R ) ) := NOUVELLE_REF;
      for I in R .. N loop
        NOUVEAU( SHORT( I + 1 ) ) := ANCIEN( SHORT( I ) );
      end loop;
    end if;
    begin
      MAPS.SET_HANDLE_SIZE( THE_MAP, N + AJOUT );
    exception
      when others =>
        RETIRE_NOM( THE_MAP, OFS_NOM );									--| LE NOM QUI VIENT D'ETRE RANGE EST LE DERNIER DU BLOC
        raise;
    end;
    for I in NOUVEAU'RANGE loop
      THE_MAP.all.all.T( I ) := NOUVEAU( I );
    end loop;
  end;
  THE_MAP.all.all.E.FIRST_RES_REF := SHORT( NT + 1 );
  THE_MAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;
  R_INDEX := SHORT( R );
end	ADD_REF;
--______________________________________________________________________________________________________________________
          procedure		ADD_RESOURCE	( THE_DATA :HDL; THE_TYPE :RES_TYPE; THE_ID :SHORT; NAME :STRING ) is	--| LA POIGNEE DEVIENT UNE RESSOURCE DU FICHIER COURANT. SA
												--| DONNEE EST ECRITE TOUT DE SUITE, A LA FIN DU FICHIER
  HMAP			  : constant MAPS.HDL	  := GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP;	--| (UN VOLUME PLEIN SE VOIT ICI : USE_ERROR, ET RIEN
  L			  : constant NATURAL	  := SANS_BLANCS( NAME );				--| N'EST CHANGE) ; LA CARTE ET LE NOM LE SERONT PAR
  R			  : SHORT;								--| UPDATE_RES_FILE. REFUSE (ADD_RES_FAILED) : POIGNEE
  OFS, AVANT, TAILLE	  : NATURAL;								--| NULLE, VIDE OU DEJA RESSOURCE, FICHIER COURANT "ROM"
begin												--| OU EN LECTURE SEULE. UN NOM DE PLUS DE 255 CARACTERES :
  CHANGEMENT;											--| LOT 6L
  if THE_DATA = null or else THE_DATA.all = NULL_ADDRESS or else IS_RESOURCE( THE_DATA )				--| CONSTRAINT_ERROR
     or else not MODIFIABLE( HMAP ) then
    raise ADD_RES_FAILED;
  end if;
  if L > MAX_NOM then
    raise CONSTRAINT_ERROR;
  end if;
  AVANT  := FILES.SIZE( HMAP.all.all.E.R_FILE );
  TAILLE := NATURAL( GET_HANDLE_SIZE( THE_DATA ) );
  AJOUTE_CORPS( HMAP, THE_DATA, TAILLE, OFS );
  begin
    ADD_REF( HMAP, THE_TYPE, NAME( NAME'FIRST .. NAME'FIRST + L - 1 ), R );
  exception
    when others =>
      RAMENE( HMAP.all.all.E.R_FILE, AVANT );
      raise;
  end;
  HMAP.all.all.T( R ).ID	    := THE_ID;
  HMAP.all.all.T( R ).H	    := THE_DATA;
  HMAP.all.all.T( R ).OFS_IN_DATA := BITS24( OFS );
  H_SET_R_BIT( THE_DATA );
end	ADD_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure		RMVE_RESOURCE	( THE_RESOURCE :HDL ) is					--| RETIRE UNE RESSOURCE DE SA CARTE (LOT 4C) : SA
												--| REFERENCE, SON NOM, SON TYPE S'IL N'EN A PLUS. LA POIGNEE
  HMAP			  : MAPS.HDL;								--| N'EST PLUS UNE RESSOURCE (L'APPELANT LA LIBERE) ; LA
  R_INDEX			  : SHORT;								--| PLACE DE LA DONNEE EST RENDUE PAR UPDATE_RES_FILE.
begin												--| RMV_RES_FAILED POUR LA "ROM", UN FICHIER EN LECTURE
  CHANGEMENT;											--| LOT 6L
  CHERCHE_REF( THE_RESOURCE, HMAP, R_INDEX );								--| SEULE, UNE RESSOURCE PROTEGEE
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if not MODIFIABLE( HMAP ) or else HMAP.all.all.T( R_INDEX ).ATTRS( RES_PROTECTED ) then
    raise RMV_RES_FAILED;
  end if;
  declare
    N			  : constant NATURAL	  := MAPS.GET_HANDLE_SIZE( HMAP );
    NT			  : constant NATURAL	  := NATURAL( NB_TYPES( HMAP ) );
    R			  : constant NATURAL	  := NATURAL( R_INDEX );
    IT			  : constant NATURAL	  := NATURAL( TYPE_DE( HMAP, R_INDEX ) );
    OFS_NOM		  : constant LONG		  := HMAP.all.all.T( R_INDEX ).OFS_IN_NAME;
    RETRAIT		  : NATURAL		  := 1;						--| 2 SI SON TYPE DISPARAIT AVEC ELLE
    ANCIEN		  : MAP_ELTS_ARRAY( 1 .. SHORT( N ) );
    function  DEBUT		  ( X :RES_IDX ) return RES_IDX is						--| NOUVEL INDICE D'UNE PREMIERE REFERENCE DE TYPE
    begin
      if NATURAL( X ) > R then
        return RES_IDX( SHORT( X ) - SHORT( RETRAIT ) );
      end if;
      return RES_IDX( SHORT( X ) - SHORT( RETRAIT - 1 ) );
    end DEBUT;
    function  FIN		  ( X :RES_IDX ) return RES_IDX is						--| NOUVEL INDICE D'UNE DERNIERE REFERENCE DE TYPE
    begin
      if NATURAL( X ) >= R then
        return RES_IDX( SHORT( X ) - SHORT( RETRAIT ) );
      end if;
      return RES_IDX( SHORT( X ) - SHORT( RETRAIT - 1 ) );
    end FIN;
  begin
    MEMORY.H_CLR_R_BIT( THE_RESOURCE );
    for I in ANCIEN'RANGE loop
      ANCIEN( I ) := HMAP.all.all.T( I );
    end loop;
    if ANCIEN( SHORT( IT ) ).I_FIRST_REF = ANCIEN( SHORT( IT ) ).I_LAST_REF then
      RETRAIT := 2;
    end if;
    declare
      NOUVEAU		  : MAP_ELTS_ARRAY( 1 .. SHORT( N - RETRAIT ) );
      K			  : SHORT			  := 0;
    begin
      for I in 1 .. NT loop
        if RETRAIT = 1 or I /= IT then
          K := K + 1;
          NOUVEAU( K ) := ANCIEN( SHORT( I ) );
          NOUVEAU( K ).I_FIRST_REF := DEBUT( ANCIEN( SHORT( I ) ).I_FIRST_REF );
          NOUVEAU( K ).I_LAST_REF  := FIN( ANCIEN( SHORT( I ) ).I_LAST_REF );
        end if;
      end loop;
      if N = RETRAIT then										--| LA CARTE EST VIDE : COMME CELLE D'UN FICHIER NEUF (ON
        HMAP.all.all.E.FIRST_RES_REF := 2;								--| POSAIT 1, ET UPDATE_RES_FILE LISAIT UN ELEMENT QUI
      else											--| N'EXISTE PAS)
        HMAP.all.all.E.FIRST_RES_REF := K + 1;
      end if;
      for I in NT + 1 .. N loop
        if I /= R then
          K := K + 1;
          NOUVEAU( K ) := ANCIEN( SHORT( I ) );
        end if;
      end loop;
      MAPS.SET_HANDLE_SIZE( HMAP, N - RETRAIT );
      for I in NOUVEAU'RANGE loop
        HMAP.all.all.T( I ) := NOUVEAU( I );
      end loop;
    end;
    RETIRE_NOM( HMAP, OFS_NOM );									--| PLUS AUCUNE REFERENCE NE DESIGNE SON NOM
    HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;
  end;
end	RMVE_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure		ECRIT_REF		( HMAP :MAPS.HDL; R :SHORT ) is				--| ECRIT UNE RESSOURCE MODIFIEE : A SA PLACE SI ELLE
												--| TIENT DANS L'ANCIENNE, SINON A LA FIN DU FICHIER. ELLE
  H			  : constant HDL		  := HMAP.all.all.T( R ).H;				--| REDEVIENT PURGEABLE SI SON ATTRIBUT LE DIT. UNE POIGNEE
  TAILLE, OFS		  : NATURAL;								--| VIDE N'EST PAS ECRITE (ELLE L'ETAIT, AVEC UNE TAILLE
begin												--| NULLE), NI UNE RESSOURCE PROTEGEE
  if not HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) or HMAP.all.all.T( R ).ATTRS( RES_PROTECTED ) then
    return;
  end if;
  if H = null or else H.all = NULL_ADDRESS then
    return;
  end if;
  TAILLE := NATURAL( GET_HANDLE_SIZE( H ) );
  if TAILLE <= TAILLE_DISQUE( HMAP, R ) then
    ECRIT_CORPS( HMAP.all.all.E.R_FILE, NATURAL( HMAP.all.all.T( R ).OFS_IN_DATA ), H, TAILLE );
  else
    AJOUTE_CORPS( HMAP, H, TAILLE, OFS );
    HMAP.all.all.T( R ).OFS_IN_DATA := BITS24( OFS );
  end if;
  HMAP.all.all.T( R ).ATTRS( RES_CHANGED ) := FALSE;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED )   := TRUE;
  if HMAP.all.all.T( R ).ATTRS( RES_PURGEABLE ) then
    HPURGE( H );
  end if;
end	ECRIT_REF;
--______________________________________________________________________________________________________________________
          procedure		ECRIT_CARTE	( HMAP :MAPS.HDL ) is					--| TASSE LES DONNEES ET ECRIT LA CARTE (COMPACT_RES_FILE
												--| ETAIT VIDE). 1) LA TAILLE ET LA PLACE FINALE DE CHAQUE
  FILE			  : constant FILE_TYPE	  := HMAP.all.all.E.R_FILE;				--| DONNEE, DANS L'ORDRE DU FICHIER ; SI LE FICHIER DOIT
  N			  : constant SHORT		  := NB_ELTS( HMAP );				--| GRANDIR, IL LE FAIT MAINTENANT : UN VOLUME PLEIN LEVE
  NT			  : constant SHORT		  := NB_TYPES( HMAP );				--| USE_ERROR AVANT QUE RIEN NE SOIT TOUCHE. 2) LES
  NR			  : constant SHORT		  := N - NT;					--| DONNEES GLISSENT VERS LE BAS, LA CARTE EST ECRITE A
  AVANT			  : constant NATURAL	  := FILES.SIZE( FILE );				--| LEUR SUITE, SANS ADRESSE NI INDICATEUR DE MEMOIRE,
  ORDRE			  : array ( SHORT range 1 .. NR ) of SHORT;					--| PUIS LES NOMS, LE POINTEUR, ET LE FICHIER EST COUPE
  TAILLES			  : array ( SHORT range 1 .. NR ) of NATURAL;
  POIGNEES		  : array ( SHORT range 1 .. NR ) of HDL;
  MODIFIEES		  : array ( SHORT range 1 .. NR ) of BOOLEAN;
  SUIVANTE		  : constant MAPS.HDL	  := HMAP.all.all.NEXT;
  ATTRS			  : constant RES_FILE_ATTRS	  := HMAP.all.all.E.RF_ATTRS;
  NOMS			  : constant HDL		  := HMAP.all.all.E.NAMES;				--| LE BLOC DES NOMS EST ECRIT APRES LA CARTE
  TN			  : constant NATURAL	  := NATURAL( HMAP.all.all.E.NAMES_SIZE );
  POS			  : NATURAL		  := PREMIERE_DONNEE;
  TOTAL			  : NATURAL;
  X			  : SHORT;
  J			  : SHORT;
  procedure RETABLIT is
  begin
    for I in SHORT range 1 .. NR loop
      HMAP.all.all.T( NT + I ).H := POIGNEES( I );
      HMAP.all.all.T( NT + I ).ATTRS( RES_CHANGED ) := MODIFIEES( I );
    end loop;
    HMAP.all.all.NEXT       := SUIVANTE;
    HMAP.all.all.E.R_FILE   := FILE;
    HMAP.all.all.E.RF_ATTRS := ATTRS;
    HMAP.all.all.E.NAMES    := NOMS;
    HUNLOCK( MAPS.TO_HDL( HMAP ) );
  end RETABLIT;
begin
  for I in SHORT range 1 .. NR loop									--| LES REFERENCES, TRIEES PAR PLACE DANS LE FICHIER
    ORDRE( I ) := NT + I;
  end loop;
  for I in SHORT range 2 .. NR loop
    X := ORDRE( I );
    J := I;
    while J > 1 and then HMAP.all.all.T( ORDRE( J - 1 ) ).OFS_IN_DATA > HMAP.all.all.T( X ).OFS_IN_DATA loop
      ORDRE( J ) := ORDRE( J - 1 );
      J := J - 1;
    end loop;
    ORDRE( J ) := X;
  end loop;
  for I in SHORT range 1 .. NR loop
    TAILLES( I ) := TAILLE_DISQUE( HMAP, ORDRE( I ) );
    if NATURAL( HMAP.all.all.T( ORDRE( I ) ).OFS_IN_DATA ) < POS then						--| DEUX DONNEES QUI SE RECOUVRENT
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    POS := POS + OCTETS_LONG + TAILLES( I );
  end loop;
  TOTAL := POS + OCTETS_CARTE( N ) + TN;
  if TOTAL > AVANT then
    FILES.SET_SIZE( FILE, TOTAL );
  end if;
  POS := PREMIERE_DONNEE;
  for I in SHORT range 1 .. NR loop
    if NATURAL( HMAP.all.all.T( ORDRE( I ) ).OFS_IN_DATA ) /= POS then
      DEPLACE( FILE, NATURAL( HMAP.all.all.T( ORDRE( I ) ).OFS_IN_DATA ), POS, OCTETS_LONG + TAILLES( I ) );
      HMAP.all.all.T( ORDRE( I ) ).OFS_IN_DATA := BITS24( POS );
    end if;
    POS := POS + OCTETS_LONG + TAILLES( I );
  end loop;
  HMAP.all.all.E.RH_COPY := ( IDX_DATA => 257, IDX_MAP => LONG( POS ), MAP_LAST => N, NAMES_LENGTH => LONG( TN ) );
  for I in SHORT range 1 .. NR loop									--| L'IMAGE ECRITE N'A NI POIGNEE, NI CHAINAGE, NI
    POIGNEES( I )  := HMAP.all.all.T( NT + I ).H;								--| FICHIER, NI INDICATEUR DE MODIFICATION
    MODIFIEES( I ) := HMAP.all.all.T( NT + I ).ATTRS( RES_CHANGED );
    HMAP.all.all.T( NT + I ).H := null;
    HMAP.all.all.T( NT + I ).ATTRS( RES_CHANGED ) := FALSE;
  end loop;
  HMAP.all.all.NEXT	    := null;
  HMAP.all.all.E.R_FILE := SYS_RES_FILE;
  HMAP.all.all.E.NAMES  := null;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := FALSE;
  HMAP.all.all.E.RF_ATTRS( MAP_COMPACT ) := FALSE;
  HLOCK( MAPS.TO_HDL( HMAP ) );
  declare
    subtype A_MAP		  is MAPS.OBJET( HMAP.all.all.PREMIER, HMAP.all.all.DERNIER );
    procedure OUTPUT_RES_MAP	  is new FILES.OUTPUT( A_MAP );
  begin
    SET_INDEX( FILE, POS );
    OUTPUT_RES_MAP( FILE, HMAP.all.all );
  exception
    when others =>
      RETABLIT;
      raise;
  end;
  RETABLIT;
  if TN > 0 then
    ECRIT_NOMS( FILE, POS + OCTETS_CARTE( N ), NOMS, TN );
  end if;
  SET_INDEX( FILE, 257 );
  OUTPUT_LONG( FILE, RMAP );
  OUTPUT_LONG( FILE, LONG( POS ) );
  OUTPUT_LONG( FILE, LONG( N ) );
  if FILES.SIZE( FILE ) > TOTAL then
    FILES.SET_SIZE( FILE, TOTAL );
  end if;
end	ECRIT_CARTE;
--______________________________________________________________________________________________________________________
          procedure		UPDATE_RES_FILE	( FILE :in out FILE_TYPE ) is					--| ECRIT LES RESSOURCES MODIFIEES ET LA CARTE, SI ELLE A
												--| CHANGE, PUIS VIDE LES TAMPONS DU FICHIER. RIEN N'EST
  HMAP			  : constant MAPS.HDL	  := CARTE_DE( FILE );				--| ECRIT POUR UN FICHIER EN LECTURE SEULE. SI L'ECRITURE
begin												--| ECHOUE, LA CARTE RESTE "CHANGEE" : ON PEUT RECOMMENCER
  if HMAP = null then
    raise RES_F_NOT_FOUND;
  end if;
  if not HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) or HMAP.all.all.E.RF_ATTRS( MAP_READ_ONLY ) then
    return;
  end if;
  for R in SHORT range NB_TYPES( HMAP ) + 1 .. NB_ELTS( HMAP ) loop
    ECRIT_REF( HMAP, R );
  end loop;
  ECRIT_CARTE( HMAP );
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := FALSE;
  HMAP.all.all.E.RF_ATTRS( MAP_COMPACT ) := FALSE;
  FILES.FLUSH_FILE( FILE );
end	UPDATE_RES_FILE;
--______________________________________________________________________________________________________________________
          procedure		WRITE_RESOURCE	( THE_RESOURCE :HDL ) is					--| ECRIT TOUT DE SUITE UNE RESSOURCE MODIFIEE
  HMAP			  : MAPS.HDL;
  R			  : SHORT;
begin
  CHERCHE_REF( THE_RESOURCE, HMAP, R );
  if HMAP = null then
    raise RES_NOT_FOUND;
  end if;
  if MODIFIABLE( HMAP ) then
    ECRIT_REF( HMAP, R );
  end if;
end	WRITE_RESOURCE;
--______________________________________________________________________________________________________________________
          procedure		SET_RES_PURGE	( INSTALL :BOOLEAN ) is					--| SANS OBJET : UNE RESSOURCE MODIFIEE N'EST PAS
begin null;											--| PURGEABLE TANT QU'ELLE N'EST PAS ECRITE
end	SET_RES_PURGE;										--| (CHANGED_RESOURCE)
--|#####################################################################################################################
                                        --        ADVANCED ROUTINES
--______________________________________________________________________________________________________________________
          function		GET_RES_FILE_ATTRS	( FILE :FILE_TYPE ) return RES_FILE_ATTRS is
  HMAP			  : constant MAPS.HDL	  := CARTE_DE( FILE );
begin
  if HMAP = null then
    raise RES_F_NOT_FOUND;
  end if;
  return HMAP.all.all.E.RF_ATTRS;
end	GET_RES_FILE_ATTRS;
--______________________________________________________________________________________________________________________
          procedure		SET_RES_FILE_ATTRS	( FILE :in out FILE_TYPE; ATTRS :RES_FILE_ATTRS ) is		--| ROM_FILE N'EST PAS UN ATTRIBUT QUE L'ON POSE
  HMAP			  : constant MAPS.HDL	  := CARTE_DE( FILE );
begin
  if HMAP = null then
    raise RES_F_NOT_FOUND;
  end if;
  HMAP.all.all.E.RF_ATTRS := ATTRS;
  HMAP.all.all.E.RF_ATTRS( ROM_FILE ) := FALSE;
end	SET_RES_FILE_ATTRS;
--|#####################################################################################################################

begin

  ROM_MAP_HDL.all.all.E.RH_COPY	:= (
         	IDX_DATA	=> ROM_DATA.PAT_LST_0'POSITION,
          	IDX_MAP	=> ROM_DATA.MAP'POSITION,
		MAP_LAST	=> 36,
		NAMES_LENGTH	=> 0
          	);
  ROM_MAP_HDL.all.all.E.RF_ATTRS := (MAP_CHANGED..MAP_READ_ONLY => FALSE, ROM_FILE=> TRUE);
  ROM_MAP_HDL.all.all.E.FIRST_RES_REF := 9;								--| ATTENTION A MODIFIER SI L'ON AJOUTE UN TYPE DE RESOURCE !
         
  ROM_MAP_HDL.all.all.NEXT	:= null;
  ROM_MAP_HDL.all.all.E.R_FILE := SYS_RES_FILE;								--| LOT 6J : UN FICHIER FERME (LE CHAMP N'ETAIT PAS INITIALISE)
  ROM_MAP_HDL.all.all.E.NAMES := null;									--| LOT 6J : LES RESSOURCES DE LA "ROM" N'ONT PAS DE NOM
  ROM_MAP_HDL.all.all.E.NAMES_SIZE := 0;
         
  ROM_MAP_HDL.all.all.T	:= (
         1 => (	ELT_TYP	=> RES_TYP,
     	    	R_TYP		=> ('P','A','T','#'),
     	    	I_FIRST_REF	=> 9,
     	    	I_LAST_REF	=> 9
		),
         2 => (	ELT_TYP	=> RES_TYP,
         		R_TYP		=> ('C','U','R','S'),
         		I_FIRST_REF	=> 10,
         		I_LAST_REF	=> 14
         ),
         3 => (	ELT_TYP	=> RES_TYP,
         		R_TYP		=> ('I','C','O','N'),
         		I_FIRST_REF	=> 15,
		I_LAST_REF	=> 23
         ),
         4 => (	ELT_TYP	=> RES_TYP,
   	      	R_TYP		=> ('F','O','N','T'),
		I_FIRST_REF	=> 24,
		I_LAST_REF	=> 26
         ),
         5 => (	ELT_TYP	=> RES_TYP,
         		R_TYP		=> ('D','R','V','R'),
		I_FIRST_REF	=> 27,
		I_LAST_REF	=> 29
         ),
         6 => (	ELT_TYP	=> RES_TYP,
         		R_TYP	=> ('D','L','O','G'),
		I_FIRST_REF	=> 30,
		I_LAST_REF	=> 34
         ),
         7 => (	ELT_TYP	=> RES_TYP,
         		R_TYP	=> ('S','T','R','#'),
		I_FIRST_REF	=> 35,
		I_LAST_REF	=> 36
         ),
         8 => (	ELT_TYP	=> RES_TYP,
         		R_TYP	=> ('S','T','R',' '),
         		I_FIRST_REF	=> 2,
         		I_LAST_REF	=> 1
         ),
         
         9 => (	ELT_TYP		=> RES_REF,								--| LA PAT# ID=0
         		ID		=> 0,
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_0'POSITION,
         		H		=> null
         	),
         10 => (	ELT_TYP		=> RES_REF,								--| LE CURS_ARROW ID 0
         		ID		=> TOOL_UTILS.ARROW_CURSOR_ID,
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_1'POSITION,
         		H		=> null
         	),
         11 => (	ELT_TYP		=> RES_REF,								--| LE CURS_IBEAM ID 1
         		ID		=> TOOL_UTILS.IBEAM_CURSOR_ID,
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_2'POSITION,
         		H	=> null
         		),
         12 => (	ELT_TYP	=> RES_REF,								--| LE CURS_CROSS ID 2
         		ID	=> TOOL_UTILS.CROSS_CURSOR_ID,
		OFS_IN_NAME	=> -1,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_3'POSITION,
         		H	=> null
         		),
         13 => (	ELT_TYP	=> RES_REF,								--| LE CURS_PLUS ID 3
         		ID	=> TOOL_UTILS.PLUS_CURSOR_ID,
		OFS_IN_NAME	=> -1,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_4'POSITION,
         		H	=> null
         	),
         14 => (	ELT_TYP	=> RES_REF,								--| LE CURS_WATCH ID 4
         		ID	=> TOOL_UTILS.WATCH_CURSOR_ID,
		OFS_IN_NAME	=> -1,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_5'POSITION,
         		H	=> null
         	),
         15 => (	ELT_TYP	=> RES_REF,								--| L'ICONE DISQUE
         		ID	=> TOOL_UTILS.DISK_ICON_ID,
		OFS_IN_NAME	=> -1,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_6'POSITION,
         		H	=> null
         		),
         16 => (	ELT_TYP	=> RES_REF,								--| L'ICONE TRASH
         		ID	=> TOOL_UTILS.TRASH_ICON_ID,
		OFS_IN_NAME	=> -1,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_7'POSITION,
         		H	=> null
         		),
         17 => (	ELT_TYP	=> RES_REF,								--| L'ICONE FOLDER
         		ID	=> TOOL_UTILS.FOLDER_ICON_ID,
		OFS_IN_NAME	=> -1,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_8'POSITION,
         		H	=> null
         		),
         18 => (	ELT_TYP	=> RES_REF,								--| L'ICONE FILE
         		ID	=> TOOL_UTILS.FILE_ICON_ID,
		OFS_IN_NAME	=> -1,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_9'POSITION,
         		H	=> null
         		),
         19 => (	ELT_TYP	=> RES_REF,								--| L'ICONE APPL
         		ID	=> TOOL_UTILS.APPL_ICON_ID,
		OFS_IN_NAME	=> -1,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_10'POSITION,
         		H	=> null
         		),
         20 => (	ELT_TYP	=> RES_REF,								--| L'ICONE ALERT
         		ID	=> TOOL_UTILS.ALERT_ICON_ID,
		OFS_IN_NAME	=> -1,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_11'POSITION,
         		H	=> null
         		),
         21 => (	ELT_TYP	=> RES_REF,								--| L'ICONE CAUTION
         		ID	=> TOOL_UTILS.CAUTION_ICON_ID,
		OFS_IN_NAME	=> -1,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_12'POSITION,
         		H	=> null
         		),
         22 => (	ELT_TYP	=> RES_REF,								--| L'ICONE  NOTE
         		ID	=> TOOL_UTILS.NOTE_ICON_ID,
		OFS_IN_NAME	=> -1,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_13'POSITION,
         		H	=> null
         		),
         23 => (	ELT_TYP	=> RES_REF,								--| LOT 5H : L'ICONE CORBEILLE PLEINE
			ID	=> TOOL_UTILS.TRASH_FULL_ICON_ID,
			OFS_IN_NAME	=> -1,
			ATTRS	=> (others=>FALSE),
			OFS_IN_DATA	=> ROM_DATA.T_27'POSITION,
			H	=> null
			),
         24 => (	ELT_TYP	=> RES_REF,								--| LA POLICE CHICAGO 12 (N° 0)
         		ID		=> 12,	--| 128 * 0 + 12
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (RES_PRELOAD=> TRUE, others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_14'POSITION,
         		H		=> null
         		),
         25 => (	ELT_TYP	=> RES_REF,								--| LA POLICE GENEVA 9 (N° 3)
         		ID		=> 128 * 3 + 9,
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_15'POSITION,
         		H		=> null
         		),
         26 => (	ELT_TYP	=> RES_REF,								--| LA POLICE MONACO 9 (N° 4)
         		ID		=> 128 * 4 + 9,
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_16'POSITION,
         		H		=> null
         		),
         27 => (	ELT_TYP	=> RES_REF,								--| LE PILOTE SOURIS (DRVR 0)
         		ID		=> 0,
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_17'POSITION,
         		H		=> null
         		),
         28 => (	ELT_TYP	=> RES_REF,								--| LE PILOTE CLAVIER (DRVR 1)
         		ID		=> 1,
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_18'POSITION,
         		H		=> null
         		),
         29 => (	ELT_TYP	=> RES_REF,								--| LE PILOTE FLOPPY (DRVR 2)
         		ID		=> 2,
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_19'POSITION,
         		H	=> null
         		),
         	
         30 => (	ELT_TYP		=> RES_REF,							--| DLOG -1 :
         		ID		=> -1,
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_20'POSITION,
         		H		=> null
         		),
         31 => (	ELT_TYP		=> RES_REF,							--| DLOG -2 :
         		ID		=> -2,
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_21'POSITION,
         		H		=> null
         		),
         32 => (	ELT_TYP		=> RES_REF,							--| DLOG -3 :
         		ID		=> -3,
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_22'POSITION,
         		H		=> null
         		),
         33 => (	ELT_TYP		=> RES_REF,							--| DLOG -4 :
         		ID		=> -4,
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_23'POSITION,
         		H		=> null
         		),
         34 => (	ELT_TYP		=> RES_REF,							--| DLOG -5 :
         		ID		=> -5,
		OFS_IN_NAME	=> -1,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_24'POSITION,
         		H	=> null
         		),
         35 => (	ELT_TYP	=> RES_REF,								--| STR# -1
         		ID	=> -1,
		OFS_IN_NAME	=> -1,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_25'POSITION,
         		H	=> null
         		),
         36 => (	ELT_TYP	=> RES_REF,								--| STR# -2
         		ID	=> -2,
		OFS_IN_NAME	=> -1,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_26'POSITION,
         		H	=> null
         		)
         );

  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_RESOURCES ) := RESOURCES_TOC'ADDRESS;				--| PORTER L'ADRESSE DE TOC RESOURCES DANS LA TABLE DES TOCS DU SYSTEME
  end if;

--======================================================================================================================
end IMPL;
