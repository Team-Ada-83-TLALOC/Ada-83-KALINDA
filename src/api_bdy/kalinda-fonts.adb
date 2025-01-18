--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
--|-------------------------------------------------------------------------------------------------
--|		KALINDA.FONTS
--|-------------------------------------------------------------------------------------------------
separate ( KALINDA )
package body FONTS is
--|-------------------------------------------------------------------------------------------------

  subtype FONTS_TOC	is DISPATCH.TOC ( 0..4 );			--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE FONTS

--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE FONTS.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;


-- GETTING FONT INFORMATION

--|#################################################################################################
--|		PROCEDURE GET_FONT_NAME		(0)
procedure GET_FONT_NAME ( FONT_NUM :SHORT; THE_NAME :out STRING ) is

  JMP_TBL	: FONTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FONTS );

  procedure JMP_GET_FONT_NAME ( FONT_NUM :SHORT; THE_NAME :out STRING );
  pragma INTERFACE ( ADA, JMP_GET_FONT_NAME ); for JMP_GET_FONT_NAME use at JMP_TBL( 0 );

begin JMP_GET_FONT_NAME ( FONT_NUM, THE_NAME ); end GET_FONT_NAME;
pragma INLINE( GET_FONT_NAME );
--|#################################################################################################
--|		PROCEDURE GET_F_NUM			(1)
procedure GET_F_NUM ( FONT_NAME :STRING; THE_NUM :out SHORT ) is

  JMP_TBL	: FONTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FONTS );

  procedure JMP_GET_F_NUM ( FONT_NAME :STRING; THE_NUM :out SHORT );
  pragma INTERFACE ( ADA, JMP_GET_F_NUM ); for JMP_GET_F_NUM use at JMP_TBL( 1 );

begin JMP_GET_F_NUM ( FONT_NAME, THE_NUM ); end GET_F_NUM;
pragma INLINE( GET_F_NUM );
--|#################################################################################################
--|		FUNCTION REAL_FONT			(2)
function REAL_FONT ( FONT_NUM :SHORT; SIZE :SHORT ) return BOOLEAN is

  JMP_TBL	: FONTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FONTS );

  function JMP_REAL_FONT ( FONT_NUM :SHORT; SIZE :SHORT ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_REAL_FONT ); for JMP_REAL_FONT use at JMP_TBL( 2 );

begin return JMP_REAL_FONT ( FONT_NUM, SIZE ); end REAL_FONT;
pragma INLINE( REAL_FONT );
--|#################################################################################################

-- KEEPING FONTS IN MEMORY

--|#################################################################################################
--|		PROCEDURE SET_FONT_LOCK		(3)
procedure SET_FONT_LOCK ( LOCK_FLAG :BOOLEAN ) is

  JMP_TBL	: FONTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FONTS );

  procedure JMP_SET_FONT_LOCK ( LOCK_FLAG :BOOLEAN );
  pragma INTERFACE ( ADA, JMP_SET_FONT_LOCK ); for JMP_SET_FONT_LOCK use at JMP_TBL( 3 );

begin JMP_SET_FONT_LOCK ( LOCK_FLAG ); end SET_FONT_LOCK;
pragma INLINE( SET_FONT_LOCK );
--|#################################################################################################

-- ADVANCED ROUTINES

--|#################################################################################################
--|		FUNCTION FM_SWAP_FONT		(4)
function FM_SWAP_FONT ( IN_REC :FM_INPUT ) return FM_OUT_PTR is

  JMP_TBL	: FONTS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FONTS );

  function JMP_FM_SWAP_FONT ( IN_REC :FM_INPUT ) return FM_OUT_PTR;
  pragma INTERFACE ( ADA, JMP_FM_SWAP_FONT ); for JMP_FM_SWAP_FONT use at JMP_TBL( 4 );

begin return JMP_FM_SWAP_FONT ( IN_REC ); end FM_SWAP_FONT;
pragma INLINE( FM_SWAP_FONT );





--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|-------------------------------------------------------------------------------------------------
end FONTS;
