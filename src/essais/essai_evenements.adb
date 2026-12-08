--        ESSAI_EVENEMENTS              BANC DE EVENTS (LOT 6M), SANS BUREAU : LE PROGRAMME PRINCIPAL
--
--        LANCE PAR scripts/essai_evenements.sh. LE BANC EST DANS src/essais/banc_evenements.adb.

with ASM_CODE, BANC_EVENEMENTS;

          procedure		ESSAI_EVENEMENTS	is
begin
  ASM_CODE.ALIT;
  BANC_EVENEMENTS.GO;
end	ESSAI_EVENEMENTS;
