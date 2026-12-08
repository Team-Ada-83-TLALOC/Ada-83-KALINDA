with TYPES, MEMORY, KALINDA, IO_EXCEPTIONS, UNCHECKED_CONVERSION;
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
  FONT_T			  : constant RES_TYPE	  := ( 'F', 'O', 'N', 'T' );				--| LOT 6L
  function  EN_POIGNEE	  is new UNCHECKED_CONVERSION( FONTS.FONT_HDL, MEMORY.HDL );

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
    elsif C = "POLI" then										--| LOT 6L : UN FICHIER DE POLICES OU EST
      begin											--| GENEVA 10 (COPIE DE GENEVA 9 DE LA ROM) ;
        OPEN_RES_FILE( F, NOM, D.F_FOLDER );								--| ELLE DOIT ETRE CHOISIE POUR (3, 10), PUIS
      exception											--| EST VERROUILLEE. SINON LE FICHIER
        when IO_EXCEPTIONS.NAME_ERROR =>								--| POLI_RATE EST CREE
          CREATE_RES_FILE( NOM, D.F_FOLDER );
          OPEN_RES_FILE( F, NOM, D.F_FOLDER );
      end;
      USE_RES_FILE( F );
      if GET_RESOURCE( FONT_T, 3 * 128 + 10 ) = null then
        declare
          R		  : constant MEMORY.HDL	  := GET_RESOURCE( FONT_T, 3 * 128 + 9 );
          N		  : constant NATURAL	  := NATURAL( GET_HANDLE_SIZE( R ) );
          H		  : constant MEMORY.HDL	  := NEW_HANDLE( LONG( N ) * 8 );
        begin
          declare
            A		  : UBYTE_ARRAY( 1 .. N );	  for A use at R.all;
            B		  : UBYTE_ARRAY( 1 .. N );	  for B use at H.all;
          begin
            B := A;
          end;
          ADD_RESOURCE( H, FONT_T, 3 * 128 + 10, "" );
        end;
      end if;
      declare
        P			  : MEMORY.HDL;
        ID		  : SHORT;
        T			  : RES_TYPE;
        S			  : STRING( 1 .. 1 );
      begin
        P := EN_POIGNEE( FONTS.FM_SWAP_FONT( ( FAMILY => 3, SIZE => 10, FACE => ( others => FALSE ), NEED_BITS => TRUE,
                                               DEVICE => 0, NUMER => ( 1, 1 ), DENOM => ( 1, 1 ) ) ).all.FNT_HDL );
        GET_RES_INFO( P, ID, T, S );
        if ID /= 3 * 128 + 10 or else HOME_RES_FILE( P ) /= F then
          CREATE( ":POLI_RATE", DOSSIER );
        end if;
        FONTS.SET_FONT_LOCK( TRUE );
      exception
        when others => CREATE( ":POLI_RATE", DOSSIER );
      end;
    elsif C = "MASQ" then										--| LOT 6M : SON MASQUE SANS LE CLAVIER
      SET_EVENT_MASK( EVERY_EVENT - KEY_DOWN - KEY_UP - AUTO_KEY );
    elsif C = "CACH" then										--| LOT 6N : DEUX FENETRES CACHEES (L'UNE
      FENETRE := WINDOWS.NEW_WINDOW( ( ( 100, 100 ), ( 200, 300 ) ), "Cachee", FALSE );				--| CREEE CACHEE, L'AUTRE CACHEE APRES)
      FENETRE := WINDOWS.NEW_WINDOW( ( ( 120, 120 ), ( 220, 320 ) ), "Visible" );
      WINDOWS.HIDE_WINDOW( FENETRE );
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
