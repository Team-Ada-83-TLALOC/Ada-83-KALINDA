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
