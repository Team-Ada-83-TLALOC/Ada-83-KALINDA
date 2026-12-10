
with DISPATCH;

separate( KALINDA )
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--|				NOYAU
package body NOYAU is
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

  subtype NOYAU_TOC	is DISPATCH.TOC ( 0..5 );			--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE NOYAU


--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE NOYAU.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;

--  LOT 6T : SIX ROUTINES (LA GESTION DES TACHES A PRIORITES, DES ENTREES ET DES RENDEZ-VOUS EST RETIREE)

--|#################################################################################################
--|		PROCEDURE GO			(0)
procedure GO ( CODE, GLOBS :ADDRESS ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_GO ( CODE, GLOBS :ADDRESS );
  pragma INTERFACE ( ADA, JMP_GO ); for JMP_GO use at JMP_TBL( 0 );

begin JMP_GO ( CODE, GLOBS ); end GO;
pragma INLINE( GO );
--|#################################################################################################
--|		FUNCTION DECLARE_TSK			(1)
function DECLARE_TSK ( GLOBS :ADDRESS ) return TSK is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_DECLARE_TSK ( GLOBS :ADDRESS ) return TSK;
  pragma INTERFACE ( ADA, JMP_DECLARE_TSK ); for JMP_DECLARE_TSK use at JMP_TBL( 1 );

begin return JMP_DECLARE_TSK ( GLOBS ); end DECLARE_TSK;
pragma INLINE( DECLARE_TSK );
--|#################################################################################################
--|		PROCEDURE DISPOSE_TSK			(2)
procedure DISPOSE_TSK ( T :in out TSK ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_DISPOSE_TSK ( T :in out TSK );
  pragma INTERFACE ( ADA, JMP_DISPOSE_TSK ); for JMP_DISPOSE_TSK use at JMP_TBL( 2 );

begin JMP_DISPOSE_TSK ( T ); end DISPOSE_TSK;
pragma INLINE( DISPOSE_TSK );
--|#################################################################################################
--|		FUNCTION CUR_TSK			(3)
function CUR_TSK return TSK is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_CUR_TSK return TSK;
  pragma INTERFACE ( ADA, JMP_CUR_TSK ); for JMP_CUR_TSK use at JMP_TBL( 3 );

begin return JMP_CUR_TSK; end CUR_TSK;
pragma INLINE( CUR_TSK );
--|#################################################################################################
--|		PROCEDURE SET_CUR_TSK			(4)
procedure SET_CUR_TSK ( T :TSK ) is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  procedure JMP_SET_CUR_TSK ( T :TSK );
  pragma INTERFACE ( ADA, JMP_SET_CUR_TSK ); for JMP_SET_CUR_TSK use at JMP_TBL( 4 );

begin JMP_SET_CUR_TSK ( T ); end SET_CUR_TSK;
pragma INLINE( SET_CUR_TSK );
--|#################################################################################################
--|		FUNCTION GADR			(5)
function GADR ( T :TSK ) return ADDRESS is

  JMP_TBL	: NOYAU_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_NOYAU );

  function JMP_GADR ( T :TSK ) return ADDRESS;
  pragma INTERFACE ( ADA, JMP_GADR ); for JMP_GADR use at JMP_TBL( 5 );

begin return JMP_GADR ( T ); end GADR;
pragma INLINE( GADR );





--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
end NOYAU;