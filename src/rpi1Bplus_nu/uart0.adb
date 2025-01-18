with UNCHECKED_CONVERSION, SYSTEM;
use SYSTEM;
-- ---------------------------------------------------------------------------------------------------------------------

		package body		UART0			is

-- ---------------------------------------------------------------------------------------------------------------------

  type CARTE_REGISTRES	is record
			DR				:CHARACTER;
			RSRECR,	FR,	ILPR		:UBYTE;
			IBRD,	FBRD			:ULONG;
			LCRH,	CR			:ULONG;
			IFLS				:UBYTE;
			IMSC				:ULONG;
			RIS,	MIS			:UBYTE;
			ICR				:ULONG;
			DMACR,	ITCR,
			ITIP,	ITOP,	TDR		:UBYTE;
			end record;

			for CARTE_REGISTRES use record at mod 4;
			DR   at 16#00#  range 0..7;		RSRECR at 16#04#  range 0..7;
			FR   at 16#18#  range 0..7;		ILPR   at 16#20#  range 0..7;
			IBRD at 16#24#  range 0..31;		FBRD   at 16#28#  range 0..31;
			LCRH at 16#2C#  range 0..31;		CR     at 16#30#  range 0..31;
			IFLS at 16#34#  range 0..7;		IMSC   at 16#38#  range 0..31;
			RIS  at 16#3C#  range 0..7;		MIS    at 16#40#  range 0..7;
			ICR  at 16#44#  range 0..31;		DMACR  at 16#48#  range 0..7;
			ITCR at 16#80#  range 0..7;		ITIP   at 16#84#  range 0..7;
			ITOP at 16#88#  range 0..7;		TDR    at 16#8C#  range 0..7;
			end record;

    function  TO_ADDRESS	is new UNCHECKED_CONVERSION ( ULONG, SYSTEM.ADDRESS );

    UART0		:CARTE_REGISTRES;			for UART0'ADDRESS use TO_ADDRESS( 16#2020_1000# );

-- =====================================================================================================================

			procedure		PUT		( C :CHARACTER )
  is
  begin
    while ((UART0.FR / 2**5) mod 2) = 1 loop null; end loop;						--| TX FIFO FULL : ATTENTE
    UART0.DR := C;
  end PUT;
-- =====================================================================================================================

			procedure		PUT		( S :STRING )
  is
  begin
    for I in S'range loop
      PUT ( S( I ) );
    end loop;
  end PUT;
-- =====================================================================================================================

			function		GET		return CHARACTER
  is
  begin
    while ((UART0.FR / 2**4) mod 2) = 1 loop null; end loop;						--| RX FIFO VIDE : ATTENTE
    return UART0.DR;
  end GET;
-- =====================================================================================================================

			procedure		HEXPUT		( U :ULONG )
  is
  begin
    PUT( 'x' );
    for I in reverse 0..7 loop
      declare
        TRANCHE	:ULONG	:= (U / 2**(I*4)) mod 16;
        C	:CHARACTER;
      begin
        if TRANCHE < 10 then C := CHARACTER'VAL ( TRANCHE + CHARACTER'POS('0') );
        else C := CHARACTER'VAL ( TRANCHE - 10 + CHARACTER'POS('A') );
        end if;
        PUT ( C );
      end;
    end loop;
    PUT( ASCII.CR ); PUT( ASCII.LF );
  end HEXPUT;
-- ---------------------------------------------------------------------------------------------------------------------
end UART0;

