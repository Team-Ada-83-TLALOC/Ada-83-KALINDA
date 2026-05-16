with UNCHECKED_CONVERSION, SYSTEM;
use SYSTEM;
-- =====================================================================================================================

	procedure	KERNEL is

-- =====================================================================================================================

  type UBYTE		is range 0..2**8-1;		for UBYTE'SIZE  use 8;
  type USHORT		is range 0..2**16-1;	for USHORT'SIZE use 16;
  type ULONG		is range 0..2**32-1;	for ULONG'SIZE  use 32;
  function  TO_ADDRESS	is new UNCHECKED_CONVERSION ( ULONG, SYSTEM.ADDRESS );
  function  TO_ULONG	is new UNCHECKED_CONVERSION ( SYSTEM.ADDRESS, ULONG );

  GPSET			:ULONG;			for GPSET'ADDRESS use  TO_ADDRESS( 16#2020_0020# );
  GPCLR			:ULONG;			for GPCLR'ADDRESS use  TO_ADDRESS( 16#2020_002C# );
  T			:ULONG;

-- =====================================================================================================================

		package			UART0			is

-- =====================================================================================================================

  procedure PUT		( C :CHARACTER );
  procedure PUT		( S :STRING );
  function  GET					return CHARACTER;
  procedure HEXPUT		( U :ULONG );

-- ---------------------------------------------------------------------------------------------------------------------
end UART0;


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





-- =====================================================================================================================

		package			MBOX			is

-- =====================================================================================================================

  type REF_CANAL	is ( POWER, FRAMEBUFFER, VUART, VCHIQ, LEDS, BTNS, TOUCH, COUNT, PROPRIETES );
								for  REF_CANAL use (0,1,2,3,4,5,6,7,8);

  type MSG_CONTENTS	is array( ULONG range <>) of ULONG;

  procedure CALL	( CANAL :REF_CANAL; MSG_ADR :SYSTEM.ADDRESS );

-- ---------------------------------------------------------------------------------------------------------------------
end MBOX;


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





generic
  SCREEN_WIDTH	:USHORT	:= 1280;
  SCREEN_HEIGHT	:USHORT	:= 1024;
-- =====================================================================================================================

		package			FRAME_BUFFER		is

-- =====================================================================================================================

  COULEUR_EN_COURS		:ULONG	:= 0;								--| COULEUR RGB 32 BITS POSEE PAR PIX_COLOR

  procedure MOVETO		( X, Y :USHORT );								--| SE POSITIONNER SUR UN PIXEL
  procedure PIX_NOIR;										--| COLORER LE PIXEL EN NOIR ET PASSAGE AU SUIVANT
  procedure PIX_BLANC;										--| COLORER LE PIXEL EN BLANC ET PASSAGE AU SUIVANT
  procedure PIX_COLOR;										--| COLORER LE PIXEL AVEC LA COULEUR EN COURS ET PASSAGE AU SUIVANT
  procedure INC_Y;											--| DESCENDRE A LA LIGNE SUIVANTE PARTANT DU X DE MOVETO PRECEDENT

  procedure CLOSE;											--| EN FIN D'USAGE RANGER TOUT

-- ---------------------------------------------------------------------------------------------------------------------



pragma page;	private
-- ---------------------------------------------------------------------------------------------------------------------

  pragma INLINE( MOVETO );										--| CE SONT DE TRES PETITES ROUTINES
  pragma INLINE( PIX_NOIR );										--| QUI DOIVENT ALLER VITE
  pragma INLINE( PIX_BLANC );
  pragma INLINE( PIX_COLOR );
  pragma INLINE( INC_Y );

-- ---------------------------------------------------------------------------------------------------------------------
end FRAME_BUFFER;


-- ---------------------------------------------------------------------------------------------------------------------

		package body		FRAME_BUFFER		is

-- ---------------------------------------------------------------------------------------------------------------------

  BUFFER_START, BUFFER_END,
  LINE_START,   PIX_ADR		:ULONG;
  PIX_SIZ,      ROWBYTES		:ULONG;

  function TO_ADR is new UNCHECKED_CONVERSION ( ULONG, SYSTEM.ADDRESS );

-- =====================================================================================================================

		procedure		MOVETO		( X, Y :USHORT )
  is
  begin
    LINE_START := BUFFER_START + ULONG(Y) * ROWBYTES + ULONG(X)*PIX_SIZ;
    PIX_ADR := LINE_START;				--|
  end MOVETO;
-- =====================================================================================================================

		procedure		PIX_NOIR
  is
  begin
    if PIX_ADR < BUFFER_END then									--| VERIFIER DANS L'ECRAN
      declare
        PIXEL	: LONG_INTEGER;									--| LE PIXEL A NOIRCIR
		for PIXEL'ADDRESS use TO_ADR(PIX_ADR);							--| EST A L'ADRESSE DU POINTEUR
      begin
        PIXEL := 0;											--| AFFECTER NOIR
      end;
      PIX_ADR := PIX_ADR + PIX_SIZ;									--| PUIS DEPLACER LE POINTEUR D'UN PIXEL
    end if;
  end PIX_NOIR;
