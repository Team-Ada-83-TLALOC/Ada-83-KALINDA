with SYSTEM, KALINDA;
use  KALINDA;
--============================================================================================================

		package			KEYBOARD_DRVR			is

--============================================================================================================

  use DEVICES;
   
  procedure KEYBOARD_OPEN	( PIL :DRIVER );
  procedure KEYBOARD_CLOSE	( PIL :DRIVER );
  procedure KEYBOARD_STATUS	( P :PERIPHERAL; PARAM :SYSTEM.ADDRESS );
   
--============================================================================================================
end KEYBOARD_DRVR;
