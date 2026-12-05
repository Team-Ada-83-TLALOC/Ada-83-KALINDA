with DISPATCH;
separate( KALINDA )
--======================================================================================================================

				package body			SEGMENT_LOADER			is

--======================================================================================================================

  subtype SEGMENT_LOADER_TOC	is DISPATCH.TOC ( 0..10 );					--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE SEGMENT_LOADER

--|-------------------------------------------------------------------------------------------------
--|			CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE SEGMENT_LOADER VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

--______________________________________________________________________________________________________________________

function LAUNCH ( NAME :STRING; FROM_FOLDER :FOLDER ) return LAUNCH_RESULT is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  function JMP_LAUNCH ( NAME :STRING; FROM_FOLDER :FOLDER ) return LAUNCH_RESULT;
  pragma INTERFACE ( ADA, JMP_LAUNCH ); for JMP_LAUNCH use at JMP_TBL( 0 );

begin return JMP_LAUNCH ( NAME, FROM_FOLDER ); end LAUNCH;
pragma INLINE( LAUNCH );


--______________________________________________________________________________________________________________________

procedure EXIT_TO_SHELL is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_EXIT_TO_SHELL;
  pragma INTERFACE ( ADA, JMP_EXIT_TO_SHELL ); for JMP_EXIT_TO_SHELL use at JMP_TBL( 1 );

begin JMP_EXIT_TO_SHELL; end EXIT_TO_SHELL;
pragma INLINE( EXIT_TO_SHELL );


--______________________________________________________________________________________________________________________

procedure SET_APP_FILES ( MESSAGE :APP_MESSAGE; DOCUMENTS :APP_FILE_LIST ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_SET_APP_FILES ( MESSAGE :APP_MESSAGE; DOCUMENTS :APP_FILE_LIST );
  pragma INTERFACE ( ADA, JMP_SET_APP_FILES ); for JMP_SET_APP_FILES use at JMP_TBL( 2 );

begin JMP_SET_APP_FILES ( MESSAGE, DOCUMENTS ); end SET_APP_FILES;
pragma INLINE( SET_APP_FILES );


--______________________________________________________________________________________________________________________

procedure COUNT_APP_FILES ( MESSAGE :out APP_MESSAGE; COUNT :out NATURAL ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_COUNT_APP_FILES ( MESSAGE :out APP_MESSAGE; COUNT :out NATURAL );
  pragma INTERFACE ( ADA, JMP_COUNT_APP_FILES ); for JMP_COUNT_APP_FILES use at JMP_TBL( 3 );

begin JMP_COUNT_APP_FILES ( MESSAGE, COUNT ); end COUNT_APP_FILES;
pragma INLINE( COUNT_APP_FILES );


--______________________________________________________________________________________________________________________

procedure GET_APP_FILES ( INDEX :POSITIVE; THE_FILE :out APP_FILE ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_GET_APP_FILES ( INDEX :POSITIVE; THE_FILE :out APP_FILE );
  pragma INTERFACE ( ADA, JMP_GET_APP_FILES ); for JMP_GET_APP_FILES use at JMP_TBL( 4 );

begin JMP_GET_APP_FILES ( INDEX, THE_FILE ); end GET_APP_FILES;
pragma INLINE( GET_APP_FILES );


--______________________________________________________________________________________________________________________

procedure CLR_APP_FILES ( INDEX :POSITIVE ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_CLR_APP_FILES ( INDEX :POSITIVE );
  pragma INTERFACE ( ADA, JMP_CLR_APP_FILES ); for JMP_CLR_APP_FILES use at JMP_TBL( 5 );

begin JMP_CLR_APP_FILES ( INDEX ); end CLR_APP_FILES;
pragma INLINE( CLR_APP_FILES );


--______________________________________________________________________________________________________________________

function APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER ) return LONG is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  function JMP_APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER ) return LONG;
  pragma INTERFACE ( ADA, JMP_APP_MEMORY_SIZE ); for JMP_APP_MEMORY_SIZE use at JMP_TBL( 6 );

begin return JMP_APP_MEMORY_SIZE ( NAME, FROM_FOLDER ); end APP_MEMORY_SIZE;
pragma INLINE( APP_MEMORY_SIZE );


--______________________________________________________________________________________________________________________

procedure SET_APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_SET_APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG );
  pragma INTERFACE ( ADA, JMP_SET_APP_MEMORY_SIZE ); for JMP_SET_APP_MEMORY_SIZE use at JMP_TBL( 7 );

begin JMP_SET_APP_MEMORY_SIZE ( NAME, FROM_FOLDER, SIZE ); end SET_APP_MEMORY_SIZE;
pragma INLINE( SET_APP_MEMORY_SIZE );


--______________________________________________________________________________________________________________________

procedure SET_FRONT_PROGRAM ( T :NOYAU.TSK ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_SET_FRONT_PROGRAM ( T :NOYAU.TSK );
  pragma INTERFACE ( ADA, JMP_SET_FRONT_PROGRAM ); for JMP_SET_FRONT_PROGRAM use at JMP_TBL( 8 );

begin JMP_SET_FRONT_PROGRAM ( T ); end SET_FRONT_PROGRAM;
pragma INLINE( SET_FRONT_PROGRAM );


--______________________________________________________________________________________________________________________

procedure GET_EXITED ( NAME :out FILNAM; RESULT :out LAUNCH_RESULT; FOUND :out BOOLEAN ) is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_GET_EXITED ( NAME :out FILNAM; RESULT :out LAUNCH_RESULT; FOUND :out BOOLEAN );
  pragma INTERFACE ( ADA, JMP_GET_EXITED ); for JMP_GET_EXITED use at JMP_TBL( 9 );

begin JMP_GET_EXITED ( NAME, RESULT, FOUND ); end GET_EXITED;
pragma INLINE( GET_EXITED );


--______________________________________________________________________________________________________________________

procedure CANCEL_SHUTDOWN is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_CANCEL_SHUTDOWN;
  pragma INTERFACE ( ADA, JMP_CANCEL_SHUTDOWN ); for JMP_CANCEL_SHUTDOWN use at JMP_TBL( 10 );

begin JMP_CANCEL_SHUTDOWN; end CANCEL_SHUTDOWN;
pragma INLINE( CANCEL_SHUTDOWN );


--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION)

--======================================================================================================================
end	SEGMENT_LOADER;
