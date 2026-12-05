--        ESSAI_MEMORY_RGP              CORPS

          package body	ESSAI_MEMORY_RGP	is

  function  GAGNE_DE_LA_PLACE	  ( NEED :MEMORY.SBYTES ) return MEMORY.SBYTES is
    use type MEMORY.HDL;
    T			  : MEMORY.SBYTES;
  begin
    APPELS := APPELS + 1;
    if COUSSIN = null or else COUSSIN = MEMORY.GZ_SAVE_HND then
      return 0;
    end if;
    T := MEMORY.GET_HANDLE_SIZE( COUSSIN );
    MEMORY.DISPOS_HANDLE( COUSSIN );									--| UNE PROCEDURE DE GAIN DE PLACE NE FAIT QUE LIBERER
    return T;
  end GAGNE_DE_LA_PLACE;

end	ESSAI_MEMORY_RGP;
