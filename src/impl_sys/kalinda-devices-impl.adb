
with UNCHECKED_CONVERSION;

separate( KALINDA.DEVICES )
--============================================================================================================

		package body		IMPL		is

--============================================================================================================
  use SYSTEM, TYPES, MEMORY;

--|	PARCOURS DES PILOTES (ILS SONT CHAINES. UN PILOTE PEUT GERER PLUSIEURS PERIPHERIQUES)

  function  FIRST_DRIVER							return DRIVER;	--| (0)
  function  NEXT_DRIVER		( OF_DRIVER: DRIVER)			return DRIVER;	--| (1)

--|	OUVERTURE/FERMETURE DES PILOTES

  procedure OPEN_DRIVER		( THE_DRIVER :out DRIVER; ID :SHORT );				--| (2)
  procedure CLOSE_DRIVER		( THE_DRIVER :in out DRIVER);					--| (3)

--|	CONTROLE/ETAT SUR LES PILOTES

  procedure CONTROL_DRIVER		( P :PERIPHERAL; CMD :LONG; PARAM :ADDRESS );			--| (4)
  procedure STATUS_DRIVER		( P :PERIPHERAL; STAT :ADDRESS );				--| (5)
  function  GET_FLAGS		( OF_DRIVER :DRIVER )			return DRVR_FLAGS;	--| (6)
  procedure SET_FLAGS		( OF_DRIVER :DRIVER; FLAGS :DRVR_FLAGS );			--| (7)

--|	PARCOURS DES PERIPHERIQUES

  function  NEW_PERIPHERAL		( FOR_DRIVER :DRIVER )			return PERIPHERAL;	--| (8)
  function  FIRST_PERIPHERAL		( OF_DRIVER :DRIVER )			return PERIPHERAL;	--| (9)
  function  NEXT_PERIPHERAL		( TO :PERIPHERAL )				return PERIPHERAL;	--| (10)
  procedure SET_NAME		( P :PERIPHERAL; NAME :STRING );				--| (11)
  procedure GET_NAME		( P :PERIPHERAL; NAME :in out STRING; LEN :out NATURAL );		--| (12)

  function  GET_SPECIFICS		( OF_PERIPHERAL :PERIPHERAL )			return ADDRESS;	--| (13)
  procedure SET_SPECIFICS		( OF_PERIPHERAL :PERIPHERAL; SPECIFICS :ADDRESS );		--| (14)


--|	PROCEDURE INTERNE

  function  GET_DRVR_CODE		( OF_PERIPHERAL :PERIPHERAL ) 		return DRVRS.HDL;	--| (15)


  DEVICES_TOC		:constant DISPATCH.TOC ( 0..15 ) := (					--| TABLE DE SAUT
		 0 => FIRST_DRIVER'ADDRESS,		 1 => NEXT_DRIVER'ADDRESS,
		 2 => OPEN_DRIVER'ADDRESS,		 3 => CLOSE_DRIVER'ADDRESS,
		 4 => CONTROL_DRIVER'ADDRESS,		 5 => STATUS_DRIVER'ADDRESS,
		 6 => GET_FLAGS'ADDRESS,		 7 => SET_FLAGS'ADDRESS,
		 8 => NEW_PERIPHERAL'ADDRESS,		 9 => FIRST_PERIPHERAL'ADDRESS,
		10 => NEXT_PERIPHERAL'ADDRESS,	11 => SET_NAME'ADDRESS,
		12 => GET_NAME'ADDRESS,		13 => GET_SPECIFICS'ADDRESS,
		14 => SET_SPECIFICS'ADDRESS,		15 => GET_DRVR_CODE'ADDRESS
		);

  DRV			: DRVR_TABLE;
  PER			: PERIPH_TABLE;
   
  PERIPH_LIST		: PERIPHERAL	:= NO_PERIPHERAL;
  FREE_PERIPH		: PERIPHERAL	:= PER'LAST;
  DRIVER_LIST		: DRIVER		:= NO_DRIVER;
  FREE_DRIVER		: DRIVER		:= DRV'LAST;

   
  --|	PARCOURS DES PILOTES

					------------
	function				FIRST_DRIVER		return DRIVER is
