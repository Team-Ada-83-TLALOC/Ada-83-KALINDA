--        ESSAI_PILOTES             BANC DE DEVICES (LOT 6S), SANS BUREAU : LE PROGRAMME PRINCIPAL
--
--        LANCE PAR scripts/essai_pilotes.sh. LE BANC EST DANS src/essais/banc_pilotes.adb.

with ASM_CODE, BANC_PILOTES;

          procedure		ESSAI_PILOTES	is
begin
  ASM_CODE.ALIT;
  BANC_PILOTES.GO;
end	ESSAI_PILOTES;
