--        ESSAI_MEMORY                  BANC DE TORTURE DE MEMORY (HORS SYSTEME)
--
--        UNE ZONE EST CREEE, PUIS DES OPERATIONS TIREES AU HASARD (GRAINE FIXE, DONC REPRODUCTIBLES) Y SONT FAITES :
--        POIGNEES ET BLOCS FIXES CREES, DETRUITS, RETAILLES, VERROUILLES, RENDUS PURGEABLES, VIDES, REALLOUES ;
--        COMPACTIONS ET PURGES. UN MODELE TEMOIN GARDE LA TAILLE ET LE MOTIF DE CHAQUE BLOC. APRES CHAQUE OPERATION :
--        - CHAQUE BLOC A SA TAILLE ET SON CONTENU (UN BLOC PURGE DOIT ETRE PURGEABLE ET NON VERROUILLE) ;
--        - UN BLOC FIXE OU VERROUILLE N'A PAS BOUGE ;
--        - LA ZONE EST COHERENTE (MEMORY.CONTROLE.VERIFIE : CHAINE DES BLOCS, MAITRES, IALLOC, CBFREE).
--        ZONE PLEINE : STORAGE_ERROR EST ATTENDU, ET LE BLOC RETAILLE DOIT ETRE INTACT.
--        UNE CASE SUR QUATRE EST UNE TABLE (MEMORY.TABLES, L'INTERFACE TYPEE). LES GRAINES IMPAIRES ONT UNE PROCEDURE
--        DE GAIN DE PLACE (UN COUSSIN RELACHE A LA DEMANDE). AVANT TOUT, LES ERREURS D'USAGE SONT ESSAYEES.
--
--        USAGE : essai_memory GRAINE ITERATIONS [TAILLE_ZONE_KO]        CODE DE SORTIE 0 SI TOUT VA BIEN

with ADA.COMMAND_LINE, ADA.EXCEPTIONS, TEXT_IO, SYSTEM, UNCHECKED_CONVERSION;
with TYPES, MEMORY, MEMORY.CONTROLE, ESSAI_MEMORY_RGP;
use  TYPES, TEXT_IO;

          procedure		ESSAI_MEMORY	is

  subtype ADDRESS		  is SYSTEM.ADDRESS;
  use type SYSTEM.ADDRESS;
  use type MEMORY.HDL, MEMORY.ZONE, MEMORY.SBYTES;

  NB			  : constant		  := 120;						--| CASES DU MODELE
  type GENRE		  is ( RIEN, POIGNEE, FIXE, TABLE );
  package OCTETS_T		  is new MEMORY.TABLES( ENTETE => LONG, ELEMENT => UBYTE, INDICE => POSITIVE );
  use type OCTETS_T.HDL, OCTETS_T.PTR;
  type CASE_T		  is record
                                  G		: GENRE	  := RIEN;
                                  H		: MEMORY.HDL := null;					--| (POUR UNE TABLE : OCTETS_T.TO_HDL)
                                  P		: ADDRESS	  := SYSTEM.NULL_ADDRESS;
                                  T		: LONG	  := 0;						--| TAILLE EN OCTETS
                                  GRAINE	: LONG	  := 0;						--| MOTIF DU CONTENU
                                  VERROU, PURGEABLE, VIDE : BOOLEAN := FALSE;
                                  ADR_FIGEE	: ADDRESS	  := SYSTEM.NULL_ADDRESS;				--| ADRESSE QUI NE DOIT PAS BOUGER
                                end record;
  CASES			  : array ( 1 .. NB ) of CASE_T;

  type OCTETS		  is array ( LONG range 0 .. 16_000_000 ) of UBYTE;
  type A_OCTETS		  is access OCTETS;
  function EN_OCTETS	  is new UNCHECKED_CONVERSION( ADDRESS, A_OCTETS );

  type G64		  is range -2**62 .. 2**62;
  GERME			  : G64			  := 1;						--| GENERATEUR CONGRUENTIEL
  ITERATIONS		  : LONG			  := 1000;
  TAILLE_ZONE		  : LONG			  := 64;
  Z			  : MEMORY.ZONE;
  DERNIERE		  : STRING( 1 .. 200 );
  LD			  : NATURAL		  := 0;
  PLEINS, PURGES, OPS	  : LONG			  := 0;
  ECHEC			  : exception;
  TRACE			  : BOOLEAN		  := FALSE;
  AVEC_RGP		  : BOOLEAN		  := FALSE;
  RAISON			  : STRING( 1 .. 4000 );
  LR			  : NATURAL		  := 0;


  function  HASARD		  ( N :LONG ) return LONG is							--| 0 .. N-1
  begin
    GERME := ( GERME * 1103515245 + 12345 ) mod 2147483648;
    return LONG( ( GERME / 65536 ) mod G64( N ) );
  end HASARD;


  function  IMG		  ( N :LONG ) return STRING is
    S			  : constant STRING		  := LONG'IMAGE( N );
  begin
    return S( S'FIRST + 1 .. S'LAST );
  end IMG;


  procedure NOTE		  ( S :STRING ) is
    L			  : constant NATURAL	  := NATURAL'MIN( S'LENGTH, DERNIERE'LENGTH );
  begin
    DERNIERE( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 ); LD := L;
    if TRACE then PUT_LINE( "OP " & S ); end if;
  end NOTE;


  procedure ECHOUE		  ( S :STRING ) is
    L			  : constant NATURAL	  := NATURAL'MIN( S'LENGTH, RAISON'LENGTH );
  begin
    RAISON( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 ); LR := L;
    raise ECHEC;
  end ECHOUE;


  function  MOTIF		  ( GRAINE, I :LONG ) return UBYTE is
  begin
    return UBYTE( ( GRAINE * 131 + I * 7 + I / 251 ) mod 256 );
  end MOTIF;


  function  DONNEES		  ( C :CASE_T ) return ADDRESS is
  begin
    if C.G = FIXE then return C.P; end if;
    if C.G = TABLE then return OCTETS_T.TO_HDL( C.H ).all.all.T'ADDRESS; end if;
    return C.H.all;
  end DONNEES;


  procedure REMPLIT		  ( C :CASE_T; DE :LONG ) is							--| LE MOTIF A PARTIR DE L'OCTET DE
    A			  : constant A_OCTETS	  := EN_OCTETS( DONNEES( C ) );
  begin
    for I in DE .. C.T - 1 loop A( I ) := MOTIF( C.GRAINE, I ); end loop;
  end REMPLIT;


  function  TAILLE_TIREE	  return LONG is
    R			  : constant LONG		  := HASARD( 100 );
  begin
    if R < 60 then return 1 + HASARD( 120 ); end if;
    if R < 90 then return 1 + HASARD( 1200 ); end if;
    return 1 + HASARD( TAILLE_ZONE * 1024 / 6 );
  end TAILLE_TIREE;


  function  NB_POIGNEES	  return LONG is
    N			  : LONG			  := 0;
  begin
    for K in CASES'RANGE loop
      if CASES( K ).G = POIGNEE or CASES( K ).G = TABLE then N := N + 1; end if;
    end loop;
    if ESSAI_MEMORY_RGP.COUSSIN /= null then N := N + 1; end if;
    return N;
  end NB_POIGNEES;


  procedure CONTROLE_TOUT is										--| LE MODELE CONTRE LA ZONE
  begin
    declare
      M			  : constant STRING		  := MEMORY.CONTROLE.VERIFIE( Z, NB_POIGNEES );
    begin
      if M /= "" then ECHOUE( "ZONE : " & M ); end if;
    end;
    for K in CASES'RANGE loop
      declare
        C			  : CASE_T		  renames CASES( K );
        Q			  : constant STRING		  := " (CASE " & IMG( LONG( K ) ) & ")";
      begin
        case C.G is
          when RIEN => null;
          when POIGNEE =>
            if C.H.all = SYSTEM.NULL_ADDRESS then
              if not C.VIDE then
                if C.PURGEABLE and not C.VERROU then
                  C.VIDE := TRUE; C.T := 0; PURGES := PURGES + 1;						--| PURGEE PAR LE GESTIONNAIRE : PERMIS
                else
                  ECHOUE( "POIGNEE VIDEE SANS ETRE PURGEABLE" & Q );
                end if;
              end if;
              if MEMORY.GET_HANDLE_SIZE( C.H ) /= 0 then ECHOUE( "TAILLE D'UNE POIGNEE VIDE NON NULLE" & Q ); end if;
            else
              if C.VIDE then ECHOUE( "POIGNEE VIDE QUI A DES DONNEES" & Q ); end if;
              if LONG( MEMORY.GET_HANDLE_SIZE( C.H ) ) /= C.T then
                ECHOUE( "TAILLE" & MEMORY.SBYTES'IMAGE( MEMORY.GET_HANDLE_SIZE( C.H ) ) & " AU LIEU DE" & LONG'IMAGE( C.T ) & Q );
              end if;
              if C.VERROU and C.H.all /= C.ADR_FIGEE then ECHOUE( "POIGNEE VERROUILLEE DEPLACEE" & Q ); end if;
              if MEMORY.RECOVER_HANDLE( C.H.all ) /= C.H then ECHOUE( "RECOVER_HANDLE" & Q ); end if;
              if MEMORY.HANDLE_ZONE( C.H ) /= Z then ECHOUE( "HANDLE_ZONE" & Q ); end if;
            end if;
          when TABLE =>
            declare
              TH		  : constant OCTETS_T.HDL	  := OCTETS_T.TO_HDL( C.H );
            begin
              if TH.all = null then
                if not C.VIDE then
                  if not ( C.PURGEABLE and not C.VERROU ) then ECHOUE( "TABLE VIDEE SANS ETRE PURGEABLE" & Q ); end if;
                  C.VIDE := TRUE; C.T := 0; PURGES := PURGES + 1;						--| PURGEE : ELLE SERA REALLOUEE
                end if;
              else
                if C.VIDE then ECHOUE( "TABLE VIDE QUI A DES DONNEES" & Q ); end if;
                if LONG( OCTETS_T.GET_HANDLE_SIZE( TH ) ) /= C.T then
                  ECHOUE( "TABLE DE" & NATURAL'IMAGE( OCTETS_T.GET_HANDLE_SIZE( TH ) ) & " AU LIEU DE" & LONG'IMAGE( C.T ) & Q );
                end if;
                if TH.all.all.E /= C.GRAINE then ECHOUE( "ENTETE DE TABLE ABIMEE" & Q ); end if;
                if C.T > 0 and then TH.all.all.T'FIRST /= 1 then ECHOUE( "BORNE DE TABLE" & Q ); end if;
                if C.VERROU and C.H.all /= C.ADR_FIGEE then ECHOUE( "TABLE VERROUILLEE DEPLACEE" & Q ); end if;
              end if;
            end;
          when FIXE =>
            if C.P /= C.ADR_FIGEE then ECHOUE( "BLOC FIXE DEPLACE" & Q ); end if;
            if MEMORY.GET_PTR_SIZE( C.P ) /= C.T * 8 then
              ECHOUE( "TAILLE FIXE" & LONG'IMAGE( MEMORY.GET_PTR_SIZE( C.P ) / 8 ) & " AU LIEU DE" & LONG'IMAGE( C.T ) & Q );
            end if;
            if MEMORY.PTR_ZONE( C.P ) /= Z then ECHOUE( "PTR_ZONE" & Q ); end if;
        end case;
        if C.G /= RIEN and then not C.VIDE then
          declare
            A		  : constant A_OCTETS	  := EN_OCTETS( DONNEES( C ) );
          begin
            for I in 0 .. C.T - 1 loop
              if A( I ) /= MOTIF( C.GRAINE, I ) then
                ECHOUE( "CONTENU ABIME A L'OCTET " & IMG( I ) & " SUR " & IMG( C.T ) & Q );
              end if;
            end loop;
          end;
        end if;
      end;
    end loop;
  end CONTROLE_TOUT;


  procedure ERREURS is										--| LES ERREURS D'USAGE : EXCEPTION, CODE, ZONE INTACTE
    use type MEMORY.PTR;
    H, H2			  : MEMORY.HDL;
    P			  : MEMORY.PTR;
    procedure ATTEND	  ( QUOI :STRING; CODE :EXCEPTION_CODE ) is
    begin
      if MEMORY.ERR /= CODE then
        ECHOUE( QUOI & " : ERR" & EXCEPTION_CODE'IMAGE( MEMORY.ERR ) & " AU LIEU DE" & EXCEPTION_CODE'IMAGE( CODE ) );
      end if;
      MEMORY.ERR := MEMORY.NO_ERR;
    end ATTEND;
  begin
    NOTE( "ERREURS" );
    if MEMORY.GET_HANDLE_SIZE( null ) /= 0 then ECHOUE( "GET_HANDLE_SIZE( NULL )" ); end if;
    ATTEND( "GET_HANDLE_SIZE( NULL )", MEMORY.HDL_IS_NIL );
    begin MEMORY.SET_HANDLE_SIZE( null, 80 ); ECHOUE( "SET_HANDLE_SIZE( NULL ) SANS ERREUR" );
    exception when CONSTRAINT_ERROR => ATTEND( "SET_HANDLE_SIZE( NULL )", MEMORY.HDL_IS_NIL ); end;
    H := MEMORY.NEW_HANDLE( 800 ); H2 := H;
    MEMORY.DISPOS_HANDLE( H );
    begin MEMORY.DISPOS_HANDLE( H2 ); ECHOUE( "DISPOS_HANDLE DEUX FOIS SANS ERREUR" );
    exception when CONSTRAINT_ERROR => ATTEND( "DISPOS_HANDLE DEUX FOIS", MEMORY.HDL_IS_NIL ); end;
    H := MEMORY.NEW_HANDLE( 800 ); MEMORY.HLOCK( H );
    begin MEMORY.EMPTY_HANDLE( H ); ECHOUE( "EMPTY_HANDLE VERROUILLEE SANS ERREUR" );
    exception when CONSTRAINT_ERROR => ATTEND( "EMPTY_HANDLE VERROUILLEE", MEMORY.BLK_IS_LOCKED ); end;
    begin MEMORY.REALLOC_HANDLE( H, 80 ); ECHOUE( "REALLOC_HANDLE VERROUILLEE SANS ERREUR" );
    exception when CONSTRAINT_ERROR => ATTEND( "REALLOC_HANDLE VERROUILLEE", MEMORY.BLK_IS_LOCKED ); end;
    begin MEMORY.DISPOS_PTR( H.all ); ECHOUE( "DISPOS_PTR D'UNE POIGNEE SANS ERREUR" );
    exception when CONSTRAINT_ERROR => ATTEND( "DISPOS_PTR D'UNE POIGNEE", MEMORY.NO_FIX_BLK ); end;
    P := MEMORY.NEW_PTR( 800 );
    if MEMORY.RECOVER_HANDLE( P ) /= null then ECHOUE( "RECOVER_HANDLE D'UN BLOC FIXE" ); end if;
    ATTEND( "RECOVER_HANDLE D'UN BLOC FIXE", MEMORY.BLK_IS_LOCKED );
    begin
      if MEMORY.GET_PTR_SIZE( SYSTEM.NULL_ADDRESS ) = 0 then null; end if;
      ECHOUE( "GET_PTR_SIZE( NULL ) SANS ERREUR" );
    exception when CONSTRAINT_ERROR => ATTEND( "GET_PTR_SIZE( NULL )", MEMORY.NO_FIX_BLK ); end;
    begin
      H2 := MEMORY.NEW_HANDLE( LONG( TAILLE_ZONE ) * 8 * 1024 * 2 );						--| LE DOUBLE DE LA ZONE
      ECHOUE( "NEW_HANDLE TROP GRAND SANS ERREUR" );
    exception when STORAGE_ERROR => ATTEND( "NEW_HANDLE TROP GRAND", MEMORY.MEMORY_FULL ); end;
    begin
      MEMORY.SET_PTR_SIZE( P, LONG( TAILLE_ZONE ) * 8 * 1024 * 2 );
      ECHOUE( "SET_PTR_SIZE TROP GRAND SANS ERREUR" );
    exception when STORAGE_ERROR => ATTEND( "SET_PTR_SIZE TROP GRAND", MEMORY.MEMORY_FULL ); end;
    if MEMORY.GET_PTR_SIZE( P ) /= 800 then ECHOUE( "SET_PTR_SIZE RATE A CHANGE LA TAILLE" ); end if;
    begin
      MEMORY.SET_HANDLE_SIZE( H, LONG( TAILLE_ZONE ) * 8 * 1024 * 2 );
      ECHOUE( "SET_HANDLE_SIZE TROP GRAND SANS ERREUR" );
    exception when STORAGE_ERROR => ATTEND( "SET_HANDLE_SIZE TROP GRAND", MEMORY.MEMORY_FULL ); end;
    if MEMORY.GET_HANDLE_SIZE( H ) /= 100 then ECHOUE( "SET_HANDLE_SIZE RATE A CHANGE LA TAILLE" ); end if;
    MEMORY.HUNLOCK( H ); MEMORY.DISPOS_HANDLE( H ); MEMORY.DISPOS_PTR( P );
  end ERREURS;


  procedure UNE_OPERATION is
    K			  : constant INTEGER	  := INTEGER( 1 + HASARD( NB ) );
    C			  : CASE_T		  renames CASES( K );
    R			  : constant LONG		  := HASARD( 100 );
    Q			  : constant STRING		  := " CASE " & IMG( LONG( K ) );
  begin
    OPS := OPS + 1;
    case C.G is
      when RIEN =>
        if R < 15 then										--| UN BLOC FIXE
          declare
            T		  : constant LONG		  := TAILLE_TIREE;
          begin
            NOTE( "NEW_PTR" & LONG'IMAGE( T ) & Q );
            C.P := MEMORY.NEW_PTR( T * 8 );
            C := ( G => FIXE, P => C.P, T => T, GRAINE => HASARD( 1000 ), ADR_FIGEE => C.P, others => <> );
            REMPLIT( C, 0 );
          exception
            when STORAGE_ERROR => PLEINS := PLEINS + 1; C := ( others => <> );
          end;
        elsif R < 40 then										--| UNE TABLE
          declare
            T		  : constant LONG		  := TAILLE_TIREE;
          begin
            NOTE( "TABLES.NEW_HANDLE" & LONG'IMAGE( T ) & Q );
            C := ( G => TABLE, H => OCTETS_T.TO_HDL( OCTETS_T.NEW_HANDLE( NATURAL( T ) ) ), T => T, GRAINE => HASARD( 1000 ), others => <> );
            OCTETS_T.TO_HDL( C.H ).all.all.E := C.GRAINE;
            REMPLIT( C, 0 );
          exception
            when STORAGE_ERROR => PLEINS := PLEINS + 1; C := ( others => <> );
          end;
        elsif R < 48 then										--| UNE POIGNEE VIDE
          NOTE( "NEW_EMPTY_HANDLE" & Q );
          begin
            C := ( G => POIGNEE, H => MEMORY.NEW_EMPTY_HANDLE, VIDE => TRUE, others => <> );
          exception
            when STORAGE_ERROR => PLEINS := PLEINS + 1; C := ( others => <> );
          end;
        else											--| UNE POIGNEE
          declare
            T		  : constant LONG		  := TAILLE_TIREE;
            H		  : MEMORY.HDL;
          begin
            NOTE( "NEW_HANDLE" & LONG'IMAGE( T ) & Q );
            H := MEMORY.NEW_HANDLE( T * 8 );
            if H = null then
              PLEINS := PLEINS + 1;									--| L'ANCIENNE CONVENTION (NIL)
            else
              C := ( G => POIGNEE, H => H, T => T, GRAINE => HASARD( 1000 ), others => <> );
              REMPLIT( C, 0 );
            end if;
          exception
            when STORAGE_ERROR => PLEINS := PLEINS + 1; C := ( others => <> );
          end;
        end if;

      when FIXE =>
        if R < 40 then
          NOTE( "DISPOS_PTR" & Q );
          MEMORY.DISPOS_PTR( C.P ); C := ( others => <> );
        else
          declare
            T		  : constant LONG		  := TAILLE_TIREE;
            ANCIEN		  : constant LONG		  := C.T;
          begin
            NOTE( "SET_PTR_SIZE" & LONG'IMAGE( ANCIEN ) & " ->" & LONG'IMAGE( T ) & Q );
            MEMORY.SET_PTR_SIZE( C.P, T * 8 );
            C.T := T;
            if T > ANCIEN then REMPLIT( C, ANCIEN ); end if;
          exception
            when STORAGE_ERROR => PLEINS := PLEINS + 1;							--| LE BLOC RESTE TEL QUEL
          end;
        end if;

      when TABLE =>
        if R < 20 then
          NOTE( "TABLES.DISPOS_HANDLE" & Q );
          declare
            TH		  : OCTETS_T.HDL		  := OCTETS_T.TO_HDL( C.H );
          begin
            OCTETS_T.DISPOS_HANDLE( TH ); C := ( others => <> );
          end;
        elsif R < 60 or ( R < 70 and C.VERROU ) then
          declare
            T		  : constant LONG		  := TAILLE_TIREE - 1;				--| 0 PERMIS
            ANCIEN		  : constant LONG		  := C.T;
          begin
            NOTE( "TABLES.SET_HANDLE_SIZE" & LONG'IMAGE( ANCIEN ) & " ->" & LONG'IMAGE( T ) & Q );
            OCTETS_T.SET_HANDLE_SIZE( OCTETS_T.TO_HDL( C.H ), NATURAL( T ) );
            if C.VIDE then
              C.VIDE := FALSE; C.T := T; C.GRAINE := HASARD( 1000 );						--| VIDE : ALLOUEE, ATTRIBUTS GARDES
              OCTETS_T.TO_HDL( C.H ).all.all.E := C.GRAINE; REMPLIT( C, 0 );
            else
              C.T := T;
              if T > ANCIEN then REMPLIT( C, ANCIEN ); end if;
            end if;
            if C.VERROU then C.ADR_FIGEE := C.H.all; end if;
          exception
            when STORAGE_ERROR => PLEINS := PLEINS + 1;
          end;
        elsif R < 70 then
          declare
            T		  : constant LONG		  := TAILLE_TIREE;
          begin
            NOTE( "TABLES.REALLOC_HANDLE" & LONG'IMAGE( T ) & Q );
            OCTETS_T.REALLOC_HANDLE( OCTETS_T.TO_HDL( C.H ), NATURAL( T ) );
            C.PURGEABLE := FALSE; C.VIDE := FALSE; C.T := T; C.GRAINE := HASARD( 1000 );
            OCTETS_T.TO_HDL( C.H ).all.all.E := C.GRAINE; REMPLIT( C, 0 );
          exception
            when STORAGE_ERROR => PLEINS := PLEINS + 1; C.VIDE := TRUE; C.T := 0;
          end;
        elsif R < 85 then
          if C.VERROU then
            NOTE( "HUNLOCK TABLE" & Q ); MEMORY.HUNLOCK( C.H ); C.VERROU := FALSE;
          else
            NOTE( "HLOCK TABLE" & Q ); MEMORY.HLOCK( C.H ); C.VERROU := TRUE;
            if not C.VIDE then C.ADR_FIGEE := C.H.all; end if;
          end if;
        else
          if C.PURGEABLE then
            NOTE( "HNO_PURGE TABLE" & Q ); MEMORY.HNO_PURGE( C.H ); C.PURGEABLE := FALSE;
          else
            NOTE( "HPURGE TABLE" & Q ); MEMORY.HPURGE( C.H ); C.PURGEABLE := TRUE;
          end if;
        end if;

      when POIGNEE =>
        if R < 20 then
          NOTE( "DISPOS_HANDLE" & Q );
          MEMORY.DISPOS_HANDLE( C.H ); C := ( others => <> );
        elsif R < 55 then
          declare
            T		  : constant LONG		  := TAILLE_TIREE;
            ANCIEN		  : constant LONG		  := C.T;
          begin
            NOTE( "SET_HANDLE_SIZE" & LONG'IMAGE( ANCIEN ) & " ->" & LONG'IMAGE( T ) & Q );
            if C.VIDE and C.VERROU then
              MEMORY.SET_HANDLE_SIZE( C.H, T * 8 );							--| VIDE ET VERROUILLEE : ALLOUEE, ATTRIBUTS GARDES
              C.VIDE := FALSE; C.T := T; C.GRAINE := HASARD( 1000 ); REMPLIT( C, 0 );
            elsif C.VIDE then
              MEMORY.REALLOC_HANDLE( C.H, T * 8 );							--| UNE POIGNEE VIDE SE REALLOUE
              C.PURGEABLE := FALSE;									--| (LES ATTRIBUTS SONT REMIS A FAUX)
              C.VIDE := FALSE; C.T := T; C.GRAINE := HASARD( 1000 ); REMPLIT( C, 0 );
            else
              MEMORY.SET_HANDLE_SIZE( C.H, T * 8 );
              C.T := T;
              if T > ANCIEN then REMPLIT( C, ANCIEN ); end if;
            end if;
            if C.VERROU then C.ADR_FIGEE := C.H.all; end if;
          exception
            when STORAGE_ERROR => PLEINS := PLEINS + 1;
          end;
        elsif R < 65 then
          if C.VERROU then
            NOTE( "HUNLOCK" & Q ); MEMORY.HUNLOCK( C.H ); C.VERROU := FALSE;
          else
            NOTE( "HLOCK" & Q ); MEMORY.HLOCK( C.H ); C.VERROU := TRUE; C.ADR_FIGEE := C.H.all;
          end if;
        elsif R < 75 then
          if C.PURGEABLE then
            NOTE( "HNO_PURGE" & Q ); MEMORY.HNO_PURGE( C.H ); C.PURGEABLE := FALSE;
          else
            NOTE( "HPURGE" & Q ); MEMORY.HPURGE( C.H ); C.PURGEABLE := TRUE;
          end if;
        elsif R < 80 and not C.VERROU then
          NOTE( "EMPTY_HANDLE" & Q );
          MEMORY.EMPTY_HANDLE( C.H ); C.VIDE := TRUE; C.T := 0;
        elsif R < 85 and not C.VERROU then
          declare
            T		  : constant LONG		  := TAILLE_TIREE;
          begin
            NOTE( "REALLOC_HANDLE" & LONG'IMAGE( T ) & Q );
            MEMORY.REALLOC_HANDLE( C.H, T * 8 );
            C.PURGEABLE := FALSE;
            C.VIDE := FALSE; C.T := T; C.GRAINE := HASARD( 1000 ); REMPLIT( C, 0 );
          exception
            when STORAGE_ERROR => PLEINS := PLEINS + 1; C.VIDE := TRUE; C.T := 0;				--| LES ANCIENNES DONNEES SONT PERDUES
          end;
        else											--| OPERATIONS SUR LA ZONE
          declare
            S		  : constant LONG		  := HASARD( 7 );
            N		  : LONG;
            T1, T2		  : LONG;
          begin
            case S is
              when 0 => NOTE( "COMPACT_MEM" ); N := MEMORY.COMPACT_MEM( TAILLE_TIREE * 8 );
              when 1 => NOTE( "PURGE_MEM" );   MEMORY.PURGE_MEM( TAILLE_TIREE * 8 );
              when 2 => NOTE( "MAX_MEM" );     MEMORY.MAX_MEM( N );
              when 3 => NOTE( "MAX_BLOCK" );   N := MEMORY.MAX_BLOCK;
              when 4 => NOTE( "PURGE_SPACE" ); MEMORY.PURGE_SPACE( T1, T2 );
              when 5 => NOTE( "MORE_MASTERS" ); MEMORY.MORE_MASTERS;
              when others =>
                NOTE( "COUSSIN" );
                if AVEC_RGP and ESSAI_MEMORY_RGP.COUSSIN = null then
                  ESSAI_MEMORY_RGP.COUSSIN := MEMORY.NEW_HANDLE( TAILLE_ZONE * 1024 );				--| UN HUITIEME DE LA ZONE
                end if;
            end case;
          exception
            when STORAGE_ERROR => PLEINS := PLEINS + 1;
          end;
        end if;
    end case;
  end UNE_OPERATION;


begin
  if ADA.COMMAND_LINE.ARGUMENT_COUNT >= 1 then GERME := G64'VALUE( ADA.COMMAND_LINE.ARGUMENT( 1 ) ); end if;
  if ADA.COMMAND_LINE.ARGUMENT_COUNT >= 2 then ITERATIONS := LONG'VALUE( ADA.COMMAND_LINE.ARGUMENT( 2 ) ); end if;
  TRACE := ADA.COMMAND_LINE.ARGUMENT_COUNT >= 4;
  if ADA.COMMAND_LINE.ARGUMENT_COUNT >= 3 then TAILLE_ZONE := LONG'VALUE( ADA.COMMAND_LINE.ARGUMENT( 3 ) ); end if;
  declare
    G			  : constant LONG		  := LONG( GERME );
  begin
    MEMORY.NEW_ZONE( MEMORY.SBYTES( TAILLE_ZONE * 1024 ) );
    Z := MEMORY.GET_ZONE;
    AVEC_RGP := G mod 2 = 1;
    if AVEC_RGP then
      ESSAI_MEMORY_RGP.COUSSIN := MEMORY.NEW_HANDLE( TAILLE_ZONE * 1024 );
      MEMORY.SET_GROW_ZONE( ESSAI_MEMORY_RGP.GAGNE_DE_LA_PLACE'ADDRESS );
    end if;
    NOTE( "NEW_ZONE" );
    for I in 0 .. ITERATIONS loop
      begin
        if I = 0 then ERREURS; else UNE_OPERATION; end if;
        CONTROLE_TOUT;
      exception
        when ECHEC =>
          PUT_LINE( "GRAINE" & LONG'IMAGE( G ) & " ITERATION" & LONG'IMAGE( I ) & " APRES " & DERNIERE( 1 .. LD ) );
          PUT_LINE( "  " & RAISON( 1 .. LR ) );
          PUT_LINE( "  " & MEMORY.CONTROLE.IMAGE_ZONE( Z ) );
          ADA.COMMAND_LINE.SET_EXIT_STATUS( 1 );
          return;
        when E : others =>
          PUT_LINE( "GRAINE" & LONG'IMAGE( G ) & " ITERATION" & LONG'IMAGE( I ) & " APRES " & DERNIERE( 1 .. LD ) );
          PUT_LINE( "  EXCEPTION " & ADA.EXCEPTIONS.EXCEPTION_NAME( E ) );
          PUT_LINE( "  " & MEMORY.CONTROLE.IMAGE_ZONE( Z ) );
          ADA.COMMAND_LINE.SET_EXIT_STATUS( 2 );
          return;
      end;
    end loop;
    PUT_LINE( "GRAINE" & LONG'IMAGE( G ) & " :" & LONG'IMAGE( ITERATIONS ) & " OPERATIONS, ZONE PLEINE" & LONG'IMAGE( PLEINS )
              & " FOIS, " & IMG( PURGES ) & " PURGES, " & IMG( ESSAI_MEMORY_RGP.APPELS ) & " RGP, LIBRE" & MEMORY.SBYTES'IMAGE( MEMORY.FREE_MEM ) & " OCTETS : BON" );
  end;
end	ESSAI_MEMORY;