begin
  return DRIVER_LIST;

end	FIRST_DRIVER;
	----------------------------------------------------------------------------------------------------


					-----------
	function				NEXT_DRIVER		( OF_DRIVER: DRIVER)
								return DRIVER is
begin
  return DRV( OF_DRIVER ).NEXT;
end	NEXT_DRIVER;
	----------------------------------------------------------------------------------------------------   
   
   
--|	OUVERTURE/FERMETURE DES PILOTES

--|#################################################################################################
--|	PROCEDURE OPEN_DRIVER
procedure OPEN_DRIVER ( THE_DRIVER :out DRIVER; ID :SHORT ) is
begin
  declare
    D	: DRIVER	:= DRIVER_LIST;
  begin
    while D /= NO_DRIVER and then DRV(D).RES_ID /= ID loop					--| TANT QU'ON NE LE TROUVE PAS
      D := DRV(D).NEXT;								--| REGARDER S'IL N'EST PAS PLUS LOIN
    end loop;
    if D /= NO_DRIVER then								--| DEJA OUVERT
      THE_DRIVER := D; return;							--| RENDRE CELUI TROUVE
    end if;
  end;

  if FREE_DRIVER = 0 then								--| PLUS DE PLACE
null;
--    RAISE TOO_MANY_DRIVERS;
  else
    declare
      DRVR_ID	: DRIVER;
      H_CODE	: MEMORY.HDL	:= RESOURCES.GET_RESOURCE ( ('D','R','V','R'), ID );	--| AMENER LA POIGNEE DU PILOTE
      function TO_DRVR_HDL is new UNCHECKED_CONVERSION ( MEMORY.HDL, DRVRS.HDL );
      DRVR_CODE	: DRVRS.HDL	:= TO_DRVR_HDL ( H_CODE );				--| LA CONVERTIR
    begin
      DRVR_ID := FREE_DRIVER;								--| PRENDRE LE PREMIER LIBRE
      FREE_DRIVER := DRV(DRVR_ID).NEXT;							--| MISE A JOUR DE LA FREE LIST
      THE_DRIVER := DRVR_ID;								--| VALEUR RENDUE
      HLOCK ( H_CODE );								--| VERROUILLER LA POIGNEE DE PILOTE (ACCES PAR ADRESSE AUX ROUTINES ! )
      DRV(DRVR_ID) := (	RES_ID	=> ID,
		NEXT		=> DRIVER_LIST,					--| PREFIXER A LA LISTE DES PILOTES
		CODE		=> DRVR_CODE,	
		EST		=> ( CHARGE => TRUE, OPEN..ACTIF => FALSE),		--| SEULEMENT CHARGE (LE DO_OPEN DU PILOTE DIRA SI C'EST EFFECTIVEMENT UVERT)
		CAN		=> DRVR_CODE.all.all.E.CAN,				--| RECOPIER LES PROPRIETES DU DRIVER
		PERIPHERALS	=> NO_PERIPHERAL
		);
      DRIVER_LIST := DRVR_ID;								--| MISE A JOUR DE LA LISTE DES PILOTES
      declare
        procedure OPEN_DRVR ( DRVR :DRIVER );
        pragma INTERFACE ( ADA, OPEN_DRVR );
        for OPEN_DRVR use at DRV(DRVR_ID).CODE.all.all.E.DO_OPEN;
      begin
        OPEN_DRVR ( DRVR_ID );							--| LANCER LA PROCEDURE D'OUVERTURE DU PILOTE
      end;
    end;
  end if;
end;
--|#################################################################################################
--|	PROCEDURE CLOSE_DRIVER
procedure CLOSE_DRIVER ( THE_DRIVER :in out DRIVER) is
  P	: DRIVER	:= NO_DRIVER;
  D	: DRIVER	:= DRIVER_LIST;
begin
   
  while D /= THE_DRIVER and D /= NO_DRIVER loop
    P := D;
    D := DRV(D).NEXT;
  end loop;

  if D = NO_DRIVER then
    null;
--    RAISE NO_SUCH_DRIVER;
  end if;

  declare
    procedure CLOSE_DRVR ( DRVR :DRIVER );
    pragma INTERFACE ( ADA, CLOSE_DRVR );
    for CLOSE_DRVR use at DRV(THE_DRIVER).CODE.all.all.E.DO_CLOSE;
  begin
    CLOSE_DRVR ( THE_DRIVER );
  end;
  declare
    HCODE	:MEMORY.HDL	:= DRVRS.TO_HDL( DRV(THE_DRIVER).CODE );
  begin
    HUNLOCK( HCODE );
    RESOURCES.RELEASE_RESOURCE( HCODE );
  end;

  if P = NO_DRIVER then
    DRIVER_LIST := DRV(THE_DRIVER).NEXT;
    DRV(THE_DRIVER).NEXT := FREE_DRIVER;
  else
    DRV(P).NEXT := DRV(THE_DRIVER).NEXT;
  end if;
   
  declare
    PERIPH	:PERIPHERAL	:= DRV(THE_DRIVER).PERIPHERALS;
    TMP	:PERIPHERAL;
  begin
    while PERIPH /= NO_PERIPHERAL loop
      TMP := PERIPH;
      PERIPH := PER(TMP).NEXT;
      PER(TMP).NEXT := FREE_PERIPH;
      FREE_PERIPH := TMP;
    end loop;
  end;
   
  FREE_DRIVER := THE_DRIVER;
  THE_DRIVER := NO_DRIVER;
end;
--|#################################################################################################
 
   
--|	CONTROLE/ETAT SUR LES PILOTES
 
--|#################################################################################################
--|	PROCEDURE CONTROL_DRIVER
procedure CONTROL_DRIVER ( P :PERIPHERAL; CMD :LONG; PARAM :ADDRESS ) is
  DRVR	: DRIVER	:= PER(P).CONTROLLER;
begin
  if not DRV(DRVR).EST(OPEN) then
    null;
    --    RAISE NOT_OPEN;
  end if;

  declare
    procedure CONTROL_DRVR ( P :PERIPHERAL; CMD :LONG; PARAM :ADDRESS );
    pragma INTERFACE ( ADA, CONTROL_DRVR );
    for CONTROL_DRVR use at DRV(DRVR).CODE.all.all.E.DO_CONTROL;
  begin
    CONTROL_DRVR ( P, CMD, PARAM );
  end;
end;
--|#################################################################################################
--|	PROCEDURE STATUS_DRIVER
procedure STATUS_DRIVER ( P :PERIPHERAL; STAT :ADDRESS ) is
  DRVR	:DRIVER	:= PER(P).CONTROLLER;
begin
  if not DRV(DRVR).EST(OPEN) then
  null;
  --  RAISE NOT_OPEN;
  end if;

  declare
    procedure STATUS_DRVR ( P :PERIPHERAL; STAT :ADDRESS );
    pragma INTERFACE ( ADA, STATUS_DRVR );
    for STATUS_DRVR use at DRV(DRVR).CODE.all.all.E.DO_STATUS;
  begin
    STATUS_DRVR ( P, STAT );
  end;
end;
--|#################################################################################################
--|	FUNCTION GET_FLAGS				
function GET_FLAGS ( OF_DRIVER :DRIVER ) return DRVR_FLAGS is
begin
  return DRV(OF_DRIVER).EST;
end;
--|#################################################################################################
--|	PROCEDURE SET_FLAGS				
procedure SET_FLAGS ( OF_DRIVER :DRIVER; FLAGS :DRVR_FLAGS ) is
begin
  DRV(OF_DRIVER).EST := FLAGS;
end;
--|#################################################################################################
   
   
--|	PARCOURS DES PERIPHERIQUES

--|#################################################################################################
--|	FUNCTION NEW_PERIPHERAL				
function NEW_PERIPHERAL ( FOR_DRIVER :DRIVER ) return PERIPHERAL is
begin
  if FREE_PERIPH = NO_PERIPHERAL then
  null;
  --  RAISE TOO_MANY_PERIPHERALS;
  end if;
   
  declare
    PER_ID	:PERIPHERAL	:= FREE_PERIPH;
  begin
    FREE_PERIPH := PER(PER_ID).NEXT;				--| MISE A JOUR DE LA FREE LIST
    PER(PER_ID).CONTROLLER := FOR_DRIVER;
    PER(PER_ID).NEXT := DRV(FOR_DRIVER).PERIPHERALS;
    DRV(FOR_DRIVER).PERIPHERALS := PER_ID;
    return PER_ID;
  end;
end;
--|#################################################################################################
--|	FUNCTION FIRST_PERIPHERAL				
function FIRST_PERIPHERAL ( OF_DRIVER :DRIVER ) return PERIPHERAL is
begin
  return PERIPH_LIST;
end;
--|#################################################################################################
--|	FUNCTION NEXT_PERIPHERAL				
 function NEXT_PERIPHERAL ( TO : PERIPHERAL ) return PERIPHERAL is
begin
  return PER(TO).NEXT;
end;
--|#################################################################################################
--|	PROCEDURE SET_NAME				
procedure SET_NAME ( P : PERIPHERAL; NAME :STRING ) is
  L	:NATURAL	:= NAME'LENGTH;
begin
  if L > 31 then
    L := 31;
  end if;
  PER(P).NAME.LEN := UBYTE(L);
  PER(P).NAME.S(1..L) := NAME( NAME'FIRST .. NAME'FIRST+L-1 );
end;
--|#################################################################################################
--|	PROCEDURE GET_NAME
procedure GET_NAME ( P : PERIPHERAL; NAME :in out STRING; LEN :out NATURAL ) is
  L	:NATURAL	:= NATURAL ( PER(P).NAME.LEN );
begin
  if L > NAME'LENGTH then L := NAME'LENGTH; end if;
  NAME ( NAME'FIRST..NAME'FIRST + L-1 ) := PER(P).NAME.S ( 1..L );
  LEN := L;
end;
--|#################################################################################################
--|	FUNCTION GET_SPECIFICS				
function GET_SPECIFICS ( OF_PERIPHERAL :PERIPHERAL ) return ADDRESS is
begin
  return PER(OF_PERIPHERAL).SPECIFICS;
end;
--|#################################################################################################
--|	PROCEDURE SET_SPECIFICS				
procedure SET_SPECIFICS ( OF_PERIPHERAL :PERIPHERAL; SPECIFICS :ADDRESS ) is
begin
  PER(OF_PERIPHERAL).SPECIFICS := SPECIFICS;
end;
--|#################################################################################################


--|###########################################################################################################

	function		GET_DRVR_CODE	( OF_PERIPHERAL :PERIPHERAL ) return DRVRS.HDL is		--| (15)

--____________________________________________________________________________________________________________
begin return  DRV( PER( OF_PERIPHERAL ).CONTROLLER ).CODE; end GET_DRVR_CODE;
--____________________________________________________________________________________________________________

   
begin

  for D in DRIVER_IDX'FIRST..DRIVER_IDX'LAST loop
    DRV(D).NEXT := D-1;
  end loop;

  for P in PERIPHERAL_IDX'FIRST..PERIPHERAL_IDX'LAST loop
    PER(P).NEXT := P-1;
  end loop;

  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_DEVICES ) := DEVICES_TOC'ADDRESS;		--| PORTER L'ADRESSE DE TOC DEVICES DANS LA TABLE DES TOCS DU SYSTEME

--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
end IMPL;

