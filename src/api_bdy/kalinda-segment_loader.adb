with DISPATCH;
separate( KALINDA )
--======================================================================================================================

				package body			SEGMENT_LOADER			is

--======================================================================================================================

  subtype SEGMENT_LOADER_TOC	is DISPATCH.TOC ( 0..1 );					--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE SEGMENT_LOADER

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


--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION)

--======================================================================================================================
end	SEGMENT_LOADER;
