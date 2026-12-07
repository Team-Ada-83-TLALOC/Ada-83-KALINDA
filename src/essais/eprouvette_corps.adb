with TYPES, MEMORY, KALINDA, IO_EXCEPTIONS;
use  TYPES, KALINDA;

          package body	EPROUVETTE_CORPS	is

  use FILES, RESOURCES, SEGMENT_LOADER, EVENTS, MEMORY;

  type CENT		  is array ( 1 .. 100 ) of UBYTE;
  procedure ECRIT		  is new FILES.OUTPUT( CENT );
  type SOIXANTE_QUATRE	  is array ( 1 .. 64 ) of UBYTE;
  package	  BLOCS		  is new MEMORY.HANDLES( SOIXANTE_QUATRE );

  LAISSES			  : array ( 1 .. 16 ) of FILE_TYPE;						--| LES FICHIERS LAISSES OUVERTS
  NL			  : NATURAL		  := 0;
  GARDEES			  : array ( 1 .. 16 ) of MEMORY.HDL;
  NG			  : NATURAL		  := 0;
  FENETRE			  : WINDOWS.WINDOW;
  ATTEND			  : BOOLEAN		  := FALSE;
  HERITE			  : BOOLEAN		  := FALSE;
  FIN			  : CHARACTER		  := ' ';
  DOSSIER			  : FOLDER		  := NO_FOLDER;
  A_MOI			  : exception;
  ZERO			  : constant OS_TYPE	  := ( others => ASCII.NUL );
  EPRV			  : constant RES_TYPE	  := ( 'E', 'P', 'R', 'V' );

  function  NOMBRE		  ( S :STRING ) return NATURAL is
    N			  : NATURAL		  := 0;
  begin
    for I in S'RANGE loop
      if S( I ) in '0' .. '9' then N := N * 10 + CHARACTER'POS( S( I ) ) - CHARACTER'POS( '0' ); end if;
    end loop;
    return N;
  end NOMBRE;

  procedure EXECUTE		  ( D :APP_FILE ) is
    C			  : STRING( 1 .. 4 );
    NOM			  : constant STRING		  := D.F_NAME.S( 1 .. NATURAL( D.F_NAME.LEN ) );
    EV			  : EVENT_RECORD;
    F			  : FILE_TYPE;
  begin
    for I in 1 .. 4 loop C( I ) := D.F_TYPE( I ); end loop;
    DOSSIER := D.F_FOLDER;
    if HERITE then
      HERITE := FALSE;
      CREATE( ":HERITE", DOSSIER );
    end if;
    if C = "OUVR" then
      begin
        OPEN( F, INOUT_FILE, ":" & NOM, "", D.F_FOLDER );
      exception
        when IO_EXCEPTIONS.NAME_ERROR =>
          CREATE( ":" & NOM, D.F_FOLDER );
          OPEN( F, INOUT_FILE, ":" & NOM, "", D.F_FOLDER );
      end;
      SET_INDEX( F, SIZE( F ) );
      ECRIT( F, ( others => 88 ) );
      if NL < LAISSES'LAST then NL := NL + 1; LAISSES( NL ) := F; end if;
    elsif C = "RESS" then
      begin
        OPEN_RES_FILE( F, NOM, D.F_FOLDER );
      exception
        when IO_EXCEPTIONS.NAME_ERROR =>
          CREATE_RES_FILE( NOM, D.F_FOLDER );
          OPEN_RES_FILE( F, NOM, D.F_FOLDER );
      end;
      USE_RES_FILE( F );										--| DEJA OUVERT, IL N'EST PAS REDEVENU LE FICHIER COURANT
      declare
        B			  : constant BLOCS.HDL	  := BLOCS.NEW_HANDLE;
      begin
        B.all.all.O := ( others => 77 );
        ADD_RESOURCE( BLOCS.TO_HDL( B ), EPRV, UNIQUE_ID( EPRV ), "eprouvette" );
      end;
    elsif C = "FENE" then
      FENETRE := WINDOWS.NEW_WINDOW( ( ( 100, 100 ), ( 200, 300 ) ), "Eprouvette" );
    elsif C = "ALLO" then
      if NG < GARDEES'LAST then
        NG := NG + 1;
        GARDEES( NG ) := NEW_HANDLE( LONG( NOMBRE( NOM ) ) * 1024 * 8 );
      end if;
    elsif C = "TOUR" then
      for I in 1 .. NOMBRE( NOM ) loop
        GET_NEXT_EVENT( EVERY_EVENT, EV );
      end loop;
    elsif C = "ATTE" then
      ATTEND := TRUE;
    elsif C = "FINI" then
      FIN := NOM( NOM'FIRST );
    end if;
  end EXECUTE;

  procedure TRAITE_DOCUMENTS is
    M			  : APP_MESSAGE;
    N			  : NATURAL;
    D			  : APP_FILE;
  begin
    COUNT_APP_FILES( M, N );
    for I in 1 .. N loop
      GET_APP_FILES( I, D );
      if D.F_TYPE /= ZERO then
        CLR_APP_FILES( I );
        EXECUTE( D );
      end if;
    end loop;
  end TRAITE_DOCUMENTS;

  procedure JOUE is
    EV			  : EVENT_RECORD;
  begin
    HERITE := WINDOWS."/="( WINDOWS.FRONT_WINDOW, WINDOWS.NO_WINDOW );					--| LA FENETRE D'UN AUTRE, RESTEE A SA FIN
    TRAITE_DOCUMENTS;
    while ATTEND and FIN = ' ' loop
      GET_NEXT_EVENT( EVERY_EVENT, EV );
      TRAITE_DOCUMENTS;
    end loop;
    case FIN is
      when 'X' =>
        EXIT_TO_SHELL;
      when 'A' =>
        begin
          EXIT_TO_SHELL;
        exception
          when others => null;									--| L'EXCEPTION DE EXIT_TO_SHELL EST AVALEE
        end;
        for I in 1 .. 40 loop										--| LE PROGRAMME DOIT ETRE ARRETE ICI
          GET_NEXT_EVENT( EVERY_EVENT, EV );
        end loop;
        CREATE( ":RATE", DOSSIER );									--| IL A CONTINUE
      when 'C' =>
        raise CONSTRAINT_ERROR;
      when 'S' =>
        raise STORAGE_ERROR;
      when 'E' =>
        raise A_MOI;
      when others =>
        null;
    end case;
  end JOUE;

end	EPROUVETTE_CORPS;
