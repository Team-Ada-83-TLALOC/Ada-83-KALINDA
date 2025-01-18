--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
--|-------------------------------------------------------------------------------------------------
--|		KALINDA.TOOL_UTILS
--|-------------------------------------------------------------------------------------------------
separate ( KALINDA )
package body TOOL_UTILS is
--|-------------------------------------------------------------------------------------------------

  subtype TOOL_UTILS_TOC	is DISPATCH.TOC ( 0..31 );		--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE TOOL_UTILS

--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE TOOL_UTILS.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

-- FIXED POINT ARITHMETIC

--|#################################################################################################
--|		FUNCTION FIX_RATIO			(0)
function FIX_RATIO ( NUMER, DENOM :SHORT ) return FIXED is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_FIX_RATIO ( NUMER, DENOM :SHORT ) return FIXED;
  pragma INTERFACE ( ADA, JMP_FIX_RATIO ); for JMP_FIX_RATIO use at JMP_TBL( 0 );

begin return JMP_FIX_RATIO ( NUMER, DENOM ); end FIX_RATIO;
pragma INLINE( FIX_RATIO );
--|#################################################################################################
--|		FUNCTION FIX_MUL			(1)
function FIX_MUL ( A, B :FIXED ) return FIXED is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_FIX_MUL ( A, B :FIXED ) return FIXED;
  pragma INTERFACE ( ADA, JMP_FIX_MUL ); for JMP_FIX_MUL use at JMP_TBL( 1 );

begin return JMP_FIX_MUL ( A, B ); end FIX_MUL;
pragma INLINE( FIX_MUL );
--|#################################################################################################
--|		FUNCTION FIX_ROUND			(2)
function FIX_ROUND ( X :FIXED ) return SHORT is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_FIX_ROUND ( X :FIXED ) return SHORT;
  pragma INTERFACE ( ADA, JMP_FIX_ROUND ); for JMP_FIX_ROUND use at JMP_TBL( 2 );

begin return JMP_FIX_ROUND ( X ); end FIX_ROUND;
pragma INLINE( FIX_ROUND );
--|#################################################################################################

-- STRING MANIPULATION

--|#################################################################################################
--|		FUNCTION NEW_STRING			(3)
function NEW_STRING ( THE_STRING :STRING ) return STRING_HDL is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_NEW_STRING ( THE_STRING :STRING ) return STRING_HDL;
  pragma INTERFACE ( ADA, JMP_NEW_STRING ); for JMP_NEW_STRING use at JMP_TBL( 3 );

begin return JMP_NEW_STRING ( THE_STRING ); end NEW_STRING;
pragma INLINE( NEW_STRING );
--|#################################################################################################
--|		PROCEDURE SET_STRING		(4)
procedure SET_STRING ( H :in out STRING_HDL; THE_STRING :STRING ) is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  procedure JMP_SET_STRING ( H :in out STRING_HDL; THE_STRING :STRING );
  pragma INTERFACE ( ADA, JMP_SET_STRING ); for JMP_SET_STRING use at JMP_TBL( 4 );

begin JMP_SET_STRING ( H, THE_STRING ); end SET_STRING;
pragma INLINE( SET_STRING );
--|#################################################################################################
--|		FUNCTION GET_STRING			(5)
function GET_STRING ( STRING_ID :SHORT ) return STRING_HDL is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_GET_STRING ( STRING_ID :SHORT ) return STRING_HDL;
  pragma INTERFACE ( ADA, JMP_GET_STRING ); for JMP_GET_STRING use at JMP_TBL( 5 );

begin return JMP_GET_STRING ( STRING_ID ); end GET_STRING;
pragma INLINE( GET_STRING );
--|#################################################################################################
--|		PROCEDURE GET_IND_STRING		(6)
procedure GET_IND_STRING ( STR_LIST_ID :SHORT; INDEX :SHORT; THE_STR :in out STR255 ) is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  procedure JMP_GET_IND_STRING ( STR_LIST_ID :SHORT; INDEX :SHORT; THE_STR :in out STR255 );
  pragma INTERFACE ( ADA, JMP_GET_IND_STRING ); for JMP_GET_IND_STRING use at JMP_TBL( 6 );

begin JMP_GET_IND_STRING ( STR_LIST_ID, INDEX, THE_STR ); end GET_IND_STRING;
pragma INLINE( GET_IND_STRING );
--|#################################################################################################

-- BYTE MANIPULATION

--|#################################################################################################
--|		FUNCTION MUNGER			(7)
function MUNGER ( STR :STRING_HDL; START_POS :POSITIVE;
 		  STR1 :STRING; S1 :POSITIVE; L1 :INTEGER;
 		  STR2 :STRING; S2 :POSITIVE; L2 :NATURAL ) return NATURAL is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_MUNGER ( STR :STRING_HDL; START_POS :POSITIVE;
 		  STR1 :STRING; S1 :POSITIVE; L1 :INTEGER;
 		  STR2 :STRING; S2 :POSITIVE; L2 :NATURAL ) return NATURAL;
  pragma INTERFACE ( ADA, JMP_MUNGER ); for JMP_MUNGER use at JMP_TBL( 7 );

