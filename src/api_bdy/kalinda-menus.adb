--	Vincent MORIN		Universite de Bretagne Occidentale		2018-2025	Licence CC BY-SA 4.0
--	1	2	3	4	5	6	7	8	9	10	11	12


separate ( KALINDA )

--======================================================================================================================

			package body		MENUS

--======================================================================================================================
is

  subtype MENUS_TOC		is DISPATCH.TOC ( 0 .. 30 );
  use DISPATCH;


		--   I N I T I A L I Z A T I O N    A N D    A L L O C A T I O N


--(0)			--------
	function		NEW_MENU		( NUMBER :MENU_ID; ENTITLED :STRING ) return MENU
is			--------

  function JMP_NEW_MENU( NUMBER :MENU_ID; ENTITLED :STRING ) return MENU;
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_NEW_MENU );	for JMP_NEW_MENU use at JMP_TBL( 0 );

begin return JMP_NEW_MENU( NUMBER, ENTITLED );

end	NEW_MENU;				pragma INLINE( NEW_MENU );
	--------


--(1)			--------
	function		GET_MENU		( RESOURCE_ID :SHORT ) return MENU
is			--------

  function JMP_GET_MENU( RESOURCE_ID :SHORT ) return MENU;
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_GET_MENU );	for JMP_GET_MENU use at JMP_TBL( 1 );

begin return JMP_GET_MENU ( RESOURCE_ID );

end	GET_MENU;				pragma INLINE( GET_MENU );
	--------


--(2)			------------
	procedure		DISPOSE_MENU	( THE_MENU :in out MENU )
is			------------

  procedure JMP_DISPOSE_MENU ( THE_MENU :in out MENU );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_DISPOSE_MENU );	for JMP_DISPOSE_MENU use at JMP_TBL( 2 );

begin JMP_DISPOSE_MENU( THE_MENU );

end	DISPOSE_MENU;			pragma INLINE( DISPOSE_MENU );
	------------



		--    F O R M I N G    T H E    M E N U S


--(3)			-----------
	procedure		APPEND_MENU	( TO_MENU :in out MENU; DATA :STRING )
is			-----------

  procedure JMP_APPEND_MENU( TO_MENU :in out MENU; DATA :STRING );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_APPEND_MENU );	for JMP_APPEND_MENU use at JMP_TBL( 3 );

begin JMP_APPEND_MENU( TO_MENU, DATA );

end	APPEND_MENU;			pragma INLINE( APPEND_MENU );
	-----------


--(4)			-------------
	procedure		ADD_RES_NAMES	( THE_MENU	:in out MENU;
					  THE_TYPE	:RES_TYPE;
					  AFTER_ITEM	:LINE_ID )
is			-------------


  procedure JMP_ADD_RES_NAMES( THE_MENU :in out MENU; THE_TYPE :RES_TYPE; AFTER_ITEM :LINE_ID );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_ADD_RES_NAMES );	for JMP_ADD_RES_NAMES use at JMP_TBL( 4 );

begin JMP_ADD_RES_NAMES( THE_MENU, THE_TYPE, AFTER_ITEM );

end	ADD_RES_NAMES;			pragma INLINE( ADD_RES_NAMES );
	-------------


		--    F O R M I N G    T H E    M E N U    B A R


--(5)			-----------
	procedure		INSERT_MENU	( THE_MENU :MENU; BEFORE :MENU_ID )
is			-----------

  procedure JMP_INSERT_MENU( THE_MENU :MENU; BEFORE :MENU_ID );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_INSERT_MENU );	for JMP_INSERT_MENU use at JMP_TBL( 5 );

begin JMP_INSERT_MENU( THE_MENU, BEFORE );

end	INSERT_MENU;			pragma INLINE( INSERT_MENU );
	-----------


--(6)			-------------
	procedure		DRAW_MENU_BAR
is			-------------

  procedure JMP_DRAW_MENU_BAR;
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_DRAW_MENU_BAR );	for JMP_DRAW_MENU_BAR use at JMP_TBL( 6 );

begin JMP_DRAW_MENU_BAR;

end	DRAW_MENU_BAR;			pragma INLINE( DRAW_MENU_BAR );
	-------------


