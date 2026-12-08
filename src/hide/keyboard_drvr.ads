with SYSTEM, KALINDA;
use  KALINDA;
--============================================================================================================

		package			KEYBOARD_DRVR			is

--============================================================================================================

  use DEVICES;
   
  procedure KEYBOARD_OPEN	( PIL :DRIVER );
  procedure KEYBOARD_CLOSE	( PIL :DRIVER );
  procedure KEYBOARD_STATUS ( P :PERIPHERAL; PARAM :SYSTEM.ADDRESS );						--| PARAM : L'ADRESSE D'UN EVENTS.KEY_MAP

  KEYBOARD_PERIPHERAL	  : PERIPHERAL		  := NO_PERIPHERAL;					--| LOT 6M : LE PILOTE L'INITIALISE A
												--| L'OUVERTURE, POUR EVENTS.GET_KEYS
  function  KEYBOARD_MODIFIERS  return EVENTS.MODIFIERS;							--| LOT 6M : L'ETAT DES TOUCHES DE
												--| MODIFICATION (ACTIVATION FAUX) ; POST_EVENT
												--| LE MET DANS CHAQUE EVENEMENT
   
--============================================================================================================
end KEYBOARD_DRVR;
