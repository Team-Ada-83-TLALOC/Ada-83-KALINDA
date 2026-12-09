--        ESSAI_OUTILS              BANC DE TOOL_UTILS (LOT 6R), SANS BUREAU : LE PROGRAMME PRINCIPAL
--
--        LANCE PAR scripts/essai_outils.sh. LE BANC EST DANS src/essais/banc_outils.adb.

with ASM_CODE, BANC_OUTILS;

          procedure		ESSAI_OUTILS	is
begin
  ASM_CODE.ALIT;
  BANC_OUTILS.GO;
end	ESSAI_OUTILS;
