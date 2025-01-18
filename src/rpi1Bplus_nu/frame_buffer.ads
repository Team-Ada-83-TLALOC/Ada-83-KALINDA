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

