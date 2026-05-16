--	1	2	3	4	5	6	7	8	9	10	11	12

with ASM_CODE, TYPES, FINDER_CODE;
use  TYPES;


				procedure		SYSTEME
is
begin

  ASM_CODE.ALIT;

  FINDER_CODE.GO;

  loop
    ASM_CODE.PROC_WAIT;
  end loop;

end				SYSTEME;

--	1	2	3	4	5	6	7	8	9	10	11	12
