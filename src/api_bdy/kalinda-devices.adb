--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
----------------------------------------------------------------------------------------------------
with  UNCHECKED_CONVERSION, IO_EXCEPTIONS;
--|-------------------------------------------------------------------------------------------------
--|		OS_BOX.DEVICES
--|-------------------------------------------------------------------------------------------------
separate ( KALINDA )
package body DEVICES is
--|-------------------------------------------------------------------------------------------------

  subtype DEVICES_TOC	is DISPATCH.TOC ( 0..16 );					--|  MODELE DE LA TABLE DES SAUTS POUR L UNITE DEVICES

--|-------------------------------------------------------------------------------------------------
--|		CORPS D APPEL DES ROUTINES
--|  (TOUTE APPLICATION UTILISANT L INTERFACE DEVICES.ADS VA AUX ROUTINES PAR LA TABLE DE SAUT)
--|-------------------------------------------------------------------------------------------------

  use DISPATCH;


--|	PARCOURS DES PILOTES (ILS SONT CHAINES. UN PILOTE PEUT GERER PLUSIEURS PERIPHERIQUES)

--|#################################################################################################
--|		FUNCTION FIRST_DRIVER		(0)
function FIRST_DRIVER return DRIVER is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  function JMP_FIRST_DRIVER return DRIVER;
  pragma INTERFACE ( ADA, JMP_FIRST_DRIVER ); for JMP_FIRST_DRIVER use at JMP_TBL( 0 );

begin return JMP_FIRST_DRIVER; end FIRST_DRIVER;
pragma INLINE( FIRST_DRIVER );
--|#################################################################################################
--|		FUNCTION NEXT_DRIVER		(1)
function NEXT_DRIVER ( OF_DRIVER: DRIVER) return DRIVER is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  function JMP_NEXT_DRIVER ( OF_DRIVER: DRIVER) return DRIVER;
  pragma INTERFACE ( ADA, JMP_NEXT_DRIVER ); for JMP_NEXT_DRIVER use at JMP_TBL( 1 );

begin return JMP_NEXT_DRIVER ( OF_DRIVER ); end NEXT_DRIVER;
pragma INLINE( NEXT_DRIVER );
--|#################################################################################################

--|	OUVERTURE/FERMETURE DES PILOTES

--|#################################################################################################
--|		PROCEDURE OPEN_DRIVER		(2)
procedure OPEN_DRIVER ( THE_DRIVER :out DRIVER; ID :SHORT ) is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  procedure JMP_OPEN_DRIVER ( THE_DRIVER :out DRIVER; ID :SHORT );
  pragma INTERFACE ( ADA, JMP_OPEN_DRIVER ); for JMP_OPEN_DRIVER use at JMP_TBL( 2 );

begin JMP_OPEN_DRIVER ( THE_DRIVER, ID ); end OPEN_DRIVER;
pragma INLINE( OPEN_DRIVER );
--|#################################################################################################
--|		PROCEDURE CLOSE_DRIVER		(3)
procedure CLOSE_DRIVER ( THE_DRIVER :in out DRIVER) is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  procedure JMP_CLOSE_DRIVER ( THE_DRIVER :in out DRIVER);
  pragma INTERFACE ( ADA, JMP_CLOSE_DRIVER ); for JMP_CLOSE_DRIVER use at JMP_TBL( 3 );

begin JMP_CLOSE_DRIVER ( THE_DRIVER ); end CLOSE_DRIVER;
pragma INLINE( CLOSE_DRIVER );
--|#################################################################################################

--|	CONTROLE/ETAT SUR LES PILOTES

--|#################################################################################################
--|		PROCEDURE CONTROL_DRIVER		(4)
procedure CONTROL_DRIVER ( P :PERIPHERAL; CMD :LONG; PARAM :ADDRESS ) is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  procedure JMP_CONTROL_DRIVER ( P :PERIPHERAL; CMD :LONG; PARAM :ADDRESS );
  pragma INTERFACE ( ADA, JMP_CONTROL_DRIVER ); for JMP_CONTROL_DRIVER use at JMP_TBL( 4 );

begin JMP_CONTROL_DRIVER ( P, CMD, PARAM ); end CONTROL_DRIVER;
pragma INLINE( CONTROL_DRIVER );
--|#################################################################################################
--|		PROCEDURE STATUS_DRIVER		(5)
procedure STATUS_DRIVER ( P :PERIPHERAL; STAT :ADDRESS ) is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  procedure JMP_STATUS_DRIVER ( P :PERIPHERAL; STAT :ADDRESS );
  pragma INTERFACE ( ADA, JMP_STATUS_DRIVER ); for JMP_STATUS_DRIVER use at JMP_TBL( 5 );

begin JMP_STATUS_DRIVER ( P, STAT ); end STATUS_DRIVER;
pragma INLINE( STATUS_DRIVER );
--|#################################################################################################
--|		FUNCTION GET_FLAGS			(6)
function GET_FLAGS ( OF_DRIVER :DRIVER ) return DRVR_FLAGS is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  function JMP_GET_FLAGS ( OF_DRIVER :DRIVER ) return DRVR_FLAGS;
  pragma INTERFACE ( ADA, JMP_GET_FLAGS ); for JMP_GET_FLAGS use at JMP_TBL( 6 );