begin return JMP_MUNGER ( STR, START_POS, STR1, S1, L1, STR2, S2, L2 ); end MUNGER;
pragma INLINE( MUNGER );
--|#################################################################################################
--|		PROCEDURE PACK_BITS			(8)
procedure PACK_BITS ( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT ) is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  procedure JMP_PACK_BITS ( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT );
  pragma INTERFACE ( ADA, JMP_PACK_BITS ); for JMP_PACK_BITS use at JMP_TBL( 8 );

begin JMP_PACK_BITS ( SRC_PTR, DST_PTR, SRC_BYTES ); end PACK_BITS;
pragma INLINE( PACK_BITS );
--|#################################################################################################
--|		PROCEDURE UNPACK_BITS		(9)
procedure UNPACK_BITS ( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT ) is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  procedure JMP_UNPACK_BITS ( SRC_PTR, DST_PTR :in out PTR; SRC_BYTES :SHORT );
  pragma INTERFACE ( ADA, JMP_UNPACK_BITS ); for JMP_UNPACK_BITS use at JMP_TBL( 9 );

begin JMP_UNPACK_BITS ( SRC_PTR, DST_PTR, SRC_BYTES ); end UNPACK_BITS;
pragma INLINE( UNPACK_BITS );
--|#################################################################################################

-- BIT MANIPULATION

--|#################################################################################################
--|		FUNCTION BIT_TST			(10)
function BIT_TST ( BYTE_PTR :PTR; BIT_NUM :LONG ) return BOOLEAN is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_BIT_TST ( BYTE_PTR :PTR; BIT_NUM :LONG ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_BIT_TST ); for JMP_BIT_TST use at JMP_TBL( 10 );

begin return JMP_BIT_TST ( BYTE_PTR, BIT_NUM ); end BIT_TST;
pragma INLINE( BIT_TST );
--|#################################################################################################
--|		PROCEDURE BIT_SET			(11)
procedure BIT_SET ( BYTE_PTR :PTR; BIT_NUM :LONG ) is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  procedure JMP_BIT_SET ( BYTE_PTR :PTR; BIT_NUM :LONG );
  pragma INTERFACE ( ADA, JMP_BIT_SET ); for JMP_BIT_SET use at JMP_TBL( 11 );

begin JMP_BIT_SET ( BYTE_PTR, BIT_NUM ); end BIT_SET;
pragma INLINE( BIT_SET );
--|#################################################################################################
--|		PROCEDURE BIT_CLR			(12)
procedure BIT_CLR ( BYTE_PTR :PTR; BIT_NUM :LONG ) is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  procedure JMP_BIT_CLR ( BYTE_PTR :PTR; BIT_NUM :LONG );
  pragma INTERFACE ( ADA, JMP_BIT_CLR ); for JMP_BIT_CLR use at JMP_TBL( 12 );

begin JMP_BIT_CLR ( BYTE_PTR, BIT_NUM ); end BIT_CLR;
pragma INLINE( BIT_CLR );
--|#################################################################################################

-- LOGICAL OPERATIONS

--|#################################################################################################
--|		FUNCTION BIT_AND			(13)
function BIT_AND ( VALUE1, VALUE2 :LONG ) return LONG is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_BIT_AND ( VALUE1, VALUE2 :LONG ) return LONG;
  pragma INTERFACE ( ADA, JMP_BIT_AND ); for JMP_BIT_AND use at JMP_TBL( 13 );

begin return JMP_BIT_AND ( VALUE1, VALUE2 ); end BIT_AND;
pragma INLINE( BIT_AND );
--|#################################################################################################
--|		FUNCTION BIT_OR			(14)
function BIT_OR ( VALUE1, VALUE2 :LONG ) return LONG is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_BIT_OR ( VALUE1, VALUE2 :LONG ) return LONG;
  pragma INTERFACE ( ADA, JMP_BIT_OR ); for JMP_BIT_OR use at JMP_TBL( 14 );

begin return JMP_BIT_OR ( VALUE1, VALUE2 ); end BIT_OR;
pragma INLINE( BIT_OR );
--|#################################################################################################
--|		FUNCTION BIT_XOR			(15)
function BIT_XOR ( VALUE1, VALUE2 :LONG ) return LONG is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_BIT_XOR ( VALUE1, VALUE2 :LONG ) return LONG;
  pragma INTERFACE ( ADA, JMP_BIT_XOR ); for JMP_BIT_XOR use at JMP_TBL( 15 );

