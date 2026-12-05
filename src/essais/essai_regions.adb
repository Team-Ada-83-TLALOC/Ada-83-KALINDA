--        ESSAI_REGIONS                 BANC DU CALCUL DES REGIONS DE DRAW (LOT 6B), SANS BUREAU
--
--        LANCE PAR scripts/essai_regions.sh (SOUS XVFB : L'ELABORATION DU SYSTEME OUVRE L'ECRAN). LE FICHIER
--        ESSAI_REGIONS.PARAM DU REPERTOIRE COURANT DONNE LE NOMBRE DE GRAINES ET LE NOMBRE D'OPERATIONS PAR GRAINE
--        (L'ENTREE STANDARD APPARTIENT A LA TACHE DU LECTEUR DE DISQUETTES).
--
--        SIX REGIONS ET LEUR MODELE, UNE GRILLE DE PIXELS. POUR CHAQUE GRAINE, DES OPERATIONS TIREES AU HASARD :
--        RECT_RGN, SET_EMPTY_RGN, COPY_RGN, SECT_RGN, UNION_RGN, DIFF_RGN, XOR_RGN (LA DESTINATION PEUT ETRE UNE DES
--        SOURCES), OFFSET_RGN, INSET_RGN, OPEN_RGN + FRAME_RECT + CLOSE_RGN, OPEN_RGN + UN CHEMIN FERME DE LIGNES
--        HORIZONTALES ET VERTICALES (MOVE_TO, LINE_TO) + CLOSE_RGN, UN DAMIER (BANDES VERTICALES REUNIES PAR UNION_RGN,
--        EN OU EXCLUSIF AVEC DES BANDES HORIZONTALES : DES MILLIERS DE VALEURS) ; ET LES QUESTIONS PT_IN_RGN, RECT_IN_RGN,
--        EQUAL_RGN, EMPTY_RGN, PT_IN_RECT. APRES CHAQUE OPERATION, CHAQUE REGION EST DECODEE PAR LE BANC LUI-MEME
--        (LIGNES V H H' ... FIN, CUMULEES EN OU EXCLUSIF) ET COMPAREE A SON MODELE PIXEL PAR PIXEL ; SA FORME EST
--        CONTROLEE (V CROISSANTS, H CROISSANTS EN NOMBRE PAIR, MARQUES DE FIN, CADRE AU PLUS JUSTE, RECTANGLE ET
--        REGION VIDE SOUS LEUR FORME NORMALE). EN FIN DE GRAINE, LES REGIONS SONT DETRUITES ET LA PLACE LIBRE DE LA
--        ZONE DOIT ETRE REVENUE A SA VALEUR (PAS DE FUITE).
--
--        UN PIXEL EST DESIGNE PAR SON COIN HAUT GAUCHE (H, V), COMME DANS INSIDE MACINTOSH : LE RECTANGLE
--        ( (H1, V1), (H2, V2) ) CONTIENT LES PIXELS H1 <= H < H2, V1 <= V < V2.

with TEXT_IO;
with ASM_CODE, TYPES, MEMORY, KALINDA;
use  TYPES, KALINDA;

          procedure		ESSAI_REGIONS	is

  use DRAW;

  G_MIN			  : constant SHORT		  := -32;						--| LA GRILLE DU MODELE
  G_MAX			  : constant SHORT		  := 95;
  type GRILLE		  is array ( SHORT range G_MIN .. G_MAX, SHORT range G_MIN .. G_MAX ) of BOOLEAN;	--| ( V, H )
  pragma PACK( GRILLE );
  type LIGNE		  is array ( SHORT range G_MIN .. G_MAX ) of BOOLEAN;

  NR			  : constant		  := 6;						--| REGIONS
  type REGIONS		  is array ( 1 .. NR ) of RGN_HDL;
  type MODELES		  is array ( 1 .. NR ) of GRILLE;

  R			  : REGIONS;
  M			  : MODELES;
  VIDE			  : constant GRILLE		  := ( others => ( others => FALSE ) );
  PORT			  : GRAF_PORT		  := null;

  GERME			  : LONG			  := 1;						--| PARK ET MILLER (SCHRAGE), SUR 32 BITS
  NB_GRAINES, NB_OPS	  : INTEGER		  := 1;
  PREMIERE		  : INTEGER		  := 1;						--| LA PREMIERE GRAINE
  ECHECS			  : NATURAL		  := 0;
  ECHEC			  : exception;
  RAISON			  : STRING( 1 .. 200 );
  LR			  : NATURAL		  := 0;
  DERNIERE		  : STRING( 1 .. 200 );
  LD			  : NATURAL		  := 0;
  COMPTES			  : array ( 0 .. 12 ) of NATURAL := ( others => 0 );
  TAILLE_MAX		  : NATURAL		  := 0;						--| LA PLUS GRANDE REGION VUE (EN VALEURS)                 --| OPERATIONS FAITES, PAR GENRE


  function  HASARD		  ( N :LONG ) return LONG is							--| 0 .. N-1
    HI			  : constant LONG		  := GERME / 127_773;
    LO			  : constant LONG		  := GERME mod 127_773;
  begin
    GERME := 16_807 * LO - 2_836 * HI;
    if GERME <= 0 then GERME := GERME + 2_147_483_647; end if;
    return GERME mod N;
  end HASARD;


  function  ENTRE		  ( A, B :SHORT ) return SHORT is						--| A .. B
  begin
    return A + SHORT( HASARD( LONG( B - A + 1 ) ) );
  end ENTRE;


  function  IMG		  ( N :LONG ) return STRING is
    S			  : constant STRING		  := LONG'IMAGE( N );
  begin
    if N < 0 then return S; end if;
    return S( S'FIRST + 1 .. S'LAST );
  end IMG;


  function  IMG_RECT	  ( Q :RECT ) return STRING is
  begin
    return "((" & IMG( LONG( Q.TOP_LEFT.H ) ) & "," & IMG( LONG( Q.TOP_LEFT.V ) ) & "),(" & IMG( LONG( Q.BOT_RIGHT.H ) ) & ","
           & IMG( LONG( Q.BOT_RIGHT.V ) ) & "))";
  end IMG_RECT;


  procedure NOTE		  ( S :STRING ) is
    L			  : NATURAL		  := S'LENGTH;
  begin
    if L > DERNIERE'LENGTH then L := DERNIERE'LENGTH; end if;
    DERNIERE( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 ); LD := L;
  end NOTE;


  procedure ECHOUE		  ( S :STRING ) is
    L			  : NATURAL		  := S'LENGTH;
  begin
    if L > RAISON'LENGTH then L := RAISON'LENGTH; end if;
    RAISON( 1 .. L ) := S( S'FIRST .. S'FIRST + L - 1 ); LR := L;
    raise ECHEC;
  end ECHOUE;


  function  RECT_TIRE	  return RECT is								--| PARFOIS VIDE OU RETOURNE
    H1			  : constant SHORT		  := ENTRE( -20, 70 );
    V1			  : constant SHORT		  := ENTRE( -20, 70 );
  begin
    if HASARD( 12 ) = 0 then
      return ( ( H1, V1 ), ( H1 - ENTRE( 0, 5 ), V1 + ENTRE( -5, 5 ) ) );
    end if;
    return ( ( H1, V1 ), ( H1 + ENTRE( 1, 24 ), V1 + ENTRE( 1, 24 ) ) );
  end RECT_TIRE;


  function  DANS_GRILLE	  ( H, V :SHORT ) return BOOLEAN is
  begin
    return H >= G_MIN and H <= G_MAX and V >= G_MIN and V <= G_MAX;
  end DANS_GRILLE;


  procedure MODELE_RECT	  ( G :out GRILLE; Q :RECT ) is
  begin
    G := VIDE;
    for V in Q.TOP_LEFT.V .. Q.BOT_RIGHT.V - 1 loop
      for H in Q.TOP_LEFT.H .. Q.BOT_RIGHT.H - 1 loop
        G( V, H ) := TRUE;
      end loop;
    end loop;
  end MODELE_RECT;


  procedure CADRE_MODELE	  ( G :GRILLE; Q :out RECT; VIDE_M :out BOOLEAN ) is				--| LE CADRE AU PLUS JUSTE
    HMIN, VMIN		  : SHORT			  := G_MAX + 1;
    HMAX, VMAX		  : SHORT			  := G_MIN - 1;
  begin
    for V in GRILLE'RANGE( 1 ) loop
      for H in GRILLE'RANGE( 2 ) loop
        if G( V, H ) then
          if H < HMIN then HMIN := H; end if;
          if H > HMAX then HMAX := H; end if;
          if V < VMIN then VMIN := V; end if;
          if V > VMAX then VMAX := V; end if;
        end if;
      end loop;
    end loop;
    VIDE_M := HMAX < HMIN;
    if HMAX < HMIN then Q := ( ( 0, 0 ), ( 0, 0 ) );
    else Q := ( ( HMIN, VMIN ), ( HMAX + 1, VMAX + 1 ) ); end if;
  end CADRE_MODELE;


  function  EST_RECTANGLE	  ( G :GRILLE ) return BOOLEAN is
    Q			  : RECT;
    V_M			  : BOOLEAN;
  begin
    CADRE_MODELE( G, Q, V_M );
    if V_M then return FALSE; end if;
    for V in Q.TOP_LEFT.V .. Q.BOT_RIGHT.V - 1 loop
      for H in Q.TOP_LEFT.H .. Q.BOT_RIGHT.H - 1 loop
        if not G( V, H ) then return FALSE; end if;
      end loop;
    end loop;
    return TRUE;
  end EST_RECTANGLE;


  procedure DECODE		  ( RG :RGN_HDL; G :in out GRILLE ) is						--| LE DECODAGE DU BANC, INDEPENDANT DE DRAW
    E			  : RECT;
    Q			  : RECT;
    V_M			  : BOOLEAN;
  begin
    G := VIDE;
    if RGNS."="( RG, null ) then ECHOUE( "REGION NULLE" ); end if;
    if RGNS."="( RG.all, null ) then ECHOUE( "REGION SANS DONNEES" ); end if;
    E := RG.all.all.E;
    if RG.all.all.T'LENGTH = 0 then									--| RECTANGLE OU VIDE
      if EMPTY_RECT( E ) then
        if E /= ( ( 0, 0 ), ( 0, 0 ) ) then ECHOUE( "REGION VIDE NON NORMALISEE " & IMG_RECT( E ) ); end if;
        return;
      end if;
      if not DANS_GRILLE( E.TOP_LEFT.H, E.TOP_LEFT.V ) or not DANS_GRILLE( E.BOT_RIGHT.H - 1, E.BOT_RIGHT.V - 1 ) then
        ECHOUE( "RECTANGLE HORS GRILLE " & IMG_RECT( E ) );
      end if;
      MODELE_RECT( G, E );
      return;
    end if;
    declare
      T			  : RGNS.TABLE_ELEMENTS	  renames RG.all.all.T;
      I			  : SHORT			  := T'FIRST;
      COUR		  : LIGNE			  := ( others => FALSE );
      V, H, H_PRECEDENT, H_DEBUT : SHORT;
      V_PRECEDENT		  : SHORT			  := SHORT'FIRST;
      PREMIERE		  : BOOLEAN		  := TRUE;
      N			  : NATURAL;
      function LIS return SHORT is
      begin
        if I > T'LAST then ECHOUE( "LECTURE AU DELA DE LA TABLE (" & IMG( LONG( T'LAST ) ) & " VALEURS)" ); end if;
        I := I + 1;
        return T( I - 1 );
      end LIS;
    begin
      V := LIS;
      if V = END_MARK then ECHOUE( "REGION SANS LIGNE MAIS AVEC DONNEES" ); end if;
      loop
        if not PREMIERE and then V <= V_PRECEDENT then ECHOUE( "V NON CROISSANTS EN " & IMG( LONG( I - 1 ) ) ); end if;
        if V < G_MIN or V > G_MAX + 1 then ECHOUE( "V HORS GRILLE :" & SHORT'IMAGE( V ) ); end if;
        if not PREMIERE then										--| LA BANDE PRECEDENTE
          for VV in V_PRECEDENT .. V - 1 loop
            for HH in LIGNE'RANGE loop G( VV, HH ) := COUR( HH ); end loop;
          end loop;
        end if;
        PREMIERE := FALSE; V_PRECEDENT := V;
        N := 0; H_PRECEDENT := SHORT'FIRST;
        loop
          H := LIS;
          exit when H = END_MARK;
          if H <= H_PRECEDENT then ECHOUE( "H NON CROISSANTS EN " & IMG( LONG( I - 1 ) ) ); end if;
          if H < G_MIN or H > G_MAX + 1 then ECHOUE( "H HORS GRILLE :" & SHORT'IMAGE( H ) ); end if;
          N := N + 1; H_PRECEDENT := H;
          if N mod 2 = 1 then
            H_DEBUT := H;
          else
            for HH in H_DEBUT .. H - 1 loop COUR( HH ) := not COUR( HH ); end loop;
          end if;
        end loop;
        if N = 0 then ECHOUE( "LIGNE SANS CHANGEMENT EN V =" & SHORT'IMAGE( V ) ); end if;
        if N mod 2 = 1 then ECHOUE( "NOMBRE IMPAIR DE H EN V =" & SHORT'IMAGE( V ) ); end if;
        V := LIS;
        exit when V = END_MARK;
      end loop;
      if COUR /= LIGNE'( others => FALSE ) then ECHOUE( "REGION NON REFERMEE" ); end if;
      if I - 1 /= T'LAST then
        ECHOUE( "LONGUEUR :" & IMG( LONG( T'LAST - T'FIRST + 1 ) ) & " VALEURS POUR " & IMG( LONG( I - T'FIRST ) ) & " LUES" );
      end if;
    end;
    CADRE_MODELE( G, Q, V_M );
    if V_M then ECHOUE( "REGION VIDE NON NORMALISEE (DONNEES SANS PIXEL)" ); end if;
    if Q /= E then ECHOUE( "CADRE " & IMG_RECT( E ) & " AU LIEU DE " & IMG_RECT( Q ) ); end if;
    if EST_RECTANGLE( G ) then ECHOUE( "RECTANGLE NON NORMALISE (DONNEES INUTILES)" ); end if;
  end DECODE;


  procedure CONTROLE_TOUT is
    G			  : GRILLE;
  begin
    for K in 1 .. NR loop
      begin
        DECODE( R( K ), G );
      exception
        when ECHEC => ECHOUE( "R" & IMG( LONG( K ) ) & " : " & RAISON( 1 .. LR ) );
      end;
      if RGNS."/="( R( K ), null ) and then RGNS."/="( R( K ).all, null ) and then R( K ).all.all.T'LENGTH > TAILLE_MAX then
        TAILLE_MAX := R( K ).all.all.T'LENGTH;
      end if;
      if G /= M( K ) then
        for V in GRILLE'RANGE( 1 ) loop
          for H in GRILLE'RANGE( 2 ) loop
            if G( V, H ) /= M( K )( V, H ) then
              ECHOUE( "R" & IMG( LONG( K ) ) & " : PIXEL (" & IMG( LONG( H ) ) & "," & IMG( LONG( V ) ) & ") "
                      & BOOLEAN'IMAGE( G( V, H ) ) & " AU LIEU DE " & BOOLEAN'IMAGE( M( K )( V, H ) ) );
            end if;
          end loop;
        end loop;
      end if;
    end loop;
  end CONTROLE_TOUT;


  procedure INSET_LIGNE	  ( L :in out LIGNE; D :SHORT ) is						--| [A, B[ DEVIENT [A+D, B-D[ ; FUSION SI D < 0
    SORTIE		  : LIGNE			  := ( others => FALSE );
    H			  : SHORT			  := G_MIN;
    A, B			  : SHORT;
  begin
    while H <= G_MAX loop
      if L( H ) then
        A := H;
        while H <= G_MAX and then L( H ) loop H := H + 1; end loop;
        B := H;
        for HH in A + D .. B - D - 1 loop
          if HH >= G_MIN and HH <= G_MAX then SORTIE( HH ) := TRUE; end if;
        end loop;
      else
        H := H + 1;
      end if;
    end loop;
    L := SORTIE;
  end INSET_LIGNE;


  procedure INSET_MODELE	  ( G :in out GRILLE; DH, DV :SHORT ) is					--| LES LIGNES, PUIS LES COLONNES
    L			  : LIGNE;
  begin
    for V in GRILLE'RANGE( 1 ) loop
      for H in LIGNE'RANGE loop L( H ) := G( V, H ); end loop;
      INSET_LIGNE( L, DH );
      for H in LIGNE'RANGE loop G( V, H ) := L( H ); end loop;
    end loop;
    for H in GRILLE'RANGE( 2 ) loop
      for V in LIGNE'RANGE loop L( V ) := G( V, H ); end loop;
      INSET_LIGNE( L, DV );
      for V in LIGNE'RANGE loop G( V, H ) := L( V ); end loop;
    end loop;
  end INSET_MODELE;


  function  DEBORDE		  ( G :GRILLE; MARGE :SHORT ) return BOOLEAN is					--| DES PIXELS PRES DU BORD DE LA GRILLE
    Q			  : RECT;
    V_M			  : BOOLEAN;
  begin
    CADRE_MODELE( G, Q, V_M );
    if V_M then return FALSE; end if;
    return Q.TOP_LEFT.H < G_MIN + MARGE or Q.TOP_LEFT.V < G_MIN + MARGE
           or Q.BOT_RIGHT.H > G_MAX + 1 - MARGE or Q.BOT_RIGHT.V > G_MAX + 1 - MARGE;
  end DEBORDE;


  procedure QUESTIONS	  ( K :INTEGER ) is								--| PT_IN_RGN, RECT_IN_RGN, EQUAL_RGN, EMPTY_RGN
    Q			  : RECT;
    V_M			  : BOOLEAN;
    J			  : constant INTEGER	  := INTEGER( 1 + HASARD( NR ) );
    P			  : POINT;
    ATTENDU		  : BOOLEAN;
  begin
    CADRE_MODELE( M( K ), Q, V_M );
    if EMPTY_RGN( R( K ) ) /= V_M then ECHOUE( "EMPTY_RGN( R" & IMG( LONG( K ) ) & " )" ); end if;
    if EQUAL_RGN( R( K ), R( J ) ) /= ( M( K ) = M( J ) ) then
      ECHOUE( "EQUAL_RGN( R" & IMG( LONG( K ) ) & ", R" & IMG( LONG( J ) ) & " ) REND " & BOOLEAN'IMAGE( not ( M( K ) = M( J ) ) ) );
    end if;
    for N in 1 .. 40 loop										--| DES POINTS, SOUVENT SUR LES BORDS
      if not V_M and HASARD( 2 ) = 0 then
        P := ( ENTRE( Q.TOP_LEFT.H - 1, Q.BOT_RIGHT.H ), ENTRE( Q.TOP_LEFT.V - 1, Q.BOT_RIGHT.V ) );
      else
        P := ( ENTRE( -25, 90 ), ENTRE( -25, 90 ) );
      end if;
      if not DANS_GRILLE( P.H, P.V ) then P := ( ENTRE( -25, 90 ), ENTRE( -25, 90 ) ); end if;			--| REGION AU BORD DE LA GRILLE
      if PT_IN_RGN( P, R( K ) ) /= M( K )( P.V, P.H ) then
        ECHOUE( "PT_IN_RGN( (" & IMG( LONG( P.H ) ) & "," & IMG( LONG( P.V ) ) & "), R" & IMG( LONG( K ) ) & " ) REND "
                & BOOLEAN'IMAGE( not M( K )( P.V, P.H ) ) );
      end if;
    end loop;
    for N in 1 .. 10 loop										--| VRAI SI UN PIXEL DU RECTANGLE EST DANS LA REGION
      Q := RECT_TIRE;
      ATTENDU := FALSE;
      for V in Q.TOP_LEFT.V .. Q.BOT_RIGHT.V - 1 loop
        for H in Q.TOP_LEFT.H .. Q.BOT_RIGHT.H - 1 loop
          ATTENDU := ATTENDU or M( K )( V, H );
        end loop;
      end loop;
      if RECT_IN_RGN( Q, R( K ) ) /= ATTENDU then
        ECHOUE( "RECT_IN_RGN( " & IMG_RECT( Q ) & ", R" & IMG( LONG( K ) ) & " ) REND " & BOOLEAN'IMAGE( not ATTENDU ) );
      end if;
      declare											--| LES RECTANGLES : SECT_RECT, UNION_RECT, PT_2_RECT,
        B			  : constant RECT		  := RECT_TIRE;					--| EMPTY_RECT
        P1		  : constant POINT		  := ( ENTRE( -25, 90 ), ENTRE( -25, 90 ) );
        P2		  : constant POINT		  := ( ENTRE( -25, 90 ), ENTRE( -25, 90 ) );
        S, U, RP		  : RECT;
        function MAXI ( X, Y :SHORT ) return SHORT is begin if X > Y then return X; end if; return Y; end MAXI;
        function MINI ( X, Y :SHORT ) return SHORT is begin if X < Y then return X; end if; return Y; end MINI;
      begin
        S := ( ( MAXI( Q.TOP_LEFT.H, B.TOP_LEFT.H ), MAXI( Q.TOP_LEFT.V, B.TOP_LEFT.V ) ),
               ( MINI( Q.BOT_RIGHT.H, B.BOT_RIGHT.H ), MINI( Q.BOT_RIGHT.V, B.BOT_RIGHT.V ) ) );
        if S.BOT_RIGHT.H <= S.TOP_LEFT.H or S.BOT_RIGHT.V <= S.TOP_LEFT.V then S := ( ( 0, 0 ), ( 0, 0 ) ); end if;
        if SECT_RECT( Q, B ) /= S then
          ECHOUE( "SECT_RECT( " & IMG_RECT( Q ) & ", " & IMG_RECT( B ) & " ) REND " & IMG_RECT( SECT_RECT( Q, B ) ) );
        end if;
        U := ( ( MINI( Q.TOP_LEFT.H, B.TOP_LEFT.H ), MINI( Q.TOP_LEFT.V, B.TOP_LEFT.V ) ),
               ( MAXI( Q.BOT_RIGHT.H, B.BOT_RIGHT.H ), MAXI( Q.BOT_RIGHT.V, B.BOT_RIGHT.V ) ) );
        if UNION_RECT( Q, B ) /= U then
          ECHOUE( "UNION_RECT( " & IMG_RECT( Q ) & ", " & IMG_RECT( B ) & " ) REND " & IMG_RECT( UNION_RECT( Q, B ) ) );
        end if;
        PT_2_RECT( P1, P2, RP );
        if RP /= ( ( MINI( P1.H, P2.H ), MINI( P1.V, P2.V ) ), ( MAXI( P1.H, P2.H ), MAXI( P1.V, P2.V ) ) ) then
          ECHOUE( "PT_2_RECT REND " & IMG_RECT( RP ) );
        end if;
        if EMPTY_RECT( Q ) /= ( Q.BOT_RIGHT.H <= Q.TOP_LEFT.H or Q.BOT_RIGHT.V <= Q.TOP_LEFT.V ) then
          ECHOUE( "EMPTY_RECT( " & IMG_RECT( Q ) & " )" );
        end if;
      end;
      P := ( ENTRE( -25, 90 ), ENTRE( -25, 90 ) );
      ATTENDU := P.H >= Q.TOP_LEFT.H and P.H < Q.BOT_RIGHT.H and P.V >= Q.TOP_LEFT.V and P.V < Q.BOT_RIGHT.V;
      if PT_IN_RECT( P, Q ) /= ATTENDU then
        ECHOUE( "PT_IN_RECT( (" & IMG( LONG( P.H ) ) & "," & IMG( LONG( P.V ) ) & "), " & IMG_RECT( Q ) & " ) REND "
                & BOOLEAN'IMAGE( not ATTENDU ) );
      end if;
    end loop;
  end QUESTIONS;


  procedure UNE_OPERATION is
    GENRE			  : constant INTEGER	  := INTEGER( HASARD( 13 ) );
    A			  : constant INTEGER	  := INTEGER( 1 + HASARD( NR ) );
    B			  : constant INTEGER	  := INTEGER( 1 + HASARD( NR ) );
    K			  : constant INTEGER	  := INTEGER( 1 + HASARD( NR ) );
    Q			  : RECT;
    GA, GB, G		  : GRILLE;
    D			  : POINT;
    function NOMS return STRING is
    begin
      return " R" & IMG( LONG( A ) ) & ", R" & IMG( LONG( B ) ) & " -> R" & IMG( LONG( K ) );
    end NOMS;
  begin
    COMPTES( GENRE ) := COMPTES( GENRE ) + 1;
    GA := M( A ); GB := M( B );
    case GENRE is
      when 0 =>
        Q := RECT_TIRE;
        NOTE( "RECT_RGN( R" & IMG( LONG( K ) ) & ", " & IMG_RECT( Q ) & " )" );
        RECT_RGN( R( K ), Q );
        MODELE_RECT( M( K ), Q );
      when 1 =>
        NOTE( "SET_EMPTY_RGN( R" & IMG( LONG( K ) ) & " )" );
        SET_EMPTY_RGN( R( K ) );
        M( K ) := VIDE;
      when 2 =>
        if HASARD( 4 ) = 0 then									--| PAR UNE POIGNEE NULLE (COPY_RGN L'ALLOUE)
          declare
            TMP		  : RGN_HDL		  := null;
          begin
            NOTE( "COPY_RGN PAR UNE POIGNEE NULLE" & NOMS );
            COPY_RGN( R( A ), TMP ); COPY_RGN( TMP, R( K ) ); DISPOSE_RGN( TMP );
          end;
        else
          NOTE( "COPY_RGN" & NOMS );
          COPY_RGN( R( A ), R( K ) );
        end if;
        M( K ) := GA;
      when 3 | 4 | 5 | 6 =>
        for V in GRILLE'RANGE( 1 ) loop
          for H in GRILLE'RANGE( 2 ) loop
            case GENRE is
              when 3      => G( V, H ) := GA( V, H ) and GB( V, H );
              when 4      => G( V, H ) := GA( V, H ) or GB( V, H );
              when 5      => G( V, H ) := GA( V, H ) and not GB( V, H );
              when others => G( V, H ) := GA( V, H ) xor GB( V, H );
            end case;
          end loop;
        end loop;
        case GENRE is
          when 3	  => NOTE( "SECT_RGN" & NOMS ); SECT_RGN( R( A ), R( B ), R( K ) );
          when 4	  => NOTE( "UNION_RGN" & NOMS ); UNION_RGN( R( A ), R( B ), R( K ) );
          when 5	  => NOTE( "DIFF_RGN" & NOMS ); DIFF_RGN( R( A ), R( B ), R( K ) );
          when others => NOTE( "XOR_RGN" & NOMS ); XOR_RGN( R( A ), R( B ), R( K ) );
        end case;
        M( K ) := G;
      when 7 =>
        D := ( ENTRE( -10, 10 ), ENTRE( -10, 10 ) );
        G := VIDE;
        for V in GRILLE'RANGE( 1 ) loop
          for H in GRILLE'RANGE( 2 ) loop
            if M( K )( V, H ) then
              if not DANS_GRILLE( H + D.H, V + D.V ) then return; end if;					--| ON NE SORT PAS DE LA GRILLE
              G( V + D.V, H + D.H ) := TRUE;
            end if;
          end loop;
        end loop;
        NOTE( "OFFSET_RGN( R" & IMG( LONG( K ) ) & ", (" & IMG( LONG( D.H ) ) & "," & IMG( LONG( D.V ) ) & ") )" );
        OFFSET_RGN( R( K ), D );
        M( K ) := G;
      when 8 =>
        D := ( ENTRE( -3, 3 ), ENTRE( -3, 3 ) );
        if DEBORDE( M( K ), 4 ) then return; end if;
        NOTE( "INSET_RGN( R" & IMG( LONG( K ) ) & ", (" & IMG( LONG( D.H ) ) & "," & IMG( LONG( D.V ) ) & ") )" );
        INSET_RGN( R( K ), D );
        INSET_MODELE( M( K ), D.H, D.V );
      when 9 =>											--| UNE REGION FAITE DE CADRES : OU EXCLUSIF
        declare											--| DES RECTANGLES
          N		  : constant INTEGER	  := INTEGER( 1 + HASARD( 4 ) );
          GR		  : GRILLE;
        begin
          NOTE( "OPEN_RGN," & INTEGER'IMAGE( N ) & " FRAME_RECT, CLOSE_RGN( R" & IMG( LONG( K ) ) & " )" );
          G := VIDE;
          OPEN_RGN;
          for J in 1 .. N loop
            Q := RECT_TIRE;
            FRAME_RECT( Q );
            if not EMPTY_RECT( Q ) then
              MODELE_RECT( GR, Q );
              for V in GRILLE'RANGE( 1 ) loop
                for H in GRILLE'RANGE( 2 ) loop G( V, H ) := G( V, H ) xor GR( V, H ); end loop;
              end loop;
            end if;
          end loop;
          CLOSE_RGN( R( K ) );
          M( K ) := G;
        end;
      when 10 =>											--| UN CHEMIN FERME EN ESCALIER : (H1,V1) (H2,V1)
        declare											--| (H2,V2) (H3,V2) ... (HN,VN) (H1,VN) (H1,V1). LES
          N		  : constant INTEGER	  := INTEGER( 2 + HASARD( 5 ) );			--| SOMMETS SONT LES POINTS D'INVERSION : UN PIXEL
          HS, VS		  : array ( 1 .. 7 ) of SHORT;						--| EST DEDANS SI LES SOMMETS A SA GAUCHE ET AU
												--| DESSUS SONT EN NOMBRE IMPAIR
          procedure SOMMET ( H, V :SHORT ) is
          begin
            for VV in V .. G_MAX loop
              for HH in H .. G_MAX loop G( VV, HH ) := not G( VV, HH ); end loop;
            end loop;
          end SOMMET;
        begin
          for J in 1 .. N loop HS( J ) := ENTRE( -20, 80 ); VS( J ) := ENTRE( -20, 80 ); end loop;
          NOTE( "OPEN_RGN, CHEMIN DE" & INTEGER'IMAGE( 2 * N ) & " SOMMETS, CLOSE_RGN( R" & IMG( LONG( K ) ) & " )" );
          G := VIDE;
          OPEN_RGN;
          MOVE_TO( ( HS( 1 ), VS( 1 ) ) );
          for J in 1 .. N loop
            if J < N then
              LINE_TO( ( HS( J + 1 ), VS( J ) ) ); LINE_TO( ( HS( J + 1 ), VS( J + 1 ) ) );
              SOMMET( HS( J ), VS( J ) ); SOMMET( HS( J + 1 ), VS( J ) );
            else
              LINE_TO( ( HS( 1 ), VS( N ) ) ); LINE_TO( ( HS( 1 ), VS( 1 ) ) );
              SOMMET( HS( N ), VS( N ) ); SOMMET( HS( 1 ), VS( N ) );
            end if;
          end loop;
          CLOSE_RGN( R( K ) );
          M( K ) := G;
        end;
      when 11 =>
        declare
          PAS		  : constant SHORT		  := ENTRE( 4, 8 );
          LARGEUR		  : constant SHORT		  := ENTRE( 1, PAS - 1 );
          BANDE, TMP	  : RGN_HDL		  := NEW_RGN;
          GV, GH		  : GRILLE		  := VIDE;
          X		  : SHORT			  := ENTRE( -30, -25 );
        begin
          NOTE( "DAMIER DE PAS" & SHORT'IMAGE( PAS ) & " ET DE LARGEUR" & SHORT'IMAGE( LARGEUR ) & " -> R" & IMG( LONG( K ) ) );
          SET_EMPTY_RGN( R( K ) );
          while X + LARGEUR <= 94 loop
            RECT_RGN( BANDE, ( ( X, -30 ), ( X + LARGEUR, 94 ) ) );						--| UNE BANDE VERTICALE
            UNION_RGN( R( K ), BANDE, R( K ) );
            RECT_RGN( BANDE, ( ( -30, X ), ( 94, X + LARGEUR ) ) );						--| UNE BANDE HORIZONTALE
            UNION_RGN( BANDE, TMP, TMP );
            for Y in SHORT range -30 .. 93 loop
              for Z in X .. X + LARGEUR - 1 loop GV( Y, Z ) := TRUE; GH( Z, Y ) := TRUE; end loop;
            end loop;
            X := X + PAS;
          end loop;
          XOR_RGN( R( K ), TMP, R( K ) );
          DISPOSE_RGN( BANDE ); DISPOSE_RGN( TMP );
          for V in GRILLE'RANGE( 1 ) loop
            for H in GRILLE'RANGE( 2 ) loop G( V, H ) := GV( V, H ) xor GH( V, H ); end loop;
          end loop;
          M( K ) := G;
        end;
      when others =>
        NOTE( "QUESTIONS SUR R" & IMG( LONG( K ) ) );
        QUESTIONS( K );
    end case;
  end UNE_OPERATION;


begin
  declare
    package ENTIERS		  is new TEXT_IO.INTEGER_IO( INTEGER );
    F			  : TEXT_IO.FILE_TYPE;
  begin
    TEXT_IO.OPEN( F, TEXT_IO.IN_FILE, "ESSAI_REGIONS.PARAM" );
    ENTIERS.GET( F, NB_GRAINES ); ENTIERS.GET( F, NB_OPS );
    begin
      ENTIERS.GET( F, PREMIERE );									--| FACULTATIVE
    exception
      when TEXT_IO.END_ERROR => null;
    end;
    TEXT_IO.CLOSE( F );
  end;
  TEXT_IO.PUT_LINE( "ESSAI_REGIONS :" & INTEGER'IMAGE( NB_GRAINES ) & " GRAINES DE" & INTEGER'IMAGE( NB_OPS ) & " OPERATIONS" );
  OPEN_PORT( PORT );										--| OPEN_RGN TRAVAILLE DANS LE PORT COURANT
  declare												--| DES POINTEURS MAITRES D'AVANCE : UN BLOC DE
    TAS			  : array ( 1 .. 200 ) of RGN_HDL;						--| POINTEURS MAITRES ALLOUE PENDANT UNE GRAINE RESTE
  begin												--| (CE N'EST PAS UNE FUITE)
    for K in TAS'RANGE loop TAS( K ) := NEW_RGN; end loop;
    for K in TAS'RANGE loop DISPOSE_RGN( TAS( K ) ); end loop;
  end;

  for GRAINE in PREMIERE .. PREMIERE + NB_GRAINES - 1 loop
    GERME := LONG( GRAINE );
    declare
      LIBRE_AVANT		  : constant MEMORY.SBYTES	  := MEMORY.FREE_MEM;
      I			  : INTEGER		  := 0;
    begin
      for K in 1 .. NR loop R( K ) := NEW_RGN; M( K ) := VIDE; end loop;
      NOTE( "NEW_RGN" );
      CONTROLE_TOUT;
      for N in 1 .. NB_OPS loop
        I := N;
        UNE_OPERATION;
        CONTROLE_TOUT;
      end loop;
      for K in 1 .. NR loop DISPOSE_RGN( R( K ) ); end loop;
      if MEMORY."/="( MEMORY.FREE_MEM, LIBRE_AVANT ) then
        I := NB_OPS + 1; NOTE( "FIN DE LA GRAINE" );
        ECHOUE( "FUITE :" & MEMORY.SBYTES'IMAGE( MEMORY."-"( LIBRE_AVANT, MEMORY.FREE_MEM ) ) & " OCTETS" );
      end if;
    exception
      when ECHEC =>
        ECHECS := ECHECS + 1;
        TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( I ) & " : " & DERNIERE( 1 .. LD ) );
        TEXT_IO.PUT_LINE( "  " & RAISON( 1 .. LR ) );
      when CONSTRAINT_ERROR =>
        ECHECS := ECHECS + 1;
        TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( I ) & " : " & DERNIERE( 1 .. LD ) );
        TEXT_IO.PUT_LINE( "  CONSTRAINT_ERROR" );
      when STORAGE_ERROR =>
        ECHECS := ECHECS + 1;
        TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( I ) & " : " & DERNIERE( 1 .. LD ) );
        TEXT_IO.PUT_LINE( "  STORAGE_ERROR" );
    end;
  end loop;

  TEXT_IO.PUT( "OPERATIONS :" );
  for G in COMPTES'RANGE loop TEXT_IO.PUT( NATURAL'IMAGE( COMPTES( G ) ) ); end loop;
  TEXT_IO.NEW_LINE;
  TEXT_IO.PUT_LINE( "PLUS GRANDE REGION :" & NATURAL'IMAGE( TAILLE_MAX ) & " VALEURS" );
  TEXT_IO.PUT_LINE( "BILAN" & NATURAL'IMAGE( ECHECS ) & " ECHEC(S) SUR" & INTEGER'IMAGE( NB_GRAINES ) & " GRAINES DE"
                    & INTEGER'IMAGE( NB_OPS ) & " OPERATIONS" );
  ASM_CODE.SLIT;											--| ARRETER LES TACHES DU SYSTEME (COMME ESSAI_CATALOGUE)
  ASM_CODE.HALTED := TRUE;

exception
  when others =>
    TEXT_IO.PUT_LINE( "ECHEC  EXCEPTION INATTENDUE (VOIR LE MESSAGE QUI SUIT)" );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;
    raise;
end	ESSAI_REGIONS;
