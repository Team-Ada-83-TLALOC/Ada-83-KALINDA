--        ESSAI_MENUS               BANC DE MENUS (LOT 6P), SANS BUREAU : LE PROGRAMME PRINCIPAL
--
--        LANCE PAR scripts/essai_menus.sh. LE BANC EST DANS src/essais/banc_menus.adb.

with ASM_CODE, BANC_MENUS;

          procedure		ESSAI_MENUS     is
begin
  ASM_CODE.ALIT;
  BANC_MENUS.GO;
end	ESSAI_MENUS;
