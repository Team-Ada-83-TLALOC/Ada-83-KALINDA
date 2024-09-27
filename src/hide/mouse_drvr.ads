with SYSTEM, KALINDA;
use  KALINDA;
--============================================================================================================

		package			MOUSE_DRVR		is

--============================================================================================================
  use DEVICES;

  MOUSE_PERIPHERAL		: PERIPHERAL;							--| LE PILOTE DE SOURIS INITIALISE CELA POUR DRAW.GET_MOUSE

  procedure MOUSE_OPEN	( PIL :DRIVER );
  procedure MOUSE_CLOSE	( PIL :DRIVER );
  procedure MOUSE_STATUS	( P :PERIPHERAL; PARAM :SYSTEM.ADDRESS );

--|-----------------------------------------------------------------------------------------------------------
end MOUSE_DRVR;
