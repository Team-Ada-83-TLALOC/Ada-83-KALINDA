--        ESSAI_POLICES                 BANC DE FONTS (LOT 6L), SANS BUREAU
--
--        LANCE PAR scripts/essai_polices.sh, UNE GRAINE PAR EXECUTION, SUR UNE COPIE NEUVE DU VOLUME FA. L'ENTREE STANDARD
--        DONNE "I FA" ; LE FICHIER ESSAI_POLICES.PARAM DU REPERTOIRE COURANT DONNE LA GRAINE ET LE NOMBRE D'OPERATIONS DE LA
--        SCENE AU HASARD.
--
--        LES REGLES ATTENDUES SONT CELLES DU LOT 6L :
--          - LES NOMS : CHICAGO (0), GENEVA (1, LA POLICE D'APPLICATION, ET 3), NEW YORK (2), MONACO (4), TIMES (5),
--            COURIER (6) ; UNE FAMILLE D'UN FICHIER DE RESSOURCES A POUR NOM CELUI DE SA RESSOURCE 'FONT' DE TAILLE 0
--            (ID = FAMILLE * 128), QUI PASSE AVANT LA TABLE. GET_FONT_NAME REMPLIT LE TAMPON, COMPLETE A BLANC OU COUPE ;
--            GET_F_NUM COMPARE SANS LA CASSE NI LES BLANCS DE FIN, ET REND -1 POUR UN NOM INCONNU ;
--          - LE CHOIX D'UNE POLICE (FM_SWAP_FONT) : LA FAMILLE 1 EST LA 3, UNE TAILLE NULLE OU NEGATIVE EST 12 ; LA TAILLE
--            EXACTE SI ELLE EST VISIBLE (GET_RESOURCE, DEPUIS LE FICHIER COURANT), SINON LA PLUS PROCHE DE LA FAMILLE (LA
--            PLUS PETITE A DISTANCE EGALE), SINON GENEVA DE LA TAILLE LA PLUS PROCHE, SINON CHICAGO 12 ; UNE POLICE MAL
--            FORMEE N'EST JAMAIS PRISE ; LA POLICE RENDUE EST CHARGEE ; REAL_FONT DIT SI LA TAILLE EXACTE EST VISIBLE ;
--          - LE STYLE : GRAS 1, ITALIQUE 1, CONTOUR 1, OMBRE 2, ETENDU +1, CONDENSE -1 ; EXTRA EN EST LA SOMME (LOT 6F) ;
--          - L'ENCRE D'UN CARACTERE DESSINE SEUL TIENT ENTRE LA PLUME MOINS UN ET LA PLUME PLUS SON AVANCE ;
--          - SET_FONT_LOCK REND LA POLICE D'UN FICHIER NON PURGEABLE, OU PURGEABLE SI SA RESSOURCE L'EST.
--
--        SORTIE : "SCENE N TITRE", DES LIGNES "  ECHEC ..." (LES DIX PREMIERES PAR SCENE), "  N ECHEC(S)" PAR SCENE EN
--        ECHEC, PUIS "BILAN N ECHEC(S)".

with TEXT_IO, IO_EXCEPTIONS, SYSTEM, UNCHECKED_CONVERSION;
with ASM_CODE, TYPES, MEMORY, KALINDA, FLOPPY_DRVR;
use  TYPES, KALINDA;

          procedure		ESSAI_POLICES	is

  use FILES, RESOURCES, MEMORY, DRAW, FONTS;

  ECHECS, ECHECS_SCENE	  : NATURAL		  := 0;
  GRAINE, NB_OPS		  : INTEGER		  := 1;
  GERME			  : LONG			  := 1;
  VOL			  : VOLUME;
  RACINE			  : FOLDER;
  PORT			  : GRAF_PORT;

  subtype PLAN		  is BITS_PLANE( 0 .. 39, 0 .. 95 );						--| LE PLAN EN MEMOIRE OU LES CARACTERES SONT DESSINES
  MEM			  : PLAN;
  CADRE_MEM		  : constant RECT		  := ( ( H => 0, V => 0 ), ( H => 96, V => 40 ) );

  function  EN_POLICE	  is new UNCHECKED_CONVERSION( MEMORY.HDL, FONT_HDL );
  function  EN_POIGNEE	  is new UNCHECKED_CONVERSION( FONT_HDL, MEMORY.HDL );

  FONT_T			  : constant RES_TYPE	  := ( 'F', 'O', 'N', 'T' );
  ROM_CHICAGO, ROM_GENEVA, ROM_MONACO : MEMORY.HDL;
  FERME			  : FILE_TYPE;								--| JAMAIS OUVERT : USE_RES_FILE( FERME ) CHOISIT LA ROM
  type PRESENCE		  is array ( SHORT range 0 .. 15, SHORT range 1 .. 30 ) of BOOLEAN;

  ROM_SEULE		  : PRESENCE		  := ( others => ( others => FALSE ) );


--______________________________________________________________________________________________________________________

  procedure ECHEC ( S :STRING ) is
  begin
    ECHECS := ECHECS + 1;
    ECHECS_SCENE := ECHECS_SCENE + 1;
    if ECHECS_SCENE <= 10 then
      TEXT_IO.PUT_LINE( "  ECHEC " & S );
    end if;
  end ECHEC;

  procedure VERIFIE ( B :BOOLEAN; S :STRING ) is
  begin
    if not B then ECHEC( S ); end if;
  end VERIFIE;

  function  IMG ( N :INTEGER ) return STRING is
    S			  : constant STRING		  := INTEGER'IMAGE( N );
  begin
    if N >= 0 then return S( S'FIRST + 1 .. S'LAST ); end if;
    return S;
  end IMG;

  function  HASARD ( N :POSITIVE ) return NATURAL is							--| 0 .. N - 1 (LEHMER)
  begin												--| SCHRAGE : 16807 * GERME DEBORDERAIT 32 BITS
    GERME := 16807 * ( GERME mod 127773 ) - 2836 * ( GERME / 127773 );
    if GERME <= 0 then GERME := GERME + 2147483647; end if;
    return NATURAL( GERME mod LONG( N ) );
  end HASARD;

  procedure SCENE ( N :POSITIVE; TITRE :STRING ) is
  begin
    if ECHECS_SCENE > 0 then TEXT_IO.PUT_LINE( "  " & IMG( ECHECS_SCENE ) & " ECHEC(S)" ); end if;
    ECHECS_SCENE := 0;
    TEXT_IO.PUT_LINE( "SCENE" & POSITIVE'IMAGE( N ) & " " & TITRE );
  end SCENE;

  function  SWAP ( F, S :SHORT; FACE :STYLE := ( others => FALSE ) ) return FM_OUTPUT is
  begin
    return FM_SWAP_FONT( ( FAMILY => F, SIZE => S, FACE => FACE, NEED_BITS => TRUE, DEVICE => 0,
                           NUMER => ( 1, 1 ), DENOM => ( 1, 1 ) ) ).all;
  end SWAP;

  function  ID_DE ( H :MEMORY.HDL ) return INTEGER is							--| L'ID D'UNE RESSOURCE, -9999 SI CE N'EN EST PAS UNE
    ID			  : SHORT;
    T			  : RES_TYPE;
    NOM			  : STRING( 1 .. 40 );
  begin
    GET_RES_INFO( H, ID, T, NOM );
    return INTEGER( ID );
  exception
    when others => return -9999;
  end ID_DE;

  function  CHARGEE ( H :MEMORY.HDL ) return BOOLEAN is
  begin
    return H /= null and then SYSTEM."/="( H.all, SYSTEM.NULL_ADDRESS );
  end CHARGEE;

  function  COPIE ( SOURCE :MEMORY.HDL; OCTETS :NATURAL := 0 ) return MEMORY.HDL is				--| UNE POIGNEE QUI PORTE LES OCTETS D'UNE POLICE (TOUS, OU
    N			  : NATURAL		  := NATURAL( GET_HANDLE_SIZE( SOURCE ) );		--| LES PREMIERS)
    H			  : MEMORY.HDL;
  begin
    if OCTETS > 0 and OCTETS < N then N := OCTETS; end if;
    H := NEW_HANDLE( LONG( N ) * 8 );
    declare
      A			  : UBYTE_ARRAY( 1 .. N );	  for A use at SOURCE.all;
      B			  : UBYTE_ARRAY( 1 .. N );	  for B use at H.all;
    begin
      B := A;
    end;
    return H;
  end COPIE;

  function  ROM ( F, S :SHORT ) return MEMORY.HDL is
  begin
    if S = 12 and F = 0 then return ROM_CHICAGO; end if;
    if S = 9 and F = 3 then return ROM_GENEVA; end if;
    if S = 9 and F = 4 then return ROM_MONACO; end if;
    return null;
  end ROM;

  procedure EFFACE is
  begin
    for V in MEM'RANGE( 1 ) loop
      for H in MEM'RANGE( 2 ) loop MEM( V, H ) := FALSE; end loop;
    end loop;
  end EFFACE;

  procedure ENCRE ( GAUCHE, DROITE :out INTEGER ) is							--| LES COLONNES EXTREMES DE L'ENCRE DU PLAN (1, 0 SI RIEN)
    G			  : INTEGER		  := 1;
    D			  : INTEGER		  := 0;
    VU			  : BOOLEAN		  := FALSE;
  begin
    for H in MEM'RANGE( 2 ) loop
      for V in MEM'RANGE( 1 ) loop
        if MEM( V, H ) then
          if not VU then G := INTEGER( H ); VU := TRUE; end if;
          D := INTEGER( H );
        end if;
      end loop;
    end loop;
    GAUCHE := G; DROITE := D;
  end ENCRE;

--______________________________________________________________________________________________________________________
--        LES NOMS

  procedure NOMS is
    procedure NOM ( N :SHORT; ATTENDU :STRING ) is
      COURT		  : STRING( 1 .. 3 );
      JUSTE		  : STRING( 1 .. ATTENDU'LENGTH + 1 );
      LONG_T		  : STRING( 5 .. 44 );
    begin
      begin
        GET_FONT_NAME( N, LONG_T );
        VERIFIE( LONG_T( 5 .. 4 + ATTENDU'LENGTH ) = ATTENDU and LONG_T( 5 + ATTENDU'LENGTH .. 44 ) = ( 5 + ATTENDU'LENGTH .. 44 => ' ' ),
                 "GET_FONT_NAME(" & IMG( INTEGER( N ) ) & ") REND """ & LONG_T & """ AU LIEU DE """ & ATTENDU & """" );
      exception
        when others => ECHEC( "GET_FONT_NAME(" & IMG( INTEGER( N ) ) & ") DANS UN TAMPON DE 40 : EXCEPTION" );
      end;
      begin
        GET_FONT_NAME( N, COURT );
        if ATTENDU'LENGTH >= 3 then
          VERIFIE( COURT = ATTENDU( ATTENDU'FIRST .. ATTENDU'FIRST + 2 ), "GET_FONT_NAME(" & IMG( INTEGER( N ) ) & ") DANS 3 : """ & COURT & """" );
        end if;
      exception
        when others => ECHEC( "GET_FONT_NAME(" & IMG( INTEGER( N ) ) & ") DANS UN TAMPON DE 3 : EXCEPTION" );
      end;
      begin
        GET_FONT_NAME( N, JUSTE );
      exception
        when others => ECHEC( "GET_FONT_NAME(" & IMG( INTEGER( N ) ) & ") DANS UN TAMPON DE" & INTEGER'IMAGE( JUSTE'LENGTH ) & " : EXCEPTION" );
      end;
    end NOM;

    procedure NUM ( S :STRING; ATTENDU :SHORT ) is
      N			  : SHORT;
    begin
      GET_F_NUM( S, N );
      VERIFIE( N = ATTENDU, "GET_F_NUM( """ & S & """ ) REND" & SHORT'IMAGE( N ) & " AU LIEU DE" & SHORT'IMAGE( ATTENDU ) );
    exception
      when others => ECHEC( "GET_F_NUM( """ & S & """ ) : EXCEPTION" );
    end NUM;
  begin
    SCENE( 1, "LES NOMS DES POLICES" );
    NOM( 0, "Chicago" ); NOM( 1, "Geneva" ); NOM( 2, "New York" ); NOM( 3, "Geneva" ); NOM( 4, "Monaco" );
    NOM( 5, "Times" ); NOM( 6, "Courier" ); NOM( 7, "" ); NOM( 200, "" ); NOM( -3, "" );
    NUM( "Chicago", 0 ); NUM( "geneva", 3 ); NUM( "GENEVA  ", 3 ); NUM( "New York", 2 ); NUM( "monaco", 4 );
    NUM( "Times", 5 ); NUM( "COURIER", 6 ); NUM( "Venice", -1 ); NUM( "", -1 ); NUM( "   ", -1 ); NUM( "NEWYORK", -1 );
  end NOMS;

--______________________________________________________________________________________________________________________
--        LE MODELE DU CHOIX : LES POLICES VISIBLES SONT DONNEES PAR UNE FONCTION (FAMILLE, TAILLE) -> PRESENTE

  procedure ATTENDU ( P :PRESENCE; FAMILLE, TAILLE :SHORT; F, S :out SHORT ) is
    FA			  : SHORT			  := FAMILLE;
    TA			  : SHORT			  := TAILLE;
    function  PRES ( A, B :SHORT ) return BOOLEAN is
    begin
      return A in P'RANGE( 1 ) and then B in P'RANGE( 2 ) and then P( A, B );
    end PRES;
    function  PROCHE ( A :SHORT; T :SHORT ) return SHORT is							--| LA TAILLE LA PLUS PROCHE DE LA FAMILLE A, 0 SI AUCUNE
    begin
      for D in SHORT range 0 .. 130 loop
        if PRES( A, T - D ) then return T - D; end if;
        if PRES( A, T + D ) then return T + D; end if;
      end loop;
      return 0;
    end PROCHE;
  begin
    if FA = 1 then FA := 3; end if;
    if TA <= 0 then TA := 12; end if;
    if PROCHE( FA, TA ) /= 0 then F := FA; S := PROCHE( FA, TA ); return; end if;
    if PROCHE( 3, TA ) /= 0 then F := 3; S := PROCHE( 3, TA ); return; end if;
    F := 0; S := 12;
  end ATTENDU;

--______________________________________________________________________________________________________________________

  procedure REELLES is
  begin
    SCENE( 2, "REAL_FONT : LA TAILLE EXACTE EXISTE-T-ELLE ?" );
    for F in SHORT range -1 .. 12 loop
      for S in SHORT range -1 .. 30 loop
        declare
          FA		  : SHORT			  := F;
          TA		  : SHORT			  := S;
          R		  : BOOLEAN;
        begin
          if FA = 1 then FA := 3; end if;
          if TA <= 0 then TA := 12; end if;
          R := REAL_FONT( F, S );
          VERIFIE( R = ( FA in ROM_SEULE'RANGE( 1 ) and then TA in ROM_SEULE'RANGE( 2 ) and then ROM_SEULE( FA, TA ) ),
                   "REAL_FONT(" & IMG( INTEGER( F ) ) & "," & IMG( INTEGER( S ) ) & ") = " & BOOLEAN'IMAGE( R ) );
        exception
          when others => ECHEC( "REAL_FONT(" & IMG( INTEGER( F ) ) & "," & IMG( INTEGER( S ) ) & ") : EXCEPTION" );
        end;
      end loop;
    end loop;
  end REELLES;

  procedure CHOIX_ROM is
    O			  : FM_OUTPUT;
    F, S			  : SHORT;
  begin
    SCENE( 3, "FM_SWAP_FONT : LA POLICE CHOISIE PARMI CELLES DE LA ROM" );
    for TOUR in 1 .. 2 loop										--| DEUX FOIS : LA SECONDE VIENT DU CACHE
      for FA in SHORT range -2 .. 14 loop
        for TA in SHORT range -2 .. 40 loop
          begin
            O := SWAP( FA, TA );
            ATTENDU( ROM_SEULE, FA, TA, F, S );
            VERIFIE( EN_POIGNEE( O.FNT_HDL ) = ROM( F, S ),
                     "FM_SWAP_FONT(" & IMG( INTEGER( FA ) ) & "," & IMG( INTEGER( TA ) ) & ") REND L'ID " & IMG( ID_DE( EN_POIGNEE( O.FNT_HDL ) ) )
                     & " AU LIEU DE " & IMG( INTEGER( F ) * 128 + INTEGER( S ) ) );
          exception
            when others => ECHEC( "FM_SWAP_FONT(" & IMG( INTEGER( FA ) ) & "," & IMG( INTEGER( TA ) ) & ") : EXCEPTION" );
          end;
        end loop;
      end loop;
    end loop;
  end CHOIX_ROM;

  procedure STYLES is
    O			  : FM_OUTPUT;
    FACE			  : STYLE;
    G, I, OM, L		  : INTEGER;
    FR			  : FONT_PTR;
  begin
    SCENE( 4, "FM_SWAP_FONT : LE STYLE ET LES MESURES" );
    for K in 0 .. 255 loop
      for B in STYLE_ITEM loop
        FACE( B ) := ( K / ( 2 ** STYLE_ITEM'POS( B ) ) ) mod 2 = 1;
      end loop;
      O := SWAP( 3, 9, FACE );
      FR := O.FNT_HDL.all;
      G := 0; I := 0; OM := 0; L := 0;
      if FACE( BOLD ) then G := 1; end if;
      if FACE( ITALIC ) then I := 1; end if;
      if FACE( SHADOW ) then OM := 2; elsif FACE( OUTLINE ) then OM := 1; end if;
      if FACE( EXTEND ) then L := L + 1; end if;
      if FACE( CONDENSE ) then L := L - 1; end if;
      VERIFIE( INTEGER( O.BOLD ) = G and INTEGER( O.ITALIC ) = I and INTEGER( O.SHADOW ) = OM and INTEGER( O.EXTRA ) = G + OM + L,
               "STYLE" & INTEGER'IMAGE( K ) & " : GRAS" & SBYTE'IMAGE( O.BOLD ) & " ITALIQUE" & SBYTE'IMAGE( O.ITALIC )
               & " OMBRE" & SBYTE'IMAGE( O.SHADOW ) & " EXTRA" & SBYTE'IMAGE( O.EXTRA ) );
      VERIFIE( INTEGER( O.ASCENT ) = INTEGER( FR.ASCENT ) and INTEGER( O.DESCENT ) = INTEGER( FR.DESCENT )
               and INTEGER( O.LEADING ) = INTEGER( FR.LEADING ) and INTEGER( O.WID_MAX ) = INTEGER( FR.WID_MAX ) + G + OM + L,
               "STYLE" & INTEGER'IMAGE( K ) & " : MESURES" );
    end loop;
  end STYLES;

--______________________________________________________________________________________________________________________
--        L'ENCRE DE CHAQUE CARACTERE

  procedure ENCRES is
    PLUME			  : constant SHORT		  := 30;
    G, D			  : INTEGER;
    W			  : SHORT;
    type FAMILLE_TAILLE	  is record F, S :SHORT; end record;
    POLICES		  : constant array ( 1 .. 3 ) of FAMILLE_TAILLE := ( ( 0, 12 ), ( 3, 9 ), ( 4, 9 ) );
    MANQUANT		  : SHORT;
  begin
    SCENE( 5, "L'ENCRE DE CHAQUE CARACTERE DESSINE SEUL : ENTRE LA PLUME MOINS UN ET LA PLUME PLUS SON AVANCE" );
    SET_PORT( PORT );
    SET_PORT_BITS( ( MEM'ADDRESS, 12, CADRE_MEM ) );
    CLIP_RECT( CADRE_MEM );
    for P in POLICES'RANGE loop
      TEXT_FONT( POLICES( P ).F ); TEXT_SIZE( POLICES( P ).S ); TEXT_FACE( ( others => FALSE ) ); TEXT_MODE( SRC_OR );
      MANQUANT := CHAR_WIDTH( '$' );
      for C in CHARACTER'VAL( 0 ) .. CHARACTER'VAL( 255 ) loop
        begin
          EFFACE;
          MOVE_TO( ( H => PLUME, V => 25 ) );
          DRAW_CHAR( C );
          W := CHAR_WIDTH( C );
          ENCRE( G, D );
          if D >= G then
            VERIFIE( G >= INTEGER( PLUME ) - 1 and D <= INTEGER( PLUME + W ),
                     "POLICE" & SHORT'IMAGE( POLICES( P ).F ) & SHORT'IMAGE( POLICES( P ).S ) & ", CARACTERE" & INTEGER'IMAGE( CHARACTER'POS( C ) )
                     & " : ENCRE DE" & INTEGER'IMAGE( G - INTEGER( PLUME ) ) & " A" & INTEGER'IMAGE( D - INTEGER( PLUME ) ) & ", AVANCE" & SHORT'IMAGE( W ) );
          end if;
        exception
          when others => ECHEC( "POLICE" & SHORT'IMAGE( POLICES( P ).F ) & ", CARACTERE" & INTEGER'IMAGE( CHARACTER'POS( C ) ) & " : EXCEPTION" );
        end;
      end loop;
      EFFACE;											--| LE SYMBOLE MANQUANT N'EST PAS LE U TREMA
      MOVE_TO( ( H => PLUME, V => 25 ) ); DRAW_CHAR( '$' );
      declare
        A			  : constant PLAN		  := MEM;
      begin
        EFFACE;
        MOVE_TO( ( H => PLUME, V => 25 ) ); DRAW_CHAR( U_TREMA );
        VERIFIE( A /= MEM, "POLICE" & SHORT'IMAGE( POLICES( P ).F ) & " : UN CARACTERE ABSENT EST DESSINE COMME LE U TREMA" );
      end;
    end loop;
    SET_PORT_BITS( PORT.all.all.O.PORT_BITS );
  end ENCRES;

--______________________________________________________________________________________________________________________
--        LES POLICES D'UN FICHIER DE RESSOURCES

  function  OUVRE ( NOM :STRING ) return FILE_TYPE is
    F			  : FILE_TYPE;
  begin
    OPEN_RES_FILE( F, NOM, RACINE );
    return F;
  end OUVRE;

  procedure CREE_FICHIERS is										--| PA : GENEVA 10, 12 ; LA FAMILLE 7 "ESSAI" EN 12 ; NEW YORK 14.
    F			  : FILE_TYPE;								--| PB : GENEVA 12, MONACO 10, LA FAMILLE 8 "AUTRE" EN 9, ET
    H			  : MEMORY.HDL;								--| SIX GENEVA MAL FORMEES (11 TROP COURTE, 13 A LA TABLE DES
  begin												--| EMPLACEMENTS FAUSSE, 14 A L'EN-TETE ABSURDE, 15 AU SYMBOLE
												--| MANQUANT HORS DE L'IMAGE, 16 COUPEE DE DEUX OCTETS, 17 SANS SYMBOLE
												--| MANQUANT)
    CREATE_RES_FILE( "PA", RACINE );
    F := OUVRE( "PA" );
    ADD_RESOURCE( COPIE( ROM_GENEVA ), FONT_T, 3 * 128 + 10, "" );
    ADD_RESOURCE( COPIE( ROM_GENEVA ), FONT_T, 3 * 128 + 12, "" );
    ADD_RESOURCE( COPIE( ROM_CHICAGO ), FONT_T, 7 * 128 + 12, "" );
    ADD_RESOURCE( NEW_HANDLE( 8 ), FONT_T, 7 * 128, "Essai" );
    ADD_RESOURCE( COPIE( ROM_MONACO ), FONT_T, 2 * 128 + 14, "" );
    CLOSE_RES_FILE( F );
    CREATE_RES_FILE( "PB", RACINE );
    F := OUVRE( "PB" );
    ADD_RESOURCE( COPIE( ROM_CHICAGO ), FONT_T, 3 * 128 + 12, "" );
    ADD_RESOURCE( COPIE( ROM_MONACO ), FONT_T, 4 * 128 + 10, "" );
    ADD_RESOURCE( COPIE( ROM_GENEVA ), FONT_T, 8 * 128 + 9, "" );
    ADD_RESOURCE( NEW_HANDLE( 8 ), FONT_T, 8 * 128, "Autre" );
    ADD_RESOURCE( COPIE( ROM_GENEVA, 64 ), FONT_T, 3 * 128 + 11, "" );
    H := COPIE( ROM_GENEVA );
    EN_POLICE( H ).all.all.LOC_TABLE( 'A' ) := 30000;
    ADD_RESOURCE( H, FONT_T, 3 * 128 + 13, "" );
    H := COPIE( ROM_GENEVA, 200 );
    declare
      B			  : UBYTE_ARRAY( 1 .. 200 );	  for B use at H.all;
    begin
      B := ( others => 16#FF# );
    end;
    ADD_RESOURCE( H, FONT_T, 3 * 128 + 14, "" );
    H := COPIE( ROM_GENEVA );
    EN_POLICE( H ).all.all.LOC_TABLE( EN_POLICE( H ).all.all.LAST_CHAR ) := 30000;
    ADD_RESOURCE( H, FONT_T, 3 * 128 + 15, "" );
    H := COPIE( ROM_GENEVA );										--| RACCOURCIE SUR PLACE DE DEUX OCTETS : LE
    SET_HANDLE_SIZE( H, LONG( GET_HANDLE_SIZE( H ) - 2 ) * 8 );						--| DERNIER COUPLE DE OW_TABLE RESTE EN
												--| MEMOIRE, HORS DU BLOC
    ADD_RESOURCE( H, FONT_T, 3 * 128 + 16, "" );
    H := COPIE( ROM_GENEVA );
    EN_POLICE( H ).all.all.OW_TABLE( EN_POLICE( H ).all.all.LAST_CHAR ) := ( -1, -1 );
    ADD_RESOURCE( H, FONT_T, 3 * 128 + 17, "" );
    CLOSE_RES_FILE( F );
  end CREE_FICHIERS;

  procedure FICHIERS is
    A			  : FILE_TYPE;
    O			  : FM_OUTPUT;
    H			  : MEMORY.HDL;
    N			  : SHORT;
    NOM			  : STRING( 1 .. 20 );

    procedure VOIT ( FA, TA :SHORT; ID :INTEGER; DU_FICHIER :BOOLEAN; QUAND :STRING ) is
    begin
      O := SWAP( FA, TA );
      H := EN_POIGNEE( O.FNT_HDL );
      VERIFIE( ID_DE( H ) = ID, QUAND & " : FM_SWAP_FONT(" & IMG( INTEGER( FA ) ) & "," & IMG( INTEGER( TA ) ) & ") REND L'ID "
               & IMG( ID_DE( H ) ) & " AU LIEU DE " & IMG( ID ) );
      if ID_DE( H ) = ID then
        VERIFIE( FILES.IS_OPEN( HOME_RES_FILE( H ) ) = DU_FICHIER, QUAND & " : FM_SWAP_FONT(" & IMG( INTEGER( FA ) ) & "," & IMG( INTEGER( TA ) )
                 & ") NE REND PAS LA POLICE ATTENDUE (FICHIER OU ROM)" );
      end if;
      VERIFIE( CHARGEE( H ), QUAND & " : LA POLICE RENDUE N'EST PAS CHARGEE" );
      TEXT_FONT( FA ); TEXT_SIZE( TA );
      EFFACE;
      MOVE_TO( ( H => 10, V => 25 ) );
      DRAW_STRING( "Abc$" );
    exception
      when others => ECHEC( QUAND & " : FM_SWAP_FONT(" & IMG( INTEGER( FA ) ) & "," & IMG( INTEGER( TA ) ) & ") OU LE TRACE : EXCEPTION" );
    end VOIT;
  begin
    SCENE( 6, "LES POLICES D'UN FICHIER DE RESSOURCES : CHOIX, NOMS, PURGE, VERROU, FERMETURE, POLICES MAL FORMEES" );
    SET_PORT( PORT );
    SET_PORT_BITS( ( MEM'ADDRESS, 12, CADRE_MEM ) );
    CLIP_RECT( CADRE_MEM );
    CREE_FICHIERS;
    VOIT( 3, 10, 3 * 128 + 9, FALSE, "AVANT L'OUVERTURE" );
    VOIT( 7, 12, 3 * 128 + 9, FALSE, "AVANT L'OUVERTURE" );
    A := OUVRE( "PA" );
    VOIT( 3, 10, 3 * 128 + 10, TRUE, "PA OUVERT" );
    VOIT( 3, 11, 3 * 128 + 10, TRUE, "PA OUVERT" );
    VOIT( 7, 9, 7 * 128 + 12, TRUE, "PA OUVERT" );
    VOIT( 2, 12, 2 * 128 + 14, TRUE, "PA OUVERT" );
    VOIT( 1, 13, 3 * 128 + 12, TRUE, "PA OUVERT" );
    begin
      VERIFIE( REAL_FONT( 3, 10 ) and not REAL_FONT( 3, 11 ) and REAL_FONT( 7, 12 ), "PA OUVERT : REAL_FONT" );
      GET_F_NUM( "essai", N );
      VERIFIE( N = 7, "PA OUVERT : GET_F_NUM( ""essai"" ) =" & SHORT'IMAGE( N ) );
      GET_FONT_NAME( 7, NOM );
      VERIFIE( NOM = "Essai" & ( 6 .. 20 => ' ' ), "PA OUVERT : GET_FONT_NAME( 7 ) = """ & NOM & """" );
    exception
      when others => ECHEC( "PA OUVERT : NOMS OU REAL_FONT : EXCEPTION" );
    end;

    H := GET_RESOURCE( FONT_T, 3 * 128 + 10 );								--| LA POLICE PURGEE EST RECHARGEE
    EMPTY_HANDLE( H );
    VOIT( 3, 10, 3 * 128 + 10, TRUE, "PA OUVERT, GENEVA 10 PURGEE" );
    SET_RES_LOAD( FALSE );										--| SANS CHARGEMENT AUTOMATIQUE, LA POLICE RENDUE EST CHARGEE
    H := GET_RESOURCE( FONT_T, 3 * 128 + 12 );
    if CHARGEE( H ) then EMPTY_HANDLE( H ); end if;
    VOIT( 3, 12, 3 * 128 + 12, TRUE, "PA OUVERT, SET_RES_LOAD( FALSE )" );
    SET_RES_LOAD( TRUE );

    O := SWAP( 3, 10 );										--| SET_FONT_LOCK
    H := EN_POIGNEE( O.FNT_HDL );
    begin
      SET_RES_ATTRS( H, ( RES_PURGEABLE => TRUE, others => FALSE ) );
      HPURGE( H );											--| SET_RES_ATTRS NE CHANGE PAS LA POIGNEE
      SET_FONT_LOCK( TRUE );
      VERIFIE( not H_GET_STATE( H )( PURGEABLE ), "SET_FONT_LOCK( TRUE ) : LA POLICE RESTE PURGEABLE" );
      SET_FONT_LOCK( FALSE );
      VERIFIE( H_GET_STATE( H )( PURGEABLE ), "SET_FONT_LOCK( FALSE ) : LA POLICE N'EST PAS PURGEABLE" );
      O := SWAP( 0, 12 );										--| LA POLICE DE LA ROM N'EST PAS TOUCHEE
      SET_FONT_LOCK( FALSE );
      VERIFIE( not H_GET_STATE( EN_POIGNEE( O.FNT_HDL ) )( PURGEABLE ), "SET_FONT_LOCK( FALSE ) A RENDU PURGEABLE UNE POLICE DE LA ROM" );
      O := SWAP( 3, 10 );										--| NI UNE POLICE DONT LA RESSOURCE N'EST PAS
      HNO_PURGE( H );										--| PURGEABLE
      SET_RES_ATTRS( H, ( others => FALSE ) );
      SET_FONT_LOCK( FALSE );
      VERIFIE( not H_GET_STATE( H )( PURGEABLE ), "SET_FONT_LOCK( FALSE ) A RENDU PURGEABLE UNE POLICE DONT LA RESSOURCE NE L'EST PAS" );
    exception
      when others => ECHEC( "SET_FONT_LOCK : EXCEPTION" );
    end;

    USE_RES_FILE( FERME );										--| LA ROM COURANTE : PA N'EST PLUS VISIBLE
    VOIT( 3, 10, 3 * 128 + 9, FALSE, "ROM COURANTE" );
    USE_RES_FILE( A );
    VOIT( 3, 10, 3 * 128 + 10, TRUE, "PA DE NOUVEAU COURANT" );

    declare											--| UNE POLICE CHANGEE D'ID N'EST PLUS PRISE
      G			  : MEMORY.HDL		  := GET_RESOURCE( FONT_T, 3 * 128 + 10 );		--| POUR SON ANCIENNE TAILLE (VOIT CHANGE H)
    begin
      SET_RES_INFO( G, 3 * 128 + 20, "" );
      VOIT( 3, 10, 3 * 128 + 9, FALSE, "GENEVA 10 DEVENUE 20" );						--| (GENEVA 9 EST LA PLUS PROCHE)
      SET_RES_INFO( G, 3 * 128 + 10, "" );
      VOIT( 3, 10, 3 * 128 + 10, TRUE, "GENEVA 20 REDEVENUE 10" );
      DETACH_RESOURCE( G );										--| DETACHEE, ELLE N'EST PLUS LA RESSOURCE :
      VOIT( 3, 10, 3 * 128 + 10, TRUE, "GENEVA 10 DETACHEE" );						--| UNE AUTRE COPIE EST LUE
      VERIFIE( H /= G, "GENEVA 10 DETACHEE : FM_SWAP_FONT REND LA POIGNEE DETACHEE" );
      DISPOS_HANDLE( G );
    exception
      when others => ECHEC( "SET_RES_INFO, DETACH_RESOURCE : EXCEPTION" );
    end;

    H := GET_RESOURCE( FONT_T, 3 * 128 + 10 );								--| LA POLICE LIBEREE NE RESTE PAS DANS LE CACHE
    RELEASE_RESOURCE( H );
    H := COPIE( ROM_GENEVA );										--| SA POIGNEE PEUT ETRE REPRISE, ICI PAR UNE
    VOIT( 3, 10, 3 * 128 + 10, TRUE, "GENEVA 10 LIBEREE" );							--| POLICE QUI N'EST PAS UNE RESSOURCE
    DISPOS_HANDLE( H );

    VOIT( 7, 12, 7 * 128 + 12, TRUE, "PA AVANT SA FERMETURE" );
    CLOSE_RES_FILE( A );										--| LA POLICE DU FICHIER FERME NE RESTE PAS DANS LE CACHE,
    declare											--| MEME SI SES POIGNEES SONT REPRISES
      R			  : array ( 1 .. 8 ) of MEMORY.HDL;
    begin
      for K in R'RANGE loop R( K ) := COPIE( ROM_CHICAGO ); end loop;
      VOIT( 3, 10, 3 * 128 + 9, FALSE, "PA FERME" );
      VOIT( 7, 12, 3 * 128 + 9, FALSE, "PA FERME" );
      for K in R'RANGE loop DISPOS_HANDLE( R( K ) ); end loop;
    end;

    A := OUVRE( "PB" );										--| LES POLICES MAL FORMEES NE SONT PAS PRISES
    VOIT( 3, 11, 3 * 128 + 12, TRUE, "PB OUVERT (GENEVA 11 TROP COURTE)" );
    VOIT( 3, 13, 3 * 128 + 12, TRUE, "PB OUVERT (GENEVA 13 A LA TABLE FAUSSE)" );
    VOIT( 3, 14, 3 * 128 + 12, TRUE, "PB OUVERT (GENEVA 14 ABSURDE)" );
    VOIT( 3, 15, 3 * 128 + 12, TRUE, "PB OUVERT (GENEVA 15 AU SYMBOLE MANQUANT HORS DE L'IMAGE)" );
    VOIT( 3, 16, 3 * 128 + 12, TRUE, "PB OUVERT (GENEVA 16 COUPEE DE DEUX OCTETS)" );
    VOIT( 3, 17, 3 * 128 + 12, TRUE, "PB OUVERT (GENEVA 17 SANS SYMBOLE MANQUANT)" );
    begin
      VERIFIE( not REAL_FONT( 3, 11 ) and not REAL_FONT( 3, 13 ) and not REAL_FONT( 3, 14 ) and not REAL_FONT( 3, 15 )
               and not REAL_FONT( 3, 16 ) and not REAL_FONT( 3, 17 ) and REAL_FONT( 3, 12 ), "PB OUVERT : REAL_FONT DES POLICES MAL FORMEES" );
    exception
      when others => ECHEC( "PB OUVERT : REAL_FONT : EXCEPTION" );
    end;
    CLOSE_RES_FILE( A );
    VOIT( 3, 12, 3 * 128 + 9, FALSE, "PB FERME" );
    SET_PORT_BITS( PORT.all.all.O.PORT_BITS );
  exception
    when others => ECHEC( "EXCEPTION DANS LA SCENE" );
      SET_RES_LOAD( TRUE );
      SET_PORT_BITS( PORT.all.all.O.PORT_BITS );
  end FICHIERS;

--______________________________________________________________________________________________________________________
--        AU HASARD : PA ET PB OUVERTS, FERMES, CHOISIS, LEURS POLICES PURGEES OU LIBEREES, CONTRE LE MODELE

  procedure HASARDS is
    type CONTENU		  is array ( 1 .. 2 ) of PRESENCE;
    LES_FICHIERS		  : CONTENU		  := ( others => ( others => ( others => FALSE ) ) );
    F_DE			  : array ( 1 .. 2 ) of FILE_TYPE;
    OUVERT		  : array ( 1 .. 2 ) of BOOLEAN := ( others => FALSE );
    RANG			  : array ( 1 .. 2 ) of NATURAL := ( others => 0 );				--| L'ORDRE D'OUVERTURE (LE PLUS GRAND EST LE PLUS RECENT)
    COMPTEUR		  : NATURAL		  := 0;
    COURANT		  : NATURAL		  := 0;						--| 0 : LA ROM ; 1, 2 : PA, PB
    NOMS_F		  : constant array ( 1 .. 2 ) of STRING( 1 .. 2 ) := ( "PA", "PB" );
    O			  : FM_OUTPUT;
    H			  : MEMORY.HDL;
    FA, TA, F, S		  : SHORT;
    K			  : NATURAL;
    FAMILLES		  : constant array ( 0 .. 8 ) of SHORT := ( 0, 1, 2, 3, 4, 5, 7, 8, 9 );
    QUOI			  : NATURAL		  := 0;						--| LE GENRE DE L'OPERATION (POUR LE MESSAGE)
    ETAPE			  : NATURAL		  := 0;

    function  VISIBLE ( K :POSITIVE ) return BOOLEAN is							--| GET_RESOURCE CHERCHE DU FICHIER COURANT VERS LES PLUS ANCIENS
    begin
      return COURANT /= 0 and then OUVERT( K ) and then RANG( K ) <= RANG( COURANT );
    end VISIBLE;

    function  VUES return PRESENCE is
      P			  : PRESENCE		  := ROM_SEULE;
    begin
      for K in 1 .. 2 loop
        if VISIBLE( K ) then
          for A in P'RANGE( 1 ) loop
            for B in P'RANGE( 2 ) loop P( A, B ) := P( A, B ) or LES_FICHIERS( K )( A, B ); end loop;
          end loop;
        end if;
      end loop;
      return P;
    end VUES;

    function  ORIGINE ( F, S :SHORT ) return NATURAL is							--| LE FICHIER OU GET_RESOURCE TROUVE (F, S) : 0 POUR LA ROM
      MEILLEUR		  : NATURAL		  := 0;
    begin
      for K in 1 .. 2 loop
        if VISIBLE( K ) and then LES_FICHIERS( K )( F, S ) and then ( MEILLEUR = 0 or else RANG( K ) > RANG( MEILLEUR ) ) then
          MEILLEUR := K;
        end if;
      end loop;
      return MEILLEUR;
    end ORIGINE;

  begin
    SCENE( 7, "AU HASARD :" & INTEGER'IMAGE( NB_OPS ) & " OPERATIONS SUR PA ET PB CONTRE LE MODELE" );
    LES_FICHIERS( 1 )( 3, 10 ) := TRUE; LES_FICHIERS( 1 )( 3, 12 ) := TRUE; LES_FICHIERS( 1 )( 7, 12 ) := TRUE; LES_FICHIERS( 1 )( 2, 14 ) := TRUE;
    LES_FICHIERS( 2 )( 3, 12 ) := TRUE; LES_FICHIERS( 2 )( 4, 10 ) := TRUE; LES_FICHIERS( 2 )( 8, 9 ) := TRUE;
    SET_PORT( PORT );
    SET_PORT_BITS( ( MEM'ADDRESS, 12, CADRE_MEM ) );
    CLIP_RECT( CADRE_MEM );
    for OP in 1 .. NB_OPS loop
      begin
        QUOI := HASARD( 20 ); ETAPE := 0;
        case QUOI is
          when 0 .. 2 =>										--| OUVRIR
            K := 1 + HASARD( 2 );
            if not OUVERT( K ) then
              F_DE( K ) := OUVRE( NOMS_F( K ) );
              OUVERT( K ) := TRUE; COMPTEUR := COMPTEUR + 1; RANG( K ) := COMPTEUR; COURANT := K;
            end if;
          when 3 .. 4 =>										--| FERMER
            K := 1 + HASARD( 2 );
            if OUVERT( K ) then
              CLOSE_RES_FILE( F_DE( K ) );
              OUVERT( K ) := FALSE;
              if COURANT = K then									--| LE COURANT DEVIENT CELUI OUVERT AVANT LUI
                COURANT := 0;
                for J in 1 .. 2 loop
                  if OUVERT( J ) and then RANG( J ) < RANG( K ) and then ( COURANT = 0 or else RANG( J ) > RANG( COURANT ) ) then COURANT := J; end if;
                end loop;
              end if;
            end if;
          when 5 =>											--| CHOISIR LE FICHIER COURANT
            K := HASARD( 3 );
            if K = 0 then
              USE_RES_FILE( FERME ); COURANT := 0;
            elsif OUVERT( K ) then
              USE_RES_FILE( F_DE( K ) ); COURANT := K;
            end if;
          when 6 =>											--| PURGER UNE POLICE D'UN FICHIER
            K := 1 + HASARD( 2 );
            if OUVERT( K ) and then VISIBLE( K ) then
              H := GET_RESOURCE( FONT_T, 3 * 128 + 12 );
              if H /= null and then CHARGEE( H ) and then FILES.IS_OPEN( HOME_RES_FILE( H ) ) then EMPTY_HANDLE( H ); end if;
            end if;
          when 7 =>											--| LIBERER UNE POLICE D'UN FICHIER
            if COURANT /= 0 then
              H := GET_RESOURCE( FONT_T, 3 * 128 + SHORT( 10 + 2 * HASARD( 2 ) ) );
              if H /= null and then FILES.IS_OPEN( HOME_RES_FILE( H ) ) then RELEASE_RESOURCE( H ); end if;
            end if;
          when 8 =>
            SET_RES_LOAD( HASARD( 2 ) = 0 );
          when others =>										--| CHOISIR UNE POLICE, LA CONTROLER, DESSINER
            FA := FAMILLES( HASARD( 9 ) );
            TA := SHORT( HASARD( 18 ) ) - 1;
            ETAPE := 1;
            O := SWAP( FA, TA );
            H := EN_POIGNEE( O.FNT_HDL );
            ETAPE := 2;
            ATTENDU( VUES, FA, TA, F, S );
            K := ORIGINE( F, S );
            ETAPE := 3;
            if ID_DE( H ) /= INTEGER( F ) * 128 + INTEGER( S ) then
              ECHEC( "OPERATION" & INTEGER'IMAGE( OP ) & " : FM_SWAP_FONT(" & IMG( INTEGER( FA ) ) & "," & IMG( INTEGER( TA ) ) & ") REND L'ID "
                     & IMG( ID_DE( H ) ) & " AU LIEU DE " & IMG( INTEGER( F ) * 128 + INTEGER( S ) ) );
            elsif ( K = 0 and then H /= ROM( F, S ) ) or else ( K /= 0 and then not ( FILES.IS_OPEN( HOME_RES_FILE( H ) ) and then HOME_RES_FILE( H ) = F_DE( K ) ) ) then
              ECHEC( "OPERATION" & INTEGER'IMAGE( OP ) & " : FM_SWAP_FONT(" & IMG( INTEGER( FA ) ) & "," & IMG( INTEGER( TA ) ) & ") : PAS LA POLICE DU BON FICHIER" );
            elsif not CHARGEE( H ) then
              ECHEC( "OPERATION" & INTEGER'IMAGE( OP ) & " : LA POLICE RENDUE N'EST PAS CHARGEE" );
            end if;
            declare
              P		  : constant PRESENCE	  := VUES;
              FN		  : SHORT			  := FA;
              TN		  : SHORT			  := TA;
            begin
              if FN = 1 then FN := 3; end if;
              if TN <= 0 then TN := 12; end if;
              VERIFIE( REAL_FONT( FA, TA ) = P( FN, TN ),
                       "OPERATION" & INTEGER'IMAGE( OP ) & " : REAL_FONT(" & IMG( INTEGER( FA ) ) & "," & IMG( INTEGER( TA ) ) & ")" );
            end;
            ETAPE := 4;
            TEXT_FONT( FA ); TEXT_SIZE( TA );
            EFFACE;
            MOVE_TO( ( H => 10, V => 25 ) );
            DRAW_STRING( "Wj$" & U_TREMA );
        end case;
      exception
        when others => ECHEC( "OPERATION" & INTEGER'IMAGE( OP ) & " : EXCEPTION (GENRE" & INTEGER'IMAGE( QUOI ) & ", ETAPE" & INTEGER'IMAGE( ETAPE ) & ")" );
      end;
    end loop;
    SET_RES_LOAD( TRUE );
    for J in 1 .. 2 loop
      if OUVERT( J ) then CLOSE_RES_FILE( F_DE( J ) ); end if;
    end loop;
    SET_PORT_BITS( PORT.all.all.O.PORT_BITS );
  end HASARDS;

--______________________________________________________________________________________________________________________

begin
  ASM_CODE.ALIT;
  declare
    package ENTIERS		  is new TEXT_IO.INTEGER_IO( INTEGER );
    P			  : TEXT_IO.FILE_TYPE;
  begin
    TEXT_IO.OPEN( P, TEXT_IO.IN_FILE, "ESSAI_POLICES.PARAM" );
    ENTIERS.GET( P, GRAINE ); ENTIERS.GET( P, NB_OPS );
    TEXT_IO.CLOSE( P );
  exception
    when others => null;
  end;
  GERME := LONG( GRAINE );

  declare
    NB_DRIVERS		  : constant SHORT		  := COUNT_RESOURCES( "DRVR" );
    DRVR			  : DEVICES.DRIVER;
    RES_H			  : MEMORY.HDL;
    ID			  : SHORT;
    RTYP			  : TYPES.RES_TYPE;
    NAME			  : STRING( 1 .. 32 );
  begin
    for I in 1 .. NB_DRIVERS loop
      RES_H := GET_IND_RESOURCE( "DRVR", I );
      GET_RES_INFO( RES_H, ID, RTYP, NAME );
      DEVICES.OPEN_DRIVER( DRVR, ID );
    end loop;
  end;
  declare
    EV			  : EVENTS.EVENT_RECORD;
    use EVENTS;
  begin
    loop
      EVENTS.GET_OS_EVENT( EVENTS.EVERY_EVENT, EV );
      exit when EV.WHAT = EVENTS.DISK_EVENT;
      delay 0.05;
    end loop;
  end;
  VOL    := MOUNT( FLOPPY_DRVR.FLOPPY_A );
  RACINE := ROOT_FOLDER( VOL );
  OPEN_PORT( PORT );

  ROM_CHICAGO := GET_RESOURCE( FONT_T, 12 );
  ROM_GENEVA  := GET_RESOURCE( FONT_T, 3 * 128 + 9 );
  ROM_MONACO  := GET_RESOURCE( FONT_T, 4 * 128 + 9 );
  ROM_SEULE( 0, 12 ) := TRUE; ROM_SEULE( 3, 9 ) := TRUE; ROM_SEULE( 4, 9 ) := TRUE;

  begin NOMS;      exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
  begin REELLES;   exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
  begin CHOIX_ROM; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
  begin STYLES;    exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
  begin ENCRES;    exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
  FICHIERS;
  begin HASARDS;   exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
  if ECHECS_SCENE > 0 then TEXT_IO.PUT_LINE( "  " & IMG( ECHECS_SCENE ) & " ECHEC(S)" ); end if;

  FLUSH_VOL( VOL );
  TEXT_IO.PUT_LINE( "BILAN" & NATURAL'IMAGE( ECHECS ) & " ECHEC(S)" );
  ASM_CODE.SLIT;
  ASM_CODE.HALTED := TRUE;
exception
  when others =>
    TEXT_IO.PUT_LINE( "  ECHEC EXCEPTION NON RATTRAPEE (VOIR LE MESSAGE QUI SUIT)" );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;
    raise;
end	ESSAI_POLICES;
