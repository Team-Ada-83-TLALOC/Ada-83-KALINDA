--        ESSAI_CONTROLES               BANC DE CONTROLS (LOT 6O), SANS BUREAU : LE PROGRAMME PRINCIPAL
--
--        LANCE PAR scripts/essai_controles.sh. LE BANC EST DANS src/essais/banc_controles.adb.

with ASM_CODE, BANC_CONTROLES;

          procedure		ESSAI_CONTROLES	is
begin
  ASM_CODE.ALIT;
  BANC_CONTROLES.GO;
end	ESSAI_CONTROLES;
