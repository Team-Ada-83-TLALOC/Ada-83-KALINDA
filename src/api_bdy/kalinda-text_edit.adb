--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
-----------------------------------------------------------------------------------------------------------------------------------------------------------------
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--|				TEXT_EDIT
separate ( KALINDA )
package body TEXT_EDIT is
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

  subtype TEXT_EDIT_TOC	is DISPATCH.TOC ( 0..26 );		--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE TEXT_EDIT


--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE TEXT_EDIT.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

-- INITIALIZATION AND ALLOCATION

--|#################################################################################################
--|		FUNCTION TE_NEW			(0)
function TE_NEW ( DEST_RECT, VIEW_RECT :RECT ) return TE_HDL is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  function JMP_TE_NEW ( DEST_RECT, VIEW_RECT :RECT ) return TE_HDL;
  pragma INTERFACE ( ADA, JMP_TE_NEW ); for JMP_TE_NEW use at JMP_TBL( 0 );

begin return JMP_TE_NEW ( DEST_RECT, VIEW_RECT ); end TE_NEW;
pragma INLINE( TE_NEW );
--|#################################################################################################
--|		PROCEDURE TE_DISPOSE		(1)
procedure TE_DISPOSE ( HTE :in out TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_DISPOSE ( HTE :in out TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_DISPOSE ); for JMP_TE_DISPOSE use at JMP_TBL( 1 );

begin JMP_TE_DISPOSE ( HTE ); end TE_DISPOSE;
pragma INLINE( TE_DISPOSE );
--|#################################################################################################

-- ACCESSING THE TEXT OF AN EDIT RECORD

--|#################################################################################################
--|		PROCEDURE TE_SET_TEXT		(2)
procedure TE_SET_TEXT ( TEXT :STRING_HDL; HTE :in out TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_SET_TEXT ( TEXT :STRING_HDL; HTE :in out TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_SET_TEXT ); for JMP_TE_SET_TEXT use at JMP_TBL( 2 );

begin JMP_TE_SET_TEXT ( TEXT, HTE ); end TE_SET_TEXT;
pragma INLINE( TE_SET_TEXT );
--|#################################################################################################
--|		FUNCTION TE_GET_TEXT		(3)
function TE_GET_TEXT ( HTE :TE_HDL ) return STRING_HDL is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  function JMP_TE_GET_TEXT ( HTE :TE_HDL ) return STRING_HDL;
  pragma INTERFACE ( ADA, JMP_TE_GET_TEXT ); for JMP_TE_GET_TEXT use at JMP_TBL( 3 );

begin return JMP_TE_GET_TEXT ( HTE ); end TE_GET_TEXT;
pragma INLINE( TE_GET_TEXT );
--|#################################################################################################

-- INSERTION POINT AND SELECTION RANGE

--|#################################################################################################
--|		PROCEDURE TE_IDLE			(4)
procedure TE_IDLE ( HTE :TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_IDLE ( HTE :TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_IDLE ); for JMP_TE_IDLE use at JMP_TBL( 4 );

begin JMP_TE_IDLE ( HTE ); end TE_IDLE;
pragma INLINE( TE_IDLE );

--|		PROCEDURE TE_CLICK			(5)
procedure TE_CLICK ( PT :POINT; EXTEND :BOOLEAN; TEH :TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_CLICK ( PT :POINT; EXTEND :BOOLEAN; TEH :TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_CLICK ); for JMP_TE_CLICK use at JMP_TBL( 5 );

begin JMP_TE_CLICK ( PT, EXTEND, TEH ); end TE_CLICK;
pragma INLINE( TE_CLICK );
--|#################################################################################################
--|		PROCEDURE TE_SET_SELECT		(6)
procedure TE_SET_SELECT ( SEL_START, SEL_END :NATURAL; TEH :TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_SET_SELECT ( SEL_START, SEL_END :NATURAL; TEH :TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_SET_SELECT ); for JMP_TE_SET_SELECT use at JMP_TBL( 6 );

begin JMP_TE_SET_SELECT ( SEL_START, SEL_END, TEH ); end TE_SET_SELECT;
pragma INLINE( TE_SET_SELECT );
--|#################################################################################################
--|		PROCEDURE TE_ACTIVATE		(7)
procedure TE_ACTIVATE ( TEH :TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_ACTIVATE ( TEH :TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_ACTIVATE ); for JMP_TE_ACTIVATE use at JMP_TBL( 7 );

begin JMP_TE_ACTIVATE ( TEH ); end TE_ACTIVATE;
pragma INLINE( TE_ACTIVATE );
--|#################################################################################################
--|		PROCEDURE TE_DEACTIVATE		(8)
procedure TE_DEACTIVATE ( TEH :TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_DEACTIVATE ( TEH :TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_DEACTIVATE ); for JMP_TE_DEACTIVATE use at JMP_TBL( 8 );

begin JMP_TE_DEACTIVATE ( TEH ); end TE_DEACTIVATE;
pragma INLINE( TE_DEACTIVATE );
--|#################################################################################################

-- EDITING

--|#################################################################################################
--|		PROCEDURE TE_KEY			(9)
procedure TE_KEY ( KEY :CHAR; TEH :in out TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_KEY ( KEY :CHAR; TEH :in out TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_KEY ); for JMP_TE_KEY use at JMP_TBL( 9 );

begin JMP_TE_KEY ( KEY, TEH ); end TE_KEY;
pragma INLINE( TE_KEY );
--|#################################################################################################
--|		PROCEDURE TE_CUT			(10)
procedure TE_CUT ( TEH :in out TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_CUT ( TEH :in out TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_CUT ); for JMP_TE_CUT use at JMP_TBL( 10 );

begin JMP_TE_CUT ( TEH ); end TE_CUT;
pragma INLINE( TE_CUT );
--|#################################################################################################
--|		PROCEDURE TE_COPY			(11)
procedure TE_COPY ( TEH :TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_COPY ( TEH :TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_COPY ); for JMP_TE_COPY use at JMP_TBL( 11 );

begin JMP_TE_COPY ( TEH ); end TE_COPY;
pragma INLINE( TE_COPY );
--|#################################################################################################
--|		PROCEDURE TE_PASTE			(12)
procedure TE_PASTE ( TEH :in out TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_PASTE ( TEH :in out TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_PASTE ); for JMP_TE_PASTE use at JMP_TBL( 12 );

begin JMP_TE_PASTE ( TEH ); end TE_PASTE;
pragma INLINE( TE_PASTE );
--|#################################################################################################
--|		PROCEDURE TE_DELETE			(13)
procedure TE_DELETE ( TEH :in out TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_DELETE ( TEH :in out TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_DELETE ); for JMP_TE_DELETE use at JMP_TBL( 13 );

begin JMP_TE_DELETE ( TEH ); end TE_DELETE;
pragma INLINE( TE_DELETE );
--|#################################################################################################
--|		PROCEDURE TE_INSERT			(14)
procedure TE_INSERT ( TEXT :STRING; TEH :in out TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_INSERT ( TEXT :STRING; TEH :in out TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_INSERT ); for JMP_TE_INSERT use at JMP_TBL( 14 );

begin JMP_TE_INSERT ( TEXT, TEH ); end TE_INSERT;
pragma INLINE( TE_INSERT );
--|#################################################################################################

-- TEXT DISPLAY AND SCROLLING

--|#################################################################################################
--|		PROCEDURE TE_SET_JUST		(15)
procedure TE_SET_JUST ( JUST :JUSTIFICATION;  TEH :TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_SET_JUST ( JUST :JUSTIFICATION;  TEH :TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_SET_JUST ); for JMP_TE_SET_JUST use at JMP_TBL( 15 );

begin JMP_TE_SET_JUST ( JUST, TEH ); end TE_SET_JUST;
pragma INLINE( TE_SET_JUST );
--|#################################################################################################
--|		PROCEDURE TE_UPDATE			(16)
procedure TE_UPDATE ( R_UPDATE :RECT; TEH :TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_UPDATE ( R_UPDATE :RECT; TEH :TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_UPDATE ); for JMP_TE_UPDATE use at JMP_TBL( 16 );

begin JMP_TE_UPDATE ( R_UPDATE, TEH ); end TE_UPDATE;
pragma INLINE( TE_UPDATE );
--|#################################################################################################
--|		PROCEDURE TEXT_BOX			(17)
procedure TEXT_BOX ( TEXT :STRING; BOX :RECT; JUST :JUSTIFICATION ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TEXT_BOX ( TEXT :STRING; BOX :RECT; JUST :JUSTIFICATION );
  pragma INTERFACE ( ADA, JMP_TEXT_BOX ); for JMP_TEXT_BOX use at JMP_TBL( 17 );

begin JMP_TEXT_BOX ( TEXT, BOX, JUST ); end TEXT_BOX;
pragma INLINE( TEXT_BOX );
--|#################################################################################################
--|		PROCEDURE TE_SCROLL			(18)
procedure TE_SCROLL ( DH, DV :SHORT; TEH :TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_SCROLL ( DH, DV :SHORT; TEH :TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_SCROLL ); for JMP_TE_SCROLL use at JMP_TBL( 18 );

begin JMP_TE_SCROLL ( DH, DV, TEH ); end TE_SCROLL;
pragma INLINE( TE_SCROLL );
--|#################################################################################################

-- SCRAP HANDLING

--|#################################################################################################
--|		PROCEDURE TE_FROM_SCRAP		(19)
procedure TE_FROM_SCRAP is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_FROM_SCRAP;
  pragma INTERFACE ( ADA, JMP_TE_FROM_SCRAP ); for JMP_TE_FROM_SCRAP use at JMP_TBL( 19 );

begin JMP_TE_FROM_SCRAP; end TE_FROM_SCRAP;
pragma INLINE( TE_FROM_SCRAP );
--|#################################################################################################
--|		PROCEDURE TE_TO_SCRAP		(20)
procedure TE_TO_SCRAP is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_TO_SCRAP;
  pragma INTERFACE ( ADA, JMP_TE_TO_SCRAP ); for JMP_TE_TO_SCRAP use at JMP_TBL( 20 );

begin JMP_TE_TO_SCRAP; end TE_TO_SCRAP;
pragma INLINE( TE_TO_SCRAP );
--|#################################################################################################
--|		FUNCTION TE_SCRAP_HDL		(21)
function TE_SCRAP_HDL return HDL is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  function JMP_TE_SCRAP_HDL return HDL;
  pragma INTERFACE ( ADA, JMP_TE_SCRAP_HDL ); for JMP_TE_SCRAP_HDL use at JMP_TBL( 21 );

begin return JMP_TE_SCRAP_HDL; end TE_SCRAP_HDL;
pragma INLINE( TE_SCRAP_HDL );
--|#################################################################################################
--|		FUNCTION TE_GET_SCRAP_LENGTH		(22)
function TE_GET_SCRAP_LENGTH return LONG is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  function JMP_TE_GET_SCRAP_LENGTH return LONG;
  pragma INTERFACE ( ADA, JMP_TE_GET_SCRAP_LENGTH ); for JMP_TE_GET_SCRAP_LENGTH use at JMP_TBL( 22 );

begin return JMP_TE_GET_SCRAP_LENGTH; end TE_GET_SCRAP_LENGTH;
pragma INLINE( TE_GET_SCRAP_LENGTH );
--|#################################################################################################
--|		PROCEDURE TE_SET_SCRAP_LENGTH		(23)
procedure TE_SET_SCRAP_LENGTH ( LENGTH :LONG ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_SET_SCRAP_LENGTH ( LENGTH :LONG );
  pragma INTERFACE ( ADA, JMP_TE_SET_SCRAP_LENGTH ); for JMP_TE_SET_SCRAP_LENGTH use at JMP_TBL( 23 );

begin JMP_TE_SET_SCRAP_LENGTH ( LENGTH ); end TE_SET_SCRAP_LENGTH;
pragma INLINE( TE_SET_SCRAP_LENGTH );
--|#################################################################################################

-- ADVANCED ROUTINES

--|#################################################################################################
--|		PROCEDURE SET_WORD_BREAK		(24)
procedure SET_WORD_BREAK ( W_BRK_PROC :ADDRESS; TEH :TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_SET_WORD_BREAK ( W_BRK_PROC :ADDRESS; TEH :TE_HDL );
  pragma INTERFACE ( ADA, JMP_SET_WORD_BREAK ); for JMP_SET_WORD_BREAK use at JMP_TBL( 24 );

begin JMP_SET_WORD_BREAK ( W_BRK_PROC, TEH ); end SET_WORD_BREAK;
pragma INLINE( SET_WORD_BREAK );
--|#################################################################################################
--|		PROCEDURE SET_CLICK_LOOP		(25)
procedure SET_CLICK_LOOP ( CLICK_PROC :ADDRESS; TEH :TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_SET_CLICK_LOOP ( CLICK_PROC :ADDRESS; TEH :TE_HDL );
  pragma INTERFACE ( ADA, JMP_SET_CLICK_LOOP ); for JMP_SET_CLICK_LOOP use at JMP_TBL( 25 );

begin JMP_SET_CLICK_LOOP ( CLICK_PROC, TEH ); end SET_CLICK_LOOP;
pragma INLINE( SET_CLICK_LOOP );
--|#################################################################################################
--|		PROCEDURE TE_CAL_TEXT		(26)
procedure TE_CAL_TEXT ( TEH :in out TE_HDL ) is

  JMP_TBL	: TEXT_EDIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_TEXT_EDIT );

  procedure JMP_TE_CAL_TEXT ( TEH :in out TE_HDL );
  pragma INTERFACE ( ADA, JMP_TE_CAL_TEXT ); for JMP_TE_CAL_TEXT use at JMP_TBL( 26 );

begin JMP_TE_CAL_TEXT ( TEH ); end TE_CAL_TEXT;
pragma INLINE( TE_CAL_TEXT );



--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
end TEXT_EDIT;

