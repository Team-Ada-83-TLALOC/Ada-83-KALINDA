--	Vincent MORIN	Universite de Bretagne Occidentale	janvier 2025	Licence CC BY-SA 4.0
--	1	2	3	4	5	6	7	8	9	10	11	12

with ASM_CODE, TYPES, IDE_CODE;
use  TYPES;


				procedure		IDE
is
begin

  ASM_CODE.ALIT;

  IDE_CODE.GO;

  loop
    ASM_CODE.PROC_WAIT;
  end loop;

end	IDE;
	---

--	1	2	3	4	5	6	7	8	9	10	11	12
