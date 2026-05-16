with SYSTEM, TYPES, KALINDA;
use  SYSTEM, TYPES, KALINDA;
--======================================================================================================================

		package			FLOPPY_DRVR			is

--======================================================================================================================

  use DEVICES;
   
  CMD_FORMAT			: constant	:= 16#4D#;					--| COMMANDE FORMATTAGE
   
  type STATUS_BLOC			is record
				  POSITION	: LONG;
				end record;
   
  FLOPPY_A			: DEVICES.PERIPHERAL;						--| LECTEUR FLOPPY
   
  procedure FLOPPY_OPEN		( PIL :DRIVER );
  procedure FLOPPY_CLOSE		( PIL :DRIVER );
  procedure FLOPPY_STATUS		( P :PERIPHERAL; STAT :ADDRESS);
  procedure FLOPPY_CONTROL		( P :PERIPHERAL; CMD :LONG; PARAM :ADDRESS );
  procedure FLOPPY_READ		( P :PERIPHERAL; DATA :ADDRESS; POS, COUNT :POSITIVE );			--| ATTENTION : POS EST EN BLOCS ET COUNT EST EN OCTETS
  procedure FLOPPY_WRITE		( P :PERIPHERAL; DATA :ADDRESS; POS, COUNT :POSITIVE );
       
  NON_BLOC_SIZE			: constant EXCEPTION_CODE	:= 21 * 16#01_00# + 1;			--| SI OPERATION LECTURE/ECRITURE SUR FRACTIONS DE BLOC
       
--======================================================================================================================
end FLOPPY_DRVR;