begin return JMP_BIT_XOR ( VALUE1, VALUE2 ); end BIT_XOR;
pragma INLINE( BIT_XOR );

--|#################################################################################################
--|		FUNCTION BIT_NOT			(16)
function BIT_NOT ( VALUE :LONG ) return LONG is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_BIT_NOT ( VALUE :LONG ) return LONG;
  pragma INTERFACE ( ADA, JMP_BIT_NOT ); for JMP_BIT_NOT use at JMP_TBL( 16 );

begin return JMP_BIT_NOT ( VALUE ); end BIT_NOT;
pragma INLINE( BIT_NOT );
--|#################################################################################################
--|		FUNCTION BIT_SHIFT			(17)
function BIT_SHIFT ( VALUE :LONG; COUNT :SHORT ) return LONG is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_BIT_SHIFT ( VALUE :LONG; COUNT :SHORT ) return LONG;
  pragma INTERFACE ( ADA, JMP_BIT_SHIFT ); for JMP_BIT_SHIFT use at JMP_TBL( 17 );

begin return JMP_BIT_SHIFT ( VALUE, COUNT ); end BIT_SHIFT;
pragma INLINE( BIT_SHIFT );
--|#################################################################################################

-- OTHER OPERATIONS ON LONG INTEGERS

--|#################################################################################################
--|		FUNCTION HI_WORD			(18)
function HI_WORD ( X :LONG ) return SHORT is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_HI_WORD ( X :LONG ) return SHORT;
  pragma INTERFACE ( ADA, JMP_HI_WORD ); for JMP_HI_WORD use at JMP_TBL( 18 );

begin return JMP_HI_WORD ( X ); end HI_WORD;
pragma INLINE( HI_WORD );
--|#################################################################################################
--|		FUNCTION LO_WORD			(19)
function LO_WORD ( X :LONG ) return SHORT is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_LO_WORD ( X :LONG ) return SHORT;
  pragma INTERFACE ( ADA, JMP_LO_WORD ); for JMP_LO_WORD use at JMP_TBL( 19 );

begin return JMP_LO_WORD ( X ); end LO_WORD;
pragma INLINE( LO_WORD );
--|#################################################################################################
--|		PROCEDURE LONG_MUL			(20)
procedure LONG_MUL ( A, B :LONG; DEST :out INT_64_BIT ) is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  procedure JMP_LONG_MUL ( A, B :LONG; DEST :out INT_64_BIT );
  pragma INTERFACE ( ADA, JMP_LONG_MUL ); for JMP_LONG_MUL use at JMP_TBL( 20 );

begin JMP_LONG_MUL ( A, B, DEST ); end LONG_MUL;
pragma INLINE( LONG_MUL );
--|#################################################################################################

-- GRAPHIC UTILITIES

--|#################################################################################################
--|		PROCEDURE SCREEN_RES		(21)
procedure SCREEN_RES ( SCRN_H_RES, SCRN_V_RES :out SHORT ) is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  procedure JMP_SCREEN_RES ( SCRN_H_RES, SCRN_V_RES :out SHORT );
  pragma INTERFACE ( ADA, JMP_SCREEN_RES ); for JMP_SCREEN_RES use at JMP_TBL( 21 );

begin JMP_SCREEN_RES ( SCRN_H_RES, SCRN_V_RES ); end SCREEN_RES;
pragma INLINE( SCREEN_RES );
--|#################################################################################################
--|		FUNCTION GET_ICON			(22)
function GET_ICON ( ICON_ID :SHORT ) return ICON_HDL is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_GET_ICON ( ICON_ID :SHORT ) return ICON_HDL;
  pragma INTERFACE ( ADA, JMP_GET_ICON ); for JMP_GET_ICON use at JMP_TBL( 22 );

begin return JMP_GET_ICON ( ICON_ID ); end GET_ICON;
pragma INLINE( GET_ICON );
--|#################################################################################################
--|		PROCEDURE PLOT_ICON			(23)
procedure PLOT_ICON ( THE_RECT :RECT; THE_ICON :ICON_HDL ) is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  procedure JMP_PLOT_ICON ( THE_RECT :RECT; THE_ICON :ICON_HDL );
  pragma INTERFACE ( ADA, JMP_PLOT_ICON ); for JMP_PLOT_ICON use at JMP_TBL( 23 );

begin JMP_PLOT_ICON ( THE_RECT, THE_ICON ); end PLOT_ICON;
pragma INLINE( PLOT_ICON );
--|#################################################################################################
--|		FUNCTION GET_PATTERN		(24)
function GET_PATTERN ( PAT_ID :SHORT ) return PAT_HDL is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_GET_PATTERN ( PAT_ID :SHORT ) return PAT_HDL;
  pragma INTERFACE ( ADA, JMP_GET_PATTERN ); for JMP_GET_PATTERN use at JMP_TBL( 24 );