begin return JMP_GET_FLAGS ( OF_DRIVER ); end GET_FLAGS;
pragma INLINE( GET_FLAGS );
--|#################################################################################################
--|		PROCEDURE SET_FLAGS			(7)
procedure SET_FLAGS ( OF_DRIVER :DRIVER; FLAGS :DRVR_FLAGS ) is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  procedure JMP_SET_FLAGS ( OF_DRIVER :DRIVER; FLAGS :DRVR_FLAGS );
  pragma INTERFACE ( ADA, JMP_SET_FLAGS ); for JMP_SET_FLAGS use at JMP_TBL( 7 );

begin JMP_SET_FLAGS ( OF_DRIVER, FLAGS ); end SET_FLAGS;
pragma INLINE( SET_FLAGS );


--|	PARCOURS DES PERIPHERIQUES

--|#################################################################################################
--|		FUNCTION NEW_PERIPHERAL		(8)
function NEW_PERIPHERAL ( FOR_DRIVER :DRIVER ) return PERIPHERAL is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  function JMP_NEW_PERIPHERAL ( FOR_DRIVER :DRIVER ) return PERIPHERAL;
  pragma INTERFACE ( ADA, JMP_NEW_PERIPHERAL ); for JMP_NEW_PERIPHERAL use at JMP_TBL( 8 );

begin return JMP_NEW_PERIPHERAL ( FOR_DRIVER ); end NEW_PERIPHERAL;
pragma INLINE( NEW_PERIPHERAL );

--|		FUNCTION FIRST_PERIPHERAL		(9)
function FIRST_PERIPHERAL ( OF_DRIVER :DRIVER ) return PERIPHERAL is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  function JMP_FIRST_PERIPHERAL ( OF_DRIVER :DRIVER ) return PERIPHERAL;
  pragma INTERFACE ( ADA, JMP_FIRST_PERIPHERAL ); for JMP_FIRST_PERIPHERAL use at JMP_TBL( 9 );

begin return JMP_FIRST_PERIPHERAL ( OF_DRIVER ); end FIRST_PERIPHERAL;
pragma INLINE( FIRST_PERIPHERAL );
--|#################################################################################################
--|		FUNCTION NEXT_PERIPHERAL		(10)
function NEXT_PERIPHERAL ( TO :PERIPHERAL ) return PERIPHERAL is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  function JMP_NEXT_PERIPHERAL ( TO :PERIPHERAL ) return PERIPHERAL;
  pragma INTERFACE ( ADA, JMP_NEXT_PERIPHERAL ); for JMP_NEXT_PERIPHERAL use at JMP_TBL( 10 );

begin return JMP_NEXT_PERIPHERAL ( TO ); end NEXT_PERIPHERAL;
pragma INLINE( NEXT_PERIPHERAL );
--|#################################################################################################
--|		PROCEDURE SET_NAME			(11)
procedure SET_NAME ( P :PERIPHERAL; NAME :STRING ) is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  procedure JMP_SET_NAME ( P :PERIPHERAL; NAME :STRING);
  pragma INTERFACE ( ADA, JMP_SET_NAME ); for JMP_SET_NAME use at JMP_TBL( 11 );

begin JMP_SET_NAME ( P, NAME ); end SET_NAME;
pragma INLINE( SET_NAME );
--|#################################################################################################
--|		PROCEDURE GET_NAME			(12)
procedure GET_NAME ( P :PERIPHERAL; NAME :in out STRING; LEN :out NATURAL ) is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  procedure JMP_GET_NAME ( P :PERIPHERAL; NAME :in out STRING; LEN :out NATURAL );
  pragma INTERFACE ( ADA, JMP_GET_NAME ); for JMP_GET_NAME use at JMP_TBL( 12 );

begin JMP_GET_NAME ( P, NAME, LEN ); end GET_NAME;
pragma INLINE( GET_NAME );
--|#################################################################################################
--|		FUNCTION GET_SPECIFICS		(13)
function GET_SPECIFICS ( OF_PERIPHERAL :PERIPHERAL ) return ADDRESS is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  function JMP_GET_SPECIFICS ( OF_PERIPHERAL :PERIPHERAL ) return ADDRESS;
  pragma INTERFACE ( ADA, JMP_GET_SPECIFICS ); for JMP_GET_SPECIFICS use at JMP_TBL( 13 );

begin return JMP_GET_SPECIFICS ( OF_PERIPHERAL ); end GET_SPECIFICS;
pragma INLINE( GET_SPECIFICS );
--|#################################################################################################
--|		PROCEDURE SET_SPECIFICS		(14)
procedure SET_SPECIFICS ( OF_PERIPHERAL :PERIPHERAL; SPECIFICS :ADDRESS ) is

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  procedure JMP_SET_SPECIFICS ( OF_PERIPHERAL :PERIPHERAL; SPECIFICS :ADDRESS );
  pragma INTERFACE ( ADA, JMP_SET_SPECIFICS ); for JMP_SET_SPECIFICS use at JMP_TBL( 14 );