--(7)			-----------
	procedure		DELETE_MENU	( OF_ID :MENU_ID )
is			-----------


  procedure JMP_DELETE_MENU( OF_ID :MENU_ID );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_DELETE_MENU );	for JMP_DELETE_MENU use at JMP_TBL( 7 );

begin JMP_DELETE_MENU( OF_ID );

end	DELETE_MENU;			pragma INLINE( DELETE_MENU );
	-----------


--(8)			--------------
	procedure		CLEAR_MENU_BAR
is			--------------

  procedure JMP_CLEAR_MENU_BAR;
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_CLEAR_MENU_BAR );	for JMP_CLEAR_MENU_BAR use at JMP_TBL( 8 );

begin JMP_CLEAR_MENU_BAR;
end	CLEAR_MENU_BAR;			pragma INLINE( CLEAR_MENU_BAR );
	-------------


--(9)			-------------
	function		GET_NEW_M_BAR	( MENU_BAR_ID :SHORT ) return MBAR
is			-------------

  function JMP_GET_NEW_M_BAR( MENU_BAR_ID :SHORT ) return MBAR;
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE ( ADA, JMP_GET_NEW_M_BAR );	for JMP_GET_NEW_M_BAR use at JMP_TBL( 9 );

begin return JMP_GET_NEW_M_BAR( MENU_BAR_ID );
end	GET_NEW_M_BAR;			pragma INLINE( GET_NEW_M_BAR );
	-------------


--(10)			------------
	function		GET_MENU_BAR	return MBAR
is			------------

  function JMP_GET_MENU_BAR return MBAR;
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_GET_MENU_BAR );	for JMP_GET_MENU_BAR use at JMP_TBL( 10 );

begin return JMP_GET_MENU_BAR;

end	GET_MENU_BAR;			pragma INLINE( GET_MENU_BAR );
	------------


--(11)			------------
	procedure		SET_MENU_BAR	( MB :MBAR )
is			------------

  procedure JMP_SET_MENU_BAR( MB :MBAR );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_SET_MENU_BAR );	for JMP_SET_MENU_BAR use at JMP_TBL( 11 );

begin JMP_SET_MENU_BAR ( MB );

end	SET_MENU_BAR;			pragma INLINE( SET_MENU_BAR );
	------------



		--    C H O O S I N G    F R O M    A    M E N U


--(12)			-----------
	function		MENU_SELECT	( START_PT :POINT ) return COORD
is			-----------

  function JMP_MENU_SELECT( START_PT :POINT ) return COORD;
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_MENU_SELECT );	for JMP_MENU_SELECT use at JMP_TBL( 12 );

begin return JMP_MENU_SELECT( START_PT );

end	MENU_SELECT;			pragma INLINE( MENU_SELECT );
	-----------


--(13)			--------
	function		MENU_KEY		( CH :CHAR ) return COORD
is			--------

  function JMP_MENU_KEY( CH :CHAR ) return COORD;
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_MENU_KEY );	for JMP_MENU_KEY use at JMP_TBL( 13 );

begin return JMP_MENU_KEY( CH );
end	MENU_KEY;				pragma INLINE( MENU_KEY );
	--------


--(14)			-----------
	procedure		HILITE_MENU	( OF_ID :MENU_ID )
is			-----------

  procedure JMP_HILITE_MENU( OF_ID :MENU_ID );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_HILITE_MENU );	for JMP_HILITE_MENU use at JMP_TBL( 14 );

begin JMP_HILITE_MENU( OF_ID );

end	HILITE_MENU;			pragma INLINE( HILITE_MENU );
	-----------



		--    C O N T R O L L I N G    T H E    A P P E A R A N C E    O F    I T E M S


--(15)			--------
	procedure		SET_ITEM		( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :STRING )
is			--------

  procedure JMP_SET_ITEM( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :STRING );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_SET_ITEM );	for JMP_SET_ITEM use at JMP_TBL( 15 );

begin JMP_SET_ITEM( IN_MENU, ITEM, ITEM_STRING );
end	SET_ITEM;				pragma INLINE( SET_ITEM );
	--------



--(16)			--------
	procedure		GET_ITEM		( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :in out STR255 )