begin return JMP_GET_PATTERN ( PAT_ID ); end GET_PATTERN;
pragma INLINE( GET_PATTERN );
--|#################################################################################################
--|		PROCEDURE GET_IND_PATTERN		(25)
procedure GET_IND_PATTERN ( THE_PATTERN :out PATTERN; PAT_LIST_ID :SHORT; INDEX :SHORT ) is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  procedure JMP_GET_IND_PATTERN ( THE_PATTERN :out PATTERN; PAT_LIST_ID :SHORT; INDEX :SHORT );
  pragma INTERFACE ( ADA, JMP_GET_IND_PATTERN ); for JMP_GET_IND_PATTERN use at JMP_TBL( 25 );

begin JMP_GET_IND_PATTERN ( THE_PATTERN, PAT_LIST_ID, INDEX ); end GET_IND_PATTERN;
pragma INLINE( GET_IND_PATTERN );
--|#################################################################################################
--|		FUNCTION GET_CURSOR			(26)
function GET_CURSOR ( CURSOR_ID :SHORT ) return CURS_HDL is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_GET_CURSOR ( CURSOR_ID :SHORT ) return CURS_HDL;
  pragma INTERFACE ( ADA, JMP_GET_CURSOR ); for JMP_GET_CURSOR use at JMP_TBL( 26 );

begin return JMP_GET_CURSOR ( CURSOR_ID ); end GET_CURSOR;
pragma INLINE( GET_CURSOR );
--|#################################################################################################
--|		PROCEDURE SHIELD_CURSOR		(27)
procedure SHIELD_CURSOR ( SHIELD_RECT :RECT; OFFSET_PT :POINT ) is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  procedure JMP_SHIELD_CURSOR ( SHIELD_RECT :RECT; OFFSET_PT :POINT );
  pragma INTERFACE ( ADA, JMP_SHIELD_CURSOR ); for JMP_SHIELD_CURSOR use at JMP_TBL( 27 );

begin JMP_SHIELD_CURSOR ( SHIELD_RECT, OFFSET_PT ); end SHIELD_CURSOR;
pragma INLINE( SHIELD_CURSOR );
--|#################################################################################################
--|		FUNCTION GET_PICTURE		(28)
function GET_PICTURE ( PIC_ID :SHORT ) return PIC_HDL is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_GET_PICTURE ( PIC_ID :SHORT ) return PIC_HDL;
  pragma INTERFACE ( ADA, JMP_GET_PICTURE ); for JMP_GET_PICTURE use at JMP_TBL( 28 );

begin return JMP_GET_PICTURE ( PIC_ID ); end GET_PICTURE;
pragma INLINE( GET_PICTURE );
--|#################################################################################################

-- MISCELLANEOUS UTILITIES

--|#################################################################################################
--|		FUNCTION DELTA_POINT		(29)
function DELTA_POINT ( PTA, PTB :POINT ) return LONG is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_DELTA_POINT ( PTA, PTB :POINT ) return LONG;
  pragma INTERFACE ( ADA, JMP_DELTA_POINT ); for JMP_DELTA_POINT use at JMP_TBL( 29 );

begin return JMP_DELTA_POINT ( PTA, PTB ); end DELTA_POINT;
pragma INLINE( DELTA_POINT );
--|#################################################################################################
--|		FUNCTION SLOPE_FROM_ANGLE		(30)
function SLOPE_FROM_ANGLE ( ANGLE :SHORT ) return FIXED is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_SLOPE_FROM_ANGLE ( ANGLE :SHORT ) return FIXED;
  pragma INTERFACE ( ADA, JMP_SLOPE_FROM_ANGLE ); for JMP_SLOPE_FROM_ANGLE use at JMP_TBL( 30 );

begin return JMP_SLOPE_FROM_ANGLE ( ANGLE ); end SLOPE_FROM_ANGLE;
pragma INLINE( SLOPE_FROM_ANGLE );
--|#################################################################################################
--|		FUNCTION ANGLE_FROM_SLOPE		(31)
function ANGLE_FROM_SLOPE ( SLOPE :FIXED ) return SHORT is

  JMP_TBL	: TOOL_UTILS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TOOL_UTILS );

  function JMP_ANGLE_FROM_SLOPE ( SLOPE :FIXED ) return SHORT;
  pragma INTERFACE ( ADA, JMP_ANGLE_FROM_SLOPE ); for JMP_ANGLE_FROM_SLOPE use at JMP_TBL( 31 );

begin return JMP_ANGLE_FROM_SLOPE ( SLOPE ); end ANGLE_FROM_SLOPE;
pragma INLINE( ANGLE_FROM_SLOPE );





--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|-------------------------------------------------------------------------------------------------
end TOOL_UTILS;
