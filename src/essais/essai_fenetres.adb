--        ESSAI_FENETRES                BANC DE WINDOWS (LOT 6N), SANS BUREAU : LE PROGRAMME PRINCIPAL
--
--        LANCE PAR scripts/essai_fenetres.sh. LE BANC EST DANS src/essais/banc_fenetres.adb.

with ASM_CODE, BANC_FENETRES;

          procedure		ESSAI_FENETRES	is
begin
  ASM_CODE.ALIT;
  BANC_FENETRES.GO;
end	ESSAI_FENETRES;