begin JMP_SET_SPECIFICS ( OF_PERIPHERAL, SPECIFICS ); end SET_SPECIFICS;
pragma INLINE( SET_SPECIFICS );

--|###########################################################################################################

	function		GET_DRVR_CODE	( OF_PERIPHERAL :PERIPHERAL ) return DRVRS.HDL is		--| (15)

--____________________________________________________________________________________________________________

  JMP_TBL	: DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  function JMP_GET_DRVR_CODE ( OF_PERIPHERAL :PERIPHERAL ) return DRVRS.HDL;
  pragma INTERFACE ( ADA, JMP_GET_DRVR_CODE ); for JMP_GET_DRVR_CODE use at JMP_TBL( 15 );

begin return JMP_GET_DRVR_CODE ( OF_PERIPHERAL ); end GET_DRVR_CODE;
pragma INLINE( GET_DRVR_CODE );
--|#################################################################################################
--|                 PROCEDURE OPEN_ALL_DRIVERS              (16)        LOT 6S
procedure OPEN_ALL_DRIVERS is

  JMP_TBL : DEVICES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DEVICES );

  procedure JMP_OPEN_ALL_DRIVERS;
  pragma INTERFACE ( ADA, JMP_OPEN_ALL_DRIVERS ); for JMP_OPEN_ALL_DRIVERS use at JMP_TBL( 16 );

begin JMP_OPEN_ALL_DRIVERS; end OPEN_ALL_DRIVERS;
pragma INLINE( OPEN_ALL_DRIVERS );
--____________________________________________________________________________________________________________

--|#################################################################################################
    
--|	LECTURE/ECRITURE AUX PERIPHERIQUES
   
--|#################################################################################################
--|	PROCEDURE INPUT				
function INPUT ( P :PERIPHERAL; POS :POSITIVE ) return BLOC is						--| LOT 6S : POS EST UN NUMERO DE BLOC DU PERIPHERIQUE, A PARTIR DE 1 (CE
  B	  : BLOC;											--| QU'ATTEND LE PILOTE ; LE COMMENTAIRE DISAIT "EN OCTETS"), LA TAILLE
  CODE	  : constant DRVRS.HDL	:= GET_DRVR_CODE( P );						--| PASSEE AU PILOTE EST CELLE DE BLOC, EN OCTETS. SANS PILOTE OUVERT
  TAILLE	  : constant NATURAL	:= ( B'SIZE + STORAGE_UNIT - 1 ) / STORAGE_UNIT;				--| (PERIPHERIQUE NUL OU RENDU, PILOTE FERME) OU SANS ROUTINE DE LECTURE :
begin												--| IO_EXCEPTIONS.DEVICE_ERROR (C'ETAIT UN APPEL A L'ADRESSE NULLE). UNE
  if DRVRS."="( CODE, null ) or else CODE.all.all.E.DO_READ = NULL_ADDRESS then					--| EXCEPTION DU PILOTE SORT TELLE QUELLE
    raise IO_EXCEPTIONS.DEVICE_ERROR;
  end if;
  if TAILLE > 0 then
    declare
      procedure READ_DRVR ( P :PERIPHERAL; DATA :ADDRESS; POS, COUNT :POSITIVE );
      pragma INTERFACE ( ADA, READ_DRVR );
      for READ_DRVR use at CODE.all.all.E.DO_READ;
    begin
      READ_DRVR ( P, B'ADDRESS, POS, TAILLE );
    end;
  end if;
  return B;
end;
--|#################################################################################################
--|       PROCEDURE OUTPUT
procedure OUTPUT ( P :PERIPHERAL; POS :POSITIVE; B :BLOC ) is						--| LOT 6S : COMME INPUT, AVEC LA ROUTINE D'ECRITURE
  CODE	  : constant DRVRS.HDL	:= GET_DRVR_CODE( P );
  TAILLE	  : constant NATURAL	:= ( B'SIZE + STORAGE_UNIT - 1 ) / STORAGE_UNIT;
begin
  if DRVRS."="( CODE, null ) or else CODE.all.all.E.DO_WRITE = NULL_ADDRESS then
    raise IO_EXCEPTIONS.DEVICE_ERROR;
  end if;
  if TAILLE > 0 then
    declare
      procedure WRITE_DRVR ( P :PERIPHERAL; DATA :ADDRESS; POS, COUNT :POSITIVE );
      pragma INTERFACE ( ADA, WRITE_DRVR );
      for WRITE_DRVR use at CODE.all.all.E.DO_WRITE;
    begin
      WRITE_DRVR ( P, B'ADDRESS, POS, TAILLE );
    end;
  end if;
end;
--|#################################################################################################





--|-------------------------------------------------------------------------------------------------
--|	IMPL
--|-------------------------------------------------------------------------------------------------
package IMPL is

--|-------------------------------------------------------------------------------------------------
end IMPL;

package body IMPL is separate;				--| CONTIENT LES ROUTINES APPELEES PAR LE DISPATCH (OU RIEN EN VERSION INTERFACE APPLICATION

--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
end DEVICES;