is			--------

  procedure JMP_GET_ITEM( IN_MENU :MENU; ITEM :LINE_ID; ITEM_STRING :in out STR255 );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_GET_ITEM );	for JMP_GET_ITEM use at JMP_TBL( 16 );

begin JMP_GET_ITEM( IN_MENU, ITEM, ITEM_STRING );
end	GET_ITEM;				pragma INLINE( GET_ITEM );
	--------


--(17)			------------
	procedure		DISABLE_ITEM	( IN_MENU :MENU; ITEM :LINE_ID )
is			------------

  procedure JMP_DISABLE_ITEM( IN_MENU :MENU; ITEM :LINE_ID );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE ( ADA, JMP_DISABLE_ITEM );	for JMP_DISABLE_ITEM use at JMP_TBL( 17 );

begin JMP_DISABLE_ITEM( IN_MENU, ITEM );

end	DISABLE_ITEM;			pragma INLINE( DISABLE_ITEM );
	------------


--(18)			-----------
	procedure		ENABLE_ITEM	( IN_MENU :MENU; ITEM :LINE_ID )
is			-----------

  procedure JMP_ENABLE_ITEM ( IN_MENU :MENU; ITEM :LINE_ID );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_ENABLE_ITEM );	for JMP_ENABLE_ITEM use at JMP_TBL( 18 );

begin JMP_ENABLE_ITEM( IN_MENU, ITEM );

end	ENABLE_ITEM;			pragma INLINE( ENABLE_ITEM );
	-----------


--(19)			----------
	procedure		CHECK_ITEM	( IN_MENU :MENU; ITEM :LINE_ID; CHECKED :BOOLEAN )
is			----------

  procedure JMP_CHECK_ITEM ( IN_MENU :MENU; ITEM :LINE_ID; CHECKED :BOOLEAN );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_CHECK_ITEM ); 	for JMP_CHECK_ITEM use at JMP_TBL( 19 );

begin JMP_CHECK_ITEM( IN_MENU, ITEM, CHECKED );

end	CHECK_ITEM;			pragma INLINE( CHECK_ITEM );
	----------


--(20)			-------------
	procedure		SET_ITEM_MARK	( IN_MENU :MENU; ITEM :LINE_ID; MARK_CHAR :CHAR )
is			-------------

  procedure JMP_SET_ITEM_MARK ( IN_MENU :MENU; ITEM :LINE_ID; MARK_CHAR :CHAR );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_SET_ITEM_MARK );	for JMP_SET_ITEM_MARK use at JMP_TBL( 20 );

begin JMP_SET_ITEM_MARK( IN_MENU, ITEM, MARK_CHAR );

end	SET_ITEM_MARK;			pragma INLINE( SET_ITEM_MARK );
	-------------


--(21)			-------------
	function		GET_ITEM_MARK	( IN_MENU :MENU; ITEM :LINE_ID ) return CHAR
is			-------------

  function JMP_GET_ITEM_MARK( IN_MENU :MENU; ITEM :LINE_ID ) return CHAR;
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_GET_ITEM_MARK );	for JMP_GET_ITEM_MARK use at JMP_TBL( 21 );

begin return JMP_GET_ITEM_MARK( IN_MENU, ITEM );

end	GET_ITEM_MARK;			pragma INLINE( GET_ITEM_MARK );
	-------------


--(22)			-------------
	procedure		SET_ITEM_ICON	( IN_MENU :MENU; ITEM :LINE_ID; ICON :UBYTE )
is			-------------

  procedure JMP_SET_ITEM_ICON ( IN_MENU :MENU; ITEM :LINE_ID; ICON :UBYTE );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE ( ADA, JMP_SET_ITEM_ICON );	for JMP_SET_ITEM_ICON use at JMP_TBL( 22 );

begin JMP_SET_ITEM_ICON( IN_MENU, ITEM, ICON );

end	SET_ITEM_ICON;			pragma INLINE( SET_ITEM_ICON );
	-------------


--(23)			-------------
	function		GET_ITEM_ICON	( IN_MENU :MENU; ITEM :LINE_ID ) return UBYTE
is			-------------

  function JMP_GET_ITEM_ICON ( IN_MENU :MENU; ITEM :LINE_ID ) return UBYTE;
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_GET_ITEM_ICON );	for JMP_GET_ITEM_ICON use at JMP_TBL( 23 );

