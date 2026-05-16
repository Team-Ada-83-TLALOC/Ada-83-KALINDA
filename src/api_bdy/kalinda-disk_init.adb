
with DISPATCH;
separate( KALINDA )
--======================================================================================================================

			package body		DISK_INIT			is

--======================================================================================================================

  subtype DISK_INIT_TOC	is DISPATCH.TOC ( 0..5 );		--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE DISK_INIT

--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE DISK_INIT.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

--______________________________________________________________________________________________________________________

procedure DI_LOAD is

  JMP_TBL	: DISK_INIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DISK_INIT );

  procedure JMP_DI_LOAD;
  pragma INTERFACE ( ADA, JMP_DI_LOAD ); for JMP_DI_LOAD use at JMP_TBL( 0 );

begin JMP_DI_LOAD; end DI_LOAD;
pragma INLINE( DI_LOAD );


--______________________________________________________________________________________________________________________

procedure DI_UNLOAD is

  JMP_TBL	: DISK_INIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DISK_INIT );

  procedure JMP_DI_UNLOAD;
  pragma INTERFACE ( ADA, JMP_DI_UNLOAD ); for JMP_DI_UNLOAD use at JMP_TBL( 1 );

begin JMP_DI_UNLOAD; end DI_UNLOAD;
pragma INLINE( DI_UNLOAD );


--______________________________________________________________________________________________________________________

procedure DI_BADMOUNT ( WHERE :POINT; P :PERIPHERAL ) is

  JMP_TBL	: DISK_INIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DISK_INIT );

  procedure JMP_DI_BADMOUNT ( WHERE :POINT; P :PERIPHERAL );
  pragma INTERFACE ( ADA, JMP_DI_BADMOUNT ); for JMP_DI_BADMOUNT use at JMP_TBL( 2 );

begin JMP_DI_BADMOUNT ( WHERE, P ); end DI_BADMOUNT;
pragma INLINE( DI_BADMOUNT );


--______________________________________________________________________________________________________________________

procedure DI_FORMAT ( P :PERIPHERAL ) is

  JMP_TBL	: DISK_INIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DISK_INIT );

  procedure JMP_DI_FORMAT ( P :PERIPHERAL );
  pragma INTERFACE ( ADA, JMP_DI_FORMAT ); for JMP_DI_FORMAT use at JMP_TBL( 3 );

begin JMP_DI_FORMAT ( P ); end DI_FORMAT;
pragma INLINE( DI_FORMAT );


--______________________________________________________________________________________________________________________

procedure DI_VERIFY ( P :PERIPHERAL ) is

  JMP_TBL	: DISK_INIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DISK_INIT );

  procedure JMP_DI_VERIFY ( P :PERIPHERAL );
  pragma INTERFACE ( ADA, JMP_DI_VERIFY ); for JMP_DI_VERIFY use at JMP_TBL( 4 );

begin JMP_DI_VERIFY ( P ); end DI_VERIFY;
pragma INLINE( DI_VERIFY );


--______________________________________________________________________________________________________________________

procedure DI_ZERO ( P :PERIPHERAL; VOL_NAME :STRING ) is

  JMP_TBL	: DISK_INIT_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DISK_INIT );

  procedure JMP_DI_ZERO ( P :PERIPHERAL; VOL_NAME :STRING );
  pragma INTERFACE ( ADA, JMP_DI_ZERO ); for JMP_DI_ZERO use at JMP_TBL( 5 );

begin JMP_DI_ZERO ( P, VOL_NAME ); end DI_ZERO;
pragma INLINE( DI_ZERO );


--|--------------------------------------------------------------------------------------------------------------------
--|	IMPL
--|--------------------------------------------------------------------------------------------------------------------
package IMPL is

--|--------------------------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;									--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--======================================================================================================================
end	DISK_INIT;