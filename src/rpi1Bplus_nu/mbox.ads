-- =====================================================================================================================

		package			MBOX			is

-- =====================================================================================================================
  type ULONG		is range 0..2**32-1;	for ULONG'SIZE  use 32;

  type REF_CANAL	is ( POWER, FRAMEBUFFER, VUART, VCHIQ, LEDS, BTNS, TOUCH, COUNT, PROPRIETES );
								for  REF_CANAL use (0,1,2,3,4,5,6,7,8);

  type MSG_CONTENTS	is array( ULONG range <>) of ULONG;

  procedure CALL	( CANAL :REF_CANAL; MSG_ADR :SYSTEM.ADDRESS );

-- ---------------------------------------------------------------------------------------------------------------------
end MBOX;
