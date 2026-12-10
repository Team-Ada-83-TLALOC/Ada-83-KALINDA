--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
--|-------------------------------------------------------------------------------------------------
--|		KAINDA.DIALOGS
--|-------------------------------------------------------------------------------------------------
separate ( KALINDA )
package body DIALOGS is
--|-------------------------------------------------------------------------------------------------

  subtype DIALOGS_TOC	is DISPATCH.TOC ( 0..33 );							--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE DIALOGS

--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE DIALOGS.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

-- INITIALIZATION

--|#################################################################################################
--|		PROCEDURE ERROR_SOUND		(0)
procedure ERROR_SOUND ( SOUND_PROC :ADDRESS ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_ERROR_SOUND ( SOUND_PROC :ADDRESS );
  pragma INTERFACE ( ADA, JMP_ERROR_SOUND ); for JMP_ERROR_SOUND use at JMP_TBL( 0 );

begin JMP_ERROR_SOUND ( SOUND_PROC ); end ERROR_SOUND;
pragma INLINE( ERROR_SOUND );
--|#################################################################################################
--|		PROCEDURE SET_DA_FONT		(1)
procedure SET_DA_FONT ( FONT_NUM :SHORT ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_SET_DA_FONT ( FONT_NUM :SHORT );
  pragma INTERFACE ( ADA, JMP_SET_DA_FONT ); for JMP_SET_DA_FONT use at JMP_TBL( 1 );

begin JMP_SET_DA_FONT ( FONT_NUM ); end SET_DA_FONT;
pragma INLINE( SET_DA_FONT );
--|#################################################################################################

-- CREATING AND DISPOSING OF DIALOGS

--|#################################################################################################
--|		FUNCTION NEW_DIALOG			(2)
function NEW_DIALOG ( TEMPLATE :DLOGS.HDL; BEHIND :WINDOW := NO_WINDOW ) return DIALOG is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  function JMP_NEW_DIALOG ( TEMPLATE :DLOGS.HDL; BEHIND :WINDOW := NO_WINDOW ) return DIALOG;
  pragma INTERFACE ( ADA, JMP_NEW_DIALOG ); for JMP_NEW_DIALOG use at JMP_TBL( 2 );

begin return JMP_NEW_DIALOG ( TEMPLATE, BEHIND ); end NEW_DIALOG;
pragma INLINE( NEW_DIALOG );
--|#################################################################################################
--|		FUNCTION GET_NEW_DIALOG		(3)
function GET_NEW_DIALOG ( DIALOG_ID :SHORT; BEHIND :WINDOW := NO_WINDOW ) return DIALOG is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  function JMP_GET_NEW_DIALOG ( DIALOG_ID :SHORT; BEHIND :WINDOW := NO_WINDOW ) return DIALOG;
  pragma INTERFACE ( ADA, JMP_GET_NEW_DIALOG ); for JMP_GET_NEW_DIALOG use at JMP_TBL( 3 );

begin return JMP_GET_NEW_DIALOG ( DIALOG_ID, BEHIND ); end GET_NEW_DIALOG;
pragma INLINE( GET_NEW_DIALOG );
--|#################################################################################################
--|		PROCEDURE DISPOSE_DIALOG		(4)
procedure DISPOSE_DIALOG ( THE_DIALOG :in out DIALOG ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_DISPOSE_DIALOG ( THE_DIALOG :in out DIALOG );
  pragma INTERFACE ( ADA, JMP_DISPOSE_DIALOG ); for JMP_DISPOSE_DIALOG use at JMP_TBL( 4 );

begin JMP_DISPOSE_DIALOG ( THE_DIALOG ); end DISPOSE_DIALOG;
pragma INLINE( DISPOSE_DIALOG );
--|#################################################################################################
--|		PROCEDURE COULD_DIALOG		(5)
procedure COULD_DIALOG ( DIALOG_ID :SHORT ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_COULD_DIALOG ( DIALOG_ID :SHORT );
  pragma INTERFACE ( ADA, JMP_COULD_DIALOG ); for JMP_COULD_DIALOG use at JMP_TBL( 5 );

begin JMP_COULD_DIALOG ( DIALOG_ID ); end COULD_DIALOG;
pragma INLINE( COULD_DIALOG );
--|#################################################################################################
--|		PROCEDURE FREE_DIALOG		(6)
procedure FREE_DIALOG ( DIALOG_ID :SHORT ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_FREE_DIALOG ( DIALOG_ID :SHORT );
  pragma INTERFACE ( ADA, JMP_FREE_DIALOG ); for JMP_FREE_DIALOG use at JMP_TBL( 6 );

begin JMP_FREE_DIALOG ( DIALOG_ID ); end FREE_DIALOG;
pragma INLINE( FREE_DIALOG );
--|#################################################################################################

-- HANDLING DIALOG EVENTS

--|#################################################################################################
--|		FUNCTION MODAL_DIALOG		(7)
function MODAL_DIALOG ( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  function JMP_MODAL_DIALOG ( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;
  pragma INTERFACE ( ADA, JMP_MODAL_DIALOG ); for JMP_MODAL_DIALOG use at JMP_TBL( 7 );

begin return JMP_MODAL_DIALOG ( D, FILTER_PROC ); end MODAL_DIALOG;
pragma INLINE( MODAL_DIALOG );
--|#################################################################################################
--|		FUNCTION IS_DIALOG_EVENT		(8)
function IS_DIALOG_EVENT ( THE_EVENT :EVENT_RECORD ) return BOOLEAN is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  function JMP_IS_DIALOG_EVENT ( THE_EVENT :EVENT_RECORD ) return BOOLEAN;
  pragma INTERFACE ( ADA, JMP_IS_DIALOG_EVENT ); for JMP_IS_DIALOG_EVENT use at JMP_TBL( 8 );

begin return JMP_IS_DIALOG_EVENT ( THE_EVENT ); end IS_DIALOG_EVENT;
pragma INLINE( IS_DIALOG_EVENT );
--|#################################################################################################
--|		FUNCTION FIND_D_ITEM		(9)
function FIND_D_ITEM ( PT :POINT; DANS :DIALOG ) return ITEM_ID is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  function JMP_FIND_D_ITEM ( PT :POINT; DANS :DIALOG ) return ITEM_ID;
  pragma INTERFACE ( ADA, JMP_FIND_D_ITEM ); for JMP_FIND_D_ITEM use at JMP_TBL( 9 );

begin return JMP_FIND_D_ITEM ( PT, DANS ); end FIND_D_ITEM;
pragma INLINE( FIND_D_ITEM );
--|#################################################################################################
--|		PROCEDURE DIALOG_SELECT		(10)
procedure DIALOG_SELECT ( THE_EVENT :EVENT_RECORD; THE_DIALOG :DIALOG;
 		  ITEM_HIT :out ITEM_ID; HIT :out BOOLEAN ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_DIALOG_SELECT ( THE_EVENT :EVENT_RECORD; THE_DIALOG :DIALOG;
 		  ITEM_HIT :out ITEM_ID; HIT :out BOOLEAN );
  pragma INTERFACE ( ADA, JMP_DIALOG_SELECT ); for JMP_DIALOG_SELECT use at JMP_TBL( 10 );

begin JMP_DIALOG_SELECT ( THE_EVENT, THE_DIALOG, ITEM_HIT, HIT ); end DIALOG_SELECT;
pragma INLINE( DIALOG_SELECT );
--|#################################################################################################
--|		PROCEDURE DLG_CUT			(11)
procedure DLG_CUT ( THE_DIALOG :DIALOG ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_DLG_CUT ( THE_DIALOG :DIALOG );
  pragma INTERFACE ( ADA, JMP_DLG_CUT ); for JMP_DLG_CUT use at JMP_TBL( 11 );

begin JMP_DLG_CUT ( THE_DIALOG ); end DLG_CUT;
pragma INLINE( DLG_CUT );
--|#################################################################################################
--|		PROCEDURE DLG_COPY			(12)
procedure DLG_COPY ( THE_DIALOG :DIALOG ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_DLG_COPY ( THE_DIALOG :DIALOG );
  pragma INTERFACE ( ADA, JMP_DLG_COPY ); for JMP_DLG_COPY use at JMP_TBL( 12 );

begin JMP_DLG_COPY ( THE_DIALOG ); end DLG_COPY;
pragma INLINE( DLG_COPY );
--|#################################################################################################
--|		PROCEDURE DLG_PASTE			(13)
procedure DLG_PASTE ( THE_DIALOG :DIALOG ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_DLG_PASTE ( THE_DIALOG :DIALOG );
  pragma INTERFACE ( ADA, JMP_DLG_PASTE ); for JMP_DLG_PASTE use at JMP_TBL( 13 );

begin JMP_DLG_PASTE ( THE_DIALOG ); end DLG_PASTE;
pragma INLINE( DLG_PASTE );
--|#################################################################################################
--|		PROCEDURE DLG_DELETE		(14)
procedure DLG_DELETE ( THE_DIALOG :DIALOG ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_DLG_DELETE ( THE_DIALOG :DIALOG );
  pragma INTERFACE ( ADA, JMP_DLG_DELETE ); for JMP_DLG_DELETE use at JMP_TBL( 14 );

begin JMP_DLG_DELETE ( THE_DIALOG ); end DLG_DELETE;
pragma INLINE( DLG_DELETE );
--|#################################################################################################
--|		PROCEDURE DRAW_DIALOG		(15)
procedure DRAW_DIALOG ( THE_DIALOG :DIALOG ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_DRAW_DIALOG ( THE_DIALOG :DIALOG );
  pragma INTERFACE ( ADA, JMP_DRAW_DIALOG ); for JMP_DRAW_DIALOG use at JMP_TBL( 15 );

begin JMP_DRAW_DIALOG ( THE_DIALOG ); end DRAW_DIALOG;
pragma INLINE( DRAW_DIALOG );
--|#################################################################################################
--|		PROCEDURE UPDATE_DIALOG		(16)
procedure UPDATE_DIALOG ( THE_DIALOG :DIALOG; RGN_UPDATE : RGN_HDL ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_UPDATE_DIALOG ( THE_DIALOG :DIALOG; RGN_UPDATE : RGN_HDL );
  pragma INTERFACE ( ADA, JMP_UPDATE_DIALOG ); for JMP_UPDATE_DIALOG use at JMP_TBL( 16 );

begin JMP_UPDATE_DIALOG ( THE_DIALOG, RGN_UPDATE ); end UPDATE_DIALOG;
pragma INLINE( UPDATE_DIALOG );
--|#################################################################################################

-- INVOKING ALERTS

--|#################################################################################################
--|		FUNCTION ALERT			(17)
function ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  function JMP_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;
  pragma INTERFACE ( ADA, JMP_ALERT ); for JMP_ALERT use at JMP_TBL( 17 );

begin return JMP_ALERT ( ALERT_ID, FILTER_PROC ); end ALERT;
pragma INLINE( ALERT );
--|#################################################################################################
--|		FUNCTION STOP_ALERT			(18)
function STOP_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  function JMP_STOP_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;
  pragma INTERFACE ( ADA, JMP_STOP_ALERT ); for JMP_STOP_ALERT use at JMP_TBL( 18 );

begin return JMP_STOP_ALERT ( ALERT_ID, FILTER_PROC ); end STOP_ALERT;
pragma INLINE( STOP_ALERT );
--|#################################################################################################
--|		FUNCTION NOTE_ALERT			(19)
function NOTE_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  function JMP_NOTE_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;
  pragma INTERFACE ( ADA, JMP_NOTE_ALERT ); for JMP_NOTE_ALERT use at JMP_TBL( 19 );

begin return JMP_NOTE_ALERT ( ALERT_ID, FILTER_PROC ); end NOTE_ALERT;
pragma INLINE( NOTE_ALERT );
--|#################################################################################################
--|		FUNCTION CAUTION_ALERT		(20)
function CAUTION_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  function JMP_CAUTION_ALERT ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;
  pragma INTERFACE ( ADA, JMP_CAUTION_ALERT ); for JMP_CAUTION_ALERT use at JMP_TBL( 20 );

begin return JMP_CAUTION_ALERT ( ALERT_ID, FILTER_PROC ); end CAUTION_ALERT;
pragma INLINE( CAUTION_ALERT );
--|#################################################################################################
--|		PROCEDURE COULD_ALERT		(21)
procedure COULD_ALERT ( ALERT_ID :SHORT ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_COULD_ALERT ( ALERT_ID :SHORT );
  pragma INTERFACE ( ADA, JMP_COULD_ALERT ); for JMP_COULD_ALERT use at JMP_TBL( 21 );

begin JMP_COULD_ALERT ( ALERT_ID ); end COULD_ALERT;
pragma INLINE( COULD_ALERT );
--|#################################################################################################
--|		PROCEDURE FREE_ALERT		(22)
procedure FREE_ALERT ( ALERT_ID :SHORT ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_FREE_ALERT ( ALERT_ID :SHORT );
  pragma INTERFACE ( ADA, JMP_FREE_ALERT ); for JMP_FREE_ALERT use at JMP_TBL( 22 );

begin JMP_FREE_ALERT ( ALERT_ID ); end FREE_ALERT;
pragma INLINE( FREE_ALERT );
--|#################################################################################################

-- MANIPULATING ITEMS IN DIALOGS AND ALERTS

--|#################################################################################################
--|		PROCEDURE PARAM_TEXT		(23)
procedure PARAM_TEXT ( PARAM0 :STRING; PARAM1, PARAM2, PARAM3 :STRING := "" ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_PARAM_TEXT ( PARAM0 :STRING; PARAM1, PARAM2, PARAM3 :STRING := "" );
  pragma INTERFACE ( ADA, JMP_PARAM_TEXT ); for JMP_PARAM_TEXT use at JMP_TBL( 23 );

begin JMP_PARAM_TEXT ( PARAM0, PARAM1, PARAM2, PARAM3 ); end PARAM_TEXT;
pragma INLINE( PARAM_TEXT );
--|#################################################################################################
--|		PROCEDURE GET_D_ITEM		(24)
procedure GET_D_ITEM ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID;
 		  ITEM_TYP :out ITEM_TYPE; ENABLED :out BOOLEAN;
 		  ITEM :out HDL; BOX :out RECT ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_GET_D_ITEM ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID;
 		  ITEM_TYP :out ITEM_TYPE; ENABLED :out BOOLEAN;
 		  ITEM :out HDL; BOX :out RECT );
  pragma INTERFACE ( ADA, JMP_GET_D_ITEM ); for JMP_GET_D_ITEM use at JMP_TBL( 24 );

begin JMP_GET_D_ITEM ( THE_DIALOG, ITEM_NO, ITEM_TYP, ENABLED, ITEM, BOX ); end GET_D_ITEM;
pragma INLINE( GET_D_ITEM );
--|#################################################################################################
--|		PROCEDURE SET_D_ITEM		(25)
procedure SET_D_ITEM ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID;
 		  ITEM_TYP :ITEM_TYPE; ENABLED :BOOLEAN; ITEM :HDL; BOX :RECT ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_SET_D_ITEM ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID;
 		  ITEM_TYP :ITEM_TYPE; ENABLED :BOOLEAN; ITEM :HDL; BOX :RECT );
  pragma INTERFACE ( ADA, JMP_SET_D_ITEM ); for JMP_SET_D_ITEM use at JMP_TBL( 25 );

begin JMP_SET_D_ITEM ( THE_DIALOG, ITEM_NO, ITEM_TYP, ENABLED, ITEM, BOX ); end SET_D_ITEM;
pragma INLINE( SET_D_ITEM );
--|#################################################################################################
--|		PROCEDURE HIDE_D_ITEM		(26)
procedure HIDE_D_ITEM ( THE_DIALOG: DIALOG; THE_ITEM :ITEM_NUM ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_HIDE_D_ITEM ( THE_DIALOG: DIALOG; THE_ITEM :ITEM_NUM );
  pragma INTERFACE ( ADA, JMP_HIDE_D_ITEM ); for JMP_HIDE_D_ITEM use at JMP_TBL( 26 );

begin JMP_HIDE_D_ITEM ( THE_DIALOG, THE_ITEM ); end HIDE_D_ITEM;
pragma INLINE( HIDE_D_ITEM );
--|#################################################################################################
--|		PROCEDURE SHOW_D_ITEM		(27)
procedure SHOW_D_ITEM ( THE_DIALOG :DIALOG; THE_ITEM :ITEM_NUM ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_SHOW_D_ITEM ( THE_DIALOG :DIALOG; THE_ITEM :ITEM_NUM );
  pragma INTERFACE ( ADA, JMP_SHOW_D_ITEM ); for JMP_SHOW_D_ITEM use at JMP_TBL( 27 );

begin JMP_SHOW_D_ITEM ( THE_DIALOG, THE_ITEM ); end SHOW_D_ITEM;
pragma INLINE( SHOW_D_ITEM );
--|#################################################################################################
--|		PROCEDURE GET_I_TEXT		(28)
procedure GET_I_TEXT ( ITEM :HDL; TEXT :in out STR255 ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_GET_I_TEXT ( ITEM :HDL; TEXT :in out STR255 );
  pragma INTERFACE ( ADA, JMP_GET_I_TEXT ); for JMP_GET_I_TEXT use at JMP_TBL( 28 );

begin JMP_GET_I_TEXT ( ITEM, TEXT ); end GET_I_TEXT;
pragma INLINE( GET_I_TEXT );
--|#################################################################################################
--|		PROCEDURE SET_I_TEXT		(29)
procedure SET_I_TEXT ( ITEM :HDL; TEXT : STRING ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_SET_I_TEXT ( ITEM :HDL; TEXT : STRING );
  pragma INTERFACE ( ADA, JMP_SET_I_TEXT ); for JMP_SET_I_TEXT use at JMP_TBL( 29 );

begin JMP_SET_I_TEXT ( ITEM, TEXT ); end SET_I_TEXT;
pragma INLINE( SET_I_TEXT );
--|#################################################################################################
--|		PROCEDURE SEL_I_TEXT		(30)
procedure SEL_I_TEXT ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_NUM; STRT_SEL, END_SEL :NATURAL ) is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_SEL_I_TEXT ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_NUM; STRT_SEL, END_SEL :NATURAL );
  pragma INTERFACE ( ADA, JMP_SEL_I_TEXT ); for JMP_SEL_I_TEXT use at JMP_TBL( 30 );

begin JMP_SEL_I_TEXT ( THE_DIALOG, ITEM_NO, STRT_SEL, END_SEL ); end SEL_I_TEXT;
pragma INLINE( SEL_I_TEXT );
--|#################################################################################################
--|		FUNCTION GET_ALRT_STAGE		(31)
function GET_ALRT_STAGE return SHORT is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  function JMP_GET_ALRT_STAGE return SHORT;
  pragma INTERFACE ( ADA, JMP_GET_ALRT_STAGE ); for JMP_GET_ALRT_STAGE use at JMP_TBL( 31 );

begin return JMP_GET_ALRT_STAGE; end GET_ALRT_STAGE;
pragma INLINE( GET_ALRT_STAGE );
--|#################################################################################################
--|		PROCEDURE RESET_ALRT_STAGE		(32)
procedure RESET_ALRT_STAGE is

  JMP_TBL	: DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_RESET_ALRT_STAGE;
  pragma INTERFACE ( ADA, JMP_RESET_ALRT_STAGE ); for JMP_RESET_ALRT_STAGE use at JMP_TBL( 32 );

begin JMP_RESET_ALRT_STAGE; end RESET_ALRT_STAGE;
pragma INLINE( RESET_ALRT_STAGE );
--|#################################################################################################
--|                 PROCEDURE SET_DIALOG_ICON               (33)        LOT 6S
procedure SET_DIALOG_ICON ( THE_DIALOG :DIALOG; THE_ICON :TOOL_UTILS.ICON_HDL ) is

  JMP_TBL : DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  procedure JMP_SET_DIALOG_ICON ( THE_DIALOG :DIALOG; THE_ICON :TOOL_UTILS.ICON_HDL );
  pragma INTERFACE ( ADA, JMP_SET_DIALOG_ICON ); for JMP_SET_DIALOG_ICON use at JMP_TBL( 33 );

begin JMP_SET_DIALOG_ICON ( THE_DIALOG, THE_ICON ); end SET_DIALOG_ICON;
pragma INLINE( SET_DIALOG_ICON );





--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|-------------------------------------------------------------------------------------------------
end DIALOGS;

