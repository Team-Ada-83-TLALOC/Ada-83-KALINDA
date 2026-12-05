with SYSTEM, UNCHECKED_CONVERSION;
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
  subtype TFONT_REC_CHICAGO_12	is FONTS.FONT_REC( CHAR'VAL( 0), CHAR'VAL( 252), 645, 15 );
  subtype TFONT_REC_GENEVA_9		is FONTS.FONT_REC( CHAR'VAL( 0), CHAR'VAL( 252), 460, 12 );
  subtype TFONT_REC_MONACO_9		is FONTS.FONT_REC( CHAR'VAL( 0), CHAR'VAL( 252), 478, 11 );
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
    
  ROM_HEADER	: constant RES_FILE_HEADER	:= ( IDX_DATA => 100, IDX_MAP => 100, MAP_LAST => 2 );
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
      LAST_CHAR	=> CHAR'VAL( 252 ),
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
      601,   601,   601,   601,   601,   607,   617,   617,   617,   617,   623,   623,   629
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
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  1,  8),(  1, 12),( -1, -1),( -1, -1),( -1, -1),(  1,  8),( -1, -1),(  1,  8),(  1,  8)
      )
      ),
  T_15	=> ( TFONT_REC_GENEVA_9'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      FONT_REC_GENEVA_9	=> (
      FIRST_CHAR	=> CHAR'VAL( 0 ),
      LAST_CHAR	=> CHAR'VAL( 252 ),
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
      430,   430,   430,   430,   430,   434,   441,   441,   441,   441,   445,   445,   449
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
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  0,  5),(  0,  8),( -1, -1),( -1, -1),( -1, -1),(  0,  5),( -1, -1),(  0,  5),(  0,  5)
      )
      ),
      
  T_16	=> ( TFONT_REC_MONACO_9'SIZE + SYSTEM.STORAGE_UNIT-1 ) / SYSTEM.STORAGE_UNIT,
      FONT_REC_MONACO_9	=> (
      FIRST_CHAR	=> CHAR'VAL( 0 ),
      LAST_CHAR	=> CHAR'VAL( 252 ),
      COL		=>  478, 
      F_RECT_HEIGHT	=>  11, 
      FNT_TYPE	=> FONTS.PROPORTIONNELLE,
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
      447,   447,   447,   447,   447,   452,   457,   457,   457,   457,   462,   462,   467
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
      ( -1, -1),( -1, -1),( -1, -1),( -1, -1),(  0,  6),(  0,  6),( -1, -1),( -1, -1),( -1, -1),(  0,  6),( -1, -1),(  0,  6),(  0,  6)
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
      		CAN	=> (others=> FALSE),	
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
      		CAN	=> (others=> FALSE),	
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
      		CAN	=> (others=> FALSE),	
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

--______________________________________________________________________________________________________________________

	function		INIT_RESOURCES		return SHORT is

begin
  return 0;
end;

--______________________________________________________________________________________________________________________
					
	procedure		RSRC_ZONE_INIT		is

begin null;
end;
      
      -- OPENING AND CLOSING RESOURCE FILES
      
  procedure OUTPUT_RES_FILE_HEADER	is new FILES.OUTPUT ( RES_FILE_HEADER );
  procedure OUTPUT_LONG		is new FILES.OUTPUT ( LONG );
   
  procedure INPUT_RES_FILE_HEADER	is new FILES.INPUT ( RES_FILE_HEADER );
  procedure INPUT_LONG		is new FILES.INPUT ( LONG );
      
--______________________________________________________________________________________________________________________




  procedure			CREATE_RES_FILE		( FILE_NAME :STRING;
							  IN_FOLDER :FOLDER := NO_FOLDER )
  is
    RF		: FILE_TYPE;
    F_NAME	: STRING( 1 .. FILE_NAME'LENGTH+1 );							--| VARIABLE INTERMEDIAIRE POUR EVITER UN APPEL SYSTEM_CONCAT DU COMPILATEUR
    RF_H		: RES_FILE_HEADER			:= ( IDX_DATA => 257, IDX_MAP => 257, MAP_LAST => 0 );	--| ENTETE DE FICHIER RESOURCE, LE CONTENU COMMENCE APRES 256 OCTETS
  begin
    F_NAME( 1 ) := '#'; F_NAME( 2.. F_NAME'LAST ) := FILE_NAME;						--| AJOUTER UN CARACTERE DISTINCTIF DEVANT LE NOM POUR LA BRANCHE RESSOURCE
    FILES.CREATE( F_NAME, IN_FOLDER );									--| CREER LE FICHIER
    FILES.OPEN( RF, INOUT_FILE, F_NAME, FROM_FOLDER=> IN_FOLDER );						--| L OUVRIR

    OUTPUT_RES_FILE_HEADER( RF, RF_H );									--| ECRIRE L ENTETE DE FICHIER RESOURCE

    FILES.SET_INDEX( RF, 257 );									--| SE PLACER SUR LE DEBUT DE LA PARTIE SIGNIFICATIVE, OCTET 257
    declare
      subtype A_MAP	is MAPS.OBJET( 2, 1 );								--| TYPE CARTOGRAPHIE MINIMALE VIDE (INDICES DE TABLE INVERSES)
      AM		: A_MAP;										--| CARTOGRAPHIE MINIMALE
      procedure OUTPUT_RES_MAP is new FILES.OUTPUT( A_MAP );						--| PROCEDURE ECRITURE DE CARTOGRAPHIE
    begin
      AM.E.RH_COPY	     := RF_H;									--| COPIE DE L ENTETE
      AM.E.RF_ATTRS	     := (others=> FALSE);								--| PAS D ATTRIBUTS
      AM.E.FIRST_RES_REF := 2;									--| INIT PREMIERE REFERENCE RESSOURCE
      AM.NEXT	     := null;									--| PAS DE CHAINAGE
      OUTPUT_RES_MAP( RF, AM );									--| ECRIRE LA CARTOGRAPHIE
    end;

    FILES.CLOSE( RF );										--| FERMETURE DU FICHIER CREE

  end	CREATE_RES_FILE;


      

	procedure		LIRE_RES_SIZE	( THE_MAP :MAPS.HDL; THE_REF :in MAP_ELT; THE_SIZE :out NATURAL )	--| LIT LA TAILLE D UNE RESSOURCE

  is
    FILE	: FILES.FILE_TYPE	renames THE_MAP.all.all.E.R_FILE;						--| RENOMMAGE COMMODE
    T	: LONG;
  begin
    SET_INDEX( FILE, POSITIVE( THE_REF.OFS_IN_DATA ) );							--| SE PLACER AU BON ENDROIT SUR LE FICHIER
    INPUT_LONG( FILE, T );										--| LIRE LA TAILLE DE LA RESSOURCE
    THE_SIZE := NATURAL( T );										--| RENDRE CETTE TAILLE EN NATUREL

  end	LIRE_RES_SIZE;




	procedure		LOAD_RES_BODY	( THE_MAP :MAPS.HDL; THE_REF :in out MAP_ELT )			--| CHARGE UN BLOC RESSOURCE

  is
    SIZE		: NATURAL;
    FILE		: FILES.FILE_TYPE		renames THE_MAP.all.all.E.R_FILE;				--| RENOMMAGE COMMODE
  begin
    LIRE_RES_SIZE( THE_MAP, THE_REF, SIZE );								--| LIRE LA TAILLE DE LA RESSOURCE
    declare
      subtype B_ARRAY		is UBYTE_ARRAY (1..SIZE);						--| UN TAMPON DE LA BONNE TAILLE
      procedure INPUT_B_ARRAY		is new FILES.INPUT ( B_ARRAY );					--| PROCEDURE DE LECTURE
      H				: constant HDL		:= MEMORY.NEW_HANDLE( LONG( SIZE ) * 8 );	--| BLOC RESSOURCE NON TYPE DE LA TAILLE LUE
      B				: B_ARRAY;							--| SES OCTETS, A L'ADRESSE DU BLOC : UN BLOC TYPE
				  for B use at H.all;						--| (HANDLES) A SON CONTENU O EN TETE, MAIS GNAT RANGE
    begin												--| UN COMPOSANT DE TAILLE DYNAMIQUE (B_ARRAY) APRES NEXT :
      INPUT_B_ARRAY( FILE, B );									--| LIRE DANS UN B_ARRAYS.HANDLES DECALAIT LES DONNEES
      THE_REF.H := H;										--| POIGNEE NON TYPEE DANS LE RES_REF
    end;

  end	LOAD_RES_BODY;




	procedure		OPEN_RES_FILE	( FILE :in out FILE_TYPE; FILE_NAME :STRING;
					  IN_FOLDER :FOLDER := NO_FOLDER )
  is


    RF_H		: RES_FILE_HEADER;
    F_NAME	: STRING( 1 .. FILE_NAME'LENGTH+1 );							--| VARIABLE INTERMEDIAIRE POUR EVITER UN APPEL SYSTEM_CONCAT DU COMPILATEUR
  begin
    F_NAME( 1 ) := '#'; F_NAME( 2.. F_NAME'LAST ) := FILE_NAME;						--| AJOUTER UN CARACTERE DISTINCTIF DEVANT LE NOM POUR LA BRANCHE RESSOURCE
    FILES.OPEN( FILE, INOUT_FILE, F_NAME, FROM_FOLDER=> IN_FOLDER );						--| OUVRIR LE FICHIER RESSOURCES
    INPUT_RES_FILE_HEADER( FILE, RF_H );								--| LIRE L ENTETE
    FILES.SET_INDEX( FILE, 257 );									--| LA CARTE EST OU L'INDIQUE LE POINTEUR "RMAP" ECRIT PAR
    declare											--| UPDATE_RES_FILE A L'OCTET 257 (L'ENTETE, A L'OCTET 0, NE
      MARQUE, IDX, NB	: LONG;									--| PEUT PAS ETRE RECRIT : SET_INDEX N'Y RAMENE PAS) ;
    begin												--| SANS POINTEUR (FICHIER JAMAIS MIS A JOUR), LA CARTE
      INPUT_LONG( FILE, MARQUE );									--| EST A L'OCTET 257
      if MARQUE = RMAP then
        INPUT_LONG( FILE, IDX );
        INPUT_LONG( FILE, NB );
        RF_H.IDX_MAP  := IDX;
        RF_H.MAP_LAST := SHORT( NB );
      else
        RF_H.IDX_MAP  := 257;
      end if;
    end;

    declare
      HMAP	: MAPS.HDL		:= MAPS.NEW_HANDLE ( NATURAL( RF_H.MAP_LAST ) );			--| ALLOCATION D UNE CARTOGRAPHIE DE TAILLE IDOINE
      AGLOBS	: APROG_TASK_GLOBS		:= GLOBS( GADR( NOYAU.CUR_TSK ) );
    begin

      FILES.SET_INDEX( FILE, NATURAL( RF_H.IDX_MAP ) );							--| SE PLACER SUR LA CARTE

		LECTURE_CARTO:
      declare
        subtype A_MAP	is MAPS.OBJET(HMAP.all.all.PREMIER, HMAP.all.all.DERNIER);				--| TYPE MODELE POUR LECTURE DE LA CARTOGRAPHIE
        procedure INPUT_RES_MAP	is new FILES.INPUT( A_MAP );						--| PROCEDURE DE LECTURE DE CETTE CARTO
      begin
        INPUT_RES_MAP( FILE, HMAP.all.all );								--| LIRE LA CARTO
      end LECTURE_CARTO;
      HMAP.all.all.E.R_FILE := FILE;									--| LE FICHIER OUVERT (LE CHAMP LU SUR LE DISQUE EST CELUI DE LA
												--| CREATION : SUR UNE COPIE DU VOLUME OU APRES UN REMONTAGE, IL
												--| DESIGNAIT UN AUTRE FICHIER, ET CLOSE_RES_FILE NE TROUVAIT PAS
												--| LA CARTOGRAPHIE)
      for IR in HMAP.all.all.E.FIRST_RES_REF .. HMAP.all.all.T'LAST loop					--| LES POIGNEES ECRITES AVEC LA CARTE N'ONT PLUS DE SENS :
        HMAP.all.all.T( IR ).H := null;									--| LES RESSOURCES SERONT CHARGEES A LA DEMANDE
        HMAP.all.all.T( IR ).ATTRS( RES_CHANGED ) := FALSE;
      end loop;
      HMAP.all.all.E.RH_COPY := RF_H;									--| LA COPIE D'ENTETE LUE AVEC LA CARTE PEUT ETRE ANCIENNE
      if RF_H.IDX_MAP = 257 then									--| SANS POINTEUR, LES DONNEES AJOUTEES IRONT EN FIN DE
        HMAP.all.all.E.RH_COPY.IDX_MAP := LONG( FILES.SIZE( FILE ) );						--| FICHIER, APRES LA CARTE ET LES DONNEES EXISTANTES
      end if;
      if HMAP.all.all.E.RH_COPY.IDX_MAP < 269 then							--| ET JAMAIS SUR LE POINTEUR (257 + 3 LONG)
        HMAP.all.all.E.RH_COPY.IDX_MAP := 269;
      end if;

      HMAP.all.all.NEXT := AGLOBS.all.RES_GLOBS.TOP_MAP;							--| CHAINER LA CARTOGRAPHIE TOP
      AGLOBS.all.RES_GLOBS.TOP_MAP := HMAP;								--| METTRE A JOUR LA TOP A CELLE JUSTE OUVERTE
      AGLOBS.all.RES_GLOBS.CUR_MAP := HMAP;								--| ET LA COURANTE

		PRECHARGES:
      for IR in HMAP.all.all.E.FIRST_RES_REF ..  HMAP.all.all.T'LAST loop					--| PARCOURIR TOUTES LES RESSOURCES
        if  HMAP.all.all.T(IR).ATTRS(RES_PRELOAD) then							--| SI RESSOURCE A PRECHARGER
          LOAD_RES_BODY( HMAP, HMAP.all.all.T( IR ) );							--| CAHRGER LE BLOC RESSOURCE
          if HMAP.all.all.T( IR ).ATTRS( RES_LOCKED ) then							--| SI VERROUILLEE
            HLOCK( HMAP.all.all.T(IR).H );								--| VERROUILLER
          end if;
          if HMAP.all.all.T( IR ).ATTRS( RES_PURGEABLE ) then						--| SI PURGEABLE
            HPURGE( HMAP.all.all.T( IR ).H );								--| PURGEABLE
          end if;
        end if;
      end loop PRECHARGES;
    end;

  end	OPEN_RES_FILE;

      


	procedure		FIND_MAP_BY_FILE		( FILE :FILE_TYPE; THE_MAP, THE_PREC :out MAPS.HDL )	--| TROUVER LA CARTOGRAPHIE QUI VA AVEC UN FICHIER
  is
    use MAPS;
    HMAP		: MAPS.HDL	:= GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;			--| DERNIERE CARTO OUVERTE
    HPREC		: MAPS.HDL	:= null;								--| PRECEDENTE
  begin
    while HMAP /= null loop										--| TANT QUE CARTO DISPO
      if HMAP.all.all.E.R_FILE = FILE then								--| SI LE FICHIER CORRESPOND
        THE_PREC := HPREC; THE_MAP := HMAP;								--| RENDRE LA PRECEDENTE ET CELLE DU FICHIER
        return;											--| FINI
      end if;
      HPREC := HMAP; HMAP := HMAP.all.all.NEXT;								--| SINON CARTO SUIVANTE
    end loop;

  end	FIND_MAP_BY_FILE;




	procedure		CLOSE_RES_FILE		( FILE :in out FILE_TYPE )
  is
  begin
    UPDATE_RES_FILE( FILE );										--| METTRE A JOUR ET VIDER LES TAMPONS
         
    declare
      HMAP, HMAP_PREC	: MAPS.HDL;								--| CARTO ET PRECEDENTE D ICELLE
    begin
      FIND_MAP_BY_FILE( FILE, HMAP, HMAP_PREC );								--| TROUVER LA CARTO DU FICHIER ET SA PRECEDENTE (POUR RECHAINER)

		FREE_HANDLES:
      declare
        T			: MAPS.TABLE_ELEMENTS	renames  HMAP.all.all.T;				--| RENOMMAGE COMMODE DE LA TABLE DES MAP_ELTS
      begin
        for R in HMAP.all.all.E.FIRST_RES_REF..T'LAST loop							--| PARCOURIR TOUTES LES RESSOURCES
          MEMORY.DISPOS_HANDLE( T(R).H );								--| LIBERER LES POIGNEES
        end loop;
      end		FREE_HANDLES;

		UPDATE_MAP_CHAIN:
      declare
        R_GLOBS		: RESOURCES_GLOBS		renames GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS;		--| GLOBALES RESSOURCES
        use MAPS;
      begin											--| FERMETURE DU DEBUT DE LISTE
        if HMAP_PREC /= null then									--| FERMETURE EN MILIEU DE LISTE
          HMAP_PREC.all.all.NEXT := HMAP.all.all.NEXT;							--| RECHAINER LES CARTO POUR CONTOURNER CELLE FERMEE
        else
          R_GLOBS.TOP_MAP := HMAP.all.all.NEXT;
        end if;
        if R_GLOBS.CUR_MAP = HMAP then R_GLOBS.CUR_MAP := HMAP.all.all.NEXT; end if;
      end		UPDATE_MAP_CHAIN;

      MAPS.DISPOS_HANDLE( HMAP );									--| LIBERER LA CARTO FERMEE
    end;
            
    FILES.CLOSE( FILE );										--| FERMER LE FICHIER RESSOURCE

  end	CLOSE_RES_FILE;

     
      

	function		CUR_RES_FILE		return FILE_TYPE is

  begin
    return GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP.all.all.E.R_FILE;					--| RETOUR DE LA VARIABLE GLOBALE CORRESPONDANTE
  end;
      
--|---------------------------------------------------------------------------------------------------------------------

	procedure		FIND_RESOURCE_REF		( THE_RESOURCE :HDL; THE_MAP :out MAPS.HDL; R_INDEX :out RES_IDX ) is	--| TROOUVER LA CARTO ET L INDICE DE RES_REF D UNE POIGNEE RESSOURCE

  use MAPS;
  HMAP		: MAPS.HDL	:= GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP;			--| RENOMMAGE COMMODE POUR LA CARTO COURANTE
begin
  while HMAP /= null loop										--| TANT QUE CARTO DISPO
    declare
      T		: MAPS.TABLE_ELEMENTS	renames  HMAP.all.all.T;					--| RENOMMAGE COMMODE POUR LA TABLE DES MAP_ELTS
    begin
      for R in  HMAP.all.all.E.FIRST_RES_REF..T'LAST loop							--| POUR TOUTES LES RES_REF DE LA CARTO
        if T( R ).H = THE_RESOURCE then									--| SI LA POIGNEE DE RES_REF EST CELLE DONNE
          THE_MAP := HMAP; R_INDEX := R;								--| RENDRE LA CARTO ET L INDICE DE LA RES_REF
          return;											--| FINI
        end if;
      end loop;
      HMAP := HMAP.all.all.NEXT;									--| CARTO SUIVANTE SI TOUTES LES RES_REF VUES ET HDL PAS TROUVEE
    end;
  end loop;
--  RAISE RES_NOT_FOUND;

end	FIND_RESOURCE_REF;


--______________________________________________________________________________________________________________________


	function		HOME_RES_FILE		( THE_RESOURCE :HDL ) return FILE_TYPE is		--| FICHIER RESSOURCE D'UNE POIGNEE RESSOURCE


  THE_MAP		: MAPS.HDL;
  R_INDEX		: RES_IDX;
begin
  FIND_RESOURCE_REF( THE_RESOURCE, THE_MAP, R_INDEX );							--| CHERCHER LA RES_REF ET LA CARTO DE HDL
  return THE_MAP.all.all.E.R_FILE;									--| RETORUNER LE FICHIER CORRESPONDANT
end;


--______________________________________________________________________________________________________________________


	procedure		USE_RES_FILE		( FILE :FILE_TYPE ) is


  AGLOBS		: APROG_TASK_GLOBS		:= GLOBS( GADR( CUR_TSK ) );					--| GLOBALES RESSOURCES
  HMAP		: MAPS.HDL		:= AGLOBS.all.RES_GLOBS.TOP_MAP;				--| DERNIERE CARTO OUVERTE
  use MAPS;
begin
  while HMAP /= null loop										--| TANT QUE CARTO DISPO
    if HMAP.all.all.E.R_FILE = FILE then								--| SI FICHIER CORRESPOND
      AGLOBS.all.RES_GLOBS.CUR_MAP := HMAP;								--| METTRE LA CARTO EN COURANTE
      return;											--| FINI
    end if;
    HMAP := HMAP.all.all.NEXT;									--| SINON CARTO SUIVANTE
  end loop;
--  RAISE RES_F_NOT_FOUND;

end	USE_RES_FILE;
      
				-- GETTING RESOURCE TYPES

--|---------------------------------------------------------------------------------------------------------------------

	procedure		PARCOURS_TYPES	( STOP :SHORT; NB_TYPES :out SHORT; THE_TYPE :out RES_TYPE) is	--| PARCOURS DES TYPES DE TOUTES LES CARTOS POUR DENOMBRER OU ARRET AU NUMERO STOP AVEC TYPE RENDU

  package RES_TYPES is new MEMORY.TABLES( NATURAL, RES_TYPE, POSITIVE );
  use RES_TYPES;
  HMAP		: MAPS.HDL	:= GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP;			--| LA CARTOGRAPHIE COURANTE
  LISTE		: RES_TYPES.HDL	:= NEW_HANDLE( 128 );						--| LISTE D ENREGISTREMENT POUR GERER LES REPETITIONS DE TYPES
  NBT		: SHORT		:= 0;								--| POUR LE COMPTAGE DU NOMBRE DE TYPES
  use MAPS;
begin
  LISTE.all.all.E := 0;										--| RIEN TROUVE AU DEPART

PARCOURS_MAPS:											--| PARCOURIR LES CARTOGRAPHIES CHAINEES
  while HMAP /= null loop										--| TANT QUE CARTOGRAPHIE DISPO

PARCOURS_MAP:											--| PARCOURIR LA CARTOGRAPHIE POUR SES TYPES
    declare
      I		: RES_IDX		:= RES_IDX'FIRST;							--| INDICE DE RESSOURCE INITIALISE A PREMIERE VALEUR
    begin
PARCOURS_TYPES:
      while HMAP.all.all.T( I ).ELT_TYP = RES_TYP loop							--| TANT QUE ELT NUM I EST TYP

NOTE_SI_PAS_VU:											--| ON VA NOTER LE PASSAGE DU TYPE NUM I S IL N A PAS DEJA ETE VU
        declare
          DEJA_VU	: BOOLEAN		:= FALSE;								--| SUPPOSER PAS VU
        begin

VOIR_SI_VU:											--| EXAMINER SI ON A PAS DEJA VU CE TYPE
          for IT in 1..LISTE.all.all.E loop								--| BALAYER LA LISTE DES TYPES DEJA ENREGISTRES
            if HMAP.all.all.T( I ).R_TYP = LISTE.all.all.T( IT ) then						--| SI TROUVE UN TYPE IDENTIQUE
              DEJA_VU := TRUE;									--| MARQUER DEJA VU
              exit VOIR_SI_VU;									--| SORTIE DE BALAYAGE
            end if;
          end loop VOIR_SI_VU;

          if not DEJA_VU then										--| PAS DEJA VU
            if LISTE.all.all.E = LISTE.all.all.T'LAST then							--| LA LISTE D ACCUMULATION EST PLEINE
              SET_HANDLE_SIZE( LISTE, GET_HANDLE_SIZE( LISTE ) + 128 );					--| ALLONGER CETTE LISTE DE 128 CASES SUPPLEMENTAIRES
            end if;
            LISTE.all.all.E := LISTE.all.all.E + 1;							--| MENTIONNER UN TYPE DE PLUS
            LISTE.all.all.T( LISTE.all.all.E ) :=  HMAP.all.all.T( I ).R_TYP;					--| ENREGISTRER CE NOUVEAU TYPE VU
            NBT := NBT + 1;										--| INCREMENTER LE NOMBRE DE TYPES VUS
                  
            if NBT = STOP then									--| SI ON EST ARRIVE AU NOMBRE DE TYPES A VOIR
              THE_TYPE := HMAP.all.all.T( I ).R_TYP;							--| RENDRE LE TYPE TROUVE EN INDICE STOP
              exit PARCOURS_MAPS;									--| ARRETER DE PARCOURIR LES CARTOGRAPHIES
            end if;

          end if;
        end NOTE_SI_PAS_VU;

        I := I + 1;											--| INDICE DE TYPE SUIVANT
      end loop PARCOURS_TYPES;									--| CONTINUER LE PARCOURS DES TYPES DE LA CARTOGRAPHIE
    end PARCOURS_MAP;

    HMAP := HMAP.all.all.NEXT;									--| CARTOGRAPHIE SUIVANTE
  end loop PARCOURS_MAPS;										--| CONTINUER LE PARCOURS DES CARTOGRAPHIES

  DISPOS_HANDLE( LISTE );										--| LIBERER LA LISTE DE COMPTAGE
  NB_TYPES := NBT;											--| RENDRE LE NOMBRE DE TYPES VUS

end	PARCOURS_TYPES;
      
--______________________________________________________________________________________________________________________


	function		COUNT_TYPES		return SHORT is


  NB_TYPES	: SHORT;
  THE_TYPE	: RES_TYPE;
begin
  PARCOURS_TYPES( SHORT'LAST, NB_TYPES, THE_TYPE );							--| PARCOURS DE TOUS LES TYPES (JUSQU AU NUMERO LAST)
  return NB_TYPES;											--| RETOUR DU DENOMBREMENT
end	COUNT_TYPES;


--______________________________________________________________________________________________________________________


	procedure		GET_IND_TYPE		( THE_TYPE :out RES_TYPE; INDEX :SHORT ) is


  NB_TYPES	: SHORT;
  RT		: RES_TYPE;
begin
  if INDEX < 1 then 
    return; end if;
  PARCOURS_TYPES( INDEX, NB_TYPES, RT );								--| PARCOURS DES TYPES JUSQU AU NUMERO INDEX
  THE_TYPE := RT;											--| RETOUR DU TYPE NUMERO INDEX

end	GET_IND_TYPE;

     
				-- GETTING AND DISPOSING OF RESOURCES
      
--______________________________________________________________________________________________________________________


	procedure		SET_RES_LOAD		( LOAD :BOOLEAN ) is


begin
  GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.RES_LOAD := LOAD;							--| BANNIERE INTERDICTION DE CHARGEMENT
end	SET_RES_LOAD;
      
--|---------------------------------------------------------------------------------------------------------------------


	function		IDX_OF_RES_TYPE		( HMAP :MAPS.HDL; THE_TYPE :RES_TYPE ) return SHORT
  is
  begin
    for I in HMAP.all.all.T'RANGE loop
      exit when HMAP.all.all.T( I ).ELT_TYP /= RES_TYP;							--| SEULEMENT POUR LES TYPES DE LA CARTO
      if  HMAP.all.all.T( I ).R_TYP = THE_TYPE then							--| SI CORRESPOND AU TYPE DEMANDE
        return SHORT( I );										--| RENDRE L INDICE ET FINIR
      end if;
    end loop;
    return -1;											--| ARRIVE ICI C EST ECHEC

  end	IDX_OF_RES_TYPE;


--______________________________________________________________________________________________________________________


	function		COUNT_RESOURCES		( THE_TYPE :RES_TYPE ) return SHORT is			--| COMPTAGE DES RESSOURCES D UN TYPE DONNE


  HMAP		: MAPS.HDL	:= GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;			--| ATTENTION COMPTE DANS TOUS LES RES FILES
  NB_RES		: SHORT		:= 0;
  use MAPS;
begin
  while HMAP /= null loop										--| TANT QUE CARTO DISPO
    declare
      I		: SHORT		:= IDX_OF_RES_TYPE( HMAP, THE_TYPE );					--| TROUVER L INDICE DU TYPE DANS LA CARTO
      D		: RES_IDX;									--| INDICE DU TYPE DANS LA CARTO (SI TROUVE)
      T		: MAPS.TABLE_ELEMENTS	renames  HMAP.all.all.T;					--| RENOMMAGE COMMODE DE LA TABLE DES MAP_ELTS
    begin
      if I > 0 then											--| LA CARTO CONTIENT BIEN CE TYPE
        D := RES_IDX( I );										--| D EST SON INDICE
        NB_RES := NB_RES + SHORT( T( D ).I_LAST_REF - T( D ).I_FIRST_REF + 1 );					--| INCREMENTER LE NOMBRE DE RESSOURCES DU NOMBRE TROUVE DANS CETTE CARTO
      end if;
    end;
    HMAP := HMAP.all.all.NEXT;									--| CARTO SUIVANTE
  end loop;
  return NB_RES;											--| NOMBRE DE RESSOURCES DU TYPE DONNE DANS TOUTES LES CARTOS

end	COUNT_RESOURCES;
	--------------------------------------------------------------------------------------------------------------


					-------------------------
	procedure				INCLURE_ROM_RESOURCE_DATA		( HMAP :MAPS.HDL;		--| PSEUDO CHARGE UNE RESSOURCE "ROM"
									  ELT :in out MAP_ELT )

is
  Z		: ZONE		:= GET_ZONE;
  use SYSTEM;
begin
  if ELT.ATTRS( RES_SYS_HEAP ) then									--| SI ATTRIBUT "ZONE SYSTEME"
    SET_ZONE( SYSTEM_ZONE );										--| PASSER EN ZONE SYSTEME
  end if;
  ELT.H     := NEW_EMPTY_HANDLE;									--| ALLOCATION DE POIGNEE VIDE
  ELT.H.all := OFFSET_ADDRESS( ROM_DATA'ADDRESS ,								--| MISE A POINTER SUR LES DATA "ROM"
	        INT(ELT.OFS_IN_DATA) + LONG'SIZE /STORAGE_UNIT );
  declare
    FLAGS		: HDL_ATTRS	:= H_GET_STATE( ELT.H );
  begin
    FLAGS( INROM ) := TRUE;										--| NE PAS OUBLIER DE MENTIONNER QUE CE N EST PAS UN VRAIE HANDLE
    H_SET_STATE( ELT.H, FLAGS );
  end;
  SET_ZONE( Z );											--| SI L'ON AVAIT CHANGE POUR LA ZONE SYSTEME

end	INCLURE_ROM_RESOURCE_DATA;


--|---------------------------------------------------------------------------------------------------------------------

	procedure		LOAD_SEQUENCE		( HMAP :MAPS.HDL; ELT :in out MAP_ELT ) is

  use SYSTEM;
  GLBS		: APROG_TASK_GLOBS		:= GLOBS( GADR( CUR_TSK ) );
begin
  if GLBS.all.RES_GLOBS.RES_LOAD then									--| SI LE CHARGEMENT N EST PAS INTERDIT
    if ELT.H /= null then										--| SI ELT A UNE POIGNEE
      if ELT.H.all /= NULL_ADDRESS then									--| NON VIDE
        return;											--| RIEN A FAIRE, FINIR
      end if;
    end if;

    if HMAP.all.all.E.RF_ATTRS( ROM_FILE ) then								--| SI LA CARTO EST POUR UN FICHIER "ROM"
      INCLURE_ROM_RESOURCE_DATA( HMAP, ELT );								--| PSEUDO CHARGER LA RESSOURCE
    else												--| CARTO "NORMALE"
      LOAD_RES_BODY( HMAP, ELT );									--| CHARGER LE BLOC RESSOURCE
    end if;

    MEMORY.H_SET_R_BIT( ELT.H );									--| MENTIONNER QUE C'EST UNE POIGNEE RESSOURCE
  end if;

end	LOAD_SEQUENCE;


--______________________________________________________________________________________________________________________


	function		GET_RESOURCE		( THE_TYPE :RES_TYPE; THE_ID :SHORT ) return HDL is	--| ALLER CHERCHER LA RESSOURCE DU TYPE ET DE L INDICE DONNES


  use MAPS;
  R_GLOBS		: RESOURCES_GLOBS	renames GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS;				--| GLOBALES
  HMAP		: MAPS.HDL	:= R_GLOBS.CUR_MAP;							--| CARTO COURANTE
begin
  while HMAP /= null loop										--| TANT QUE CARTO DISPO
    declare
      I		: SHORT			:=  IDX_OF_RES_TYPE ( HMAP, THE_TYPE );				--| CHERCHER L INDICE DU TYPE EN CAUSE DANS LA CARTO
      T		: MAPS.TABLE_ELEMENTS	renames  HMAP.all.all.T;					--| RENOMMAGE COMMODE POUR LA TABLE DES MAP_ELTS
      D		: RES_IDX;									--| INDICE DU TYPE (SI TROUVE)
    begin
      if I > 0 then											--| TYPE TROUVE DANS LA CARTO
        D := RES_IDX( I );										--| INDICE DE LA PREMIERE RESSOURCE DE CE TYPE DANS LA CARTO
CHERCHE_PAR_ID:
        for R in  T( D ).I_FIRST_REF.. T( D ).I_LAST_REF loop						--| SUR LA PLAGE DES RESSOURCES DU TYPE DANS LA CARTO
          if T( R ).ID = THE_ID then									--| SI ID TROUVE
            LOAD_SEQUENCE( HMAP, T( R ) );								--| CHARGER (AU BESOIN)
            return T( R ).H;										--| RETOURNER LA POIGNEE
          end if;
        end loop CHERCHE_PAR_ID;
      end if;
      HMAP := HMAP.all.all.NEXT;									--| PAS CE TYPE DANS LA CARTO OU PAS TROUVE L ID, CARTO SUIVANTE
    end;
  end loop;
  return null;

end	GET_RESOURCE;


--______________________________________________________________________________________________________________________


	function		GET_IND_RESOURCE		( THE_TYPE :RES_TYPE; INDEX :RES_IDX ) return HDL is


  HMAP		: MAPS.HDL	:= GLOBS( GADR( CUR_TSK ) ).RES_GLOBS.TOP_MAP;				--| ATTENTION INDEXE DANS TOUS LES RES FILES
  NB_SEEN		: SHORT		:= 0;
  use MAPS;
begin
  while HMAP /= null loop										--| TANT QUE CARTO
    declare
      I		: SHORT			:= IDX_OF_RES_TYPE( HMAP, THE_TYPE );				--| ALLER CHERCHER L'INDEX DU TYPE EN CAUSE
      D		: RES_IDX;									--| INDICE DU TYPE (SI TROUVE)
      T		: MAPS.TABLE_ELEMENTS	renames  HMAP.all.all.T;
      NB		: SHORT;
    begin
      if I > 0 then											--| LE TYPE A ETE TROUVE
        D := RES_IDX( I );
        NB := NB_SEEN + SHORT( T( D ).I_LAST_REF - T( D ).I_FIRST_REF + 1 );					--| CUMUL DU NOMBRE DE RESSOURCES DU TYPE CONSIDERE
        if NB >= SHORT( INDEX ) then									--| SI L'ON ARRIVE AU NOMBRE CORRESPONDANT OU DEPASSANT L'INDEX
          declare											--| LA RESSOURCE CHERCHEE EST DANS CETTE CARTO
            IR :RES_IDX := RES_IDX(
              	SHORT( T( D ).I_FIRST_REF ) + SHORT( INDEX ) - NB_SEEN - 1					--| INDICE DE LA RESSOURCE TROUVEE
                   	);
          begin
            LOAD_SEQUENCE( HMAP, T( IR ) );								--| CHARGER AU BESOIN LA RESSOURCE
            return T( IR ).H ;									--| RETOURNER LA POIGNEE, FINIR
          end;
        else											--| LA RESSOURCE EST DANS UNE AUTRE CARTOGRAPHIE
          NB_SEEN := NB;										--| AUGMENTER LE NB DE RESSOURCES VUES DU NB DANS CETTE CARTO
        end if;
      end if;
    end;
    HMAP := HMAP.all.all.NEXT;									--| CARTOGRAPHIE SUIVANTE
  end loop;
  return null;

end	GET_IND_RESOURCE;


--______________________________________________________________________________________________________________________


	function		GET_NAMED_RESOURCE		( THE_TYPE :RES_TYPE; NAME :STRING ) return HDL is


  use MAPS;
  HMAP		: MAPS.HDL	:=  GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP;			--| CARTO COURANTE
begin
  while HMAP /= null loop										--| TANT QUE CARTO
    declare
      I		: SHORT			:=  IDX_OF_RES_TYPE( HMAP, THE_TYPE );				--| INDICE DU TYPE EN CAUSE
      T		: MAPS.TABLE_ELEMENTS	renames  HMAP.all.all.T;					--| RENOMMAGE COMMODE DE LA TABLE DES MAP_ELTS
      D		: RES_IDX;									--| INDICE DU TYPE (SI TROUVE)
    begin
      if I > 0 then											--| LE TYPE EST PRESENT DANS LA CARTO
        D := RES_IDX( I );										--| INDICE DE CE TYPE
        for R in  T( D ).I_FIRST_REF .. T( D ).I_LAST_REF loop						--| POUR TOUTES LES RESSOURCES DE CE TYPE
          if T( R ).OFS_IN_NAME = 0 then								-- A VOIR
            LOAD_SEQUENCE( HMAP, T( R ) );
            return T( R ).H;
          end if;
        end loop;
      end if;
      HMAP := HMAP.all.all.NEXT;
    end;
  end loop;
  return null;

end	GET_NAMED_RESOURCE;


--______________________________________________________________________________________________________________________


	procedure		LOAD_RESOURCE		( THE_RESOURCE :HDL ) is


  HMAP		: MAPS.HDL;
  R_INDEX		: RES_IDX;
begin
  FIND_RESOURCE_REF( THE_RESOURCE, HMAP, R_INDEX );							--| TROUVER LA CARTO ET L INDICE DE HDL
  if  GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.RES_LOAD and HMAP.all.all.T( R_INDEX ).H = null then			--| CHARGEMENT AUTORISE ET BLOC ABSENT
    if not HMAP.all.all.E.RF_ATTRS( ROM_FILE ) then							--| RESSOURCE NORMALE (NON "ROM")
      LOAD_RES_BODY( HMAP, HMAP.all.all.T( R_INDEX ) );							--| CHARGER LE BLOC RESSOURCE
    else					--| RESSOURCE "ROM"
      INCLURE_ROM_RESOURCE_DATA( HMAP, HMAP.all.all.T( R_INDEX ) );						--| PSEUDO CHARGEMENT
    end if; 
    MEMORY.H_SET_R_BIT( HMAP.all.all.T( R_INDEX ).H );							--| INDIQUE QUE H EST RESSOURCE
  end if;

end	LOAD_RESOURCE;


--______________________________________________________________________________________________________________________


	procedure		RELEASE_RESOURCE		( THE_RESOURCE :HDL ) is


  HMAP		: MAPS.HDL;
  R_INDEX		: RES_IDX;
begin
  FIND_RESOURCE_REF( THE_RESOURCE, HMAP, R_INDEX );							--| POUR VERIFIER QUE C'EST BIEN UNE RESSOURCE TROUVER CARTO ET INDICE
-- !!! MANQUE DE VERIFIER L ERREUR "PAS TROUVEE"
  DISPOS_HANDLE( HMAP.all.all.T(R_INDEX).H );								--| LIBERER LA POIGNEE

end	RELEASE_RESOURCE;


--______________________________________________________________________________________________________________________


	procedure		DETACH_RESOURCE		( THE_RESOURCE :HDL ) is


  HMAP		: MAPS.HDL;
  R_INDEX		: RES_IDX;
begin
  FIND_RESOURCE_REF( THE_RESOURCE, HMAP, R_INDEX );							--| TROUVER LA CARTO ET L INDICE DE HDL
-- !!! MANQUE DE VERIFIER L ERREUR "PAS TROUVEE"
  MEMORY.H_CLR_R_BIT( HMAP.all.all.T( R_INDEX ).H );							--| POIGNEE SORTIE DES RESSOURCES
  HMAP.all.all.T( R_INDEX ).H := null;									--| ANNULER L'ACCES DANS LA CARTOGRAPHIE

end	DETACH_RESOURCE;


--|#####################################################################################################################
 
				--	GETTING RESOURCE INFORMATION

--______________________________________________________________________________________________________________________


	function		UNIQUE_ID		( THE_TYPE :RES_TYPE ) return SHORT is			--| UN ID QU'AUCUNE RESSOURCE DE CE TYPE NE PORTE DANS LES
												--| FICHIERS OUVERTS (LOT 4C) ; A PARTIR DE 128, LES PLUS
  use MAPS;											--| PETITS ETANT RESERVES AU SYSTEME (INSIDE MACINTOSH I-121)

  function PRIS ( ID :SHORT ) return BOOLEAN is
    HMAP		: MAPS.HDL	:= GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.TOP_MAP;
  begin
    while HMAP /= null loop
      declare
        I		: constant SHORT	:= IDX_OF_RES_TYPE( HMAP, THE_TYPE );
      begin
        if I > 0 then
          for R in HMAP.all.all.T( RES_IDX( I ) ).I_FIRST_REF .. HMAP.all.all.T( RES_IDX( I ) ).I_LAST_REF loop
            if HMAP.all.all.T( R ).ID = ID then
              return TRUE;
            end if;
          end loop;
        end if;
      end;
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


	procedure		GET_RES_INFO		( THE_RESOURCE :HDL; THE_ID :out SHORT; THE_TYPE :out RES_TYPE; NAME :out STRING ) is


  use MAPS;
  HMAP		: MAPS.HDL;
  R_INDEX		: RES_IDX;
begin
  FIND_RESOURCE_REF ( THE_RESOURCE, HMAP, R_INDEX );							--| TROUVER LA CARTO ET L INDICE DE HDL
 -- !!! MANQUE DE VERIFIER L ERREUR "PAS TROUVEE"
     
  THE_ID := HMAP.all.all.T( R_INDEX ).ID;
         
  declare
    I		: RES_IDX		:= 1;
  begin
    while HMAP.all.all.T( I ).I_LAST_REF < R_INDEX loop
      I := I + 1;
    end loop;
    THE_TYPE := HMAP.all.all.T( I ).R_TYP;
  end;
  NAME := (others=>' ');		-- A VOIR

end	GET_RES_INFO;


--______________________________________________________________________________________________________________________


	function		GET_RES_ATTRS		( THE_RESOURCE :HDL ) return RES_ATTRS is


  HMAP		: MAPS.HDL;
  R_INDEX		: RES_IDX;
begin
  FIND_RESOURCE_REF( THE_RESOURCE, HMAP, R_INDEX );							--| TROUVER LA CARTO ET L INDICE DE HDL
 -- !!! MANQUE DE VERIFIER L ERREUR "PAS TROUVEE"
  return HMAP.all.all.T(R_INDEX).ATTRS;

end	GET_RES_ATTRS;


--______________________________________________________________________________________________________________________


	function		SIZE_RESOURCE		( THE_RESOURCE :HDL ) return NATURAL_LONG is
  HMAP		: MAPS.HDL;
  R_INDEX		: RES_IDX;
begin
  FIND_RESOURCE_REF( THE_RESOURCE, HMAP, R_INDEX );							--| TROUVER LA CARTO ET L INDICE DE HDL
  if HMAP.all.all.T( R_INDEX ).H /= null then
    return LONG( GET_HANDLE_SIZE( HMAP.all.all.T( R_INDEX ).H ) );
  else
    declare
      SIZE	: NATURAL;
    begin
      LIRE_RES_SIZE( HMAP, HMAP.all.all.T( R_INDEX ), SIZE );
      return NATURAL_LONG( SIZE );
    end;
  end if;

end	SIZE_RESOURCE;


--|#####################################################################################################################
     
				--	MODIFYING RESOURCES
      
--______________________________________________________________________________________________________________________


	procedure		SET_RES_INFO		( THE_RESOURCE :HDL; THE_ID :SHORT; NAME :STRING ) is
begin null;
end;
--______________________________________________________________________________________________________________________


	procedure		SET_RES_ATTRS		( THE_RESOURCE :HDL; ATTRS :RES_ATTRS ) is

  HMAP		: MAPS.HDL;
  R_INDEX		: RES_IDX;
begin
  FIND_RESOURCE_REF( THE_RESOURCE, HMAP, R_INDEX );
  HMAP.all.all.T( R_INDEX ).ATTRS := ATTRS;
end	SET_RES_ATTRS;


--______________________________________________________________________________________________________________________


	procedure		CHANGED_RESOURCE		( THE_RESOURCE :HDL ) is


  HMAP		: MAPS.HDL;
  R_INDEX		: RES_IDX;
begin
  FIND_RESOURCE_REF( THE_RESOURCE, HMAP, R_INDEX );
  HMAP.all.all.T( R_INDEX ).ATTRS( RES_CHANGED ) := TRUE;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;							--| SANS QUOI UPDATE_RES_FILE N'ECRIRAIT RIEN (LOT 4C ;
												--| INSIDE MACINTOSH I-123 : resChanged ET mapChanged)

end	CHANGED_RESOURCE;


--|---------------------------------------------------------------------------------------------------------------------

	procedure		ECRIT_CORPS		( HMAP :MAPS.HDL; OFS :LONG; THE_RESOURCE :HDL; TAILLE :NATURAL ) is --| ECRIT UNE RESSOURCE A OFS : SA TAILLE (LONG) PUIS
												--| SES OCTETS, COMME LES LIT LOAD_RES_BODY
  subtype B_ARRAY		is UBYTE_ARRAY( 1 .. TAILLE );
  procedure OUTPUT_B_ARRAY	is new FILES.OUTPUT( B_ARRAY );
  B		: B_ARRAY;									--| LES OCTETS DU BLOC, PRIS A SON ADRESSE (VOIR
		  for B use at THE_RESOURCE.all;							--| LOAD_RES_BODY)
begin
  SET_INDEX( HMAP.all.all.E.R_FILE, NATURAL( OFS ) );
  OUTPUT_LONG( HMAP.all.all.E.R_FILE, LONG( TAILLE ) );
  OUTPUT_B_ARRAY( HMAP.all.all.E.R_FILE, B );
end	ECRIT_CORPS;


	procedure		ADD_REF		( THE_MAP :MAPS.HDL; TYP :RES_TYPE; NAME :STRING; R_INDEX :out RES_IDX ) is --| AJOUTE UNE REFERENCE DE RESSOURCE DU TYPE TYP A LA CARTE :
												--| LES TYPES SONT EN TETE (1 .. FIRST_RES_REF - 1), CHACUN
  N		: constant NATURAL	:= MAPS.GET_HANDLE_SIZE( THE_MAP );					--| DESIGNANT SES REFERENCES, CONTIGUES (I_FIRST_REF ..
  NT		: NATURAL		:= 0;								--| I_LAST_REF). UN TYPE NOUVEAU EST AJOUTE AUX TYPES, SA
  IT		: NATURAL		:= 0;								--| REFERENCE A LA FIN ; SINON LA REFERENCE SUIT CELLES DE
  AJOUT		: NATURAL;									--| SON TYPE. LA CARTE EST RECONSTRUITE A COTE, PUIS RECOPIEE
  R		: NATURAL;									--| APRES RETAILLE (LE BLOC PEUT BOUGER)
  NOUVELLE_REF	: constant MAP_ELT	:= ( ELT_TYP => RES_REF, ID => 0, OFS_IN_NAME => -1,
					     ATTRS => ( others => FALSE ), OFS_IN_DATA => 0, H => null );
begin
  if N > 0 then
    NT := NATURAL( THE_MAP.all.all.E.FIRST_RES_REF ) - 1;
  end if;
  for I in 1 .. NT loop
    if THE_MAP.all.all.T( RES_IDX( I ) ).R_TYP = TYP then
      IT := I;
    end if;
  end loop;
  if IT = 0 then AJOUT := 2; else AJOUT := 1; end if;
  declare
    ANCIEN	: MAP_ELTS_ARRAY( 1 .. SHORT( N ) );
    NOUVEAU	: MAP_ELTS_ARRAY( 1 .. SHORT( N + AJOUT ) );
  begin
    for I in ANCIEN'RANGE loop
      ANCIEN( I ) := THE_MAP.all.all.T( RES_IDX( I ) );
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
    MAPS.SET_HANDLE_SIZE( THE_MAP, N + AJOUT );
    for I in NOUVEAU'RANGE loop
      THE_MAP.all.all.T( RES_IDX( I ) ) := NOUVEAU( I );
    end loop;
  end;
  THE_MAP.all.all.E.FIRST_RES_REF := SHORT( NT + 1 );
  THE_MAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;
  R_INDEX := RES_IDX( R );
end	ADD_REF;
      
--______________________________________________________________________________________________________________________


	procedure		ADD_RESOURCE

	( THE_DATA :HDL; THE_TYPE :RES_TYPE; THE_ID :SHORT; NAME :STRING ) is

  R_INDEX		: RES_IDX;
  HMAP		: MAPS.HDL	:= GLOBS( GADR( CUR_TSK ) ).all.RES_GLOBS.CUR_MAP;
begin
  if THE_DATA = null or IS_RESOURCE( THE_DATA ) then 
    return;
  end if;
  ADD_REF( HMAP, THE_TYPE, NAME, R_INDEX );
  declare												--| LA DONNEE EST ECRITE TOUT DE SUITE A LA FIN DES
    TAILLE	: constant NATURAL	:= NATURAL( GET_HANDLE_SIZE( THE_DATA ) );				--| DONNEES, A LA PLACE DE LA CARTE, QUI RECULE D'AUTANT
    OFS		: constant LONG		:= HMAP.all.all.E.RH_COPY.IDX_MAP;				--| ET SERA RECRITE PAR UPDATE_RES_FILE (OU CLOSE_RES_FILE)
  begin
    HMAP.all.all.T( R_INDEX ).ID          := THE_ID;
    HMAP.all.all.T( R_INDEX ).H           := THE_DATA;
    HMAP.all.all.T( R_INDEX ).OFS_IN_DATA := BITS24( OFS );
    H_SET_R_BIT( THE_DATA );
    HMAP.all.all.E.RH_COPY.IDX_MAP := OFS + LONG'SIZE / SYSTEM.STORAGE_UNIT + LONG( TAILLE );
    ECRIT_CORPS( HMAP, OFS, THE_DATA, TAILLE );
  end;

end	ADD_RESOURCE;
--______________________________________________________________________________________________________________________

--______________________________________________________________________________________________________________________


	procedure		RMVE_RESOURCE		( THE_RESOURCE :HDL ) is				--| RETIRE UNE RESSOURCE DE SA CARTE (LOT 4C) : SA
												--| REFERENCE, ET SON TYPE S'IL N'EN A PLUS. LA CARTE EST
  HMAP		: MAPS.HDL;									--| RECONSTRUITE A COTE COMME DANS ADD_REF. LA POIGNEE
  R_INDEX		: RES_IDX;									--| N'EST PLUS UNE RESSOURCE (L'APPELANT LA LIBERE) ;
begin												--| LA PLACE DE LA DONNEE DANS LE FICHIER N'EST PAS
  FIND_RESOURCE_REF( THE_RESOURCE, HMAP, R_INDEX );						--| RECUPEREE (COMPACT_RES_FILE)
  declare
    N			: constant NATURAL	:= MAPS.GET_HANDLE_SIZE( HMAP );
    NT			: constant NATURAL	:= NATURAL( HMAP.all.all.E.FIRST_RES_REF ) - 1;		--| NOMBRE DE TYPES
    R			: constant NATURAL	:= NATURAL( R_INDEX );
    IT			: NATURAL		:= 0;						--| LE TYPE DE LA RESSOURCE
    RETRAIT		: NATURAL		:= 1;						--| 2 SI SON TYPE DISPARAIT AVEC ELLE
    ANCIEN		: MAP_ELTS_ARRAY( 1 .. SHORT( N ) );

    function DEBUT ( X :RES_IDX ) return RES_IDX is						--| NOUVEL INDICE D'UNE PREMIERE REFERENCE DE TYPE
    begin
      if NATURAL( X ) > R then
        return RES_IDX( SHORT( X ) - SHORT( RETRAIT ) );
      end if;
      return RES_IDX( SHORT( X ) - SHORT( RETRAIT - 1 ) );
    end DEBUT;

    function FIN ( X :RES_IDX ) return RES_IDX is							--| NOUVEL INDICE D'UNE DERNIERE REFERENCE DE TYPE
    begin
      if NATURAL( X ) >= R then
        return RES_IDX( SHORT( X ) - SHORT( RETRAIT ) );
      end if;
      return RES_IDX( SHORT( X ) - SHORT( RETRAIT - 1 ) );
    end FIN;

  begin
    MEMORY.H_CLR_R_BIT( THE_RESOURCE );
    for I in ANCIEN'RANGE loop
      ANCIEN( I ) := HMAP.all.all.T( RES_IDX( I ) );
    end loop;
    for I in 1 .. NT loop
      if R in NATURAL( ANCIEN( SHORT( I ) ).I_FIRST_REF ) .. NATURAL( ANCIEN( SHORT( I ) ).I_LAST_REF ) then
        IT := I;
      end if;
    end loop;
    if ANCIEN( SHORT( IT ) ).I_FIRST_REF = ANCIEN( SHORT( IT ) ).I_LAST_REF then
      RETRAIT := 2;
    end if;
    declare
      NOUVEAU		: MAP_ELTS_ARRAY( 1 .. SHORT( N - RETRAIT ) );
      K			: SHORT			:= 0;
    begin
      for I in 1 .. NT loop
        if RETRAIT = 1 or I /= IT then
          K := K + 1;
          NOUVEAU( K ) := ANCIEN( SHORT( I ) );
          NOUVEAU( K ).I_FIRST_REF := DEBUT( ANCIEN( SHORT( I ) ).I_FIRST_REF );
          NOUVEAU( K ).I_LAST_REF  := FIN( ANCIEN( SHORT( I ) ).I_LAST_REF );
        end if;
      end loop;
      HMAP.all.all.E.FIRST_RES_REF := K + 1;
      for I in NT + 1 .. N loop
        if I /= R then
          K := K + 1;
          NOUVEAU( K ) := ANCIEN( SHORT( I ) );
        end if;
      end loop;
      MAPS.SET_HANDLE_SIZE( HMAP, N - RETRAIT );
      for I in NOUVEAU'RANGE loop
        HMAP.all.all.T( RES_IDX( I ) ) := NOUVEAU( I );
      end loop;
    end;
    HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;
  end;
end	RMVE_RESOURCE;


--|---------------------------------------------------------------------------------------------------------------------

	procedure		COMPACT_RES_FILE		( FILE :FILE_TYPE; HMAP :MAPS.HDL ) is
begin
  null;
end	COMPACT_RES_FILE;


--|---------------------------------------------------------------------------------------------------------------------

	procedure		WRITE_RES_BODY		( HMAP :MAPS.HDL; ELT :in out MAP_ELT; THE_RESOURCE :HDL ) is --| RECRIT UNE RESSOURCE MODIFIEE : A SA PLACE SI ELLE
												--| TIENT DANS L'ANCIENNE, SINON A LA FIN DES DONNEES (LA
  TAILLE, ANCIENNE	: NATURAL;									--| PLACE QU'ELLE QUITTE N'EST PAS RECUPEREE)
begin
  if not ELT.ATTRS( RES_CHANGED ) or THE_RESOURCE = null then
    return;
  end if;
  TAILLE := NATURAL( GET_HANDLE_SIZE( THE_RESOURCE ) );
  LIRE_RES_SIZE( HMAP, ELT, ANCIENNE );
  if TAILLE > ANCIENNE then
    ELT.OFS_IN_DATA := BITS24( HMAP.all.all.E.RH_COPY.IDX_MAP );
    HMAP.all.all.E.RH_COPY.IDX_MAP := HMAP.all.all.E.RH_COPY.IDX_MAP + LONG'SIZE / SYSTEM.STORAGE_UNIT + LONG( TAILLE );
  end if;
  ECRIT_CORPS( HMAP, LONG( ELT.OFS_IN_DATA ), THE_RESOURCE, TAILLE );
  ELT.ATTRS( RES_CHANGED ) := FALSE;
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := TRUE;

end	WRITE_RES_BODY;


--______________________________________________________________________________________________________________________


	procedure		UPDATE_RES_FILE		( FILE :in out FILE_TYPE ) is


  HMAP, HPREC	: MAPS.HDL;
begin
  FIND_MAP_BY_FILE( FILE, HMAP, HPREC );
  if not HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) then 
    return; end if;

  for IR in HMAP.all.all.E.FIRST_RES_REF .. HMAP.all.all.T'LAST loop
    WRITE_RES_BODY( HMAP, HMAP.all.all.T( IR ), HMAP.all.all.T( IR ).H );
  end loop;
         
  if HMAP.all.all.E.RF_ATTRS( MAP_COMPACT ) then
    COMPACT_RES_FILE( FILE, HMAP );
  end if;
         
  HMAP.all.all.E.RF_ATTRS( MAP_CHANGED ) := FALSE;
  HMAP.all.all.E.RH_COPY.MAP_LAST := SHORT( MAPS.GET_HANDLE_SIZE( HMAP ) );					--| LE POINTEUR DE CARTE A L'OCTET 257 : OU EST LA CARTE ET
  SET_INDEX ( FILE, 257 );										--| COMBIEN D'ELEMENTS ELLE A (OPEN_RES_FILE LE RELIT)
  OUTPUT_LONG( FILE, RMAP );
  OUTPUT_LONG( FILE, HMAP.all.all.E.RH_COPY.IDX_MAP );
  OUTPUT_LONG( FILE, LONG( HMAP.all.all.E.RH_COPY.MAP_LAST ) );
  SET_INDEX ( FILE, NATURAL( HMAP.all.all.E.RH_COPY.IDX_MAP ) );
  declare
    subtype   A_MAP		is MAPS.OBJET( HMAP.all.all.PREMIER, HMAP.all.all.DERNIER );
    procedure OUTPUT_RES_MAP	is new FILES.OUTPUT( A_MAP );
  begin
    OUTPUT_RES_MAP( FILE, HMAP.all.all );
  end;

end	UPDATE_RES_FILE;


--______________________________________________________________________________________________________________________


	procedure		WRITE_RESOURCE		( THE_RESOURCE :HDL ) is


  HMAP		: MAPS.HDL;
  R_INDEX		: RES_IDX;
begin
  FIND_RESOURCE_REF( THE_RESOURCE, HMAP, R_INDEX );
  WRITE_RES_BODY( HMAP, HMAP.all.all.T(R_INDEX), THE_RESOURCE );

end	WRITE_RESOURCE;


--______________________________________________________________________________________________________________________


	procedure		SET_RES_PURGE		( INSTALL :BOOLEAN ) is
begin null;
end	SET_RES_PURGE;


--|#####################################################################################################################


				--	ADVANCED ROUTINES
      
--______________________________________________________________________________________________________________________


	function		GET_RES_FILE_ATTRS		( FILE :FILE_TYPE ) return RES_FILE_ATTRS is


  HMAP, HPREC	: MAPS.HDL;
begin
  FIND_MAP_BY_FILE( FILE, HMAP, HPREC );
  return HMAP.all.all.E.RF_ATTRS;

end	GET_RES_FILE_ATTRS;


--______________________________________________________________________________________________________________________


	procedure		SET_RES_FILE_ATTRS		( FILE :in out FILE_TYPE; ATTRS :RES_FILE_ATTRS ) is


  HMAP, HPREC	: MAPS.HDL;
begin
  FIND_MAP_BY_FILE( FILE, HMAP, HPREC );
  HMAP.all.all.E.RF_ATTRS := ATTRS;

end	SET_RES_FILE_ATTRS;


--______________________________________________________________________________________________________________________

      
begin

  ROM_MAP_HDL.all.all.E.RH_COPY	:= (
         	IDX_DATA	=> ROM_DATA.PAT_LST_0'POSITION,
          	IDX_MAP	=> ROM_DATA.MAP'POSITION,
		MAP_LAST	=> 36
          	);
  ROM_MAP_HDL.all.all.E.RF_ATTRS := (MAP_CHANGED..MAP_READ_ONLY => FALSE, ROM_FILE=> TRUE);
  ROM_MAP_HDL.all.all.E.FIRST_RES_REF := 9;								--| ATTENTION A MODIFIER SI L'ON AJOUTE UN TYPE DE RESOURCE !
         
  ROM_MAP_HDL.all.all.NEXT	:= null;
         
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
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_0'POSITION,
         		H		=> null
         	),
         10 => (	ELT_TYP		=> RES_REF,								--| LE CURS_ARROW ID 0
         		ID		=> TOOL_UTILS.ARROW_CURSOR_ID,
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_1'POSITION,
         		H		=> null
         	),
         11 => (	ELT_TYP		=> RES_REF,								--| LE CURS_IBEAM ID 1
         		ID		=> TOOL_UTILS.IBEAM_CURSOR_ID,
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_2'POSITION,
         		H	=> null
         		),
         12 => (	ELT_TYP	=> RES_REF,								--| LE CURS_CROSS ID 2
         		ID	=> TOOL_UTILS.CROSS_CURSOR_ID,
         		OFS_IN_NAME	=> 0,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_3'POSITION,
         		H	=> null
         		),
         13 => (	ELT_TYP	=> RES_REF,								--| LE CURS_PLUS ID 3
         		ID	=> TOOL_UTILS.PLUS_CURSOR_ID,
         		OFS_IN_NAME	=> 0,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_4'POSITION,
         		H	=> null
         	),
         14 => (	ELT_TYP	=> RES_REF,								--| LE CURS_WATCH ID 4
         		ID	=> TOOL_UTILS.WATCH_CURSOR_ID,
         		OFS_IN_NAME	=> 0,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_5'POSITION,
         		H	=> null
         	),
         15 => (	ELT_TYP	=> RES_REF,								--| L'ICONE DISQUE
         		ID	=> TOOL_UTILS.DISK_ICON_ID,
         		OFS_IN_NAME	=> 0,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_6'POSITION,
         		H	=> null
         		),
         16 => (	ELT_TYP	=> RES_REF,								--| L'ICONE TRASH
         		ID	=> TOOL_UTILS.TRASH_ICON_ID,
         		OFS_IN_NAME	=> 0,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_7'POSITION,
         		H	=> null
         		),
         17 => (	ELT_TYP	=> RES_REF,								--| L'ICONE FOLDER
         		ID	=> TOOL_UTILS.FOLDER_ICON_ID,
         		OFS_IN_NAME	=> 0,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_8'POSITION,
         		H	=> null
         		),
         18 => (	ELT_TYP	=> RES_REF,								--| L'ICONE FILE
         		ID	=> TOOL_UTILS.FILE_ICON_ID,
         		OFS_IN_NAME	=> 0,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_9'POSITION,
         		H	=> null
         		),
         19 => (	ELT_TYP	=> RES_REF,								--| L'ICONE APPL
         		ID	=> TOOL_UTILS.APPL_ICON_ID,
         		OFS_IN_NAME	=> 0,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_10'POSITION,
         		H	=> null
         		),
         20 => (	ELT_TYP	=> RES_REF,								--| L'ICONE ALERT
         		ID	=> TOOL_UTILS.ALERT_ICON_ID,
         		OFS_IN_NAME	=> 0,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_11'POSITION,
         		H	=> null
         		),
         21 => (	ELT_TYP	=> RES_REF,								--| L'ICONE CAUTION
         		ID	=> TOOL_UTILS.CAUTION_ICON_ID,
         		OFS_IN_NAME	=> 0,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_12'POSITION,
         		H	=> null
         		),
         22 => (	ELT_TYP	=> RES_REF,								--| L'ICONE  NOTE
         		ID	=> TOOL_UTILS.NOTE_ICON_ID,
         		OFS_IN_NAME	=> 0,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_13'POSITION,
         		H	=> null
         		),
         23 => (	ELT_TYP	=> RES_REF,								--| LOT 5H : L'ICONE CORBEILLE PLEINE
			ID	=> TOOL_UTILS.TRASH_FULL_ICON_ID,
			OFS_IN_NAME	=> 0,
			ATTRS	=> (others=>FALSE),
			OFS_IN_DATA	=> ROM_DATA.T_27'POSITION,
			H	=> null
			),
         24 => (	ELT_TYP	=> RES_REF,								--| LA POLICE CHICAGO 12 (N° 0)
         		ID		=> 12,	--| 128 * 0 + 12
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (RES_PRELOAD=> TRUE, others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_14'POSITION,
         		H		=> null
         		),
         25 => (	ELT_TYP	=> RES_REF,								--| LA POLICE GENEVA 9 (N° 3)
         		ID		=> 128 * 3 + 9,
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_15'POSITION,
         		H		=> null
         		),
         26 => (	ELT_TYP	=> RES_REF,								--| LA POLICE MONACO 9 (N° 4)
         		ID		=> 128 * 4 + 9,
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_16'POSITION,
         		H		=> null
         		),
         27 => (	ELT_TYP	=> RES_REF,								--| LE PILOTE SOURIS (DRVR 0)
         		ID		=> 0,
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_17'POSITION,
         		H		=> null
         		),
         28 => (	ELT_TYP	=> RES_REF,								--| LE PILOTE CLAVIER (DRVR 1)
         		ID		=> 1,
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_18'POSITION,
         		H		=> null
         		),
         29 => (	ELT_TYP	=> RES_REF,								--| LE PILOTE FLOPPY (DRVR 2)
         		ID		=> 2,
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_19'POSITION,
         		H	=> null
         		),
         	
         30 => (	ELT_TYP		=> RES_REF,							--| DLOG -1 :
         		ID		=> -1,
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_20'POSITION,
         		H		=> null
         		),
         31 => (	ELT_TYP		=> RES_REF,							--| DLOG -2 :
         		ID		=> -2,
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_21'POSITION,
         		H		=> null
         		),
         32 => (	ELT_TYP		=> RES_REF,							--| DLOG -3 :
         		ID		=> -3,
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_22'POSITION,
         		H		=> null
         		),
         33 => (	ELT_TYP		=> RES_REF,							--| DLOG -4 :
         		ID		=> -4,
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_23'POSITION,
         		H		=> null
         		),
         34 => (	ELT_TYP		=> RES_REF,							--| DLOG -5 :
         		ID		=> -5,
         		OFS_IN_NAME	=> 0,
         		ATTRS		=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_24'POSITION,
         		H	=> null
         		),
         35 => (	ELT_TYP	=> RES_REF,								--| STR# -1
         		ID	=> -1,
         		OFS_IN_NAME	=> 0,
         		ATTRS	=> (others=>FALSE),
         		OFS_IN_DATA	=> ROM_DATA.T_25'POSITION,
         		H	=> null
         		),
         36 => (	ELT_TYP	=> RES_REF,								--| STR# -2
         		ID	=> -2,
         		OFS_IN_NAME	=> 0,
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