begin return JMP_GET_ITEM_ICON( IN_MENU, ITEM );

end	GET_ITEM_ICON;			pragma INLINE( GET_ITEM_ICON );
	-------------


--(24)			--------------
	procedure		SET_ITEM_STYLE	( IN_MENU :MENU; ITEM :LINE_ID; CH_STYLE :STYLE )
is			--------------


  procedure JMP_SET_ITEM_STYLE( IN_MENU :MENU; ITEM :LINE_ID; CH_STYLE :STYLE );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_SET_ITEM_STYLE );	for JMP_SET_ITEM_STYLE use at JMP_TBL( 24 );

begin JMP_SET_ITEM_STYLE( IN_MENU, ITEM, CH_STYLE );

end	SET_ITEM_STYLE;			pragma INLINE( SET_ITEM_STYLE );
	--------------


--(25)			--------------
	function		GET_ITEM_STYLE	( IN_MENU :MENU; ITEM :LINE_ID ) return STYLE
is			--------------

  function JMP_GET_ITEM_STYLE( IN_MENU :MENU; ITEM :LINE_ID ) return STYLE;
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_GET_ITEM_STYLE );	for JMP_GET_ITEM_STYLE use at JMP_TBL( 25 );

begin return JMP_GET_ITEM_STYLE( IN_MENU, ITEM );

end	GET_ITEM_STYLE;			pragma INLINE( GET_ITEM_STYLE );
	--------------



		--    M I S C E L L A N E O U S    R O U T I N E S


--(26)			--------------
	procedure		CALC_MENU_SIZE	( THE_MENU :MENU )
is			--------------

  procedure JMP_CALC_MENU_SIZE( THE_MENU :MENU );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_CALC_MENU_SIZE );	for JMP_CALC_MENU_SIZE use at JMP_TBL( 26 );

begin JMP_CALC_MENU_SIZE( THE_MENU );

end	CALC_MENU_SIZE;			pragma INLINE( CALC_MENU_SIZE );
	--------------


--(27)			------------
	function		COUNT_M_ITEM	( THE_MENU :MENU ) return SHORT
is			------------

  function JMP_COUNT_M_ITEM( THE_MENU :MENU ) return SHORT;
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_COUNT_M_ITEM );	for JMP_COUNT_M_ITEM use at JMP_TBL( 27 );

begin return JMP_COUNT_M_ITEM( THE_MENU );

end	COUNT_M_ITEM;			pragma INLINE( COUNT_M_ITEM );
	------------


--(28)			---------
	function		GET_M_HDL		( M :MENU_ID ) return MENU
is			---------

  function JMP_GET_M_HDL( M :MENU_ID ) return MENU;
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_GET_M_HDL );	for JMP_GET_M_HDL use at JMP_TBL( 28 );

begin return JMP_GET_M_HDL( M );

end	GET_M_HDL;			pragma INLINE( GET_M_HDL );
	---------


--(29)			--------------
	procedure		FLASH_MENU_BAR	( M :MENU_ID )
is			--------------

  procedure JMP_FLASH_MENU_BAR ( M :MENU_ID );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_FLASH_MENU_BAR );	for JMP_FLASH_MENU_BAR use at JMP_TBL( 29 );

begin JMP_FLASH_MENU_BAR( M );

end	FLASH_MENU_BAR;			pragma INLINE( FLASH_MENU_BAR );
	--------------


--(30)			--------------
	procedure		SET_MENU_FLASH	( COUNT :SHORT )
is			--------------

  procedure JMP_SET_MENU_FLASH( COUNT :SHORT );
  JMP_TBL	: MENUS_TOC;			for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MENUS );
  pragma INTERFACE( ADA, JMP_SET_MENU_FLASH );	for JMP_SET_MENU_FLASH use at JMP_TBL( 30 );

begin JMP_SET_MENU_FLASH( COUNT );
end	SET_MENU_FLASH;			pragma INLINE( SET_MENU_FLASH );
	--------------



			----
	package		IMPL
is			----

		--    V I D E

end	IMPL;
	----

	package body	IMPL is separate;

--======================================================================================================================
end	MENUS;
	-----
