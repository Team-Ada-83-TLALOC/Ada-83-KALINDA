with UNCHECKED_CONVERSION, SYSTEM;
use SYSTEM;
-- ---------------------------------------------------------------------------------------------------------------------

		package body		MBOX			is

-- ---------------------------------------------------------------------------------------------------------------------

  type CARTE_REGISTRES_MBOX	is record
	READ, STATUS, WRITE	:ULONG;
	end record;

	for CARTE_REGISTRES_MBOX	use record at mod 4;
	READ	at 16#00# range 0..31;
	STATUS	at 16#18# range 0..31;
	WRITE	at 16#20# range 0..31;
	end record;

  MAILBOX	:CARTE_REGISTRES_MBOX;	for MAILBOX use at TO_ADDRESS( 16#2000_B880# );

-- =====================================================================================================================

		procedure		CALL			( CANAL	:REF_CANAL;
							  MSG_ADR	:SYSTEM.ADDRESS )
  is
    ADR		:constant ULONG	:= TO_ULONG( MSG_ADR );
    NUM_CANAL	:constant ULONG	:= ULONG( REF_CANAL'POS( CANAL ) );
  begin

    while (MAILBOX.STATUS / 2**31) mod 2 = 1 loop null; end loop;						--| MAILBOX FULL : ATTENDRE LA DISPONIBILITE
    MAILBOX.WRITE := (ADR - ADR mod 16) + NUM_CANAL;							--| ECRIRE NUMERO DE CANAL AJOUTE
READ_GPU:
    loop
      while (MAILBOX.STATUS / 2**30) mod 2 = 1 loop null; end loop;						--| MAILBOX EMPTY : ATTENTE DONNEE

      declare
        R		:constant ULONG	:= MAILBOX.READ;							--| LIRE
      begin
        exit when R mod 16 = NUM_CANAL;									--| NUMERO DE CANAL CORRESPONDANT
      end;
    end loop READ_GPU;
  end CALL;
-- ---------------------------------------------------------------------------------------------------------------------
end MBOX;

