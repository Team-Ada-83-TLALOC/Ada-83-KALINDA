--        ESSAI_DIALOGUES           BANC DE DIALOGUES (LOT 6Q), SANS BUREAU : LE PROGRAMME PRINCIPAL
--
--        LANCE PAR scripts/essai_dialogues.sh. LE BANC EST DANS src/essais/banc_dialogues.adb.

with ASM_CODE, BANC_DIALOGUES;

          procedure		ESSAI_DIALOGUES	is
begin
  ASM_CODE.ALIT;
  BANC_DIALOGUES.GO;
end	ESSAI_DIALOGUES;
