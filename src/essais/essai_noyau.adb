--        ESSAI_NOYAU               BANC DE NOYAU (LOT 6T), SANS BUREAU : LE PROGRAMME PRINCIPAL
--
--        LANCE PAR scripts/essai_noyau.sh. LE BANC EST DANS src/essais/banc_noyau.adb.

with ASM_CODE, BANC_NOYAU;

          procedure		ESSAI_NOYAU	is
begin
  ASM_CODE.ALIT;
  BANC_NOYAU.GO;
end	ESSAI_NOYAU;
