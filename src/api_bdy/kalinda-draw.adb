--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
--|-------------------------------------------------------------------------------------------------
--|		KALINDA.DRAW
--|-------------------------------------------------------------------------------------------------
separate ( KALINDA )
package body DRAW is
--|-------------------------------------------------------------------------------------------------

  subtype DRAW_TOC		  is DISPATCH.TOC ( 0..119 );							--| MODELE DE LA TABLE DES SAUTS POUR L UNITE DRAW

--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE DRAW.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

--	GRAFPORT ROUTINES
 
--|#################################################################################################
--|		PROCEDURE OPEN_PORT			(0)
procedure OPEN_PORT ( PORT :in out GRAF_PORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_OPEN_PORT ( PORT :in out GRAF_PORT );
  pragma INTERFACE ( ADA, JMP_OPEN_PORT ); for JMP_OPEN_PORT use at JMP_TBL( 0 );

begin JMP_OPEN_PORT ( PORT ); end OPEN_PORT;
pragma INLINE( OPEN_PORT );
--|#################################################################################################
--|		PROCEDURE INIT_PORT			(1)
procedure INIT_PORT ( PORT :in out GRAF_PORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_INIT_PORT ( PORT :in out GRAF_PORT );
  pragma INTERFACE ( ADA, JMP_INIT_PORT ); for JMP_INIT_PORT use at JMP_TBL( 1 );

begin JMP_INIT_PORT ( PORT ); end INIT_PORT;
pragma INLINE( INIT_PORT );
--|#################################################################################################
--|		PROCEDURE CLOSE_PORT		(2)
procedure CLOSE_PORT ( PORT :in out GRAF_PORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_CLOSE_PORT ( PORT :in out GRAF_PORT );
  pragma INTERFACE ( ADA, JMP_CLOSE_PORT ); for JMP_CLOSE_PORT use at JMP_TBL( 2 );

begin JMP_CLOSE_PORT ( PORT ); end CLOSE_PORT;
pragma INLINE( CLOSE_PORT );
--|#################################################################################################
--|		PROCEDURE SET_PORT			(3)
procedure SET_PORT ( PORT : GRAF_PORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SET_PORT ( PORT : GRAF_PORT );
  pragma INTERFACE ( ADA, JMP_SET_PORT ); for JMP_SET_PORT use at JMP_TBL( 3 );

begin JMP_SET_PORT ( PORT ); end SET_PORT;
pragma INLINE( SET_PORT );
--|#################################################################################################
--|		FUNCTION GET_PORT			(4)
function GET_PORT return GRAF_PORT is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_GET_PORT return GRAF_PORT;
  pragma INTERFACE ( ADA, JMP_GET_PORT); for JMP_GET_PORT use at JMP_TBL( 4 );

begin return JMP_GET_PORT; end GET_PORT;
pragma INLINE( GET_PORT );
--|#################################################################################################
--|		PROCEDURE GRAF_DEVICE		(5)
procedure GRAF_DEVICE ( DEVICE :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_GRAF_DEVICE ( DEVICE :SHORT );
  pragma INTERFACE ( ADA, JMP_GRAF_DEVICE ); for JMP_GRAF_DEVICE use at JMP_TBL( 5 );

begin JMP_GRAF_DEVICE ( DEVICE ); end GRAF_DEVICE;
pragma INLINE( GRAF_DEVICE );
--|#################################################################################################
--|		PROCEDURE SET_PORT_BITS		(6)
procedure SET_PORT_BITS ( BM :BIT_MAP ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SET_PORT_BITS ( BM :BIT_MAP );
  pragma INTERFACE ( ADA, JMP_SET_PORT_BITS ); for JMP_SET_PORT_BITS use at JMP_TBL( 6 );

begin JMP_SET_PORT_BITS ( BM ); end SET_PORT_BITS;
pragma INLINE( SET_PORT_BITS );
--|#################################################################################################
--|		PROCEDURE PORT_SIZE			(7)
procedure PORT_SIZE ( WIDTH_HEIGHT :POINT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_PORT_SIZE ( WIDTH_HEIGHT :POINT );
  pragma INTERFACE ( ADA, JMP_PORT_SIZE); for JMP_PORT_SIZE use at JMP_TBL( 7 );

begin JMP_PORT_SIZE ( WIDTH_HEIGHT ); end PORT_SIZE;
pragma INLINE( PORT_SIZE );
--|#################################################################################################
--|		PROCEDURE MOVE_PORT_TO		(8)
procedure MOVE_PORT_TO ( TOP_LEFT_GLOBAL :POINT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_MOVE_PORT_TO ( TOP_LEFT_GLOBAL :POINT );
  pragma INTERFACE ( ADA, JMP_MOVE_PORT_TO ); for JMP_MOVE_PORT_TO use at JMP_TBL( 8 );

begin JMP_MOVE_PORT_TO ( TOP_LEFT_GLOBAL ); end MOVE_PORT_TO;
pragma INLINE( MOVE_PORT_TO );
--|#################################################################################################
--|		PROCEDURE SET_ORIGIN		(9)
procedure SET_ORIGIN ( ORIG :POINT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SET_ORIGIN ( ORIG :POINT );
  pragma INTERFACE ( ADA, JMP_SET_ORIGIN ); for JMP_SET_ORIGIN use at JMP_TBL( 9 );

begin JMP_SET_ORIGIN ( ORIG ); end SET_ORIGIN;
pragma INLINE( SET_ORIGIN );
--|#################################################################################################
--|		PROCEDURE SET_CLIP			(10)
procedure SET_CLIP ( RGN :RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SET_CLIP ( RGN :RGN_HDL );
  pragma INTERFACE ( ADA, JMP_SET_CLIP); for JMP_SET_CLIP use at JMP_TBL( 10 );

begin JMP_SET_CLIP ( RGN ); end SET_CLIP;
pragma INLINE( SET_CLIP );
--|#################################################################################################
--|		PROCEDURE GET_CLIP			(11)
procedure GET_CLIP ( RGN :in out RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_GET_CLIP ( RGN :in out RGN_HDL );
  pragma INTERFACE ( ADA, JMP_GET_CLIP ); for JMP_GET_CLIP use at JMP_TBL( 11 );

begin JMP_GET_CLIP ( RGN ); end GET_CLIP;
pragma INLINE( GET_CLIP );
--|#################################################################################################
--|		PROCEDURE CLIP_RECT			(12)
procedure CLIP_RECT ( R :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_CLIP_RECT ( R :RECT );
  pragma INTERFACE ( ADA, JMP_CLIP_RECT ); for JMP_CLIP_RECT use at JMP_TBL( 12 );

begin JMP_CLIP_RECT ( R ); end CLIP_RECT;
pragma INLINE( CLIP_RECT );
--|#################################################################################################
--|		PROCEDURE BACK_PAT			(13)
procedure BACK_PAT ( PAT :PATTERN ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_BACK_PAT ( PAT :PATTERN );
  pragma INTERFACE ( ADA, JMP_BACK_PAT ); for JMP_BACK_PAT use at JMP_TBL( 13 );

begin JMP_BACK_PAT ( PAT ); end BACK_PAT;
pragma INLINE( BACK_PAT );
--|#################################################################################################

--	CURSOR HANDLING ROUTINES

--|#################################################################################################
--|		PROCEDURE INIT_CURSOR		(14)
procedure INIT_CURSOR is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_INIT_CURSOR;
  pragma INTERFACE ( ADA, JMP_INIT_CURSOR ); for JMP_INIT_CURSOR use at JMP_TBL( 14 );

begin JMP_INIT_CURSOR; end INIT_CURSOR;
pragma INLINE( INIT_CURSOR );
--|#################################################################################################
--|		PROCEDURE SET_CURSOR		(15)
procedure SET_CURSOR ( CRSR :CURSOR_REC ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SET_CURSOR ( CRSR :CURSOR_REC );
  pragma INTERFACE ( ADA, JMP_SET_CURSOR ); for JMP_SET_CURSOR use at JMP_TBL( 15 );

begin JMP_SET_CURSOR ( CRSR ); end SET_CURSOR;
pragma INLINE( SET_CURSOR );

--|		PROCEDURE HIDE_CURSOR		(16)
procedure HIDE_CURSOR is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_HIDE_CURSOR;
  pragma INTERFACE ( ADA, JMP_HIDE_CURSOR ); for JMP_HIDE_CURSOR use at JMP_TBL( 16 );

begin JMP_HIDE_CURSOR; end HIDE_CURSOR;
pragma INLINE( HIDE_CURSOR );
--|#################################################################################################
--|		PROCEDURE SHOW_CURSOR		(17)
procedure SHOW_CURSOR is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SHOW_CURSOR;
  pragma INTERFACE ( ADA, JMP_SHOW_CURSOR ); for JMP_SHOW_CURSOR use at JMP_TBL( 17 );

begin JMP_SHOW_CURSOR; end SHOW_CURSOR;
pragma INLINE( SHOW_CURSOR );
--|#################################################################################################
--|		PROCEDURE OBSCURE_CURSOR		(18)
procedure OBSCURE_CURSOR is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_OBSCURE_CURSOR;
  pragma INTERFACE ( ADA, JMP_OBSCURE_CURSOR ); for JMP_OBSCURE_CURSOR use at JMP_TBL( 18 );

begin JMP_OBSCURE_CURSOR; end OBSCURE_CURSOR;
pragma INLINE( OBSCURE_CURSOR );
--|#################################################################################################

--	PEN AND LINE DRAWING ROUTINES

--|#################################################################################################
--|		PROCEDURE HIDE_PEN			(19)
procedure HIDE_PEN is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_HIDE_PEN;
  pragma INTERFACE ( ADA, JMP_HIDE_PEN ); for JMP_HIDE_PEN use at JMP_TBL( 19 );

begin JMP_HIDE_PEN; end HIDE_PEN;
pragma INLINE( HIDE_PEN );
--|#################################################################################################
--|		PROCEDURE SHOW_PEN			(20)
procedure SHOW_PEN is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SHOW_PEN;
  pragma INTERFACE ( ADA, JMP_SHOW_PEN ); for JMP_SHOW_PEN use at JMP_TBL( 20 );

begin JMP_SHOW_PEN; end SHOW_PEN;
pragma INLINE( SHOW_PEN );
--|#################################################################################################
--|		PROCEDURE GET_PEN			(21)
procedure GET_PEN ( PT :out POINT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_GET_PEN ( PT :out POINT );
  pragma INTERFACE ( ADA, JMP_GET_PEN ); for JMP_GET_PEN use at JMP_TBL( 21 );

begin JMP_GET_PEN ( PT ); end GET_PEN;
pragma INLINE( GET_PEN );
--|#################################################################################################
--|		FUNCTION GET_PEN_STATE		(22)
function GET_PEN_STATE return PEN_STATE is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_GET_PEN_STATE return PEN_STATE;
  pragma INTERFACE ( ADA, JMP_GET_PEN_STATE ); for JMP_GET_PEN_STATE use at JMP_TBL( 22 );

begin return JMP_GET_PEN_STATE; end GET_PEN_STATE;
pragma INLINE( GET_PEN_STATE );
--|#################################################################################################
--|		PROCEDURE SET_PEN_STATE		(23)
procedure SET_PEN_STATE ( PN_STATE :PEN_STATE ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SET_PEN_STATE ( PN_STATE :PEN_STATE );
  pragma INTERFACE ( ADA, JMP_SET_PEN_STATE ); for JMP_SET_PEN_STATE use at JMP_TBL( 23 );

begin JMP_SET_PEN_STATE ( PN_STATE ); end SET_PEN_STATE;
pragma INLINE( SET_PEN_STATE );
--|#################################################################################################
--|		PROCEDURE PEN_SIZE			(24)
procedure PEN_SIZE ( WIDTH, HEIGHT :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_PEN_SIZE ( WIDTH, HEIGHT :SHORT );
  pragma INTERFACE ( ADA, JMP_PEN_SIZE ); for JMP_PEN_SIZE use at JMP_TBL( 24 );

begin JMP_PEN_SIZE ( WIDTH, HEIGHT ); end PEN_SIZE;
pragma INLINE( PEN_SIZE );
--|#################################################################################################
--|		PROCEDURE PEN_MODE			(25)
procedure PEN_MODE ( MODE :TRANSFER_MODE ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_PEN_MODE ( MODE :TRANSFER_MODE );
  pragma INTERFACE ( ADA, JMP_PEN_MODE ); for JMP_PEN_MODE use at JMP_TBL( 25 );

begin JMP_PEN_MODE ( MODE ); end PEN_MODE;
pragma INLINE( PEN_MODE );
--|#################################################################################################
--|		PROCEDURE PEN_PAT			(26)
procedure PEN_PAT ( PAT :PATTERN ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_PEN_PAT ( PAT :PATTERN );
  pragma INTERFACE ( ADA, JMP_PEN_PAT ); for JMP_PEN_PAT use at JMP_TBL( 26 );

begin JMP_PEN_PAT ( PAT ); end PEN_PAT;
pragma INLINE( PEN_PAT );
--|#################################################################################################
--|		PROCEDURE PEN_NORMAL		(27)
procedure PEN_NORMAL is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_PEN_NORMAL;
  pragma INTERFACE ( ADA, JMP_PEN_NORMAL ); for JMP_PEN_NORMAL use at JMP_TBL( 27 );

begin JMP_PEN_NORMAL; end PEN_NORMAL;
pragma INLINE( PEN_NORMAL );
--|#################################################################################################
--|		PROCEDURE MOVE_TO			(28)
procedure MOVE_TO ( P :POINT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_MOVE_TO ( P :POINT );
  pragma INTERFACE ( ADA, JMP_MOVE_TO ); for JMP_MOVE_TO use at JMP_TBL( 28 );

begin JMP_MOVE_TO ( P ); end MOVE_TO;
pragma INLINE( MOVE_TO );
--|#################################################################################################
--|		PROCEDURE MOVE			(29)
procedure MOVE ( DH, DV :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_MOVE ( DH, DV :SHORT );
  pragma INTERFACE ( ADA, JMP_MOVE ); for JMP_MOVE use at JMP_TBL( 29 );

begin JMP_MOVE ( DH, DV ); end MOVE;
pragma INLINE( MOVE );
--|#################################################################################################
--|		PROCEDURE LINE_TO			(30)
procedure LINE_TO ( P :POINT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_LINE_TO ( P :POINT );
  pragma INTERFACE ( ADA, JMP_LINE_TO ); for JMP_LINE_TO use at JMP_TBL( 30 );

begin JMP_LINE_TO ( P ); end LINE_TO;
pragma INLINE( LINE_TO );
--|#################################################################################################
--|		PROCEDURE LINE			(31)
procedure LINE ( DH, DV :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_LINE ( DH, DV :SHORT );
  pragma INTERFACE ( ADA, JMP_LINE ); for JMP_LINE use at JMP_TBL( 31 );

begin JMP_LINE ( DH, DV ); end LINE;
pragma INLINE( LINE );
--|#################################################################################################

--	TEXT DRAWING ROUTINES

--|#################################################################################################
--|		PROCEDURE TEXT_FONT			(32)
procedure TEXT_FONT ( FONT :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_TEXT_FONT ( FONT :SHORT );
  pragma INTERFACE ( ADA, JMP_TEXT_FONT ); for JMP_TEXT_FONT use at JMP_TBL( 32 );

begin JMP_TEXT_FONT ( FONT ); end TEXT_FONT;
pragma INLINE( TEXT_FONT );
--|#################################################################################################
--|		PROCEDURE TEXT_FACE			(33)
procedure TEXT_FACE ( FACE :STYLE ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_TEXT_FACE ( FACE :STYLE );
  pragma INTERFACE ( ADA, JMP_TEXT_FACE ); for JMP_TEXT_FACE use at JMP_TBL( 33 );

begin JMP_TEXT_FACE ( FACE ); end TEXT_FACE;
pragma INLINE( TEXT_FACE );
--|#################################################################################################
--|		PROCEDURE TEXT_MODE			(34)
procedure TEXT_MODE ( MODE :TRANSFER_MODE ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_TEXT_MODE ( MODE :TRANSFER_MODE );
  pragma INTERFACE ( ADA, JMP_TEXT_MODE ); for JMP_TEXT_MODE use at JMP_TBL( 34 );

begin JMP_TEXT_MODE ( MODE ); end TEXT_MODE;
pragma INLINE( TEXT_MODE );
--|#################################################################################################
--|		PROCEDURE TEXT_SIZE			(35)
procedure TEXT_SIZE ( SIZE :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_TEXT_SIZE ( SIZE :SHORT );
  pragma INTERFACE ( ADA, JMP_TEXT_SIZE ); for JMP_TEXT_SIZE use at JMP_TBL( 35 );

begin JMP_TEXT_SIZE ( SIZE ); end TEXT_SIZE;
pragma INLINE( TEXT_SIZE );
--|#################################################################################################
--|		PROCEDURE SPACE_EXTRA		(36)
procedure SPACE_EXTRA ( EXTRA :FIXED ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SPACE_EXTRA ( EXTRA :FIXED );
  pragma INTERFACE ( ADA, JMP_SPACE_EXTRA ); for JMP_SPACE_EXTRA use at JMP_TBL( 36 );

begin JMP_SPACE_EXTRA ( EXTRA ); end SPACE_EXTRA;
pragma INLINE( SPACE_EXTRA );
--|#################################################################################################
--|		PROCEDURE DRAW_CHAR			(37)
procedure DRAW_CHAR ( CH :CHAR ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_DRAW_CHAR ( CH :CHAR );
  pragma INTERFACE ( ADA, JMP_DRAW_CHAR ); for JMP_DRAW_CHAR use at JMP_TBL( 37 );

begin JMP_DRAW_CHAR ( CH ); end DRAW_CHAR;
pragma INLINE( DRAW_CHAR );
--|#################################################################################################
--|		PROCEDURE DRAW_STRING		(38)
procedure DRAW_STRING ( S :STRING ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_DRAW_STRING ( S :STRING );
  pragma INTERFACE ( ADA, JMP_DRAW_STRING ); for JMP_DRAW_STRING use at JMP_TBL( 38 );

begin JMP_DRAW_STRING ( S ); end DRAW_STRING;
pragma INLINE( DRAW_STRING );
--|#################################################################################################
--|		PROCEDURE DRAW_TEXT			(39)
procedure DRAW_TEXT ( TEXT_BUF :ADDRESS; FIRST_BYTE :NATURAL; BYTE_COUNT :POSITIVE ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_DRAW_TEXT ( TEXT_BUF :ADDRESS; FIRST_BYTE :NATURAL; BYTE_COUNT :POSITIVE );
  pragma INTERFACE ( ADA, JMP_DRAW_TEXT ); for JMP_DRAW_TEXT use at JMP_TBL( 39 );

begin JMP_DRAW_TEXT ( TEXT_BUF, FIRST_BYTE, BYTE_COUNT ); end DRAW_TEXT;
pragma INLINE( DRAW_TEXT );
--|#################################################################################################
--|		FUNCTION CHAR_WIDTH			(40)
function CHAR_WIDTH ( CH :CHAR ) return SHORT is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_CHAR_WIDTH ( CH :CHAR ) return SHORT;
  pragma INTERFACE ( ADA, JMP_CHAR_WIDTH ); for JMP_CHAR_WIDTH use at JMP_TBL( 40 );

begin return JMP_CHAR_WIDTH ( CH ); end CHAR_WIDTH;
pragma INLINE( CHAR_WIDTH );
--|#################################################################################################
--|		FUNCTION STRING_WIDTH		(41)
function STRING_WIDTH ( S :STRING ) return SHORT is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_STRING_WIDTH ( S :STRING ) return SHORT;
  pragma INTERFACE ( ADA, JMP_STRING_WIDTH ); for JMP_STRING_WIDTH use at JMP_TBL( 41 );

begin return JMP_STRING_WIDTH ( S ); end STRING_WIDTH;
pragma INLINE( STRING_WIDTH );
--|#################################################################################################
--|		FUNCTION TEXT_WIDTH			(42)
function TEXT_WIDTH ( TEXT_BUF :ADDRESS; FIRST_BYTE :NATURAL; BYTE_COUNT :POSITIVE ) return SHORT is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_TEXT_WIDTH ( TEXT_BUF :ADDRESS; FIRST_BYTE :NATURAL; BYTE_COUNT :POSITIVE ) return SHORT;
  pragma INTERFACE ( ADA, JMP_TEXT_WIDTH ); for JMP_TEXT_WIDTH use at JMP_TBL( 42 );

begin return JMP_TEXT_WIDTH ( TEXT_BUF, FIRST_BYTE, BYTE_COUNT ); end TEXT_WIDTH;
pragma INLINE( TEXT_WIDTH );
--|#################################################################################################
--|		FUNCTION GET_FONT_INFO		(43)
function GET_FONT_INFO return FONT_INFO is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_GET_FONT_INFO return FONT_INFO;
  pragma INTERFACE ( ADA, JMP_GET_FONT_INFO ); for JMP_GET_FONT_INFO use at JMP_TBL( 43 );

begin return JMP_GET_FONT_INFO; end GET_FONT_INFO;
pragma INLINE( GET_FONT_INFO );
--|#################################################################################################

-- CALCULATIONS WITH RECTANGLES

--|#################################################################################################
--|		PROCEDURE OFFSET_RECT		(44)
procedure OFFSET_RECT ( R :in out RECT; DH_DV :POINT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_OFFSET_RECT ( R :in out RECT; DH_DV :POINT );
  pragma INTERFACE ( ADA, JMP_OFFSET_RECT ); for JMP_OFFSET_RECT use at JMP_TBL( 44 );

begin JMP_OFFSET_RECT ( R, DH_DV ); end OFFSET_RECT;
pragma INLINE( OFFSET_RECT );
--|#################################################################################################
--|		PROCEDURE INSET_RECT		(45)
procedure INSET_RECT ( R :in out RECT; DH_DV :POINT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_INSET_RECT ( R :in out RECT; DH_DV :POINT );
  pragma INTERFACE ( ADA, JMP_INSET_RECT ); for JMP_INSET_RECT use at JMP_TBL( 45 );

begin JMP_INSET_RECT ( R, DH_DV ); end INSET_RECT;
pragma INLINE( INSET_RECT );
--|#################################################################################################
--|		FUNCTION SECT_RECT			(46)
function SECT_RECT ( RECT1, RECT2 :RECT ) return RECT is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_SECT_RECT ( RECT1, RECT2 :RECT ) return RECT;
  pragma INTERFACE ( ADA, JMP_SECT_RECT ); for JMP_SECT_RECT use at JMP_TBL( 46 );

begin return JMP_SECT_RECT ( RECT1, RECT2 ); end SECT_RECT;
pragma INLINE( SECT_RECT );
--|#################################################################################################
--|		FUNCTION UNION_RECT			(47)
function UNION_RECT ( RECT1, RECT2 :RECT ) return RECT is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_UNION_RECT ( RECT1, RECT2 :RECT ) return RECT;
  pragma INTERFACE ( ADA, JMP_UNION_RECT ); for JMP_UNION_RECT use at JMP_TBL( 47 );

begin return JMP_UNION_RECT ( RECT1, RECT2 ); end UNION_RECT;
pragma INLINE( UNION_RECT );
--|#################################################################################################
--|		FUNCTION PT_IN_RECT			(48)
function PT_IN_RECT ( PT :POINT; R :RECT ) return BOOLEAN is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_PT_IN_RECT ( PT :POINT; R :RECT ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_PT_IN_RECT ); for JMP_PT_IN_RECT use at JMP_TBL( 48 );

begin return JMP_PT_IN_RECT ( PT, R ); end PT_IN_RECT;
pragma INLINE( PT_IN_RECT );
--|#################################################################################################
--|		PROCEDURE PT_2_RECT			(49)
procedure PT_2_RECT ( PT1, PT2 :POINT; DST_RECT :out RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_PT_2_RECT ( PT1, PT2 :POINT; DST_RECT :out RECT );
  pragma INTERFACE ( ADA, JMP_PT_2_RECT ); for JMP_PT_2_RECT use at JMP_TBL( 49 );

begin JMP_PT_2_RECT ( PT1, PT2, DST_RECT ); end PT_2_RECT;
pragma INLINE( PT_2_RECT );
--|#################################################################################################
--|		PROCEDURE PT_TO_ANGLE		(50)
procedure PT_TO_ANGLE ( R :RECT; PT :POINT; ANGLE :out SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_PT_TO_ANGLE ( R :RECT; PT :POINT; ANGLE :out SHORT );
  pragma INTERFACE ( ADA, JMP_PT_TO_ANGLE ); for JMP_PT_TO_ANGLE use at JMP_TBL( 50 );

begin JMP_PT_TO_ANGLE ( R, PT, ANGLE ); end PT_TO_ANGLE;
pragma INLINE( PT_TO_ANGLE );
--|#################################################################################################
--|		FUNCTION EMPTY_RECT			(51)
function EMPTY_RECT ( R :RECT ) return BOOLEAN is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_EMPTY_RECT ( R :RECT ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_EMPTY_RECT ); for JMP_EMPTY_RECT use at JMP_TBL( 51 );

begin return JMP_EMPTY_RECT ( R ); end EMPTY_RECT;
pragma INLINE( EMPTY_RECT );
--|#################################################################################################

-- GRAPHIC OPERATIONS ON RECTANGLES

--|#################################################################################################
--|		PROCEDURE FRAME_RECT		(52)
procedure FRAME_RECT ( R :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_FRAME_RECT ( R :RECT );
  pragma INTERFACE ( ADA, JMP_FRAME_RECT ); for JMP_FRAME_RECT use at JMP_TBL( 52 );

begin JMP_FRAME_RECT ( R ); end FRAME_RECT;
pragma INLINE( FRAME_RECT );
--|#################################################################################################
--|		PROCEDURE PAINT_RECT		(53)
procedure PAINT_RECT ( R :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_PAINT_RECT ( R :RECT );
  pragma INTERFACE ( ADA, JMP_PAINT_RECT ); for JMP_PAINT_RECT use at JMP_TBL( 53 );

begin JMP_PAINT_RECT ( R ); end PAINT_RECT;
pragma INLINE( PAINT_RECT );
--|#################################################################################################
--|		PROCEDURE ERASE_RECT		(54)
procedure ERASE_RECT ( R :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_ERASE_RECT ( R :RECT );
  pragma INTERFACE ( ADA, JMP_ERASE_RECT ); for JMP_ERASE_RECT use at JMP_TBL( 54 );

begin JMP_ERASE_RECT ( R ); end ERASE_RECT;
pragma INLINE( ERASE_RECT );
--|#################################################################################################
--|		PROCEDURE INVERT_RECT		(55)
procedure INVERT_RECT ( R :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_INVERT_RECT ( R :RECT );
  pragma INTERFACE ( ADA, JMP_INVERT_RECT ); for JMP_INVERT_RECT use at JMP_TBL( 55 );

begin JMP_INVERT_RECT ( R ); end INVERT_RECT;
pragma INLINE( INVERT_RECT );
--|#################################################################################################
--|		PROCEDURE FILL_RECT			(56)
procedure FILL_RECT ( R :RECT; PAT :PATTERN ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_FILL_RECT ( R :RECT; PAT :PATTERN );
  pragma INTERFACE ( ADA, JMP_FILL_RECT ); for JMP_FILL_RECT use at JMP_TBL( 56 );

begin JMP_FILL_RECT ( R, PAT ); end FILL_RECT;
pragma INLINE( FILL_RECT );
--|#################################################################################################

-- GRAPHIC OPERATIONS ON OVALS

--|#################################################################################################
--|		PROCEDURE FRAME_OVAL		(57)
procedure FRAME_OVAL ( R :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_FRAME_OVAL ( R :RECT );
  pragma INTERFACE ( ADA, JMP_FRAME_OVAL ); for JMP_FRAME_OVAL use at JMP_TBL( 57 );

begin JMP_FRAME_OVAL ( R ); end FRAME_OVAL;
pragma INLINE( FRAME_OVAL );
--|#################################################################################################
--|		PROCEDURE PAINT_OVAL		(58)
procedure PAINT_OVAL ( R :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_PAINT_OVAL ( R :RECT );
  pragma INTERFACE ( ADA, JMP_PAINT_OVAL ); for JMP_PAINT_OVAL use at JMP_TBL( 58 );

begin JMP_PAINT_OVAL ( R ); end PAINT_OVAL;
pragma INLINE( PAINT_OVAL );
--|#################################################################################################
--|		PROCEDURE ERASE_OVAL		(59)
procedure ERASE_OVAL ( R :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_ERASE_OVAL ( R :RECT );
  pragma INTERFACE ( ADA, JMP_ERASE_OVAL ); for JMP_ERASE_OVAL use at JMP_TBL( 59 );

begin JMP_ERASE_OVAL ( R ); end ERASE_OVAL;
pragma INLINE( ERASE_OVAL );
--|#################################################################################################
--|		PROCEDURE INVERT_OVAL		(60)
procedure INVERT_OVAL ( R :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_INVERT_OVAL ( R :RECT );
  pragma INTERFACE ( ADA, JMP_INVERT_OVAL ); for JMP_INVERT_OVAL use at JMP_TBL( 60 );

begin JMP_INVERT_OVAL ( R ); end INVERT_OVAL;
pragma INLINE( INVERT_OVAL );
--|#################################################################################################
--|		PROCEDURE FILL_OVAL			(61)
procedure FILL_OVAL ( R :RECT; PAT :PATTERN ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_FILL_OVAL ( R :RECT; PAT :PATTERN );
  pragma INTERFACE ( ADA, JMP_FILL_OVAL ); for JMP_FILL_OVAL use at JMP_TBL( 61 );

begin JMP_FILL_OVAL ( R, PAT ); end FILL_OVAL;
pragma INLINE( FILL_OVAL );
--|#################################################################################################

-- GRAPHIC OPERATIONS ON ROUNDED-CORNER RECTANGLES

--|#################################################################################################
--|		PROCEDURE FRAME_ROUND_RECT		(62)
procedure FRAME_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_FRAME_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );
  pragma INTERFACE ( ADA, JMP_FRAME_ROUND_RECT ); for JMP_FRAME_ROUND_RECT use at JMP_TBL( 62 );

begin JMP_FRAME_ROUND_RECT ( R, OVAL_WIDTH, OVAL_HEIGHT ); end FRAME_ROUND_RECT;
pragma INLINE( FRAME_ROUND_RECT );
--|#################################################################################################
--|		PROCEDURE PAINT_ROUND_RECT		(63)
procedure PAINT_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_PAINT_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );
  pragma INTERFACE ( ADA, JMP_PAINT_ROUND_RECT ); for JMP_PAINT_ROUND_RECT use at JMP_TBL( 63 );

begin JMP_PAINT_ROUND_RECT ( R, OVAL_WIDTH, OVAL_HEIGHT ); end PAINT_ROUND_RECT;
pragma INLINE( PAINT_ROUND_RECT );
--|#################################################################################################
--|		PROCEDURE ERASE_ROUND_RECT		(64)
procedure ERASE_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_ERASE_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );
  pragma INTERFACE ( ADA, JMP_ERASE_ROUND_RECT ); for JMP_ERASE_ROUND_RECT use at JMP_TBL( 64 );

begin JMP_ERASE_ROUND_RECT ( R, OVAL_WIDTH, OVAL_HEIGHT ); end ERASE_ROUND_RECT;
pragma INLINE( ERASE_ROUND_RECT );
--|#################################################################################################
--|		PROCEDURE INVERT_ROUND_RECT		(65)
procedure INVERT_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_INVERT_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT );
  pragma INTERFACE ( ADA, JMP_INVERT_ROUND_RECT ); for JMP_INVERT_ROUND_RECT use at JMP_TBL( 65 );

begin JMP_INVERT_ROUND_RECT ( R, OVAL_WIDTH, OVAL_HEIGHT ); end INVERT_ROUND_RECT;
pragma INLINE( INVERT_ROUND_RECT );
--|#################################################################################################
--|		PROCEDURE FILL_ROUND_RECT		(66)
procedure FILL_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT; PAT :PATTERN ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_FILL_ROUND_RECT ( R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT; PAT :PATTERN );
  pragma INTERFACE ( ADA, JMP_FILL_ROUND_RECT ); for JMP_FILL_ROUND_RECT use at JMP_TBL( 66 );

begin JMP_FILL_ROUND_RECT ( R, OVAL_WIDTH, OVAL_HEIGHT, PAT ); end FILL_ROUND_RECT;
pragma INLINE( FILL_ROUND_RECT );
--|#################################################################################################

-- GRAPHIC OPERATIONS ON ARCS AND WEDGES

--|#################################################################################################
--|		PROCEDURE FRAME_ARC			(67)
procedure FRAME_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_FRAME_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT );
  pragma INTERFACE ( ADA, JMP_FRAME_ARC ); for JMP_FRAME_ARC use at JMP_TBL( 67 );

begin JMP_FRAME_ARC ( R, START_ANGLE, ARC_ANGLE ); end FRAME_ARC;
pragma INLINE( FRAME_ARC );
--|#################################################################################################
--|		PROCEDURE PAINT_ARC			(68)
procedure PAINT_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_PAINT_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT );
  pragma INTERFACE ( ADA, JMP_PAINT_ARC ); for JMP_PAINT_ARC use at JMP_TBL( 68 );

begin JMP_PAINT_ARC ( R, START_ANGLE, ARC_ANGLE ); end PAINT_ARC;
pragma INLINE( PAINT_ARC );
--|#################################################################################################
--|		PROCEDURE ERASE_ARC			(69)
procedure ERASE_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_ERASE_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT );
  pragma INTERFACE ( ADA, JMP_ERASE_ARC ); for JMP_ERASE_ARC use at JMP_TBL( 69 );

begin JMP_ERASE_ARC ( R, START_ANGLE, ARC_ANGLE ); end ERASE_ARC;
pragma INLINE( ERASE_ARC );
--|#################################################################################################
--|		PROCEDURE INVERT_ARC		(70)
procedure INVERT_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_INVERT_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT );
  pragma INTERFACE ( ADA, JMP_INVERT_ARC ); for JMP_INVERT_ARC use at JMP_TBL( 70 );

begin JMP_INVERT_ARC ( R, START_ANGLE, ARC_ANGLE ); end INVERT_ARC;
pragma INLINE( INVERT_ARC );
--|#################################################################################################
--|		PROCEDURE FILL_ARC			(71)
procedure FILL_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT; PAT :PATTERN ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_FILL_ARC ( R :RECT; START_ANGLE, ARC_ANGLE :SHORT; PAT :PATTERN );
  pragma INTERFACE ( ADA, JMP_FILL_ARC ); for JMP_FILL_ARC use at JMP_TBL( 71 );

begin JMP_FILL_ARC ( R, START_ANGLE, ARC_ANGLE, PAT ); end FILL_ARC;
pragma INLINE( FILL_ARC );
--|#################################################################################################

-- CALCULATIONS WITH REGIONS

 --|#################################################################################################
--|		FUNCTION NEW_RGN			(72)
function NEW_RGN return RGN_HDL is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_NEW_RGN return RGN_HDL;
  pragma INTERFACE ( ADA, JMP_NEW_RGN ); for JMP_NEW_RGN use at JMP_TBL( 72 );

begin return JMP_NEW_RGN; end NEW_RGN;
pragma INLINE( NEW_RGN );
--|#################################################################################################
--|		PROCEDURE OPEN_RGN			(73)
procedure OPEN_RGN is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_OPEN_RGN;
  pragma INTERFACE ( ADA, JMP_OPEN_RGN ); for JMP_OPEN_RGN use at JMP_TBL( 73 );

begin JMP_OPEN_RGN; end OPEN_RGN;
pragma INLINE( OPEN_RGN );
--|#################################################################################################
--|		PROCEDURE CLOSE_RGN			(74)
procedure CLOSE_RGN ( DST_RGN :in out RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_CLOSE_RGN ( DST_RGN :in out RGN_HDL );
  pragma INTERFACE ( ADA, JMP_CLOSE_RGN ); for JMP_CLOSE_RGN use at JMP_TBL( 74 );

begin JMP_CLOSE_RGN ( DST_RGN ); end CLOSE_RGN;
pragma INLINE( CLOSE_RGN );
--|#################################################################################################
--|		PROCEDURE DISPOSE_RGN		(75)
procedure DISPOSE_RGN ( RGN :in out RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_DISPOSE_RGN ( RGN :in out RGN_HDL );
  pragma INTERFACE ( ADA, JMP_DISPOSE_RGN ); for JMP_DISPOSE_RGN use at JMP_TBL( 75 );

begin JMP_DISPOSE_RGN ( RGN ); end DISPOSE_RGN;
pragma INLINE( DISPOSE_RGN );
--|#################################################################################################
--|		PROCEDURE COPY_RGN			(76)
procedure COPY_RGN ( SRC_RGN :RGN_HDL; DST_RGN :in out RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_COPY_RGN ( SRC_RGN :RGN_HDL; DST_RGN :in out RGN_HDL );
  pragma INTERFACE ( ADA, JMP_COPY_RGN ); for JMP_COPY_RGN use at JMP_TBL( 76 );

begin JMP_COPY_RGN ( SRC_RGN, DST_RGN ); end COPY_RGN;
pragma INLINE( COPY_RGN );
--|#################################################################################################
--|		PROCEDURE SET_EMPTY_RGN		(77)
procedure SET_EMPTY_RGN ( RGN :in out RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SET_EMPTY_RGN ( RGN :in out RGN_HDL );
  pragma INTERFACE ( ADA, JMP_SET_EMPTY_RGN ); for JMP_SET_EMPTY_RGN use at JMP_TBL( 77 );

begin JMP_SET_EMPTY_RGN ( RGN ); end SET_EMPTY_RGN;
pragma INLINE( SET_EMPTY_RGN );
--|#################################################################################################
--|		PROCEDURE RECT_RGN			(78)
procedure RECT_RGN ( RGN :in out RGN_HDL; R :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_RECT_RGN ( RGN :in out RGN_HDL; R :RECT );
  pragma INTERFACE ( ADA, JMP_RECT_RGN ); for JMP_RECT_RGN use at JMP_TBL( 78 );

begin JMP_RECT_RGN ( RGN, R ); end RECT_RGN;
pragma INLINE( RECT_RGN );
--|#################################################################################################
--|		PROCEDURE OFFSET_RGN		(79)
procedure OFFSET_RGN ( RGN :in out RGN_HDL; DH_DV :POINT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_OFFSET_RGN ( RGN :in out RGN_HDL; DH_DV :POINT );
  pragma INTERFACE ( ADA, JMP_OFFSET_RGN ); for JMP_OFFSET_RGN use at JMP_TBL( 79 );

begin JMP_OFFSET_RGN ( RGN, DH_DV ); end OFFSET_RGN;
pragma INLINE( OFFSET_RGN );
--|#################################################################################################
--|		PROCEDURE INSET_RGN			(80)
procedure INSET_RGN ( RGN :in out RGN_HDL; DH_DV :POINT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_INSET_RGN ( RGN :in out RGN_HDL; DH_DV :POINT );
  pragma INTERFACE ( ADA, JMP_INSET_RGN ); for JMP_INSET_RGN use at JMP_TBL( 80 );

begin JMP_INSET_RGN ( RGN, DH_DV ); end INSET_RGN;
pragma INLINE( INSET_RGN );
--|#################################################################################################
--|		PROCEDURE SECT_RGN			(81)
procedure SECT_RGN ( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SECT_RGN ( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL );
  pragma INTERFACE ( ADA, JMP_SECT_RGN ); for JMP_SECT_RGN use at JMP_TBL( 81 );

begin JMP_SECT_RGN ( SRC_RGN_A, SRC_RGN_B, DST_RGN ); end SECT_RGN;
pragma INLINE( SECT_RGN );
--|#################################################################################################
--|		PROCEDURE UNION_RGN			(82)
procedure UNION_RGN ( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_UNION_RGN ( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL );
  pragma INTERFACE ( ADA, JMP_UNION_RGN ); for JMP_UNION_RGN use at JMP_TBL( 82 );

begin JMP_UNION_RGN ( SRC_RGN_A, SRC_RGN_B, DST_RGN ); end UNION_RGN;
pragma INLINE( UNION_RGN );
--|#################################################################################################
--|		PROCEDURE DIFF_RGN			(83)
procedure DIFF_RGN ( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_DIFF_RGN ( SRC_RGN_A, SRC_RGN_B :RGN_HDL; DST_RGN :in out RGN_HDL );
  pragma INTERFACE ( ADA, JMP_DIFF_RGN ); for JMP_DIFF_RGN use at JMP_TBL( 83 );

begin JMP_DIFF_RGN ( SRC_RGN_A, SRC_RGN_B, DST_RGN ); end DIFF_RGN;
pragma INLINE( DIFF_RGN );
--|#################################################################################################
--|		PROCEDURE XOR_RGN			(84)
procedure XOR_RGN ( SRC_RGN_A, SRC_RGN_B : RGN_HDL; DST_RGN :in out RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_XOR_RGN ( SRC_RGN_A, SRC_RGN_B : RGN_HDL; DST_RGN :in out RGN_HDL );
  pragma INTERFACE ( ADA, JMP_XOR_RGN ); for JMP_XOR_RGN use at JMP_TBL( 84 );

begin JMP_XOR_RGN ( SRC_RGN_A, SRC_RGN_B, DST_RGN ); end XOR_RGN;
pragma INLINE( XOR_RGN );

--|		FUNCTION PT_IN_RGN			(85)
function PT_IN_RGN ( PT :POINT; RGN :RGN_HDL ) return BOOLEAN is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_PT_IN_RGN ( PT :POINT; RGN :RGN_HDL ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_PT_IN_RGN ); for JMP_PT_IN_RGN use at JMP_TBL( 85 );

begin return JMP_PT_IN_RGN ( PT, RGN ); end PT_IN_RGN;
pragma INLINE( PT_IN_RGN );
--|#################################################################################################
--|		FUNCTION RECT_IN_RGN		(86)
function RECT_IN_RGN ( R :RECT; RGN :RGN_HDL ) return BOOLEAN is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_RECT_IN_RGN ( R :RECT; RGN :RGN_HDL ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_RECT_IN_RGN ); for JMP_RECT_IN_RGN use at JMP_TBL( 86 );

begin return JMP_RECT_IN_RGN ( R, RGN ); end RECT_IN_RGN;
pragma INLINE( RECT_IN_RGN );
--|#################################################################################################
--|		FUNCTION EQUAL_RGN			(87)
function EQUAL_RGN ( RGN_A, RGN_B :RGN_HDL ) return BOOLEAN is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_EQUAL_RGN ( RGN_A, RGN_B :RGN_HDL ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_EQUAL_RGN ); for JMP_EQUAL_RGN use at JMP_TBL( 87 );

begin return JMP_EQUAL_RGN ( RGN_A, RGN_B ); end EQUAL_RGN;
pragma INLINE( EQUAL_RGN );
--|#################################################################################################
--|		FUNCTION EMPTY_RGN			(88)
function EMPTY_RGN ( RGN :RGN_HDL ) return BOOLEAN is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_EMPTY_RGN ( RGN :RGN_HDL ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_EMPTY_RGN ); for JMP_EMPTY_RGN use at JMP_TBL( 88 );

begin return JMP_EMPTY_RGN ( RGN ); end EMPTY_RGN;
pragma INLINE( EMPTY_RGN );
--|#################################################################################################

-- GRAPHIC OPERATIONS ON REGIONS

--|#################################################################################################
--|		PROCEDURE FRAME_RGN			(89)
procedure FRAME_RGN ( RGN :RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_FRAME_RGN ( RGN :RGN_HDL );
  pragma INTERFACE ( ADA, JMP_FRAME_RGN ); for JMP_FRAME_RGN use at JMP_TBL( 89 );

begin JMP_FRAME_RGN ( RGN ); end FRAME_RGN;
pragma INLINE( FRAME_RGN );
--|#################################################################################################
--|		PROCEDURE PAINT_RGN			(90)
procedure PAINT_RGN ( RGN :RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_PAINT_RGN ( RGN :RGN_HDL );
  pragma INTERFACE ( ADA, JMP_PAINT_RGN ); for JMP_PAINT_RGN use at JMP_TBL( 90 );

begin JMP_PAINT_RGN ( RGN ); end PAINT_RGN;
pragma INLINE( PAINT_RGN );
--|#################################################################################################
--|		PROCEDURE ERASE_RGN			(91)
procedure ERASE_RGN ( RGN :RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_ERASE_RGN ( RGN :RGN_HDL );
  pragma INTERFACE ( ADA, JMP_ERASE_RGN ); for JMP_ERASE_RGN use at JMP_TBL( 91 );

begin JMP_ERASE_RGN ( RGN ); end ERASE_RGN;
pragma INLINE( ERASE_RGN );
--|#################################################################################################
--|		PROCEDURE INVERT_RGN		(92)
procedure INVERT_RGN ( RGN :RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_INVERT_RGN ( RGN :RGN_HDL );
  pragma INTERFACE ( ADA, JMP_INVERT_RGN ); for JMP_INVERT_RGN use at JMP_TBL( 92 );

begin JMP_INVERT_RGN ( RGN ); end INVERT_RGN;
pragma INLINE( INVERT_RGN );
--|#################################################################################################
--|		PROCEDURE FILL_RGN			(93)
procedure FILL_RGN ( RGN :RGN_HDL; PAT :PATTERN ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_FILL_RGN ( RGN :RGN_HDL; PAT :PATTERN );
  pragma INTERFACE ( ADA, JMP_FILL_RGN ); for JMP_FILL_RGN use at JMP_TBL( 93 );

begin JMP_FILL_RGN ( RGN, PAT ); end FILL_RGN;
pragma INLINE( FILL_RGN );
--|#################################################################################################

-- BIT TRANSFER OPERATIONS

--|#################################################################################################
--|		PROCEDURE SCROLL_RECT		(94)
procedure SCROLL_RECT ( R :RECT; DH, DV :SHORT; UPDATE_RGN :RGN_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SCROLL_RECT ( R :RECT; DH, DV :SHORT; UPDATE_RGN :RGN_HDL );
  pragma INTERFACE ( ADA, JMP_SCROLL_RECT ); for JMP_SCROLL_RECT use at JMP_TBL( 94 );

begin JMP_SCROLL_RECT ( R, DH, DV, UPDATE_RGN ); end SCROLL_RECT;
pragma INLINE( SCROLL_RECT );
--|#################################################################################################
--|		PROCEDURE COPY_BITS			(95)
procedure COPY_BITS ( SRC_BITS :BIT_MAP; DST_BITS :in out BIT_MAP; SRC_RECT, DST_RECT :RECT;
	  MODE :TRANSFER_MODE; MASK :RGN_HDL) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_COPY_BITS ( SRC_BITS :BIT_MAP; DST_BITS :in out BIT_MAP; SRC_RECT, DST_RECT :RECT;
	  MODE :TRANSFER_MODE; MASK :RGN_HDL);
  pragma INTERFACE ( ADA, JMP_COPY_BITS ); for JMP_COPY_BITS use at JMP_TBL( 95 );

begin JMP_COPY_BITS ( SRC_BITS, DST_BITS, SRC_RECT, DST_RECT, MODE, MASK ); end COPY_BITS;
pragma INLINE( COPY_BITS );
--|#################################################################################################
--|		PROCEDURE COPY_MASK			(96)
procedure COPY_MASK ( SRC_BITS, MSK_BITS :BIT_MAP; DST_BITS :in out BIT_MAP;
	  SRC_RECT, MSK_RECT, DST_RECT :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_COPY_MASK ( SRC_BITS, MSK_BITS :BIT_MAP; DST_BITS :in out BIT_MAP;
	  SRC_RECT, MSK_RECT, DST_RECT :RECT );
  pragma INTERFACE ( ADA, JMP_COPY_MASK ); for JMP_COPY_MASK use at JMP_TBL( 96 );

begin JMP_COPY_MASK ( SRC_BITS, MSK_BITS, DST_BITS, SRC_RECT, MSK_RECT, DST_RECT ); end COPY_MASK;
pragma INLINE( COPY_MASK );
--|#################################################################################################

-- CALCULATIONS WITH POLYGONS

--|#################################################################################################
--|		FUNCTION OPEN_POLY			(97)
function OPEN_POLY return POLY_HDL is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_OPEN_POLY return POLY_HDL;
  pragma INTERFACE ( ADA, JMP_OPEN_POLY ); for JMP_OPEN_POLY use at JMP_TBL( 97 );

begin return JMP_OPEN_POLY; end OPEN_POLY;
pragma INLINE( OPEN_POLY );
--|#################################################################################################
--|		PROCEDURE CLOSE_POLY		(98)
procedure CLOSE_POLY is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_CLOSE_POLY;
  pragma INTERFACE ( ADA, JMP_CLOSE_POLY ); for JMP_CLOSE_POLY use at JMP_TBL( 98 );

begin JMP_CLOSE_POLY; end CLOSE_POLY;
pragma INLINE( CLOSE_POLY );
--|#################################################################################################
--|		PROCEDURE KILL_POLY			(99)
procedure KILL_POLY ( POLY :in out POLY_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_KILL_POLY ( POLY :in out POLY_HDL );
  pragma INTERFACE ( ADA, JMP_KILL_POLY ); for JMP_KILL_POLY use at JMP_TBL( 99 );

begin JMP_KILL_POLY ( POLY ); end KILL_POLY;
pragma INLINE( KILL_POLY );
--|#################################################################################################
--|		PROCEDURE OFFSET_POLY		(100)
procedure OFFSET_POLY ( POLY :in out POLY_HDL; DH, DV :SHORT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_OFFSET_POLY ( POLY :in out POLY_HDL; DH, DV :SHORT );
  pragma INTERFACE ( ADA, JMP_OFFSET_POLY ); for JMP_OFFSET_POLY use at JMP_TBL( 100 );

begin JMP_OFFSET_POLY ( POLY, DH, DV ); end OFFSET_POLY;
pragma INLINE( OFFSET_POLY );
--|#################################################################################################

-- GRAPHIC OPERATIONS ON POLYGONS

--|#################################################################################################
--|		PROCEDURE FRAME_POLY		(101)
procedure FRAME_POLY ( POLY :POLY_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_FRAME_POLY ( POLY :POLY_HDL );
  pragma INTERFACE ( ADA, JMP_FRAME_POLY ); for JMP_FRAME_POLY use at JMP_TBL( 101 );

begin JMP_FRAME_POLY ( POLY ); end FRAME_POLY;
pragma INLINE( FRAME_POLY );
--|#################################################################################################
--|		PROCEDURE PAINT_POLY		(102)
procedure PAINT_POLY ( POLY :POLY_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_PAINT_POLY ( POLY :POLY_HDL );
  pragma INTERFACE ( ADA, JMP_PAINT_POLY ); for JMP_PAINT_POLY use at JMP_TBL( 102 );

begin JMP_PAINT_POLY ( POLY ); end PAINT_POLY;
pragma INLINE( PAINT_POLY );
--|#################################################################################################
--|		PROCEDURE ERASE_POLY		(103)
procedure ERASE_POLY ( POLY :POLY_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_ERASE_POLY ( POLY :POLY_HDL );
  pragma INTERFACE ( ADA, JMP_ERASE_POLY ); for JMP_ERASE_POLY use at JMP_TBL( 103 );

begin JMP_ERASE_POLY ( POLY ); end ERASE_POLY;
pragma INLINE( ERASE_POLY );
--|#################################################################################################
--|		PROCEDURE INVERT_POLY		(104)
procedure INVERT_POLY ( POLY :POLY_HDL ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_INVERT_POLY ( POLY :POLY_HDL );
  pragma INTERFACE ( ADA, JMP_INVERT_POLY ); for JMP_INVERT_POLY use at JMP_TBL( 104 );

begin JMP_INVERT_POLY ( POLY ); end INVERT_POLY;
pragma INLINE( INVERT_POLY );
--|#################################################################################################
--|		PROCEDURE FILL_POLY			(105)
procedure FILL_POLY ( POLY :POLY_HDL; PAT :PATTERN ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_FILL_POLY ( POLY :POLY_HDL; PAT :PATTERN );
  pragma INTERFACE ( ADA, JMP_FILL_POLY ); for JMP_FILL_POLY use at JMP_TBL( 105 );

begin JMP_FILL_POLY ( POLY, PAT ); end FILL_POLY;
pragma INLINE( FILL_POLY );
--|#################################################################################################

-- CALCULATIONS WITH POINTS

--|#################################################################################################
--|	FUNCTION "+"
function "+" ( A, B : POINT ) return POINT is
begin 
  return ( H=> A.H + B.H , V=> A.V + B.V );
end;
--|#################################################################################################
--|	FUNCTION "-"
function "-" ( A, B :POINT ) return POINT is
begin 
  return ( H=> A.H - B.H , V=> A.V - B.V );
end;
--|#################################################################################################
--|	FUNCTION "-"
function "-" ( A :POINT ) return POINT is
begin 
  return ( H=> -A.H  , V=> -A.V );
end;
--|#################################################################################################
--|		FUNCTION LOCAL_TO_GLOBAL		(106)
function LOCAL_TO_GLOBAL ( PT :POINT ) return POINT is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_LOCAL_TO_GLOBAL ( PT :POINT ) return POINT;
  pragma INTERFACE ( ADA, JMP_LOCAL_TO_GLOBAL ); for JMP_LOCAL_TO_GLOBAL use at JMP_TBL( 106 );

begin return JMP_LOCAL_TO_GLOBAL ( PT ); end LOCAL_TO_GLOBAL;
pragma INLINE( LOCAL_TO_GLOBAL );
--|#################################################################################################
--|		FUNCTION GLOBAL_TO_LOCAL		(107)
function GLOBAL_TO_LOCAL ( PT :POINT ) return POINT is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_GLOBAL_TO_LOCAL ( PT :POINT ) return POINT;
  pragma INTERFACE ( ADA, JMP_GLOBAL_TO_LOCAL ); for JMP_GLOBAL_TO_LOCAL use at JMP_TBL( 107 );

begin return JMP_GLOBAL_TO_LOCAL ( PT ); end GLOBAL_TO_LOCAL;
pragma INLINE( GLOBAL_TO_LOCAL );
--|#################################################################################################

-- MISCELLANEOUS ROUTINES

--|#################################################################################################
--|		FUNCTION RANDOM			(108)
function RANDOM return SHORT is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_RANDOM return SHORT;
  pragma INTERFACE ( ADA, JMP_RANDOM ); for JMP_RANDOM use at JMP_TBL( 108 );

begin return JMP_RANDOM; end RANDOM;
pragma INLINE( RANDOM );
--|#################################################################################################
--|		FUNCTION GET_PIXEL			(109)
function GET_PIXEL ( H, V :SHORT ) return BOOLEAN is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_GET_PIXEL ( H, V :SHORT ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_GET_PIXEL ); for JMP_GET_PIXEL use at JMP_TBL( 109 );

begin return JMP_GET_PIXEL ( H=>H, V=>V ); end GET_PIXEL;
pragma INLINE( GET_PIXEL );
--|#################################################################################################
--|		PROCEDURE STUFF_HEX			(110)
procedure STUFF_HEX ( THING_PTR : PTR; S :STRING ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_STUFF_HEX ( THING_PTR : PTR; S :STRING );
  pragma INTERFACE ( ADA, JMP_STUFF_HEX ); for JMP_STUFF_HEX use at JMP_TBL( 110 );

begin JMP_STUFF_HEX ( THING_PTR, S ); end STUFF_HEX;
pragma INLINE( STUFF_HEX );
--|#################################################################################################
--|		PROCEDURE SCALE_PT		(111)
procedure SCALE_PT ( PT :in out POINT; SRC_RECT, DST_RECT :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SCALE_PT ( PT :in out POINT; SRC_RECT, DST_RECT :RECT );
  pragma INTERFACE ( ADA, JMP_SCALE_PT ); for JMP_SCALE_PT use at JMP_TBL( 111 );

begin JMP_SCALE_PT ( PT, SRC_RECT, DST_RECT ); end SCALE_PT;
pragma INLINE( SCALE_PT );
--|#################################################################################################
--|		PROCEDURE MAP_PT			(112)
procedure MAP_PT ( PT :in out POINT; SRC_RECT, DST_RECT :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_MAP_PT ( PT :in out POINT; SRC_RECT, DST_RECT :RECT );
  pragma INTERFACE ( ADA, JMP_MAP_PT ); for JMP_MAP_PT use at JMP_TBL( 112 );

begin JMP_MAP_PT ( PT, SRC_RECT, DST_RECT ); end MAP_PT;
pragma INLINE( MAP_PT );
--|#################################################################################################
--|		PROCEDURE MAP_RECT			(113)
procedure MAP_RECT ( R :in out RECT; SRC_RECT, DST_RECT :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_MAP_RECT ( R :in out RECT; SRC_RECT, DST_RECT :RECT );
  pragma INTERFACE ( ADA, JMP_MAP_RECT ); for JMP_MAP_RECT use at JMP_TBL( 113 );

begin JMP_MAP_RECT ( R, SRC_RECT, DST_RECT ); end MAP_RECT;
pragma INLINE( MAP_RECT );
--|#################################################################################################
--|		PROCEDURE MAP_RGN			(114)
procedure MAP_RGN ( RGN :in out RGN_HDL; SRC_RECT, DST_RECT :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_MAP_RGN ( RGN :in out RGN_HDL; SRC_RECT, DST_RECT :RECT );
  pragma INTERFACE ( ADA, JMP_MAP_RGN ); for JMP_MAP_RGN use at JMP_TBL( 114 );

begin JMP_MAP_RGN ( RGN, SRC_RECT, DST_RECT ); end MAP_RGN;
pragma INLINE( MAP_RGN );
--|#################################################################################################
--|		PROCEDURE MAP_POLY			(115)
procedure MAP_POLY ( POLY :in out POLY_HDL; SRC_RECT, DST_RECT :RECT ) is

  JMP_TBL	: DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_MAP_POLY ( POLY :in out POLY_HDL; SRC_RECT, DST_RECT :RECT );
  pragma INTERFACE ( ADA, JMP_MAP_POLY ); for JMP_MAP_POLY use at JMP_TBL( 115 );

begin JMP_MAP_POLY ( POLY, SRC_RECT, DST_RECT ); end MAP_POLY;
pragma INLINE( MAP_POLY );
--|#################################################################################################
--|                 FUNCTION EQUAL_RECT                     (116)
function EQUAL_RECT ( RECT1, RECT2 :RECT ) return BOOLEAN is

  JMP_TBL : DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_EQUAL_RECT ( RECT1, RECT2 :RECT ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_EQUAL_RECT ); for JMP_EQUAL_RECT use at JMP_TBL( 116 );

begin return JMP_EQUAL_RECT ( RECT1, RECT2 ); end EQUAL_RECT;
pragma INLINE( EQUAL_RECT );
--|#################################################################################################
--|                 PROCEDURE SET_RAND_SEED                 (117)
procedure SET_RAND_SEED ( SEED :LONG ) is

  JMP_TBL : DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_SET_RAND_SEED ( SEED :LONG );
  pragma INTERFACE ( ADA, JMP_SET_RAND_SEED ); for JMP_SET_RAND_SEED use at JMP_TBL( 117 );

begin JMP_SET_RAND_SEED ( SEED ); end SET_RAND_SEED;
pragma INLINE( SET_RAND_SEED );
--|#################################################################################################
--|                 FUNCTION GET_RAND_SEED                  (118)
function GET_RAND_SEED return LONG is

  JMP_TBL : DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  function JMP_GET_RAND_SEED return LONG;
  pragma INTERFACE ( ADA, JMP_GET_RAND_SEED ); for JMP_GET_RAND_SEED use at JMP_TBL( 118 );

begin return JMP_GET_RAND_SEED; end GET_RAND_SEED;
pragma INLINE( GET_RAND_SEED );
--|#################################################################################################
--|                 PROCEDURE HIDE_CURSOR_IN                (119)
procedure HIDE_CURSOR_IN ( R :RECT ) is

  JMP_TBL : DRAW_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DRAW );

  procedure JMP_HIDE_CURSOR_IN ( R :RECT );
  pragma INTERFACE ( ADA, JMP_HIDE_CURSOR_IN ); for JMP_HIDE_CURSOR_IN use at JMP_TBL( 119 );

begin JMP_HIDE_CURSOR_IN ( R ); end HIDE_CURSOR_IN;
pragma INLINE( HIDE_CURSOR_IN );
--|#################################################################################################




--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|-------------------------------------------------------------------------------------------------
end DRAW;