-- =====================================================================================================================

		procedure		PIX_BLANC
  is
  begin
    if PIX_ADR < BUFFER_END then									--| VERIFIER DANS L'ECRAN
      declare
        PIXEL	: ULONG;										--| LE PIXEL A NOIRCIR
		for PIXEL'ADDRESS use TO_ADR(PIX_ADR);							--| EST A L'ADRESSE DU POINTEUR
      begin
        PIXEL := 16#00FFFFFF#;									--| AFFECTER BLANC
      end;
      PIX_ADR := PIX_ADR + PIX_SIZ;									--| PUIS DEPLACER LE POINTEUR D'UN PIXEL
    end if;
  end PIX_BLANC;
-- =====================================================================================================================

		procedure		PIX_COLOR
  is
  begin
    if PIX_ADR < BUFFER_END then									--| VERIFIER DANS L'ECRAN
      declare
        PIXEL	: ULONG;										--| LE PIXEL A NOIRCIR
		for PIXEL'ADDRESS use TO_ADR(PIX_ADR);							--| EST A L'ADRESSE DU POINTEUR
      begin
        PIXEL := COULEUR_EN_COURS;									--| AFFECTER LA COULEUR
      end;
      PIX_ADR := PIX_ADR + PIX_SIZ;									--| PUIS DEPLACER LE POINTEUR D'UN PIXEL
    end if;
  end PIX_COLOR;
-- =====================================================================================================================

		procedure		INC_Y
  is
    DESTINATION	:constant ULONG	:= LINE_START + ROWBYTES;						--| AJOUTER UNE RANGEE AU DEBUT DE LIGNE DU MOVETO PRECEDENT
  begin
    PIX_ADR := DESTINATION;
    LINE_START := PIX_ADR;										--| METTRE A JOUR POUR LA PROCHAINE DESCENTE
  end INC_Y;
-- =====================================================================================================================

		procedure		CLOSE
  is
  begin
    null;
  end CLOSE;
-- ---------------------------------------------------------------------------------------------------------------------

begin
  declare
    SW		:constant ULONG		:= ULONG( SCREEN_WIDTH );
    SH		:constant ULONG		:= ULONG( SCREEN_HEIGHT );
    MSG		:MBOX.MSG_CONTENTS( 1..39 );		for MSG'ALIGNMENT use 16;

  begin
    MSG(1..39)	:= (39 *4,									--| MSG BYTE SIZE
		0,										--| REQUEST START MARK
		16#48003#, 8, 0,   SW, SH,								--| SET WIDTH/HEIGHT
		16#48009#, 8, 0,    0,  0,								--| SET OFFSETS
		16#48004#, 8, 0,   SW, SH,								--| SET VIRT WIDTH/HEIGHT
		16#48005#, 4, 0,   32,								--| SET DEPTH
		16#48006#, 4, 0,    1,								--| SET RGB ORDER
		16#40001#, 8, 0, 1024,  0,								--| DOIT IMPERATIVEMENT ETRE DANS LE GROUPE SET : GET FRAME BUFFER ALIGNED
		16#40008#, 4, 0,    0,								--| GET PITCH
		16#40005#, 4, 0,    0,								--| GET DEPTH
		0										--| END MARK
		);
    MBOX.CALL( CANAL => MBOX.PROPRIETES, MSG_ADR => MSG'ADDRESS );
    BUFFER_START := MSG( 29 );
    BUFFER_END   := BUFFER_START + MSG( 30 );
    PIX_ADR      := BUFFER_START;
    ROWBYTES     := MSG( 34 ) ;
    PIX_SIZ      := MSG( 38 ) / 8;

  end;
-- ---------------------------------------------------------------------------------------------------------------------
end FRAME_BUFFER;





begin

  declare
    use UART0;
    MESSAGE	:constant STRING	:= "BONJOUR";
  begin
    PUT ( MESSAGE );
    PUT( ASCII.CR ); PUT( ASCII.LF );
  end;


TEST_SCREEN:
  declare
    package THE_SCREEN is new FRAME_BUFFER ( 640, 480 );
  begin
    THE_SCREEN.COULEUR_EN_COURS := 16#000000FF#;								--| BLEU

			--| CADRE BLEU
    THE_SCREEN.MOVETO( 200, 200 );
    for H in 1..50 loop
      for I in 1..50 loop
        THE_SCREEN.PIX_COLOR;
      end loop;
      THE_SCREEN.INC_Y;
    end loop;
			--| CADRE NOIR
    THE_SCREEN.MOVETO( 210, 210 );
    for H in 1..30 loop
      for I in 1..30 loop
        THE_SCREEN.PIX_NOIR;
      end loop;
      THE_SCREEN.INC_Y;
    end loop;
			--| CARRE BLANC
    THE_SCREEN.MOVETO( 220, 220 );
    for H in 1..10 loop
      for I in 1..10 loop
        THE_SCREEN.PIX_BLANC;
      end loop;
      THE_SCREEN.INC_Y;
    end loop;
  end TEST_SCREEN;

			--| BOUCLE LED CLIGNOTANTE INDEFINIE
  loop
    GPSET := 2**15;
    T:=16#100000#; loop T:=T-1; exit when T=0; end loop;
    GPCLR := 2**15;
    T:=16#100000#; loop T:=T-1; exit when T=0; end loop;
  end loop;

end KERNEL;
