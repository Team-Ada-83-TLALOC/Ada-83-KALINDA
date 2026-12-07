--        ESSAI_CHARGEUR                BANC DE SEGMENT_LOADER (LOT 6K), SANS BUREAU : LE PROGRAMME PRINCIPAL
--
--        LANCE PAR scripts/essai_chargeur.sh. LE BANC EST DANS src/essais/banc_chargeur.adb.

with ASM_CODE, BANC_CHARGEUR;

          procedure		ESSAI_CHARGEUR	is
begin
  ASM_CODE.ALIT;
  BANC_CHARGEUR.GO;
end	ESSAI_CHARGEUR;
