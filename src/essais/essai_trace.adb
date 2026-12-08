--        ESSAI_TRACE                   BANC DU TRACE DE DRAW (LOTS 6C A 6F, ET 6I), SANS BUREAU
--
--        LANCE PAR scripts/essai_trace.sh (SOUS XVFB). LE FICHIER ESSAI_TRACE.PARAM DU REPERTOIRE COURANT DONNE LE
--        NOMBRE DE GRAINES, LE NOMBRE D'OPERATIONS PAR GRAINE ET LA PREMIERE GRAINE.
--
--        LE BANC TRACE DANS UNE ZONE DE L'ECRAN, AU TRAVERS D'UN PORT OUVERT SUR TOUT L'ECRAN, ET GARDE UN MODELE DES
--        PIXELS D'UNE AIRE QUI ENTOURE LA ZONE. LA DECOUPE EST TOUJOURS DANS LA ZONE : LE TOUR DE L'AIRE NE DOIT JAMAIS
--        CHANGER. OPERATIONS TIREES AU HASARD : CADRE, PEINTURE, EFFACEMENT, INVERSION ET REMPLISSAGE DE RECTANGLES,
--        D'OVALES, DE RECTANGLES ARRONDIS ET DE REGIONS ; LIGNES (MOVE_TO, LINE_TO, LINE) ; TAILLE, MOTIF ET MODE DE LA
--        PLUME, MOTIF DU FOND ; DECOUPE ET VISIBILITE RECTANGULAIRES OU QUELCONQUES ; PLUME CACHEE ; CADRES PENDANT
--        OPEN_RGN (LA REGION FERMEE EST COMPAREE AU OU EXCLUSIF DES FORMES). APRES CHAQUE TRACE, LES PIXELS SONT RELUS
--        PAR GET_PIXEL : TOUT LE RECTANGLE DE LA FORME ET DES PIXELS PRIS AU HASARD AILLEURS ; TOUTE L'AIRE DE TEMPS EN
--        TEMPS.
--
--        LE MODELE : UN PIXEL (H, V) EST LE CARRE H .. H + 1, V .. V + 1. LE MOTIF EST ALIGNE SUR L'ECRAN (MOTIF( V MOD 8,
--        H MOD 8 )). L'OVALE : LES PIXELS DONT LE CENTRE EST DANS L'ELLIPSE INSCRITE. LE RECTANGLE ARRONDI : L'OVALE DES
--        COINS PROMENE DANS LE RECTANGLE. LA LIGNE : LE SEGMENT DE BRESENHAM PARCOURU DEPUIS SON BOUT LE PLUS HAUT,
--        CHAQUE PIXEL ELARGI DE LA PLUME. LE CADRE : LA FORME MOINS LA FORME RENTREE DE LA PLUME.
--
-- LOT 6D : POLYGONES (ENREGISTRES PENDANT OPEN_POLY, DEPLACES PAR OFFSET_POLY OU MAP_POLY, PUIS LES CINQ VERBES) ;
-- REGIONS FAITES DE LIGNES OBLIQUES (LINE_TO, LINE OU FRAME_POLY PENDANT OPEN_RGN) ; ARCS (CINQ VERBES, ANGLES
-- QUELCONQUES) ; PT_TO_ANGLE ; MAP_PT, MAP_RECT, MAP_RGN, SCALE_PT ; RANDOM ; STUFF_HEX. LE MODELE DU POLYGONE : UN
-- PIXEL EST DEDANS SI UN NOMBRE IMPAIR D'ARETES PASSENT A GAUCHE DE SON CENTRE, OU DESSUS (LE POLYGONE EST FERME). LE
-- MODELE DE L'ARC : LE CENTRE DU PIXEL, RAPPORTE AU CARRE, EST CLASSE DANS UN SECTEUR D'UN DEGRE [A, A + 1[ PAR SON
-- QUADRANT PUIS EN COMPTANT LES RAYONS QU'IL A PASSES ; LES SINUS VIENNENT D'UNE TABLE CALCULEE PAR LE BANC (SERIE DE
-- TAYLOR), ARRONDIE A 2**-24.
--
-- LOT 6E : UNE GRAINE SUR TROIS, LE PORT TRACE DANS UN PLAN EN MEMOIRE (BORNES MULTIPLES DE 8, LE MOTIF RESTE CALE)
-- REMPLI AU HASARD ; TOUTES LES OPERATIONS Y PASSENT. COPY_BITS DU PLAN DU PORT A LUI-MEME (RECOUVREMENT), D'UN PLAN
-- SOURCE AU PLAN DU PORT, DU PLAN DU PORT A UN PLAN DESTINATION (SANS LA DECOUPE DU PORT) : HUIT MODES, MISE A
-- L'ECHELLE, REGION DE MASQUE, SOURCE QUI DEBORDE DE SON PLAN. COPY_MASK, AVEC UN PLAN DE MASQUE AUX BORNES NEGATIVES.
-- SCROLL_RECT, ET SA REGION A METTRE A JOUR. LE MODELE DU TRANSFERT : LE PIXEL (H, V) DE LA DESTINATION PREND LE
-- PIXEL SOURCE (S.L + (H - D.L) * LARGEUR S / LARGEUR D, DE MEME EN V), S'IL EST DANS SON PLAN (ET SI LE MASQUE Y VAUT
-- 1), SELON LE MODE ; LES VALEURS SOURCE SONT CELLES D'AVANT LE TRANSFERT. LE MODELE DU DEFILEMENT : LES PIXELS VUS DE
-- R (DECOUPE, VISIBILITE) DONT LA SOURCE (H - DH, V - DV) EST VUE LA RECOIVENT ; LES AUTRES PRENNENT LE MOTIF DU FOND
-- ET FORMENT LA REGION A METTRE A JOUR.
--
-- LOT 6F : LE TEXTE (DRAW_STRING, DRAW_CHAR, DRAW_TEXT) EN CHICAGO, GENEVA, MONACO OU UNE POLICE ABSENTE (REMPLACEE),
-- DANS LES HUIT MODES, AVEC STYLES, SPACE_EXTRA, CARACTERES ABSENTS DE LA POLICE ET PLUME PARFOIS CACHEE ; L'AVANCE DE
-- LA PLUME, STRING_WIDTH, CHAR_WIDTH ET GET_FONT_INFO. L'ORIGINE DU PORT DEPLACEE PAR SET_ORIGIN (LA DECOUPE SUIT) AVANT
-- UN TRACE. MOVE_PORT_TO, PORT_SIZE, LOCAL_TO_GLOBAL ET GLOBAL_TO_LOCAL. UN CURSEUR TIRE AU HASARD, MONTRE PUIS CACHE A
-- LA SOURIS. LE MODELE DU TEXTE : LES DESSINS DES CARACTERES, LUS DANS LA POLICE, SONT POSES EN OU DANS UN PLAN D'ENCRE,
-- LEURS RECTANGLES DANS UN PLAN DE CADRE ; PUIS LE GRAS ETALE D'UNE COLONNE, L'ITALIQUE DECALE LA LIGNE V DE
-- PLANCHER( -V / 2 ), LE CONTOUR GARDE L'ELARGI (UN POINT DANS TOUS LES SENS, ET POUR L'OMBRE L'ELARGI DECALE EN BAS A
-- DROITE) MOINS LE DESSIN, LE SOULIGNE TRACE LA LIGNE 1 SOUS LA BASE SAUF A UN POINT DE L'ENCRE ; LE PIXEL DU CADRE
-- PREND L'ENCRE SELON LE MODE. LE CURSEUR : ( ECRAN ET NON MASQUE ) OU EXCLUSIF DESSIN.

with TEXT_IO;
with UNCHECKED_CONVERSION;
with ASM_CODE, TYPES, MEMORY, KALINDA;
use  TYPES, KALINDA;

          procedure		ESSAI_TRACE	is

  use DRAW;

  ZONE			  : constant RECT		  := ( ( H => 120, V => 100 ), ( H => 280, V => 220 ) );
  AH1			  : constant SHORT		  := 96;						--| L'AIRE DU MODELE
  AH2			  : constant SHORT		  := 303;
  AV1			  : constant SHORT		  := 76;
  AV2			  : constant SHORT		  := 243;
  type GRILLE		  is array ( SHORT range AV1 .. AV2, SHORT range AH1 .. AH2 ) of BOOLEAN;
  pragma PACK( GRILLE );
  VIDE			  : constant GRILLE		  := ( others => ( others => FALSE ) );
  type LIGNE		  is array ( SHORT range <> ) of BOOLEAN;

  ECRAN			  : GRILLE;								--| LE MODELE DE L'ECRAN
  DECOUPE, VISIBLE		  : GRILLE;								--| LEURS PIXELS DANS L'AIRE
  PORT			  : GRAF_PORT		  := null;
  CLIP, VIS		  : RGN_HDL		  := null;

  type GENRE_MOTIF		  is range 0 .. 4;
  PLUME_TAILLE		  : POINT			  := ( 1, 1 );
  PLUME_MODE		  : TRANSFER_MODE		  := SRC_COPY;
  PLUME_MOTIF, FOND, REMPLI	  : PATTERN		  := PAT_BLACK;
  PLUME_LIEU		  : POINT			  := ( 0, 0 );

  GERME			  : LONG			  := 1;
  NB_GRAINES, NB_OPS	  : INTEGER		  := 1;
  PREMIERE		  : INTEGER		  := 1;
  ECHECS			  : NATURAL		  := 0;
  ECHEC			  : exception;
  RAISON			  : STRING( 1 .. 200 );
  LR			  : NATURAL		  := 0;
  DERNIERE		  : STRING( 1 .. 200 );
  LD			  : NATURAL		  := 0;
  COMPTES			  : array ( 0 .. 26 ) of NATURAL := ( others => 0 );
  PIXELS_LUS		  : LONG			  := 0;
  GRAINE_RANDOM		  : LONG_LONG		  := 1;						--| LOT 6D : LA GRAINE QUE RANDOM DOIT AVOIR
  type TABLE_SINUS_B	  is array ( LONG range 0 .. 90 ) of LONG_LONG;
  SINUS_B			  : TABLE_SINUS_B;								--| LOT 6D : SIN( K DEGRES ) * 2**24, CALCULE PAR LE BANC
  type POINTS		  is array ( 1 .. 12 ) of POINT;
  type TABLE_POINTS		  is array ( 1 .. 400 ) of POINT;
  subtype PLAN_MEMOIRE	  is BITS_PLANE( 72 .. 247, 96 .. 303 );					--| LOT 6E : LE PLAN DU PORT DES GRAINES EN MEMOIRE (IL CONTIENT
  subtype PLAN_SOURCE	  is BITS_PLANE( 300 .. 359, 400 .. 479 );					--| L'AIRE), UN PLAN SOURCE, UN PLAN DE MASQUE ET UN PLAN
  subtype PLAN_MASQUE	  is BITS_PLANE( -20 .. 39, -30 .. 49 );					--| DESTINATION (CE DERNIER AUX COORDONNEES DE L'AIRE : LES
  subtype PLAN_DEST		  is BITS_PLANE( 96 .. 199, 136 .. 263 );					--| REGIONS DU BANC Y SERVENT DE MASQUE)
  MEMOIRE, MEMOIRE_AVANT	  : PLAN_MEMOIRE;
  SOURCE_M		  : PLAN_SOURCE;
  MASQUE_M		  : PLAN_MASQUE;
  DEST_M, DEST_ATTENDU	  : PLAN_DEST;
  BITS_ECRAN		  : BIT_MAP;								--| LE PLAN DU PORT, A L'ECRAN
  EN_MEMOIRE		  : BOOLEAN		  := FALSE;					--| LA GRAINE TRACE DANS MEMOIRE
  GRAINES_EN_MEMOIRE	  : NATURAL		  := 0;
  ECRAN_AVANT		  : GRILLE;
  MEMOIRE_BORNES		  : constant RECT		  := ( ( H => 96, V => 72 ), ( H => 304, V => 248 ) );
  type GENRE_PLAN		  is ( DU_PORT, DE_SOURCE, DE_MASQUE, DE_DESTINATION );
  type PLAN_TEXTE		  is array ( SHORT range -40 .. 40, SHORT range -80 .. 440 ) of BOOLEAN;		--| LOT 6F : LE MODELE DU
  pragma PACK( PLAN_TEXTE );										--| TEXTE, PAR RAPPORT A LA PLUME DE DEPART
  ENCRE_T, CADRE_T, TEMP_T	  : PLAN_TEXTE;


  function  HASARD		  ( N :LONG ) return LONG is
    HI			  : constant LONG		  := GERME / 127_773;
    LO			  : constant LONG		  := GERME mod 127_773;
  begin
    GERME := 16_807 * LO - 2_836 * HI;
    if GERME <= 0 then GERME := GERME + 2_147_483_647; end if;
    return GERME mod N;
  end HASARD;

  function  ENTRE		  ( A, B :SHORT ) return SHORT is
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

  function  DANS_AIRE	  ( H, V :SHORT ) return BOOLEAN is
  begin
    return H >= AH1 and H <= AH2 and V >= AV1 and V <= AV2;
  end DANS_AIRE;

  function  RECT_TIRE	  ( MARGE :SHORT ) return RECT is						--| AUTOUR DE LA ZONE, PARFOIS VIDE
    H1			  : constant SHORT		  := ENTRE( ZONE.TOP_LEFT.H - MARGE, ZONE.BOT_RIGHT.H + MARGE - 4 );
    V1			  : constant SHORT		  := ENTRE( ZONE.TOP_LEFT.V - MARGE, ZONE.BOT_RIGHT.V + MARGE - 4 );
  begin
    if HASARD( 15 ) = 0 then return ( ( H1, V1 ), ( H1 - ENTRE( 0, 3 ), V1 + ENTRE( -3, 3 ) ) ); end if;
    return ( ( H1, V1 ), ( H1 + ENTRE( 1, 70 ), V1 + ENTRE( 1, 60 ) ) );
  end RECT_TIRE;

  function  MOTIF_TIRE	  return PATTERN is
    M			  : PATTERN;
  begin
    case HASARD( 6 ) is
      when 0      => return PAT_BLACK;
      when 1      => return PAT_WHITE;
      when 2      => return PAT_GRAY;
      when 3      => return PAT_LTGRAY;
      when others =>
        for I in PATTERN'RANGE( 1 ) loop
          for J in PATTERN'RANGE( 2 ) loop M( I, J ) := HASARD( 2 ) = 0; end loop;
        end loop;
        return M;
    end case;
  end MOTIF_TIRE;

  function  APPLIQUE	  ( D, P :BOOLEAN; MODE :TRANSFER_MODE ) return BOOLEAN is
  begin
    case MODE is
      when SRC_COPY	    => return P;
      when SRC_OR	    => return D or P;
      when SRC_XOR	    => return D xor P;
      when SRC_BIC	    => return D and not P;
      when NOT_SRC_COPY => return not P;
      when NOT_SRC_OR   => return D or not P;
      when NOT_SRC_XOR  => return D xor not P;
      when NOT_SRC_BIC  => return D and P;
    end case;
  end APPLIQUE;

  -- LES FORMES DU MODELE ------------------------------------------------------------------------------------------

  procedure MODELE_RECT	  ( G :in out GRILLE; Q :RECT ) is
  begin
    G := VIDE;
    for V in GRILLE'RANGE( 1 ) loop
      for H in GRILLE'RANGE( 2 ) loop
        G( V, H ) := H >= Q.TOP_LEFT.H and H < Q.BOT_RIGHT.H and V >= Q.TOP_LEFT.V and V < Q.BOT_RIGHT.V;
      end loop;
    end loop;
  end MODELE_RECT;

  function  DANS_OVALE	  ( Q :RECT; H, V :SHORT ) return BOOLEAN is					--| LE CENTRE DU PIXEL DANS L'ELLIPSE
    W			  : constant LONG_LONG	  := LONG_LONG( Q.BOT_RIGHT.H - Q.TOP_LEFT.H );
    HT			  : constant LONG_LONG	  := LONG_LONG( Q.BOT_RIGHT.V - Q.TOP_LEFT.V );
    X			  : constant LONG_LONG	  := 2 * LONG_LONG( H ) + 1 - LONG_LONG( Q.TOP_LEFT.H ) - LONG_LONG( Q.BOT_RIGHT.H );
    Y			  : constant LONG_LONG	  := 2 * LONG_LONG( V ) + 1 - LONG_LONG( Q.TOP_LEFT.V ) - LONG_LONG( Q.BOT_RIGHT.V );
  begin
    if W <= 0 or HT <= 0 then return FALSE; end if;
    return X * X * HT * HT + Y * Y * W * W <= W * W * HT * HT;
  end DANS_OVALE;

  procedure MODELE_OVALE	  ( G :in out GRILLE; Q :RECT ) is
  begin
    for V in GRILLE'RANGE( 1 ) loop
      for H in GRILLE'RANGE( 2 ) loop G( V, H ) := DANS_OVALE( Q, H, V ); end loop;
    end loop;
  end MODELE_OVALE;

  procedure MODELE_ARRONDI	  ( G :in out GRILLE; Q :RECT; LARGEUR, HAUTEUR :SHORT ) is				--| L'OVALE DES COINS PROMENE
    W			  : constant SHORT		  := Q.BOT_RIGHT.H - Q.TOP_LEFT.H;
    HT			  : constant SHORT		  := Q.BOT_RIGHT.V - Q.TOP_LEFT.V;
    OW			  : SHORT			  := LARGEUR;
    OH			  : SHORT			  := HAUTEUR;
  begin
    G := VIDE;
    if W <= 0 or HT <= 0 then return; end if;
    if OW > W then OW := W; end if;
    if OH > HT then OH := HT; end if;
    if OW <= 0 or OH <= 0 then MODELE_RECT( G, Q ); return; end if;
    declare
      PETIT		  : constant RECT		  := ( Q.TOP_LEFT, ( H => Q.TOP_LEFT.H + OW, V => Q.TOP_LEFT.V + OH ) );
      AO, BO		  : array ( Q.TOP_LEFT.V .. Q.TOP_LEFT.V + OH - 1 ) of SHORT;			--| LES BOUTS DES LIGNES DE L'OVALE
    begin
      for VO in AO'RANGE loop
        AO( VO ) := SHORT'LAST; BO( VO ) := SHORT'FIRST;
        for HO in Q.TOP_LEFT.H .. Q.TOP_LEFT.H + OW - 1 loop
          if DANS_OVALE( PETIT, HO, VO ) then
            if HO < AO( VO ) then AO( VO ) := HO; end if;
            if HO + 1 > BO( VO ) then BO( VO ) := HO + 1; end if;
          end if;
        end loop;
      end loop;
      for V in GRILLE'RANGE( 1 ) loop
        for H in GRILLE'RANGE( 2 ) loop
          for DY in 0 .. HT - OH loop
            if V - DY in AO'RANGE then
              if H >= AO( V - DY ) and H < BO( V - DY ) + ( W - OW ) then G( V, H ) := TRUE; end if;
            end if;
          end loop;
        end loop;
      end loop;
    end;
  end MODELE_ARRONDI;

  procedure MOINS		  ( A :in out GRILLE; B :GRILLE ) is
  begin
    for V in GRILLE'RANGE( 1 ) loop
      for H in GRILLE'RANGE( 2 ) loop A( V, H ) := A( V, H ) and not B( V, H ); end loop;
    end loop;
  end MOINS;

  procedure RENTRE		  ( Q :in out RECT; DH, DV :SHORT ) is						--| INSET_RECT DU MODELE
  begin
    Q := ( ( H => Q.TOP_LEFT.H + DH, V => Q.TOP_LEFT.V + DV ), ( H => Q.BOT_RIGHT.H - DH, V => Q.BOT_RIGHT.V - DV ) );
    if Q.BOT_RIGHT.H <= Q.TOP_LEFT.H or Q.BOT_RIGHT.V <= Q.TOP_LEFT.V then Q := ( ( 0, 0 ), ( 0, 0 ) ); end if;
  end RENTRE;

  function  MINI		  ( A, B :SHORT ) return SHORT is begin if A < B then return A; end if; return B; end MINI;
  function  MAXI		  ( A, B :SHORT ) return SHORT is begin if A > B then return A; end if; return B; end MAXI;

  function  VIDE_RECT	  ( Q :RECT ) return BOOLEAN is
  begin
    return Q.BOT_RIGHT.H <= Q.TOP_LEFT.H or Q.BOT_RIGHT.V <= Q.TOP_LEFT.V;
  end VIDE_RECT;

  procedure ERODE_LIGNE	  ( L :in out LIGNE; D :SHORT ) is						--| [A, B[ DEVIENT [A + D, B - D[
    SORTIE		  : LIGNE( L'RANGE )	  := ( others => FALSE );
    I			  : SHORT			  := L'FIRST;
    A, B			  : SHORT;
  begin
    while I <= L'LAST loop
      if L( I ) then
        A := I;
        while I <= L'LAST and then L( I ) loop I := I + 1; end loop;
        B := I;
        for K in A + D .. B - D - 1 loop
          if K in L'RANGE then SORTIE( K ) := TRUE; end if;
        end loop;
      else
        I := I + 1;
      end if;
    end loop;
    L := SORTIE;
  end ERODE_LIGNE;

  procedure ERODE		  ( G :in out GRILLE; DH, DV :SHORT ) is					--| INSET_RGN DU MODELE : LIGNES, PUIS COLONNES
    LH			  : LIGNE( GRILLE'RANGE( 2 ) );
    LV			  : LIGNE( GRILLE'RANGE( 1 ) );
  begin
    for V in GRILLE'RANGE( 1 ) loop
      for H in LH'RANGE loop LH( H ) := G( V, H ); end loop;
      ERODE_LIGNE( LH, DH );
      for H in LH'RANGE loop G( V, H ) := LH( H ); end loop;
    end loop;
    for H in GRILLE'RANGE( 2 ) loop
      for V in LV'RANGE loop LV( V ) := G( V, H ); end loop;
      ERODE_LIGNE( LV, DV );
      for V in LV'RANGE loop G( V, H ) := LV( V ); end loop;
    end loop;
  end ERODE;

  procedure MODELE_LIGNE	  ( G :in out GRILLE; P0, P1 :POINT; PW, PH :SHORT ) is				--| BRESENHAM ET LA PLUME
    A, B			  : POINT;
    X, Y			  : SHORT;
    SX			  : SHORT			  := 1;
    DX, DY, ERR, E2		  : LONG;
  begin
    G := VIDE;
    if PW <= 0 or PH <= 0 then return; end if;
    if P0.V < P1.V or ( P0.V = P1.V and P0.H <= P1.H ) then A := P0; B := P1; else A := P1; B := P0; end if;
    X := A.H; Y := A.V;
    DX := abs( LONG( B.H ) - LONG( A.H ) ); DY := -( LONG( B.V ) - LONG( A.V ) );
    if B.H < A.H then SX := -1; end if;
    ERR := DX + DY;
    loop
      for VV in Y .. Y + PH - 1 loop
        for HH in X .. X + PW - 1 loop
          if DANS_AIRE( HH, VV ) then G( VV, HH ) := TRUE; end if;
        end loop;
      end loop;
      exit when X = B.H and Y = B.V;
      E2 := 2 * ERR;
      if E2 >= DY then ERR := ERR + DY; X := X + SX; end if;
      if E2 <= DX then ERR := ERR + DX; Y := Y + 1; end if;
    end loop;
  end MODELE_LIGNE;

  -- LES REGIONS ---------------------------------------------------------------------------------------------------

  procedure REGION_TIREE	  ( RG :in out RGN_HDL; G :in out GRILLE; DANS :RECT ) is				--| UNION, OU EXCLUSIF OU DIFFERENCE DE
    N			  : constant INTEGER	  := INTEGER( 1 + HASARD( 4 ) );			--| RECTANGLES DANS LE RECTANGLE DONNE
    T			  : RGN_HDL		  := NEW_RGN;
    GT			  : GRILLE;
    Q			  : RECT;
    function UN_RECT return RECT is
      H1			  : constant SHORT		  := ENTRE( DANS.TOP_LEFT.H, DANS.BOT_RIGHT.H - 1 );
      V1			  : constant SHORT		  := ENTRE( DANS.TOP_LEFT.V, DANS.BOT_RIGHT.V - 1 );
    begin
      return ( ( H1, V1 ), ( ENTRE( H1 + 1, DANS.BOT_RIGHT.H ), ENTRE( V1 + 1, DANS.BOT_RIGHT.V ) ) );
    end UN_RECT;
  begin
    Q := UN_RECT; RECT_RGN( RG, Q ); MODELE_RECT( G, Q );
    for K in 2 .. N loop
      Q := UN_RECT; RECT_RGN( T, Q ); MODELE_RECT( GT, Q );
      case HASARD( 3 ) is
        when 0	=> UNION_RGN( RG, T, RG );
                       for V in GRILLE'RANGE( 1 ) loop for H in GRILLE'RANGE( 2 ) loop G( V, H ) := G( V, H ) or GT( V, H ); end loop; end loop;
        when 1	=> XOR_RGN( RG, T, RG );
                       for V in GRILLE'RANGE( 1 ) loop for H in GRILLE'RANGE( 2 ) loop G( V, H ) := G( V, H ) xor GT( V, H ); end loop; end loop;
        when others => DIFF_RGN( RG, T, RG );
                       for V in GRILLE'RANGE( 1 ) loop for H in GRILLE'RANGE( 2 ) loop G( V, H ) := G( V, H ) and not GT( V, H ); end loop; end loop;
      end case;
    end loop;
    DISPOSE_RGN( T );
  end REGION_TIREE;

  procedure DECODE		  ( RG :RGN_HDL; G :in out GRILLE ) is						--| PAR LA PARITE DES POINTS D'INVERSION
    COUR			  : LIGNE( GRILLE'RANGE( 2 ) )  := ( others => FALSE );
    I			  : SHORT;
    V, VN, H, H2		  : SHORT;
  begin
    G := VIDE;
    if EMPTY_RGN( RG ) then return; end if;
    if RG.all.all.T'LENGTH = 0 then MODELE_RECT( G, RG.all.all.E ); return; end if;
    I := RG.all.all.T'FIRST;
    V := RG.all.all.T( I );
    while V /= END_MARK loop
      I := I + 1;
      loop
        H := RG.all.all.T( I ); I := I + 1;
        exit when H = END_MARK;
        H2 := RG.all.all.T( I ); I := I + 1;
        for K in H .. H2 - 1 loop
          if K in COUR'RANGE then COUR( K ) := not COUR( K ); end if;
        end loop;
      end loop;
      VN := RG.all.all.T( I );
      if VN /= END_MARK then
        for VV in V .. VN - 1 loop
          if VV in GRILLE'RANGE( 1 ) then
            for K in COUR'RANGE loop G( VV, K ) := COUR( K ); end loop;
          end if;
        end loop;
      end if;
      V := VN;
    end loop;
  end DECODE;

  -- LE TRACE DU MODELE ET LE CONTROLE -----------------------------------------------------------------------------

  procedure TRACE_MODELE	  ( FORME :GRILLE; MO :PATTERN; MODE :TRANSFER_MODE ) is
  begin
    for V in GRILLE'RANGE( 1 ) loop
      for H in GRILLE'RANGE( 2 ) loop
        if FORME( V, H ) and DECOUPE( V, H ) and VISIBLE( V, H ) then
          ECRAN( V, H ) := APPLIQUE( ECRAN( V, H ), MO( V mod 8, H mod 8 ), MODE );
        end if;
      end loop;
    end loop;
  end TRACE_MODELE;

  procedure CONTROLE_PIXEL	  ( H, V :SHORT ) is
  begin
    PIXELS_LUS := PIXELS_LUS + 1;
    if GET_PIXEL( H, V ) /= ECRAN( V, H ) then
      ECHOUE( "PIXEL (" & IMG( LONG( H ) ) & "," & IMG( LONG( V ) ) & ") " & BOOLEAN'IMAGE( not ECRAN( V, H ) ) & " AU LIEU DE "
              & BOOLEAN'IMAGE( ECRAN( V, H ) ) );
    end if;
  end CONTROLE_PIXEL;

  procedure CONTROLE	  ( Q :RECT; TOUT :BOOLEAN ) is						--| LE RECTANGLE Q, PUIS DU HASARD (OU TOUTE L'AIRE)
  begin
    if TOUT then
      for V in GRILLE'RANGE( 1 ) loop
        for H in GRILLE'RANGE( 2 ) loop CONTROLE_PIXEL( H, V ); end loop;
      end loop;
      return;
    end if;
    for V in Q.TOP_LEFT.V - 1 .. Q.BOT_RIGHT.V loop
      for H in Q.TOP_LEFT.H - 1 .. Q.BOT_RIGHT.H loop
        if DANS_AIRE( H, V ) then CONTROLE_PIXEL( H, V ); end if;
      end loop;
    end loop;
    for N in 1 .. 150 loop CONTROLE_PIXEL( ENTRE( AH1, AH2 ), ENTRE( AV1, AV2 ) ); end loop;
  end CONTROLE;

  function  VERBE_TIRE	  return INTEGER is
  begin
    return INTEGER( HASARD( 5 ) );									--| CADRE, PEINTURE, EFFACEMENT, INVERSION, REMPLISSAGE
  end VERBE_TIRE;

  function  NOM_VERBE	  ( N :INTEGER ) return STRING is
  begin
    case N is
      when 0 => return "FRAME";  when 1 => return "PAINT";	when 2 => return "ERASE";
      when 3 => return "INVERT"; when others => return "FILL";
    end case;
  end NOM_VERBE;

  procedure TRACE_VERBE	  ( VERBE :INTEGER; FORME_PLEINE, FORME_CADRE :GRILLE ) is				--| LE MODELE DU VERBE
  begin
    case VERBE is
      when 0      => TRACE_MODELE( FORME_CADRE, PLUME_MOTIF, PLUME_MODE );
      when 1      => TRACE_MODELE( FORME_PLEINE, PLUME_MOTIF, PLUME_MODE );
      when 2      => TRACE_MODELE( FORME_PLEINE, FOND, SRC_COPY );
      when 3      => TRACE_MODELE( FORME_PLEINE, PAT_BLACK, SRC_XOR );
      when others => TRACE_MODELE( FORME_PLEINE, REMPLI, SRC_COPY );
    end case;
  end TRACE_VERBE;

  function  PLUME_NULLE	  return BOOLEAN is
  begin
    return PLUME_TAILLE.H <= 0 or PLUME_TAILLE.V <= 0;
  end PLUME_NULLE;

  -- LOT 6D : POLYGONES, ARCS, REPORTS ------------------------------------------------------------------------------

  procedure CALCULE_SINUS is										--| SIN( K DEGRES ) * 2**24 ARRONDI, PAR LA SERIE DE TAYLOR
    X, TERME, SOMME		  : LONG_FLOAT;
  begin
    for K in SINUS_B'RANGE loop
      X := LONG_FLOAT( K ) * 3.14159_26535_89793_23846 / 180.0;
      TERME := X; SOMME := X;
      for N in 1 .. 15 loop
        TERME := -TERME * X * X / LONG_FLOAT( ( 2 * N ) * ( 2 * N + 1 ) );
        SOMME := SOMME + TERME;
      end loop;
      SINUS_B( K ) := LONG_LONG( SOMME * 16_777_216.0 );
    end loop;
  end CALCULE_SINUS;

  procedure RAYON_B ( A :LONG; X, Y :out LONG_LONG ) is							--| LA DIRECTION DE L'ANGLE A, Y VERS LE HAUT
    M			  : constant LONG		  := A mod 360;
  begin
    if M < 90 then X := SINUS_B( M ); Y := SINUS_B( 90 - M );
    elsif M < 180 then X := SINUS_B( 180 - M ); Y := -SINUS_B( M - 90 );
    elsif M < 270 then X := -SINUS_B( M - 180 ); Y := -SINUS_B( 270 - M );
    else X := -SINUS_B( 360 - M ); Y := SINUS_B( M - 270 ); end if;
  end RAYON_B;

  function CLASSE ( PX, PY :LONG_LONG ) return LONG is							--| LE SECTEUR [A, A + 1[ DU POINT : SON QUADRANT, PUIS LES RAYONS
    Q, C			  : LONG;									--| QU'IL A PASSES (OU QUI LE PORTENT) ; -1 AU CENTRE
    X, Y, CW, D		  : LONG_LONG;
  begin
    if PX = 0 and PY = 0 then return -1; end if;
    if PX >= 0 and PY > 0 then Q := 0;
    elsif PX > 0 then Q := 1;
    elsif PY < 0 then Q := 2;
    else Q := 3; end if;
    C := 90 * Q;
    for K in LONG range 1 .. 89 loop
      RAYON_B( 90 * Q + K, X, Y );
      CW := Y * PX - X * PY; D := X * PX + Y * PY;
      if CW > 0 or ( CW = 0 and D > 0 ) then C := C + 1; end if;
    end loop;
    return C;
  end CLASSE;

  function DANS_ARC ( Q :RECT; DEBUT, ETENDUE :SHORT; H, V :SHORT ) return BOOLEAN is				--| LE CENTRE DU PIXEL DANS LE SECTEUR
    W			  : constant LONG_LONG	  := LONG_LONG( Q.BOT_RIGHT.H ) - LONG_LONG( Q.TOP_LEFT.H );
    HT			  : constant LONG_LONG	  := LONG_LONG( Q.BOT_RIGHT.V ) - LONG_LONG( Q.TOP_LEFT.V );
    A			  : LONG			  := LONG( DEBUT );
    S			  : LONG			  := LONG( ETENDUE );
    C			  : LONG;
  begin
    if S = 0 then return FALSE; end if;
    if S < 0 then A := A + S; S := -S; end if;
    if S >= 360 then return TRUE; end if;
    C := CLASSE( ( 2 * LONG_LONG( H ) + 1 - LONG_LONG( Q.TOP_LEFT.H ) - LONG_LONG( Q.BOT_RIGHT.H ) ) * HT,
                 ( LONG_LONG( Q.TOP_LEFT.V ) + LONG_LONG( Q.BOT_RIGHT.V ) - 1 - 2 * LONG_LONG( V ) ) * W );
    if C = -1 then return S > 180; end if;								--| LE PIXEL CENTRAL : SEULEMENT PLUS D'UN DEMI-TOUR
    return ( C - A ) mod 360 < S;
  end DANS_ARC;

  procedure MODELE_ARC ( PLEINE, CADRE :in out GRILLE; Q :RECT; DEBUT, ETENDUE :SHORT ) is			--| L'OVALE ET SON ANNEAU, DANS LE SECTEUR
    QI			  : RECT			  := Q;
    INT			  : GRILLE;
  begin
    MODELE_OVALE( PLEINE, Q );
    if VIDE_RECT( Q ) or ETENDUE = 0 then PLEINE := VIDE; CADRE := VIDE; return; end if;
    for V in GRILLE'RANGE( 1 ) loop
      for H in GRILLE'RANGE( 2 ) loop
        if PLEINE( V, H ) and then not DANS_ARC( Q, DEBUT, ETENDUE, H, V ) then PLEINE( V, H ) := FALSE; end if;
      end loop;
    end loop;
    CADRE := PLEINE;
    if PLUME_NULLE then CADRE := VIDE; return; end if;
    RENTRE( QI, PLUME_TAILLE.H, PLUME_TAILLE.V );
    if not VIDE_RECT( QI ) then MODELE_OVALE( INT, QI ); MOINS( CADRE, INT ); end if;
  end MODELE_ARC;

  procedure MODELE_POLYGONE ( G :in out GRILLE; PT :POINTS; N :NATURAL ) is					--| PARITE DES ARETES A GAUCHE DU CENTRE DU PIXEL OU
    A, B			  : POINT;								--| DESSUS (DU DERNIER POINT AU PREMIER COMPRIS)
    NB			  : NATURAL;
    DEN			  : LONG_LONG;
  begin
    for V in GRILLE'RANGE( 1 ) loop
      for H in GRILLE'RANGE( 2 ) loop
        NB := 0;
        for K in 1 .. N loop
          A := PT( K );
          if K < N then B := PT( K + 1 ); else B := PT( 1 ); end if;
          if A.V > B.V then
            declare
              T		  : constant POINT		  := A;
            begin
              A := B; B := T;
            end;
          end if;
          if A.V <= V and V < B.V then									--| L'ARETE COUPE LA LIGNE DES CENTRES V + 1/2 EN
            DEN := LONG_LONG( B.V ) - LONG_LONG( A.V );							--| A.H + (B.H - A.H)(V + 1/2 - A.V) / DEN <= H + 1/2 ?
            if 2 * DEN * LONG_LONG( A.H ) + ( LONG_LONG( B.H ) - LONG_LONG( A.H ) ) * ( 2 * ( LONG_LONG( V ) - LONG_LONG( A.V ) ) + 1 )
               <= ( 2 * LONG_LONG( H ) + 1 ) * DEN then
              NB := NB + 1;
            end if;
          end if;
        end loop;
        G( V, H ) := NB mod 2 = 1;
      end loop;
    end loop;
  end MODELE_POLYGONE;

  function PLANCHER_B ( A, B :LONG_LONG ) return LONG_LONG is
    X			  : LONG_LONG		  := A;
    Y			  : LONG_LONG		  := B;
  begin
    if Y < 0 then X := -X; Y := -Y; end if;
    if X >= 0 then return X / Y; end if;
    return -( ( -X + Y - 1 ) / Y );
  end PLANCHER_B;

  function REPORTE ( X, S1, S2, D1, D2 :SHORT ) return SHORT is						--| X DE [S1, S2] SUR [D1, D2] ; SOURCE SANS LARGEUR : TRANSLATION
  begin
    if S1 = S2 then return SHORT( LONG_LONG( D1 ) + LONG_LONG( X ) - LONG_LONG( S1 ) ); end if;
    return SHORT( LONG_LONG( D1 ) + PLANCHER_B( ( LONG_LONG( X ) - LONG_LONG( S1 ) ) * ( LONG_LONG( D2 ) - LONG_LONG( D1 ) ),
                                                LONG_LONG( S2 ) - LONG_LONG( S1 ) ) );
  end REPORTE;

  function REPORTE_PT ( P :POINT; S, D :RECT ) return POINT is
  begin
    return ( H => REPORTE( P.H, S.TOP_LEFT.H, S.BOT_RIGHT.H, D.TOP_LEFT.H, D.BOT_RIGHT.H ),
             V => REPORTE( P.V, S.TOP_LEFT.V, S.BOT_RIGHT.V, D.TOP_LEFT.V, D.BOT_RIGHT.V ) );
  end REPORTE_PT;

  function IMG_PT ( P :POINT ) return STRING is
  begin
    return "(" & IMG( LONG( P.H ) ) & "," & IMG( LONG( P.V ) ) & ")";
  end IMG_PT;

  function DANS_L_AIRE ( Q :RECT ) return RECT is								--| Q RAMENE A L'AIRE (POUR LE CONTROLE D'UNE GRANDE FORME)
    R			  : RECT			  := Q;
  begin
    if R.TOP_LEFT.H < AH1 then R.TOP_LEFT.H := AH1; end if;
    if R.TOP_LEFT.V < AV1 then R.TOP_LEFT.V := AV1; end if;
    if R.BOT_RIGHT.H > AH2 + 1 then R.BOT_RIGHT.H := AH2 + 1; end if;
    if R.BOT_RIGHT.V > AV2 + 1 then R.BOT_RIGHT.V := AV2 + 1; end if;
    return R;
  end DANS_L_AIRE;

  function RECT_MODERE ( SOURCE :BOOLEAN ) return RECT is							--| UN RECTANGLE DE REPORT : UNE SOURCE DE 40 A 150 DE COTE
    H1			  : constant SHORT		  := ENTRE( AH1, AH1 + 80 );				--| (PARFOIS SANS LARGEUR OU SANS HAUTEUR), UNE DESTINATION DE
    V1			  : constant SHORT		  := ENTRE( AV1, AV1 + 60 );				--| 0 A 150 (PARFOIS RETOURNEE) : LES REPORTS RESTENT DES SHORT
    R			  : RECT;
  begin
    if SOURCE then
      R := ( ( H => H1, V => V1 ), ( H => H1 + ENTRE( 40, 150 ), V => V1 + ENTRE( 40, 150 ) ) );
      if HASARD( 8 ) = 0 then R.BOT_RIGHT.H := H1; end if;
      if HASARD( 8 ) = 0 then R.BOT_RIGHT.V := V1; end if;
    else
      R := ( ( H => H1, V => V1 ), ( H => H1 + ENTRE( 0, 150 ), V => V1 + ENTRE( 0, 150 ) ) );
      if HASARD( 5 ) = 0 then R := ( R.BOT_RIGHT, R.TOP_LEFT ); end if;
    end if;
    return R;
  end RECT_MODERE;

  procedure COMPARE_REGION ( X :RGN_HDL; ATTENDU :GRILLE; QUOI :STRING ) is					--| LA REGION DECODEE CONTRE LE MODELE
    G			  : GRILLE;
  begin
    DECODE( X, G );
    if G /= ATTENDU then
      for V in GRILLE'RANGE( 1 ) loop
        for H in GRILLE'RANGE( 2 ) loop
          if G( V, H ) /= ATTENDU( V, H ) then
            ECHOUE( QUOI & " : PIXEL (" & IMG( LONG( H ) ) & "," & IMG( LONG( V ) ) & ") " & BOOLEAN'IMAGE( G( V, H ) )
                    & ", REGION " & IMG_RECT( X.all.all.E ) & IMG( LONG( X.all.all.T'LENGTH ) ) );
          end if;
        end loop;
      end loop;
    end if;
  end COMPARE_REGION;

  -- LOT 6E : TRANSFERTS DE BITS ET DEFILEMENT --------------------------------------------------------------------

  function  CARTE ( P :GENRE_PLAN ) return BIT_MAP is
  begin
    case P is
      when DU_PORT		  => return PORT.all.all.O.PORT_BITS;
      when DE_SOURCE	  => return ( SOURCE_M'ADDRESS, 10, ( ( H => 400, V => 300 ), ( H => 480, V => 360 ) ) );
      when DE_MASQUE	  => return ( MASQUE_M'ADDRESS, 10, ( ( H => -30, V => -20 ), ( H => 50, V => 40 ) ) );
      when DE_DESTINATION	  => return ( DEST_M'ADDRESS, 16, ( ( H => 136, V => 96 ), ( H => 264, V => 200 ) ) );
    end case;
  end CARTE;

  procedure LIT ( P :GENRE_PLAN; V, H :SHORT; DEDANS, VAL :out BOOLEAN ) is					--| LE PIXEL (H, V) DU PLAN P AVANT LE TRANSFERT, S'IL EST
  begin												--| DANS LE PLAN
    DEDANS := FALSE; VAL := FALSE;
    case P is
      when DU_PORT =>
        if EN_MEMOIRE then
          if V in MEMOIRE'RANGE( 1 ) and H in MEMOIRE'RANGE( 2 ) then
            DEDANS := TRUE;
            if DANS_AIRE( H, V ) then VAL := ECRAN_AVANT( V, H ); else VAL := MEMOIRE_AVANT( V, H ); end if;
          end if;
        elsif DANS_AIRE( H, V ) then
          DEDANS := TRUE; VAL := ECRAN_AVANT( V, H );
        else
          ECHOUE( "BANC : PIXEL SOURCE (" & IMG( LONG( H ) ) & "," & IMG( LONG( V ) ) & ") HORS DE L'AIRE" );
        end if;
      when DE_SOURCE =>
        if V in SOURCE_M'RANGE( 1 ) and H in SOURCE_M'RANGE( 2 ) then DEDANS := TRUE; VAL := SOURCE_M( V, H ); end if;
      when DE_MASQUE =>
        if V in MASQUE_M'RANGE( 1 ) and H in MASQUE_M'RANGE( 2 ) then DEDANS := TRUE; VAL := MASQUE_M( V, H ); end if;
      when DE_DESTINATION =>
        null;
    end case;
  end LIT;

  function  RECT_AUTOUR ( Q :RECT; MARGE :SHORT ) return RECT is						--| UN RECTANGLE NON VIDE, QUI PEUT DEBORDER DE Q DE LA MARGE
    H1			  : constant SHORT		  := ENTRE( Q.TOP_LEFT.H - MARGE, Q.BOT_RIGHT.H - 1 );
    V1			  : constant SHORT		  := ENTRE( Q.TOP_LEFT.V - MARGE, Q.BOT_RIGHT.V - 1 );
  begin
    return ( ( H => H1, V => V1 ), ( H => ENTRE( H1 + 1, Q.BOT_RIGHT.H + MARGE ), V => ENTRE( V1 + 1, Q.BOT_RIGHT.V + MARGE ) ) );
  end RECT_AUTOUR;

  procedure CONTROLE_MEMOIRE is									--| HORS DE L'AIRE, LE PLAN EN MEMOIRE DU PORT N'A PAS CHANGE
  begin
    if not EN_MEMOIRE then return; end if;
    for V in MEMOIRE'RANGE( 1 ) loop
      for H in MEMOIRE'RANGE( 2 ) loop
        if not DANS_AIRE( H, V ) and then MEMOIRE( V, H ) /= MEMOIRE_AVANT( V, H ) then
          ECHOUE( "PLAN EN MEMOIRE : PIXEL (" & IMG( LONG( H ) ) & "," & IMG( LONG( V ) ) & ") ECRIT HORS DE L'AIRE" );
        end if;
      end loop;
    end loop;
  end CONTROLE_MEMOIRE;

  procedure OP_TRANSFERT ( GENRE :INTEGER ) is								--| 18 : COPY_BITS DU PLAN DU PORT A LUI-MEME ; 19 : D'UN PLAN
    AVEC_MASQUE		  : constant BOOLEAN	  := GENRE = 21;					--| SOURCE AU PLAN DU PORT ; 20 : DU PLAN DU PORT A UN PLAN
    SRC			  : GENRE_PLAN		  := DU_PORT;					--| DESTINATION ; 21 : COPY_MASK
    VERS_PORT		  : BOOLEAN		  := TRUE;
    AIRE			  : constant RECT		  := ( ( H => AH1, V => AV1 ), ( H => AH2 + 1, V => AV2 + 1 ) );
    BORNES_DEST		  : constant RECT		  := CARTE( DE_DESTINATION ).BOUNDS;
    S, M, D, CIBLE		  : RECT;
    DST			  : BIT_MAP;
    MODE			  : TRANSFER_MODE		  := SRC_COPY;
    RG			  : RGN_HDL		  := null;
    AVEC_RG		  : BOOLEAN		  := FALSE;
    G			  : GRILLE		  := ( others => ( others => TRUE ) );
    SW, SH, DW, DH		  : LONG;
    SV, SC, DX, DY		  : SHORT;
    DEDANS, VAL, MD, MV, ECRIT  : BOOLEAN;
  begin
    case GENRE is
      when 18     => null;
      when 19     => SRC := DE_SOURCE;
      when 20     => VERS_PORT := FALSE;
      when others => if HASARD( 2 ) = 0 then SRC := DE_SOURCE; end if;
                     VERS_PORT := HASARD( 3 ) /= 0;
    end case;
    ECRAN_AVANT := ECRAN;
    if EN_MEMOIRE then MEMOIRE_AVANT := MEMOIRE; end if;
    for V in SOURCE_M'RANGE( 1 ) loop for H in SOURCE_M'RANGE( 2 ) loop SOURCE_M( V, H ) := HASARD( 2 ) = 0; end loop; end loop;
    for V in MASQUE_M'RANGE( 1 ) loop for H in MASQUE_M'RANGE( 2 ) loop MASQUE_M( V, H ) := HASARD( 3 ) /= 0; end loop; end loop;
    for V in DEST_M'RANGE( 1 ) loop for H in DEST_M'RANGE( 2 ) loop DEST_M( V, H ) := HASARD( 2 ) = 0; end loop; end loop;
    DEST_ATTENDU := DEST_M;

    if SRC = DE_SOURCE then S := RECT_AUTOUR( CARTE( DE_SOURCE ).BOUNDS, 40 );					--| LA SOURCE : UN PLAN EN MEMOIRE PEUT DEBORDER,
    elsif EN_MEMOIRE then S := RECT_AUTOUR( MEMOIRE_BORNES, 20 );						--| L'ECRAN RESTE DANS L'AIRE
    else S := RECT_AUTOUR( AIRE, 0 ); end if;
    if SRC = DE_SOURCE and then HASARD( 2 ) = 0 then							--| A CHEVAL SUR LE BORD GAUCHE DU PLAN SOURCE : A L'ECRAN, DES
      S.TOP_LEFT.H := 400 - ENTRE( 1, 20 );								--| ECRITURES MASQUEES DANS TOUS LES MODES
      if S.BOT_RIGHT.H <= 400 then S.BOT_RIGHT.H := 400 + ENTRE( 1, 40 ); end if;
    end if;
    if HASARD( 15 ) = 0 then S.BOT_RIGHT.H := S.TOP_LEFT.H - SHORT( HASARD( 3 ) ); end if;
    if AVEC_MASQUE then										--| LE MASQUE, DE LA TAILLE DE LA SOURCE
      M.TOP_LEFT := ( H => ENTRE( -50, 40 ), V => ENTRE( -40, 30 ) );
      M.BOT_RIGHT := ( H => M.TOP_LEFT.H + S.BOT_RIGHT.H - S.TOP_LEFT.H, V => M.TOP_LEFT.V + S.BOT_RIGHT.V - S.TOP_LEFT.V );
    else
      M := S; MODE := TRANSFER_MODE'VAL( HASARD( 8 ) );
    end if;
    if VERS_PORT then CIBLE := ZONE; else CIBLE := BORNES_DEST; end if;
    if GENRE = 18 and then HASARD( 2 ) = 0 then								--| LA DESTINATION : UN PETIT DEPLACEMENT DE LA SOURCE, QU'ELLE
      DX := ENTRE( -20, 20 ); DY := ENTRE( -20, 20 );							--| RECOUVRE
      D := ( ( H => S.TOP_LEFT.H + DX, V => S.TOP_LEFT.V + DY ), ( H => S.BOT_RIGHT.H + DX, V => S.BOT_RIGHT.V + DY ) );
    elsif HASARD( 2 ) = 0 then									--| OU DE LA TAILLE DE LA SOURCE (UNE TRANSLATION)
      D.TOP_LEFT := ( H => ENTRE( CIBLE.TOP_LEFT.H - 30, CIBLE.BOT_RIGHT.H - 10 ), V => ENTRE( CIBLE.TOP_LEFT.V - 30, CIBLE.BOT_RIGHT.V - 10 ) );
      D.BOT_RIGHT := ( H => D.TOP_LEFT.H + S.BOT_RIGHT.H - S.TOP_LEFT.H, V => D.TOP_LEFT.V + S.BOT_RIGHT.V - S.TOP_LEFT.V );
    else												--| OU NON (MISE A L'ECHELLE)
      D := RECT_AUTOUR( CIBLE, 25 );
      if HASARD( 12 ) = 0 then D := ( D.BOT_RIGHT, D.TOP_LEFT ); end if;
    end if;
    if not AVEC_MASQUE and HASARD( 3 ) = 0 then								--| UNE REGION DE MASQUE, AUX COORDONNEES DE LA DESTINATION
      RG := NEW_RGN; AVEC_RG := TRUE;
      if VERS_PORT then REGION_TIREE( RG, G, ( ( H => AH1 + 4, V => AV1 + 4 ), ( H => AH2 - 4, V => AV2 - 4 ) ) );
      else REGION_TIREE( RG, G, BORNES_DEST ); end if;
    end if;

    if not ( VIDE_RECT( S ) or VIDE_RECT( D ) ) then							--| LE MODELE
      SW := LONG( S.BOT_RIGHT.H - S.TOP_LEFT.H ); SH := LONG( S.BOT_RIGHT.V - S.TOP_LEFT.V );
      DW := LONG( D.BOT_RIGHT.H - D.TOP_LEFT.H ); DH := LONG( D.BOT_RIGHT.V - D.TOP_LEFT.V );
      for V in D.TOP_LEFT.V .. D.BOT_RIGHT.V - 1 loop
        for H in D.TOP_LEFT.H .. D.BOT_RIGHT.H - 1 loop
          if VERS_PORT then ECRIT := DANS_AIRE( H, V ) and then ( DECOUPE( V, H ) and VISIBLE( V, H ) and G( V, H ) );
          else ECRIT := ( V in DEST_M'RANGE( 1 ) and H in DEST_M'RANGE( 2 ) ) and then G( V, H ); end if;
          if ECRIT then
            SV := S.TOP_LEFT.V + SHORT( LONG( V - D.TOP_LEFT.V ) * SH / DH );
            SC := S.TOP_LEFT.H + SHORT( LONG( H - D.TOP_LEFT.H ) * SW / DW );
            LIT( SRC, SV, SC, DEDANS, VAL );
            if DEDANS and AVEC_MASQUE then
              LIT( DE_MASQUE, SV - S.TOP_LEFT.V + M.TOP_LEFT.V, SC - S.TOP_LEFT.H + M.TOP_LEFT.H, MD, MV );
              DEDANS := MD and MV;
            end if;
            if DEDANS then
              if VERS_PORT then ECRAN( V, H ) := APPLIQUE( ECRAN( V, H ), VAL, MODE );
              else DEST_ATTENDU( V, H ) := APPLIQUE( DEST_ATTENDU( V, H ), VAL, MODE ); end if;
            end if;
          end if;
        end loop;
      end loop;
    end if;

    if VERS_PORT then DST := CARTE( DU_PORT ); else DST := CARTE( DE_DESTINATION ); end if;
    if AVEC_MASQUE then
      NOTE( "COPY_MASK " & GENRE_PLAN'IMAGE( SRC ) & " " & IMG_RECT( S ) & " " & IMG_RECT( M ) & " -> " & BOOLEAN'IMAGE( VERS_PORT )
            & " " & IMG_RECT( D ) );
      COPY_MASK( CARTE( SRC ), CARTE( DE_MASQUE ), DST, S, M, D );
    else
      NOTE( "COPY_BITS " & GENRE_PLAN'IMAGE( SRC ) & " " & IMG_RECT( S ) & " -> " & BOOLEAN'IMAGE( VERS_PORT ) & " " & IMG_RECT( D )
            & " " & TRANSFER_MODE'IMAGE( MODE ) & " MASQUE " & BOOLEAN'IMAGE( AVEC_RG ) );
      COPY_BITS( CARTE( SRC ), DST, S, D, MODE, RG );
    end if;
    if AVEC_RG then DISPOSE_RGN( RG ); end if;
    if not VERS_PORT then
      for V in DEST_M'RANGE( 1 ) loop
        for H in DEST_M'RANGE( 2 ) loop
          if DEST_M( V, H ) /= DEST_ATTENDU( V, H ) then
            ECHOUE( "PLAN DESTINATION : PIXEL (" & IMG( LONG( H ) ) & "," & IMG( LONG( V ) ) & ") " & BOOLEAN'IMAGE( DEST_M( V, H ) )
                    & " AU LIEU DE " & BOOLEAN'IMAGE( DEST_ATTENDU( V, H ) ) );
          end if;
        end loop;
      end loop;
    end if;
    CONTROLE( D, FALSE );										--| LE PORT (INCHANGE SI LA DESTINATION EST A PART)
    CONTROLE_MEMOIRE;
  end OP_TRANSFERT;

  procedure OP_DEFILEMENT is										--| 22 : SCROLL_RECT
    R			  : RECT			  := RECT_TIRE( 30 );
    DH			  : SHORT			  := ENTRE( -40, 40 );
    DV			  : SHORT			  := ENTRE( -40, 40 );
    MAJ			  : RGN_HDL		  := null;
    AVEC_MAJ		  : constant BOOLEAN	  := HASARD( 3 ) /= 0;
    VU			  : GRILLE;
    EF			  : GRILLE		  := VIDE;
    SV, SH		  : SHORT;
  begin
    case HASARD( 6 ) is
      when 0      => DH := 0; DV := 0;
      when 1      => DH := 0;
      when 2      => DV := 0;
      when others => null;
    end case;
    if HASARD( 4 ) = 0 then										--| TOUTE LA ZONE, OU PLUS
      R := ( ( H => ENTRE( AH1 - 30, ZONE.TOP_LEFT.H ), V => ENTRE( AV1 - 30, ZONE.TOP_LEFT.V ) ),
             ( H => ENTRE( ZONE.BOT_RIGHT.H, AH2 + 30 ), V => ENTRE( ZONE.BOT_RIGHT.V, AV2 + 30 ) ) );
    end if;
    if AVEC_MAJ then MAJ := NEW_RGN; end if;
    ECRAN_AVANT := ECRAN;
    if EN_MEMOIRE then MEMOIRE_AVANT := MEMOIRE; end if;
    for V in GRILLE'RANGE( 1 ) loop
      for H in GRILLE'RANGE( 2 ) loop
        VU( V, H ) := DECOUPE( V, H ) and VISIBLE( V, H ) and H >= R.TOP_LEFT.H and H < R.BOT_RIGHT.H
                      and V >= R.TOP_LEFT.V and V < R.BOT_RIGHT.V;
      end loop;
    end loop;
    for V in GRILLE'RANGE( 1 ) loop
      for H in GRILLE'RANGE( 2 ) loop
        if VU( V, H ) then
          SV := V - DV; SH := H - DH;
          if DANS_AIRE( SH, SV ) and then VU( SV, SH ) then ECRAN( V, H ) := ECRAN_AVANT( SV, SH );
          else ECRAN( V, H ) := FOND( V mod 8, H mod 8 ); EF( V, H ) := TRUE; end if;
        end if;
      end loop;
    end loop;
    NOTE( "SCROLL_RECT " & IMG_RECT( R ) & SHORT'IMAGE( DH ) & SHORT'IMAGE( DV ) & " MISE A JOUR " & BOOLEAN'IMAGE( AVEC_MAJ ) );
    SCROLL_RECT( R, DH, DV, MAJ );
    CONTROLE( R, FALSE );
    CONTROLE_MEMOIRE;
    if AVEC_MAJ then
      COMPARE_REGION( MAJ, EF, "SCROLL_RECT, REGION A METTRE A JOUR" );
      DISPOSE_RGN( MAJ );
    end if;
  end OP_DEFILEMENT;

  -- LOT 6F : TEXTE, PORTS, CURSEUR -------------------------------------------------------------------------------

  function  "+" ( A, B :POINT ) return POINT is
  begin
    return ( H => A.H + B.H, V => A.V + B.V );
  end "+";

  function  "-" ( A, B :POINT ) return POINT is
  begin
    return ( H => A.H - B.H, V => A.V - B.V );
  end "-";

  function  POLICE_DU_BANC ( FAMILLE, TAILLE :SHORT ) return FONTS.FONT_HDL is					--| LA REGLE DE SUBSTITUTION : TAILLE 0 -> 12, APPL_FONT -> GENEVA,
    function TO_FONT_HDL	  is new UNCHECKED_CONVERSION ( MEMORY.HDL, FONTS.FONT_HDL );			--| LA TAILLE LA PLUS PROCHE (LA PLUS PETITE D'ABORD), SINON LE
    F			  : SHORT			  := FAMILLE;					--| GENEVA LA PLUS PROCHE, PUIS CHICAGO 12 (LOT 6L)
    S			  : SHORT			  := TAILLE;
    H			  : MEMORY.HDL		  := null;
    function  LA ( F, S :SHORT ) return MEMORY.HDL is
    begin
      if F not in 0 .. 255 or S not in 1 .. 127 then return null; end if;
      return RESOURCES.GET_RESOURCE( ( 'F', 'O', 'N', 'T' ), F * 128 + S );
    end LA;
  begin
    if S <= 0 then S := 12; elsif S > 127 then S := 127; end if;
    if F = 1 then F := 3; end if;
    for D in SHORT range 0 .. 130 loop
      H := LA( F, S - D );
      exit when MEMORY."/="( H, null );
      H := LA( F, S + D );
      exit when MEMORY."/="( H, null );
    end loop;
    for D in SHORT range 0 .. 130 loop									--| LOT 6L : UNE FAMILLE ABSENTE EST
      exit when MEMORY."/="( H, null );									--| REMPLACEE PAR GENEVA DE LA TAILLE LA PLUS
      H := LA( 3, S - D );										--| PROCHE (CHICAGO 12 AVANT)
      exit when MEMORY."/="( H, null );
      H := LA( 3, S + D );
    end loop;
    if MEMORY."="( H, null ) then H := LA( 0, 12 ); end if;
    return TO_FONT_HDL( H );
  end POLICE_DU_BANC;

  procedure DESSIN_DU_BANC ( FR :FONTS.FONT_REC; C :CHARACTER; LOC, OFS, PAS, LARG :out SHORT ) is
    K			  : CHARACTER		  := C;						--| LE CARACTERE ABSENT PREND LE DERNIER DE LA POLICE ; LA LARGEUR
    J			  : CHARACTER;								--| DU DESSIN VA JUSQU'A LA COLONNE DU PROCHAIN CARACTERE QUI EN
    W			  : SHORT;								--| A UNE, OU AU BOUT DE L'IMAGE
  begin
    if K not in FR.FIRST_CHAR .. FR.LAST_CHAR then K := FR.LAST_CHAR; end if;
    if FR.OW_TABLE( K ).OFFSET = -1 and FR.OW_TABLE( K ).WIDTH = -1 then K := FR.LAST_CHAR; end if;
    LOC := FR.LOC_TABLE( K ); OFS := SHORT( FR.OW_TABLE( K ).OFFSET ); PAS := SHORT( FR.OW_TABLE( K ).WIDTH );
    W := FR.COL - FR.LOC_TABLE( K );
    J := K;
    while J /= FR.LAST_CHAR loop
      J := CHARACTER'VAL( CHARACTER'POS( J ) + 1 );
      if FR.LOC_TABLE( J ) >= 0 then W := FR.LOC_TABLE( J ) - FR.LOC_TABLE( K ); exit; end if;
    end loop;
    if W < 0 or FR.LOC_TABLE( K ) < 0 then W := 0; end if;
    LARG := W;
  end DESSIN_DU_BANC;

  function  DANS_T ( V, H :LONG ) return BOOLEAN is
  begin
    return V in -40 .. 40 and H in -80 .. 440;
  end DANS_T;

  procedure MODELE_TEXTE ( FR :FONTS.FONT_REC; T :STRING; P0 :POINT; FACE :STYLE; MODE :TRANSFER_MODE; EXTRA :SHORT;
                           DESSINE :BOOLEAN; AVANCE :out SHORT ) is						--| LE TEXTE T, PLUME EN P0 : SES PLANS, PUIS L'ECRAN SI DESSINE
    ASC			  : constant SHORT		  := FR.ASCENT;
    HT			  : constant SHORT		  := FR.F_RECT_HEIGHT;
    GRAS, OMBRE, SUPPL, X, G	  : SHORT			  := 0;
    LOC, OFS, PAS, LARG	  : SHORT;
    E			  : BOOLEAN;
    function DEC ( V :SHORT ) return SHORT is								--| PLANCHER( -V / 2 )
      Q			  : SHORT			  := ( -V ) / 2;
    begin
      if ( -V ) < 0 and ( -V ) mod 2 /= 0 then Q := Q - 1; end if;
      return Q;
    end DEC;
  begin
    if FACE( BOLD ) then GRAS := 1; end if;
    if FACE( SHADOW ) then OMBRE := 2; elsif FACE( OUTLINE ) then OMBRE := 1; end if;
    SUPPL := GRAS + OMBRE;
    if FACE( EXTEND ) then SUPPL := SUPPL + 1; end if;
    if FACE( CONDENSE ) then SUPPL := SUPPL - 1; end if;
    ENCRE_T := ( others => ( others => FALSE ) ); CADRE_T := ENCRE_T;						--| LES DESSINS, EN OU, ET LEURS RECTANGLES
    for K in T'RANGE loop
      DESSIN_DU_BANC( FR, T( K ), LOC, OFS, PAS, LARG );
      G := X + FR.KERN_MAX + OFS;
      for V in 0 .. HT - 1 loop
        for C in 0 .. LARG - 1 loop
          CADRE_T( V - ASC, G + C ) := TRUE;
          ENCRE_T( V - ASC, G + C ) := ENCRE_T( V - ASC, G + C ) or FR.BIT_IMAGE( V + 1, LOC + C + 1 );
        end loop;
      end loop;
      X := X + PAS + SUPPL;
      if T( K ) = ' ' then X := X + EXTRA; end if;
    end loop;
    AVANCE := X;
    if not DESSINE or T'LENGTH = 0 then return; end if;
    if GRAS = 1 then										--| GRAS
      TEMP_T := ENCRE_T;
      for V in PLAN_TEXTE'RANGE( 1 ) loop
        for C in SHORT range -79 .. 440 loop ENCRE_T( V, C ) := TEMP_T( V, C ) or TEMP_T( V, C - 1 ); end loop;
      end loop;
      TEMP_T := CADRE_T;
      for V in PLAN_TEXTE'RANGE( 1 ) loop
        for C in SHORT range -79 .. 440 loop CADRE_T( V, C ) := TEMP_T( V, C ) or TEMP_T( V, C - 1 ); end loop;
      end loop;
    end if;
    if FACE( ITALIC ) then										--| ITALIQUE
      TEMP_T := ENCRE_T;
      for V in PLAN_TEXTE'RANGE( 1 ) loop
        for C in PLAN_TEXTE'RANGE( 2 ) loop
          ENCRE_T( V, C ) := DANS_T( LONG( V ), LONG( C - DEC( V ) ) ) and then TEMP_T( V, C - DEC( V ) );
        end loop;
      end loop;
      TEMP_T := CADRE_T;
      for V in PLAN_TEXTE'RANGE( 1 ) loop
        for C in PLAN_TEXTE'RANGE( 2 ) loop
          CADRE_T( V, C ) := DANS_T( LONG( V ), LONG( C - DEC( V ) ) ) and then TEMP_T( V, C - DEC( V ) );
        end loop;
      end loop;
    end if;
    if OMBRE > 0 then										--| CONTOUR, OMBRE
      for PASSE in 1 .. 2 loop
        if PASSE = 1 then TEMP_T := ENCRE_T; else TEMP_T := CADRE_T; end if;
        for V in PLAN_TEXTE'RANGE( 1 ) loop
          for C in PLAN_TEXTE'RANGE( 2 ) loop
            E := FALSE;
            for DV in SHORT range -1 .. 1 loop								--| L'ELARGI EN (V, C) ; POUR L'OMBRE, AUSSI EN (V - 1, C - 1)
              for DC in SHORT range -1 .. 1 loop
                if DANS_T( LONG( V + DV ), LONG( C + DC ) ) and then TEMP_T( V + DV, C + DC ) then E := TRUE; end if;
                if OMBRE = 2 and then ( DANS_T( LONG( V - 1 + DV ), LONG( C - 1 + DC ) ) and then TEMP_T( V - 1 + DV, C - 1 + DC ) ) then
                  E := TRUE;
                end if;
              end loop;
            end loop;
            if PASSE = 1 then ENCRE_T( V, C ) := E and not TEMP_T( V, C ); else CADRE_T( V, C ) := E; end if;
          end loop;
        end loop;
      end loop;
    end if;
    if FACE( UNDERLINE ) and X > 0 then									--| SOULIGNE
      TEMP_T := ENCRE_T;
      for C in 0 .. X - 1 loop
        if not ( TEMP_T( 1, C - 1 ) or TEMP_T( 1, C ) or TEMP_T( 1, C + 1 ) ) then ENCRE_T( 1, C ) := TRUE; end if;
        CADRE_T( 1, C ) := TRUE;
      end loop;
    end if;
    if FACE( OVERLINE ) and X > 0 then									--| SURLIGNE
      for C in 0 .. X - 1 loop ENCRE_T( -ASC - 1, C ) := TRUE; CADRE_T( -ASC - 1, C ) := TRUE; end loop;
    end if;
    for V in GRILLE'RANGE( 1 ) loop									--| L'ECRAN
      for H in GRILLE'RANGE( 2 ) loop
        if ( DECOUPE( V, H ) and VISIBLE( V, H ) and DANS_T( LONG( V - P0.V ), LONG( H - P0.H ) ) )
           and then CADRE_T( V - P0.V, H - P0.H ) then
          ECRAN( V, H ) := APPLIQUE( ECRAN( V, H ), ENCRE_T( V - P0.V, H - P0.H ), MODE );
        end if;
      end loop;
    end loop;
  end MODELE_TEXTE;

  procedure OP_TEXTE is										--| 23 : LE TEXTE
    N			  : constant INTEGER	  := INTEGER( HASARD( 13 ) );
    S			  : STRING( 1 .. 12 );
    FAMILLE		  : SHORT;
    TAILLE		  : SHORT;
    FACE			  : STYLE			  := ( others => FALSE );
    MODE			  : constant TRANSFER_MODE	  := TRANSFER_MODE'VAL( HASARD( 8 ) );
    EXTRA			  : constant SHORT		  := SHORT( HASARD( 4 ) );
    CACHEE		  : constant BOOLEAN	  := HASARD( 8 ) = 0;
    VARIANTE		  : constant LONG		  := HASARD( 3 );
    JAMBAGES		  : constant STRING( 1 .. 7 )	  := "gjpqy,;";					--| DRAW_STRING, DRAW_CHAR UN A UN, DRAW_TEXT
    P0			  : constant POINT		  := ( H => ENTRE( ZONE.TOP_LEFT.H - 70, ZONE.BOT_RIGHT.H - 10 ),
                                                                   V => ENTRE( ZONE.TOP_LEFT.V + 5, ZONE.BOT_RIGHT.V + 5 ) );
    FH			  : FONTS.FONT_HDL;
    SUPPL, X, A		  : SHORT			  := 0;
    P1			  : POINT;
    INFO			  : FONT_INFO;
  begin
    for K in S'RANGE loop										--| DES IMPRIMABLES ; PARFOIS N'IMPORTE QUEL CARACTERE, UN BLANC,
      case HASARD( 16 ) is										--| UN JAMBAGE (QUE LE SOULIGNE CONTOURNE) OU UN CARACTERE HORS DE
        when 0 | 1	=> S( K ) := CHARACTER'VAL( HASARD( 256 ) );						--| LA POLICE (253 A 255)
        when 2 | 3	=> S( K ) := ' ';
        when 4 | 5	=> S( K ) := JAMBAGES( INTEGER( 1 + HASARD( 7 ) ) );
        when 6	=> S( K ) := CHARACTER'VAL( 253 + HASARD( 3 ) );
        when others => S( K ) := CHARACTER'VAL( 33 + HASARD( 94 ) );
      end case;
    end loop;
    case HASARD( 8 ) is
      when 0 | 1 | 2 => FAMILLE := 0;
      when 3 | 4	 => FAMILLE := 3;
      when 5	 => FAMILLE := 4;
      when 6	 => FAMILLE := 1;
      when others	 => FAMILLE := SHORT( 2 + 3 * HASARD( 3 ) );						--| 2, 5, 8 : ABSENTES
    end case;
    case HASARD( 6 ) is
      when 0      => TAILLE := 0;
      when 1      => TAILLE := 9;
      when 2      => TAILLE := 12;
      when others => TAILLE := SHORT( 1 + HASARD( 30 ) );
    end case;
    if HASARD( 3 ) /= 0 then
      for K in STYLE'RANGE loop FACE( K ) := HASARD( 3 ) = 0; end loop;
    end if;
    if FACE( BOLD ) then SUPPL := 1; end if;
    if FACE( SHADOW ) then SUPPL := SUPPL + 2; elsif FACE( OUTLINE ) then SUPPL := SUPPL + 1; end if;
    if FACE( EXTEND ) then SUPPL := SUPPL + 1; end if;
    if FACE( CONDENSE ) then SUPPL := SUPPL - 1; end if;
    FH := POLICE_DU_BANC( FAMILLE, TAILLE );
    declare
      FR			  : FONTS.FONT_REC		  renames FH.all.all;
      ASC			  : constant SHORT		  := FR.ASCENT;
      HT			  : constant SHORT		  := FR.F_RECT_HEIGHT;
    begin
      if VARIANTE = 1 then										--| CARACTERE PAR CARACTERE : CHACUN SON TRANSFERT
        for K in 1 .. N loop
          MODELE_TEXTE( FR, S( K .. K ), ( H => P0.H + X, V => P0.V ), FACE, MODE, EXTRA, not CACHEE, A ); X := X + A;
        end loop;
      else
        MODELE_TEXTE( FR, S( 1 .. N ), P0, FACE, MODE, EXTRA, not CACHEE, X );
      end if;

      TEXT_FONT( FAMILLE ); TEXT_SIZE( TAILLE ); TEXT_FACE( FACE ); TEXT_MODE( MODE ); SPACE_EXTRA( FIXED( EXTRA ) );
      MOVE_TO( P0 );
      NOTE( "TEXTE " & '"' & S( 1 .. N ) & '"' & SHORT'IMAGE( FAMILLE ) & SHORT'IMAGE( TAILLE ) & " " & TRANSFER_MODE'IMAGE( MODE )
            & " STYLE" & INTEGER'IMAGE( BOOLEAN'POS( FACE( BOLD ) ) + 2 * BOOLEAN'POS( FACE( ITALIC ) ) + 4 * BOOLEAN'POS( FACE( UNDERLINE ) )
            + 8 * BOOLEAN'POS( FACE( OUTLINE ) ) + 16 * BOOLEAN'POS( FACE( SHADOW ) ) + 32 * BOOLEAN'POS( FACE( CONDENSE ) )
            + 64 * BOOLEAN'POS( FACE( EXTEND ) ) + 128 * BOOLEAN'POS( FACE( OVERLINE ) ) ) & SHORT'IMAGE( EXTRA )
            & " EN" & IMG_PT( P0 ) & " CACHEE " & BOOLEAN'IMAGE( CACHEE ) & " VARIANTE" & LONG'IMAGE( VARIANTE ) );
      if CACHEE then HIDE_PEN; end if;
      case VARIANTE is
        when 0	=> DRAW_STRING( S( 1 .. N ) );
        when 1	=> for K in 1 .. N loop DRAW_CHAR( S( K ) ); end loop;
        when others => if N > 0 then DRAW_TEXT( S'ADDRESS, 0, N ); end if;
      end case;
      if CACHEE then SHOW_PEN; end if;
      GET_PEN( P1 );
      if P1.H /= P0.H + X or P1.V /= P0.V then
        ECHOUE( "TEXTE : PLUME EN" & IMG_PT( P1 ) & " AU LIEU DE" & IMG_PT( ( H => P0.H + X, V => P0.V ) ) );
      end if;
      if STRING_WIDTH( S( 1 .. N ) ) /= X then
        ECHOUE( "STRING_WIDTH" & SHORT'IMAGE( STRING_WIDTH( S( 1 .. N ) ) ) & " AU LIEU DE" & SHORT'IMAGE( X ) );
      end if;
      if N = 1 and then CHAR_WIDTH( S( 1 ) ) /= X then
        ECHOUE( "CHAR_WIDTH" & SHORT'IMAGE( CHAR_WIDTH( S( 1 ) ) ) & " AU LIEU DE" & SHORT'IMAGE( X ) );
      end if;
      INFO := GET_FONT_INFO;
      if INFO.ASCENT /= FR.ASCENT or INFO.DESCENT /= FR.DESCENT or INFO.LEADING /= FR.LEADING or INFO.WID_MAX /= FR.WID_MAX + SUPPL then
        ECHOUE( "GET_FONT_INFO" & SHORT'IMAGE( INFO.ASCENT ) & SHORT'IMAGE( INFO.DESCENT ) & SHORT'IMAGE( INFO.WID_MAX )
                & SHORT'IMAGE( INFO.LEADING ) & " AU LIEU DE" & SHORT'IMAGE( FR.ASCENT ) & SHORT'IMAGE( FR.DESCENT )
                & SHORT'IMAGE( FR.WID_MAX + SUPPL ) & SHORT'IMAGE( FR.LEADING ) );
      end if;
      TEXT_FONT( 0 ); TEXT_SIZE( 12 ); TEXT_FACE( ( others => FALSE ) ); TEXT_MODE( SRC_COPY ); SPACE_EXTRA( 0 );
      MOVE_TO( PLUME_LIEU );										--| LA PLUME DES LIGNES DU BANC
      CONTROLE( ( ( H => P0.H - 30, V => P0.V - ASC - 4 ), ( H => P0.H + X + 30, V => P0.V + HT - ASC + 4 ) ), FALSE );
    end;
  end OP_TEXTE;

  procedure OP_ORIGINE is										--| 24 : UN TRACE APRES SET_ORIGIN (LA DECOUPE DEPLACEE AVEC)
    PR			  : constant RECT		  := PORT.all.all.O.PORT_RECT;
    BD			  : constant RECT		  := PORT.all.all.O.PORT_BITS.BOUNDS;
    D			  : constant POINT		  := ( H => ENTRE( -60, 60 ), V => ENTRE( -60, 60 ) );
    Q			  : constant RECT		  := RECT_TIRE( 20 );
    Q2			  : RECT			  := Q;
    VERBE			  : constant INTEGER	  := 1 + VERBE_TIRE mod 4;
    SAUVE			  : RGN_HDL		  := NEW_RGN;
    C			  : RGN_HDL		  := NEW_RGN;
    PLEINE		  : GRILLE;
    G0			  : constant POINT		  := LOCAL_TO_GLOBAL( PR.TOP_LEFT );
  begin
    NOTE( "SET_ORIGIN" & IMG_PT( PR.TOP_LEFT + D ) & " PUIS " & NOM_VERBE( VERBE ) & "_RECT " & IMG_RECT( Q ) );
    GET_CLIP( SAUVE );
    SET_ORIGIN( PR.TOP_LEFT + D );
    if PORT.all.all.O.PORT_RECT /= ( PR.TOP_LEFT + D, PR.BOT_RIGHT + D ) or PORT.all.all.O.PORT_BITS.BOUNDS /= ( BD.TOP_LEFT + D, BD.BOT_RIGHT + D )
       or LOCAL_TO_GLOBAL( PR.TOP_LEFT + D ) /= G0 then
      ECHOUE( "SET_ORIGIN : PORT_RECT " & IMG_RECT( PORT.all.all.O.PORT_RECT ) & " CADRE " & IMG_RECT( PORT.all.all.O.PORT_BITS.BOUNDS ) );
    end if;
    COPY_RGN( SAUVE, C ); OFFSET_RGN( C, D ); SET_CLIP( C );
    OFFSET_RECT( Q2, D );
    case VERBE is
      when 1 => PAINT_RECT( Q2 ); when 2 => ERASE_RECT( Q2 ); when 3 => INVERT_RECT( Q2 ); when others => FILL_RECT( Q2, REMPLI );
    end case;
    SET_ORIGIN( PR.TOP_LEFT ); SET_CLIP( SAUVE );
    DISPOSE_RGN( SAUVE ); DISPOSE_RGN( C );
    if PORT.all.all.O.PORT_RECT /= PR or PORT.all.all.O.PORT_BITS.BOUNDS /= BD then
      ECHOUE( "SET_ORIGIN : RETOUR " & IMG_RECT( PORT.all.all.O.PORT_RECT ) & " CADRE " & IMG_RECT( PORT.all.all.O.PORT_BITS.BOUNDS ) );
    end if;
    MODELE_RECT( PLEINE, Q ); if VIDE_RECT( Q ) then PLEINE := VIDE; end if;
    TRACE_VERBE( VERBE, PLEINE, PLEINE );
    CONTROLE( Q, FALSE );
  end OP_ORIGINE;

  procedure OP_PORTS is										--| 25 : MOVE_PORT_TO, PORT_SIZE, LOCAL_TO_GLOBAL, GLOBAL_TO_LOCAL
    PR			  : constant RECT		  := PORT.all.all.O.PORT_RECT;
    BD			  : constant RECT		  := PORT.all.all.O.PORT_BITS.BOUNDS;
    G			  : constant POINT		  := ( H => ENTRE( -300, 300 ), V => ENTRE( -300, 300 ) );
    T			  : constant POINT		  := ( H => ENTRE( 0, 400 ), V => ENTRE( 0, 300 ) );
    P, Q			  : POINT;
  begin
    NOTE( "MOVE_PORT_TO" & IMG_PT( G ) & " PORT_SIZE" & IMG_PT( T ) );
    MOVE_PORT_TO( G );
    if PORT.all.all.O.PORT_RECT /= PR or LOCAL_TO_GLOBAL( PR.TOP_LEFT ) /= G
       or PORT.all.all.O.PORT_BITS.BOUNDS.BOT_RIGHT - PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT /= BD.BOT_RIGHT - BD.TOP_LEFT then
      ECHOUE( "MOVE_PORT_TO : PORT_RECT " & IMG_RECT( PORT.all.all.O.PORT_RECT ) & " CADRE " & IMG_RECT( PORT.all.all.O.PORT_BITS.BOUNDS ) );
    end if;
    for K in 1 .. 5 loop
      P := ( H => ENTRE( -500, 500 ), V => ENTRE( -500, 500 ) );
      Q := LOCAL_TO_GLOBAL( P );
      if Q /= P + G - PR.TOP_LEFT or GLOBAL_TO_LOCAL( Q ) /= P then
        ECHOUE( "LOCAL_TO_GLOBAL" & IMG_PT( P ) & " =" & IMG_PT( Q ) );
      end if;
    end loop;
    PORT_SIZE( T );
    if PORT.all.all.O.PORT_RECT /= ( PR.TOP_LEFT, PR.TOP_LEFT + T ) then
      ECHOUE( "PORT_SIZE : PORT_RECT " & IMG_RECT( PORT.all.all.O.PORT_RECT ) );
    end if;
    PORT.all.all.O.PORT_RECT := PR; PORT.all.all.O.PORT_BITS.BOUNDS := BD;
  end OP_PORTS;

  procedure OP_CURSEUR is										--| 26 : UN CURSEUR MONTRE PUIS CACHE ; L'ECRAN EST LU PAR GET_PIXEL
    C			  : CURSOR_REC;
    M			  : constant POINT		  := EVENTS.GET_MOUSE;
    AVANT			  : BITS_PLANE( 0 .. 15, 0 .. 15 );
    BITS			  : constant BIT_MAP	  := PORT.all.all.O.PORT_BITS;
    H0, V0		  : SHORT;
    function SUR_ECRAN ( V, H :SHORT ) return BOOLEAN is
    begin
      return V0 + V in 0 .. SCREEN_HEIGHT - 1 and H0 + H in 0 .. SCREEN_WIDTH - 1;
    end SUR_ECRAN;
  begin
    for V in SHORT range 0 .. 15 loop
      for H in SHORT range 0 .. 15 loop C.DATA( V, H ) := HASARD( 2 ) = 0; C.MASK( V, H ) := HASARD( 2 ) = 0; end loop;
    end loop;
    C.HOT_SPOT := ( H => ENTRE( 0, 15 ), V => ENTRE( 0, 15 ) );
    H0 := M.H - C.HOT_SPOT.H; V0 := M.V - C.HOT_SPOT.V;
    NOTE( "CURSEUR A LA SOURIS" & IMG_PT( M ) & ", POINT CHAUD" & IMG_PT( C.HOT_SPOT ) );
    SET_PORT_BITS( BITS_ECRAN );
    for V in SHORT range 0 .. 15 loop
      for H in SHORT range 0 .. 15 loop
        if SUR_ECRAN( V, H ) then AVANT( V, H ) := GET_PIXEL( H0 + H, V0 + V ); end if;
      end loop;
    end loop;
    SET_CURSOR( C );										--| LE CURSEUR EST CACHE (NIVEAU -1) : RIEN NE CHANGE
    SHOW_CURSOR;
    for V in SHORT range 0 .. 15 loop
      for H in SHORT range 0 .. 15 loop
        if SUR_ECRAN( V, H ) and then GET_PIXEL( H0 + H, V0 + V ) /= ( ( AVANT( V, H ) and not C.MASK( V, H ) ) xor C.DATA( V, H ) ) then
          HIDE_CURSOR; SET_PORT_BITS( BITS );
          ECHOUE( "CURSEUR MONTRE : PIXEL (" & IMG( LONG( H ) ) & "," & IMG( LONG( V ) ) & ") DU CURSEUR" );
        end if;
      end loop;
    end loop;
    HIDE_CURSOR;
    for V in SHORT range 0 .. 15 loop
      for H in SHORT range 0 .. 15 loop
        if SUR_ECRAN( V, H ) and then GET_PIXEL( H0 + H, V0 + V ) /= AVANT( V, H ) then
          SET_PORT_BITS( BITS );
          ECHOUE( "CURSEUR CACHE : PIXEL (" & IMG( LONG( H ) ) & "," & IMG( LONG( V ) ) & ") DU CURSEUR" );
        end if;
      end loop;
    end loop;
    SET_PORT_BITS( BITS );
  end OP_CURSEUR;

  procedure UNE_OPERATION	  ( NUMERO :INTEGER ) is
    GENRE			  : constant INTEGER	  := INTEGER( HASARD( 27 ) );
    Q, QI			  : RECT;
    PLEINE, CADRE, G2	  : GRILLE;
    VERBE			  : INTEGER;
    OW, OH		  : SHORT;
  begin
    COMPTES( GENRE ) := COMPTES( GENRE ) + 1;
    case GENRE is
      when 0 =>											--| RECTANGLES
        Q := RECT_TIRE( 20 ); VERBE := VERBE_TIRE;
        NOTE( NOM_VERBE( VERBE ) & "_RECT " & IMG_RECT( Q ) );
        MODELE_RECT( PLEINE, Q ); CADRE := PLEINE;
        if PLUME_NULLE then CADRE := VIDE;
        else QI := Q; RENTRE( QI, PLUME_TAILLE.H, PLUME_TAILLE.V );
             if not VIDE_RECT( QI ) then MODELE_RECT( G2, QI ); MOINS( CADRE, G2 ); end if;
        end if;
        if VIDE_RECT( Q ) then PLEINE := VIDE; CADRE := VIDE; end if;
        case VERBE is
          when 0 => FRAME_RECT( Q ); when 1 => PAINT_RECT( Q ); when 2 => ERASE_RECT( Q );
          when 3 => INVERT_RECT( Q ); when others => FILL_RECT( Q, REMPLI );
        end case;
        TRACE_VERBE( VERBE, PLEINE, CADRE ); CONTROLE( Q, FALSE );
      when 1 | 2 =>											--| OVALES, RECTANGLES ARRONDIS
        Q := RECT_TIRE( 20 ); VERBE := VERBE_TIRE;
        OW := ENTRE( -2, 50 ); OH := ENTRE( -2, 50 );
        if GENRE = 1 then
          NOTE( NOM_VERBE( VERBE ) & "_OVAL " & IMG_RECT( Q ) );
          MODELE_OVALE( PLEINE, Q );
        else
          NOTE( NOM_VERBE( VERBE ) & "_ROUND_RECT " & IMG_RECT( Q ) & SHORT'IMAGE( OW ) & SHORT'IMAGE( OH ) );
          MODELE_ARRONDI( PLEINE, Q, OW, OH );
        end if;
        CADRE := PLEINE;
        if PLUME_NULLE then CADRE := VIDE;
        else
          QI := Q; RENTRE( QI, PLUME_TAILLE.H, PLUME_TAILLE.V );
          if not VIDE_RECT( QI ) then
            if GENRE = 1 then MODELE_OVALE( G2, QI );
            else MODELE_ARRONDI( G2, QI, OW - 2 * PLUME_TAILLE.H, OH - 2 * PLUME_TAILLE.V ); end if;
            MOINS( CADRE, G2 );
          end if;
        end if;
        if VIDE_RECT( Q ) then PLEINE := VIDE; CADRE := VIDE; end if;
        if GENRE = 1 then
          case VERBE is
            when 0 => FRAME_OVAL( Q ); when 1 => PAINT_OVAL( Q ); when 2 => ERASE_OVAL( Q );
            when 3 => INVERT_OVAL( Q ); when others => FILL_OVAL( Q, REMPLI );
          end case;
        else
          case VERBE is
            when 0 => FRAME_ROUND_RECT( Q, OW, OH ); when 1 => PAINT_ROUND_RECT( Q, OW, OH );
            when 2 => ERASE_ROUND_RECT( Q, OW, OH ); when 3 => INVERT_ROUND_RECT( Q, OW, OH );
            when others => FILL_ROUND_RECT( Q, OW, OH, REMPLI );
          end case;
        end if;
        TRACE_VERBE( VERBE, PLEINE, CADRE ); CONTROLE( Q, FALSE );
      when 3 =>											--| REGIONS
        declare
          RG		  : RGN_HDL		  := NEW_RGN;
        begin
          REGION_TIREE( RG, PLEINE, ( ( H => AH1 + 4, V => AV1 + 4 ), ( H => AH2 - 4, V => AV2 - 4 ) ) );
          VERBE := VERBE_TIRE;
          NOTE( NOM_VERBE( VERBE ) & "_RGN " & IMG_RECT( RG.all.all.E ) & IMG( LONG( RG.all.all.T'LENGTH ) ) );
          CADRE := PLEINE;
          if PLUME_NULLE then CADRE := VIDE;
          else G2 := PLEINE; ERODE( G2, PLUME_TAILLE.H, PLUME_TAILLE.V ); MOINS( CADRE, G2 ); end if;
          case VERBE is
            when 0 => FRAME_RGN( RG ); when 1 => PAINT_RGN( RG ); when 2 => ERASE_RGN( RG );
            when 3 => INVERT_RGN( RG ); when others => FILL_RGN( RG, REMPLI );
          end case;
          TRACE_VERBE( VERBE, PLEINE, CADRE );
          CONTROLE( RG.all.all.E, FALSE );
          DISPOSE_RGN( RG );
        end;
      when 4 =>											--| LIGNES
        declare
          N		  : constant INTEGER	  := INTEGER( 1 + HASARD( 3 ) );
          P1		  : POINT;
          BOITE		  : RECT;
        begin
          if HASARD( 2 ) = 0 then
            PLUME_LIEU := ( ENTRE( AH1 - 10, AH2 + 10 ), ENTRE( AV1 - 10, AV2 + 10 ) ); MOVE_TO( PLUME_LIEU );
          end if;
          for K in 1 .. N loop
            if HASARD( 3 ) = 0 then P1 := ( PLUME_LIEU.H + ENTRE( -15, 15 ), PLUME_LIEU.V + ENTRE( -15, 15 ) );
            else P1 := ( ENTRE( AH1 - 10, AH2 + 10 ), ENTRE( AV1 - 10, AV2 + 10 ) ); end if;
            NOTE( "LINE_TO (" & IMG( LONG( PLUME_LIEU.H ) ) & "," & IMG( LONG( PLUME_LIEU.V ) ) & ") -> (" & IMG( LONG( P1.H ) )
                  & "," & IMG( LONG( P1.V ) ) & ") PLUME" & SHORT'IMAGE( PLUME_TAILLE.H ) & SHORT'IMAGE( PLUME_TAILLE.V ) );
            MODELE_LIGNE( PLEINE, PLUME_LIEU, P1, PLUME_TAILLE.H, PLUME_TAILLE.V );
            if HASARD( 2 ) = 0 then LINE_TO( P1 ); else LINE( P1.H - PLUME_LIEU.H, P1.V - PLUME_LIEU.V ); end if;
            TRACE_MODELE( PLEINE, PLUME_MOTIF, PLUME_MODE );
            BOITE := ( ( H => MINI( PLUME_LIEU.H, P1.H ), V => MINI( PLUME_LIEU.V, P1.V ) ),
                       ( H => MAXI( PLUME_LIEU.H, P1.H ) + PLUME_TAILLE.H, V => MAXI( PLUME_LIEU.V, P1.V ) + PLUME_TAILLE.V ) );
            PLUME_LIEU := P1;
            CONTROLE( BOITE, FALSE );
          end loop;
        end;
      when 5 =>											--| LA DECOUPE, DANS LA ZONE
        if HASARD( 3 ) = 0 then
          Q := ( ( ENTRE( ZONE.TOP_LEFT.H, ZONE.BOT_RIGHT.H - 1 ), ENTRE( ZONE.TOP_LEFT.V, ZONE.BOT_RIGHT.V - 1 ) ), ZONE.BOT_RIGHT );
          Q.BOT_RIGHT := ( ENTRE( Q.TOP_LEFT.H + 1, ZONE.BOT_RIGHT.H ), ENTRE( Q.TOP_LEFT.V + 1, ZONE.BOT_RIGHT.V ) );
          if HASARD( 3 ) = 0 then Q := ZONE; end if;
          NOTE( "CLIP_RECT " & IMG_RECT( Q ) );
          CLIP_RECT( Q ); MODELE_RECT( DECOUPE, Q );
        else
          REGION_TIREE( CLIP, DECOUPE, ZONE );
          NOTE( "SET_CLIP " & IMG_RECT( CLIP.all.all.E ) & IMG( LONG( CLIP.all.all.T'LENGTH ) ) );
          SET_CLIP( CLIP );
        end if;
      when 6 =>											--| LA VISIBILITE (ELLE PEUT DEBORDER DE LA ZONE)
        if HASARD( 2 ) = 0 then
          NOTE( "VISIBILITE : TOUT L'ECRAN" );
          RECT_RGN( PORT.all.all.O.VIS_RGN, ( ( 0, 0 ), ( H => SCREEN_WIDTH, V => SCREEN_HEIGHT ) ) );
          VISIBLE := ( others => ( others => TRUE ) );
        else
          REGION_TIREE( VIS, VISIBLE, ( ( H => AH1, V => AV1 ), ( H => AH2 + 1, V => AV2 + 1 ) ) );
          NOTE( "VISIBILITE " & IMG_RECT( VIS.all.all.E ) & IMG( LONG( VIS.all.all.T'LENGTH ) ) );
          COPY_RGN( VIS, PORT.all.all.O.VIS_RGN );
        end if;
      when 7 =>											--| LA PLUME ET LES MOTIFS
        PLUME_TAILLE := ( ENTRE( 0, 5 ), ENTRE( 0, 5 ) );
        if HASARD( 3 ) /= 0 then PLUME_TAILLE := ( ENTRE( 1, 3 ), ENTRE( 1, 3 ) ); end if;
        PLUME_MODE := TRANSFER_MODE'VAL( HASARD( 8 ) );
        PLUME_MOTIF := MOTIF_TIRE; FOND := MOTIF_TIRE; REMPLI := MOTIF_TIRE;
        NOTE( "PLUME" & SHORT'IMAGE( PLUME_TAILLE.H ) & SHORT'IMAGE( PLUME_TAILLE.V ) & " " & TRANSFER_MODE'IMAGE( PLUME_MODE ) );
        PEN_SIZE( PLUME_TAILLE.H, PLUME_TAILLE.V ); PEN_MODE( PLUME_MODE ); PEN_PAT( PLUME_MOTIF ); BACK_PAT( FOND );
      when 8 =>											--| PLUME CACHEE : RIEN N'EST TRACE
        Q := RECT_TIRE( 0 );
        NOTE( "HIDE_PEN, PAINT_OVAL, LINE_TO, SHOW_PEN " & IMG_RECT( Q ) );
        HIDE_PEN; PAINT_OVAL( Q ); PAINT_RECT( Q ); LINE_TO( Q.BOT_RIGHT ); SHOW_PEN;
        PLUME_LIEU := Q.BOT_RIGHT;
        CONTROLE( Q, FALSE );
      when 9 =>											--| CADRES PENDANT OPEN_RGN
        declare
          N		  : constant INTEGER	  := INTEGER( 1 + HASARD( 3 ) );
          X, RG		  : RGN_HDL		  := NEW_RGN;
          ATTENDU, G	  : GRILLE		  := VIDE;
        begin
          NOTE( "OPEN_RGN, " & INTEGER'IMAGE( N ) & " CADRES, CLOSE_RGN" );
          OPEN_RGN;
          for K in 1 .. N loop
            Q := RECT_TIRE( 0 ); OW := ENTRE( 0, 40 ); OH := ENTRE( 0, 40 );
            case HASARD( 4 ) is
              when 0 => FRAME_RECT( Q ); if not VIDE_RECT( Q ) then MODELE_RECT( G, Q ); else G := VIDE; end if;
              when 1 => FRAME_OVAL( Q ); MODELE_OVALE( G, Q ); if VIDE_RECT( Q ) then G := VIDE; end if;
              when 2 => FRAME_ROUND_RECT( Q, OW, OH ); MODELE_ARRONDI( G, Q, OW, OH );
              when others => REGION_TIREE( RG, G, ( ( H => AH1 + 4, V => AV1 + 4 ), ( H => AH2 - 4, V => AV2 - 4 ) ) ); FRAME_RGN( RG );
            end case;
            for V in GRILLE'RANGE( 1 ) loop
              for H in GRILLE'RANGE( 2 ) loop ATTENDU( V, H ) := ATTENDU( V, H ) xor G( V, H ); end loop;
            end loop;
          end loop;
          CLOSE_RGN( X );
          DECODE( X, G );
          if G /= ATTENDU then
            for V in GRILLE'RANGE( 1 ) loop
              for H in GRILLE'RANGE( 2 ) loop
                if G( V, H ) /= ATTENDU( V, H ) then
                  ECHOUE( "REGION : PIXEL (" & IMG( LONG( H ) ) & "," & IMG( LONG( V ) ) & ") " & BOOLEAN'IMAGE( G( V, H ) ) );
                end if;
              end loop;
            end loop;
          end if;
          DISPOSE_RGN( X ); DISPOSE_RGN( RG );
          CONTROLE( ZONE, FALSE );									--| RIEN N'A ETE TRACE
        end;
      when 10 =>
        if HASARD( 4 ) = 0 then
          NOTE( "CONTROLE DE TOUTE L'AIRE" );
          CONTROLE( ZONE, TRUE );
        else
          Q := RECT_TIRE( 20 );
          NOTE( "CONTROLE DU RECTANGLE " & IMG_RECT( Q ) );
          CONTROLE( Q, FALSE );
        end if;
      when 12 =>											--| LOT 6D : POLYGONES
        declare
          N		  : constant NATURAL	  := 3 + NATURAL( HASARD( 5 ) );
          LOIN		  : constant BOOLEAN	  := HASARD( 5 ) = 0;
          PT, ATT		  : POINTS;
          NP		  : NATURAL		  := 0;
          P		  : POLY_HDL;
          BOITE, SRC, DST	  : RECT;
          D1		  : POINT;
          DH, DV		  : SHORT;
          procedure ATTEND ( Q1 :POINT ) is
          begin
            NP := NP + 1; ATT( NP ) := Q1;
          end ATTEND;
        begin
          for K in 1 .. N loop
            if LOIN and HASARD( 3 ) = 0 then PT( K ) := ( H => ENTRE( -2000, 2500 ), V => ENTRE( -2000, 2500 ) );
            else PT( K ) := ( H => ENTRE( AH1 - 10, AH2 + 10 ), V => ENTRE( AV1 - 10, AV2 + 10 ) ); end if;
          end loop;
          NOTE( "OPEN_POLY," & NATURAL'IMAGE( N ) & " POINTS " & IMG_PT( PT( 1 ) ) & IMG_PT( PT( 2 ) ) & IMG_PT( PT( 3 ) ) );
          P := OPEN_POLY;
          MOVE_TO( PT( 1 ) ); ATTEND( PT( 1 ) );
          for K in 2 .. N loop
            if K > 2 and HASARD( 6 ) = 0 then								--| UNE LIGNE QUI NE PART PAS DU DERNIER POINT
              D1 := ( H => PT( K - 1 ).H + 3, V => PT( K - 1 ).V ); MOVE_TO( D1 ); ATTEND( D1 );
            end if;
            if HASARD( 2 ) = 0 then LINE_TO( PT( K ) );
            else LINE( PT( K ).H - ATT( NP ).H, PT( K ).V - ATT( NP ).V ); end if;
            ATTEND( PT( K ) );
          end loop;
          if HASARD( 2 ) = 0 then LINE_TO( PT( 1 ) ); ATTEND( PT( 1 ) ); end if;
          CLOSE_POLY;
          PLUME_LIEU := ATT( NP );
          if POLYGONS."="( P, null ) or else P.all.all.T'LENGTH /= NP then
            ECHOUE( "POLYGONE :" & NATURAL'IMAGE( NP ) & " POINTS ATTENDUS" );
          end if;
          for K in 1 .. NP loop
            if P.all.all.T( P.all.all.T'FIRST + SHORT( K - 1 ) ) /= ATT( K ) then
              ECHOUE( "POLYGONE : POINT" & NATURAL'IMAGE( K ) & " " & IMG_PT( P.all.all.T( P.all.all.T'FIRST + SHORT( K - 1 ) ) )
                      & " AU LIEU DE " & IMG_PT( ATT( K ) ) );
            end if;
          end loop;
          BOITE := ( ATT( 1 ), ATT( 1 ) );
          for K in 2 .. NP loop
            BOITE := ( ( H => MINI( BOITE.TOP_LEFT.H, ATT( K ).H ), V => MINI( BOITE.TOP_LEFT.V, ATT( K ).V ) ),
                       ( H => MAXI( BOITE.BOT_RIGHT.H, ATT( K ).H ), V => MAXI( BOITE.BOT_RIGHT.V, ATT( K ).V ) ) );
          end loop;
          if P.all.all.E /= BOITE then ECHOUE( "POLYGONE : CADRE " & IMG_RECT( P.all.all.E ) & " AU LIEU DE " & IMG_RECT( BOITE ) ); end if;
          case HASARD( 4 ) is
            when 0 =>
              DH := ENTRE( -30, 30 ); DV := ENTRE( -30, 30 );
              NOTE( "OFFSET_POLY" & SHORT'IMAGE( DH ) & SHORT'IMAGE( DV ) );
              OFFSET_POLY( P, DH, DV );
              for K in 1 .. NP loop ATT( K ) := ( H => ATT( K ).H + DH, V => ATT( K ).V + DV ); end loop;
              OFFSET_RECT( BOITE, ( H => DH, V => DV ) );
            when 1 =>
              if not LOIN then
                SRC := RECT_MODERE( TRUE ); DST := RECT_MODERE( FALSE );
                NOTE( "MAP_POLY " & IMG_RECT( SRC ) & " -> " & IMG_RECT( DST ) );
                MAP_POLY( P, SRC, DST );
                for K in 1 .. NP loop ATT( K ) := REPORTE_PT( ATT( K ), SRC, DST ); end loop;
                BOITE := ( REPORTE_PT( BOITE.TOP_LEFT, SRC, DST ), REPORTE_PT( BOITE.BOT_RIGHT, SRC, DST ) );
              end if;
            when others => null;
          end case;
          for K in 1 .. NP loop
            if P.all.all.T( P.all.all.T'FIRST + SHORT( K - 1 ) ) /= ATT( K ) then
              ECHOUE( "POLYGONE DEPLACE : POINT" & NATURAL'IMAGE( K ) & " " & IMG_PT( P.all.all.T( P.all.all.T'FIRST + SHORT( K - 1 ) ) )
                      & " AU LIEU DE " & IMG_PT( ATT( K ) ) );
            end if;
          end loop;
          if P.all.all.E /= BOITE then ECHOUE( "POLYGONE DEPLACE : CADRE " & IMG_RECT( P.all.all.E ) & " AU LIEU DE " & IMG_RECT( BOITE ) ); end if;
          VERBE := VERBE_TIRE;
          NOTE( NOM_VERBE( VERBE ) & "_POLY," & NATURAL'IMAGE( NP ) & " POINTS " & IMG_PT( ATT( 1 ) ) & IMG_PT( ATT( 2 ) ) & IMG_PT( ATT( 3 ) )
                & IMG_PT( ATT( NP ) ) );
          if VERBE = 0 then										--| LE CADRE : LES LIGNES, L'UNE APRES L'AUTRE
            FRAME_POLY( P );
            for K in 1 .. NP - 1 loop
              MODELE_LIGNE( PLEINE, ATT( K ), ATT( K + 1 ), PLUME_TAILLE.H, PLUME_TAILLE.V );
              TRACE_MODELE( PLEINE, PLUME_MOTIF, PLUME_MODE );
            end loop;
          else
            MODELE_POLYGONE( PLEINE, ATT, NP );
            case VERBE is
              when 1 => PAINT_POLY( P ); when 2 => ERASE_POLY( P ); when 3 => INVERT_POLY( P );
              when others => FILL_POLY( P, REMPLI );
            end case;
            TRACE_VERBE( VERBE, PLEINE, PLEINE );
          end if;
          CONTROLE( DANS_L_AIRE( ( BOITE.TOP_LEFT, ( H => BOITE.BOT_RIGHT.H + PLUME_TAILLE.H, V => BOITE.BOT_RIGHT.V + PLUME_TAILLE.V ) ) ), FALSE );
          KILL_POLY( P );
          if POLYGONS."/="( P, null ) then ECHOUE( "KILL_POLY : LA POIGNEE N'EST PAS NULLE" ); end if;
        end;
      when 13 =>											--| LOT 6D : UNE REGION DE LIGNES OBLIQUES
        declare
          N		  : constant NATURAL	  := 3 + NATURAL( HASARD( 5 ) );
          MANIERE		  : constant LONG		  := HASARD( 3 );
          PT		  : POINTS;
          X		  : RGN_HDL		  := NEW_RGN;
          ATTENDU, G	  : GRILLE;
          P		  : POLY_HDL		  := null;
        begin
          for K in 1 .. N loop
            PT( K ) := ( H => ENTRE( AH1 - 10, AH2 + 10 ), V => ENTRE( AV1 - 10, AV2 + 10 ) );
            if HASARD( 5 ) = 0 then PT( K ).H := ENTRE( -300, -1 ); end if;					--| DES ARETES A GAUCHE DE L'ABSCISSE 0
          end loop;
          NOTE( "CLOSE_RGN SANS OPEN_RGN" );
          CLOSE_RGN( X );										--| SANS REGION OUVERTE : RIEN NE CHANGE
          if not EMPTY_RGN( X ) then ECHOUE( "CLOSE_RGN SANS OPEN_RGN : LA REGION A CHANGE" ); end if;
          NOTE( "OPEN_RGN, POLYGONE" & NATURAL'IMAGE( N ) & " POINTS " & IMG_PT( PT( 1 ) ) & IMG_PT( PT( 2 ) ) & IMG_PT( PT( 3 ) )
                & " MANIERE" & LONG'IMAGE( MANIERE ) );
          MODELE_POLYGONE( ATTENDU, PT, N );
          if MANIERE = 2 then										--| PAR FRAME_POLY (LE POLYGONE REVIENT A SON DEPART)
            P := OPEN_POLY; MOVE_TO( PT( 1 ) );
            for K in 2 .. N loop LINE_TO( PT( K ) ); end loop;
            LINE_TO( PT( 1 ) ); CLOSE_POLY;
          end if;
          OPEN_RGN;
          if MANIERE = 2 then
            FRAME_POLY( P );
          else
            MOVE_TO( PT( 1 ) );
            for K in 2 .. N loop
              if MANIERE = 0 then LINE_TO( PT( K ) ); else LINE( PT( K ).H - PT( K - 1 ).H, PT( K ).V - PT( K - 1 ).V ); end if;
            end loop;
            LINE_TO( PT( 1 ) );
          end if;
          PLUME_LIEU := PT( 1 );
          if HASARD( 2 ) = 0 then									--| CADRE D'ARC, PEINTURES : RIEN N'ENTRE DANS LA REGION
            Q := RECT_TIRE( 0 );
            FRAME_ARC( Q, ENTRE( -360, 360 ), ENTRE( -400, 400 ) ); PAINT_OVAL( Q ); PAINT_ARC( Q, 0, 90 );
          end if;
          if HASARD( 3 ) = 0 then									--| UN CADRE DE RECTANGLE : EN OU EXCLUSIF
            Q := RECT_TIRE( 0 ); FRAME_RECT( Q );
            if not VIDE_RECT( Q ) then
              MODELE_RECT( G, Q );
              for V in GRILLE'RANGE( 1 ) loop
                for H in GRILLE'RANGE( 2 ) loop ATTENDU( V, H ) := ATTENDU( V, H ) xor G( V, H ); end loop;
              end loop;
            end if;
          end if;
          CLOSE_RGN( X );
          COMPARE_REGION( X, ATTENDU, "REGION DE LIGNES" );
          DISPOSE_RGN( X );
          if POLYGONS."/="( P, null ) then KILL_POLY( P ); end if;
          CONTROLE( ZONE, FALSE );									--| RIEN N'A ETE TRACE
        end;
      when 14 =>											--| LOT 6D : ARCS
        declare
          DEB, ETE		  : SHORT;
        begin
          DEB := ENTRE( -400, 400 );
          case HASARD( 6 ) is
            when 0	    => ETE := 0;
            when 1	    => ETE := 180 * ENTRE( -2, 2 );
            when 2	    => ETE := 45 * ENTRE( -9, 9 ); DEB := 45 * ENTRE( -9, 9 );
            when others => ETE := ENTRE( -400, 400 );
          end case;
          case HASARD( 6 ) is
            when 0	    =>
              Q := ( ( H => ENTRE( -500, 100 ), V => ENTRE( -500, 80 ) ), ( H => ENTRE( 300, 1500 ), V => ENTRE( 240, 1200 ) ) );
            when 1 | 2  =>										--| UN CARRE ET DES MULTIPLES DE 45 DEGRES : LES RAYONS PASSENT
              Q.TOP_LEFT := ( H => ENTRE( ZONE.TOP_LEFT.H - 10, ZONE.TOP_LEFT.H + 60 ), V => ENTRE( ZONE.TOP_LEFT.V - 10, ZONE.TOP_LEFT.V + 40 ) );
              OW := ENTRE( 3, 90 );									--| PAR DES CENTRES DE PIXELS (DEPARTAGES PAR LES REGLES DU SECTEUR)
              Q.BOT_RIGHT := ( H => Q.TOP_LEFT.H + OW, V => Q.TOP_LEFT.V + OW );
              DEB := 45 * ENTRE( -9, 9 );
              if HASARD( 3 ) /= 0 then ETE := 45 * ENTRE( -9, 9 ); end if;
            when others =>
              Q := RECT_TIRE( 20 );
          end case;
          VERBE := VERBE_TIRE;
          if HASARD( 2 ) = 0 then VERBE := 3; end if;							--| L'INVERSION CHANGE TOUJOURS LES PIXELS
          NOTE( NOM_VERBE( VERBE ) & "_ARC " & IMG_RECT( Q ) & SHORT'IMAGE( DEB ) & SHORT'IMAGE( ETE ) );
          MODELE_ARC( PLEINE, CADRE, Q, DEB, ETE );
          case VERBE is
            when 0 => FRAME_ARC( Q, DEB, ETE ); when 1 => PAINT_ARC( Q, DEB, ETE ); when 2 => ERASE_ARC( Q, DEB, ETE );
            when 3 => INVERT_ARC( Q, DEB, ETE ); when others => FILL_ARC( Q, DEB, ETE, REMPLI );
          end case;
          TRACE_VERBE( VERBE, PLEINE, CADRE );
          CONTROLE( DANS_L_AIRE( Q ), FALSE );
        end;
      when 15 =>											--| LOT 6D : PT_TO_ANGLE
        declare
          A		  : SHORT;
          Q1		  : RECT;
          P1		  : POINT;
          W, HT		  : LONG_LONG;
          ATTENDU		  : LONG;
          L, T, RR, BB	  : SHORT;
          procedure VERIFIE ( Q2 :RECT; P2 :POINT; ANGLE :LONG ) is
          begin
            NOTE( "PT_TO_ANGLE " & IMG_RECT( Q2 ) & " " & IMG_PT( P2 ) );
            PT_TO_ANGLE( Q2, P2, A );
            if LONG( A ) /= ANGLE then ECHOUE( "PT_TO_ANGLE :" & SHORT'IMAGE( A ) & " AU LIEU DE" & LONG'IMAGE( ANGLE ) ); end if;
          end VERIFIE;
        begin
          for K in 1 .. 20 loop
            Q1 := RECT_TIRE( 20 );
            if HASARD( 5 ) = 0 then Q1 := ( ( H => ENTRE( -15000, 0 ), V => ENTRE( -15000, 0 ) ), ( H => ENTRE( 0, 15000 ), V => ENTRE( 0, 15000 ) ) ); end if;
            P1 := ( H => ENTRE( Q1.TOP_LEFT.H - 30, Q1.BOT_RIGHT.H + 30 ), V => ENTRE( Q1.TOP_LEFT.V - 30, Q1.BOT_RIGHT.V + 30 ) );
            W := LONG_LONG( Q1.BOT_RIGHT.H ) - LONG_LONG( Q1.TOP_LEFT.H ); if W <= 0 then W := 1; end if;
            HT := LONG_LONG( Q1.BOT_RIGHT.V ) - LONG_LONG( Q1.TOP_LEFT.V ); if HT <= 0 then HT := 1; end if;
            ATTENDU := CLASSE( ( 2 * LONG_LONG( P1.H ) - LONG_LONG( Q1.TOP_LEFT.H ) - LONG_LONG( Q1.BOT_RIGHT.H ) ) * HT,
                               ( LONG_LONG( Q1.TOP_LEFT.V ) + LONG_LONG( Q1.BOT_RIGHT.V ) - 2 * LONG_LONG( P1.V ) ) * W );
            if ATTENDU = -1 then ATTENDU := 0; end if;
            VERIFIE( Q1, P1, ATTENDU );
          end loop;
          L := ENTRE( 0, 300 ); RR := L + 2 * ENTRE( 1, 200 );						--| LES POINTS REMARQUABLES D'UN RECTANGLE AUX MILIEUX ENTIERS
          T := ENTRE( 0, 300 ); BB := T + 2 * ENTRE( 1, 200 );
          Q1 := ( ( H => L, V => T ), ( H => RR, V => BB ) );
          VERIFIE( Q1, ( H => ( L + RR ) / 2, V => T ), 0 );   VERIFIE( Q1, ( H => RR, V => T ), 45 );
          VERIFIE( Q1, ( H => RR, V => ( T + BB ) / 2 ), 90 );  VERIFIE( Q1, ( H => RR, V => BB ), 135 );
          VERIFIE( Q1, ( H => ( L + RR ) / 2, V => BB ), 180 ); VERIFIE( Q1, ( H => L, V => BB ), 225 );
          VERIFIE( Q1, ( H => L, V => ( T + BB ) / 2 ), 270 );  VERIFIE( Q1, ( H => L, V => T ), 315 );
          VERIFIE( Q1, ( H => ( L + RR ) / 2, V => ( T + BB ) / 2 ), 0 );
        end;
      when 16 =>											--| LOT 6D : MAP_PT, SCALE_PT, MAP_RECT, MAP_RGN
        declare
          S, D, E, ER	  : RECT;
          P1, P2		  : POINT;
          RG		  : RGN_HDL		  := NEW_RGN;
          PTS		  : TABLE_POINTS;
          NPTS		  : NATURAL		  := 0;
          ATTENDU		  : GRILLE;
          NB		  : NATURAL;
          I		  : SHORT;
          VV, HH		  : SHORT;
          function ECHELLE ( X, S1, S2, D1, D2 :SHORT ) return SHORT is
            R		  : LONG_LONG		  := LONG_LONG( X );
          begin
            if S1 /= S2 then R := PLANCHER_B( LONG_LONG( X ) * ( LONG_LONG( D2 ) - LONG_LONG( D1 ) ), LONG_LONG( S2 ) - LONG_LONG( S1 ) ); end if;
            if R < 1 then R := 1; end if;
            return SHORT( R );
          end ECHELLE;
        begin
          S := RECT_MODERE( TRUE ); D := RECT_MODERE( FALSE );
          P1 := ( H => ENTRE( AH1 - 30, AH2 + 30 ), V => ENTRE( AV1 - 30, AV2 + 30 ) );
          NOTE( "MAP_PT " & IMG_PT( P1 ) & " " & IMG_RECT( S ) & " -> " & IMG_RECT( D ) );
          P2 := P1; MAP_PT( P2, S, D );
          if P2 /= REPORTE_PT( P1, S, D ) then ECHOUE( "MAP_PT : " & IMG_PT( P2 ) & " AU LIEU DE " & IMG_PT( REPORTE_PT( P1, S, D ) ) ); end if;
          P1 := ( H => ENTRE( -5, 40 ), V => ENTRE( -5, 40 ) );
          NOTE( "SCALE_PT " & IMG_PT( P1 ) & " " & IMG_RECT( S ) & " -> " & IMG_RECT( D ) );
          P2 := P1; SCALE_PT( P2, S, D );
          if P2 /= ( H => ECHELLE( P1.H, S.TOP_LEFT.H, S.BOT_RIGHT.H, D.TOP_LEFT.H, D.BOT_RIGHT.H ),
                     V => ECHELLE( P1.V, S.TOP_LEFT.V, S.BOT_RIGHT.V, D.TOP_LEFT.V, D.BOT_RIGHT.V ) ) then
            ECHOUE( "SCALE_PT : " & IMG_PT( P2 ) );
          end if;
          E := RECT_TIRE( 30 ); ER := E;
          NOTE( "MAP_RECT " & IMG_RECT( E ) & " " & IMG_RECT( S ) & " -> " & IMG_RECT( D ) );
          MAP_RECT( ER, S, D );
          if ER /= ( REPORTE_PT( E.TOP_LEFT, S, D ), REPORTE_PT( E.BOT_RIGHT, S, D ) ) then ECHOUE( "MAP_RECT : " & IMG_RECT( ER ) ); end if;
          REGION_TIREE( RG, ATTENDU, ( ( H => AH1 + 4, V => AV1 + 4 ), ( H => AH2 - 4, V => AV2 - 4 ) ) );
          if not EMPTY_RGN( RG ) then									--| SES POINTS D'INVERSION, LUS PAR LE BANC
            if RG.all.all.T'LENGTH = 0 then
              E := RG.all.all.E;
              PTS( 1 ) := E.TOP_LEFT; PTS( 2 ) := ( H => E.BOT_RIGHT.H, V => E.TOP_LEFT.V );
              PTS( 3 ) := ( H => E.TOP_LEFT.H, V => E.BOT_RIGHT.V ); PTS( 4 ) := E.BOT_RIGHT; NPTS := 4;
            else
              I := RG.all.all.T'FIRST; VV := RG.all.all.T( I );
              while VV /= END_MARK loop
                I := I + 1;
                loop
                  HH := RG.all.all.T( I ); I := I + 1;
                  exit when HH = END_MARK;
                  NPTS := NPTS + 1; PTS( NPTS ) := ( H => HH, V => VV );
                end loop;
                VV := RG.all.all.T( I );
              end loop;
            end if;
          end if;
          NOTE( "MAP_RGN " & IMG_RECT( RG.all.all.E ) & NATURAL'IMAGE( NPTS ) & " POINTS " & IMG_RECT( S ) & " -> " & IMG_RECT( D ) );
          for K in 1 .. NPTS loop PTS( K ) := REPORTE_PT( PTS( K ), S, D ); end loop;
          for V in GRILLE'RANGE( 1 ) loop								--| LA PARITE DES POINTS REPORTES EN HAUT A GAUCHE DU PIXEL
            for H in GRILLE'RANGE( 2 ) loop
              NB := 0;
              for K in 1 .. NPTS loop
                if PTS( K ).V <= V and PTS( K ).H <= H then NB := NB + 1; end if;
              end loop;
              ATTENDU( V, H ) := NB mod 2 = 1;
            end loop;
          end loop;
          MAP_RGN( RG, S, D );
          COMPARE_REGION( RG, ATTENDU, "MAP_RGN" );
          DISPOSE_RGN( RG );
        end;
      when 17 =>											--| LOT 6D : RANDOM, STUFF_HEX
        declare
          R		  : SHORT;
          S		  : LONG_LONG;
          BUF		  : UBYTE_ARRAY( 0 .. 15 );
          TEXTE		  : STRING( 1 .. 25 );
          L		  : constant NATURAL	  := NATURAL( HASARD( 21 ) );
          CHIFFRES		  : constant STRING		  := "0123456789ABCDEFabcdef";
          MAUVAIS		  : BOOLEAN;
          function VALEUR ( C :CHARACTER ) return NATURAL is
          begin
            for K in CHIFFRES'RANGE loop
              if CHIFFRES( K ) = C then
                if K <= 16 then return K - 1; end if;
                return K - 7;
              end if;
            end loop;
            return 0;
          end VALEUR;
        begin
          if GET_RAND_SEED /= LONG( GRAINE_RANDOM ) then							--| LOT 6I : LA GRAINE SE LIT
            ECHOUE( "GET_RAND_SEED :" & LONG'IMAGE( GET_RAND_SEED ) & " AU LIEU DE" & LONG_LONG'IMAGE( GRAINE_RANDOM ) );
          end if;
          if HASARD( 3 ) = 0 then									--| LOT 6I : ET SE POSE ; UNE GRAINE HORS DE 1 .. 2**31 - 2 Y
            declare											--| EST RAMENEE (MODULO 2**31 - 1, 0 DEVENANT 1)
              G		  : LONG;
            begin
              case HASARD( 8 ) is
                when 0      => G := 0;
                when 1      => G := LONG'LAST;								--| 2**31 - 1 : CONGRU A 0
                when 2      => G := LONG'FIRST;
                when 3      => G := - LONG( HASARD( 100_000 ) );
                when 4      => G := 1;
                when 5      => G := LONG'LAST - 1;
                when others => G := LONG( HASARD( 46_340 ) ) * LONG( HASARD( 46_340 ) );
              end case;
              NOTE( "SET_RAND_SEED" & LONG'IMAGE( G ) );
              SET_RAND_SEED( G );
              GRAINE_RANDOM := LONG_LONG( G ) mod 2_147_483_647;
              if GRAINE_RANDOM = 0 then GRAINE_RANDOM := 1; end if;
              if GET_RAND_SEED /= LONG( GRAINE_RANDOM ) then
                ECHOUE( "SET_RAND_SEED" & LONG'IMAGE( G ) & " : GRAINE" & LONG'IMAGE( GET_RAND_SEED ) & " AU LIEU DE" & LONG_LONG'IMAGE( GRAINE_RANDOM ) );
              end if;
            end;
          end if;
          declare											--| LOT 6I : EQUAL_RECT, CONTRE LA COMPARAISON DES QUATRE COTES
            A		  : constant RECT		  := RECT_TIRE( 30 );
            C		  : RECT			  := A;
            ATTENDU		  : BOOLEAN;
          begin
            case HASARD( 6 ) is
              when 0      => C.TOP_LEFT.V  := C.TOP_LEFT.V	+ ENTRE( -1, 1 );
              when 1      => C.TOP_LEFT.H  := C.TOP_LEFT.H	+ ENTRE( -1, 1 );
              when 2      => C.BOT_RIGHT.V := C.BOT_RIGHT.V + ENTRE( -1, 1 );
              when 3      => C.BOT_RIGHT.H := C.BOT_RIGHT.H + ENTRE( -1, 1 );
              when 4      => C := RECT_TIRE( 30 );
              when others => null;
            end case;
            ATTENDU := A.TOP_LEFT.V = C.TOP_LEFT.V and A.TOP_LEFT.H = C.TOP_LEFT.H
                       and A.BOT_RIGHT.V = C.BOT_RIGHT.V and A.BOT_RIGHT.H = C.BOT_RIGHT.H;
            NOTE( "EQUAL_RECT, ATTENDU " & BOOLEAN'IMAGE( ATTENDU ) );
            if EQUAL_RECT( A, C ) /= ATTENDU or EQUAL_RECT( C, A ) /= ATTENDU then
              ECHOUE( "EQUAL_RECT : " & BOOLEAN'IMAGE( not ATTENDU ) & " AU LIEU DE " & BOOLEAN'IMAGE( ATTENDU ) );
            end if;
          end;
          for K in 1 .. 1 + HASARD( 20 ) loop
            GRAINE_RANDOM := ( GRAINE_RANDOM * 16_807 ) mod 2_147_483_647;
            S := GRAINE_RANDOM mod 65_536;
            if S >= 32_768 then S := S - 65_536; end if;
            if S = -32_768 then S := 0; end if;
            NOTE( "RANDOM, GRAINE ATTENDUE" & LONG_LONG'IMAGE( GRAINE_RANDOM ) );
            R := RANDOM;
            if LONG_LONG( R ) /= S then ECHOUE( "RANDOM :" & SHORT'IMAGE( R ) & " AU LIEU DE" & LONG_LONG'IMAGE( S ) ); end if;
          end loop;
          for K in 1 .. L loop TEXTE( K ) := CHIFFRES( 1 + INTEGER( HASARD( 22 ) ) ); end loop;
          MAUVAIS := L >= 2 and HASARD( 6 ) = 0;
          if MAUVAIS then TEXTE( 1 + INTEGER( HASARD( LONG( 2 * ( L / 2 ) ) ) ) ) := 'G'; end if;
          BUF := ( others => 170 );
          NOTE( "STUFF_HEX " & '"' & TEXTE( 1 .. L ) & '"' );
          begin
            STUFF_HEX( BUF( 2 )'ADDRESS, TEXTE( 1 .. L ) );
            if MAUVAIS then ECHOUE( "STUFF_HEX : PAS DE CONSTRAINT_ERROR" ); end if;
          exception
            when CONSTRAINT_ERROR => if not MAUVAIS then raise; end if;
          end;
          for K in BUF'RANGE loop
            if not MAUVAIS and K >= 2 and K < 2 + L / 2 then
              if NATURAL( BUF( K ) ) /= 16 * VALEUR( TEXTE( 2 * ( K - 2 ) + 1 ) ) + VALEUR( TEXTE( 2 * ( K - 2 ) + 2 ) ) then
                ECHOUE( "STUFF_HEX : OCTET" & INTEGER'IMAGE( K ) );
              end if;
            elsif BUF( K ) /= 170 then
              ECHOUE( "STUFF_HEX : OCTET" & INTEGER'IMAGE( K ) & " ECRIT A TORT" );
            end if;
          end loop;
        end;
      when 18 .. 21 =>										--| LOT 6E : COPY_BITS, COPY_MASK
        OP_TRANSFERT( GENRE );
      when 22 =>											--| LOT 6E : SCROLL_RECT
        OP_DEFILEMENT;
      when 23 =>											--| LOT 6F : TEXTE
        OP_TEXTE;
      when 24 =>											--| LOT 6F : ORIGINE DU PORT
        OP_ORIGINE;
      when 25 =>											--| LOT 6F : ALGEBRE DES PORTS
        OP_PORTS;
      when 26 =>											--| LOT 6F : CURSEUR
        OP_CURSEUR;
      when others =>										--| UN TRACE QUI DEBORDE LARGEMENT : LA
        Q := ( ( H => ENTRE( -500, 100 ), V => ENTRE( -500, 80 ) ), ( H => ENTRE( 300, 1500 ), V => ENTRE( 240, 1200 ) ) );	--| DECOUPE LE RAMENE A LA ZONE
        VERBE := 1 + VERBE_TIRE mod 4;
        NOTE( NOM_VERBE( VERBE ) & "_OVAL ET _RECT DEBORDANTS " & IMG_RECT( Q ) );
        MODELE_OVALE( PLEINE, Q );
        case VERBE is
          when 1 => PAINT_OVAL( Q ); when 2 => ERASE_OVAL( Q ); when 3 => INVERT_OVAL( Q ); when others => FILL_OVAL( Q, REMPLI );
        end case;
        TRACE_VERBE( VERBE, PLEINE, PLEINE );
        CONTROLE( ZONE, FALSE );
    end case;
  end UNE_OPERATION;

begin
  declare
    package ENTIERS		  is new TEXT_IO.INTEGER_IO( INTEGER );
    F			  : TEXT_IO.FILE_TYPE;
  begin
    TEXT_IO.OPEN( F, TEXT_IO.IN_FILE, "ESSAI_TRACE.PARAM" );
    ENTIERS.GET( F, NB_GRAINES ); ENTIERS.GET( F, NB_OPS );
    begin
      ENTIERS.GET( F, PREMIERE );
    exception
      when TEXT_IO.END_ERROR => null;
    end;
    TEXT_IO.CLOSE( F );
  end;
  TEXT_IO.PUT_LINE( "ESSAI_TRACE :" & INTEGER'IMAGE( NB_GRAINES ) & " GRAINES DE" & INTEGER'IMAGE( NB_OPS ) & " OPERATIONS" );
  CALCULE_SINUS;
  if SINUS_B( 30 ) /= 8_388_608 or SINUS_B( 45 ) /= 11_863_283 or SINUS_B( 90 ) /= 16_777_216 then
    TEXT_IO.PUT_LINE( "TABLE DES SINUS DU BANC FAUSSE" );
  end if;
  OPEN_PORT( PORT );
  BITS_ECRAN := PORT.all.all.O.PORT_BITS;								--| LOT 6E
  declare												--| LOT 6F : LE PILOTE DE LA SOURIS (DRVR 0), POUR GET_MOUSE ET
    PILOTE		  : DEVICES.DRIVER;								--| SHOW_CURSOR ; IL MONTRE LE CURSEUR (INIT_CURSOR), QUE LA LIGNE
  begin												--| SUIVANTE CACHE
    DEVICES.OPEN_DRIVER( PILOTE, 0 );
  end;
  HIDE_CURSOR;											--| LE CURSEUR NE DOIT PAS SE MELER AUX PIXELS

  for GRAINE in PREMIERE .. PREMIERE + NB_GRAINES - 1 loop
    GERME := LONG( GRAINE );
    declare
      I			  : INTEGER		  := 0;
    begin
      CLIP_RECT( ZONE ); MODELE_RECT( DECOUPE, ZONE );
      RECT_RGN( PORT.all.all.O.VIS_RGN, ( ( 0, 0 ), ( H => SCREEN_WIDTH, V => SCREEN_HEIGHT ) ) );
      VISIBLE := ( others => ( others => TRUE ) );
      PEN_NORMAL; BACK_PAT( PAT_WHITE );
      PLUME_TAILLE := ( 1, 1 ); PLUME_MODE := SRC_COPY; PLUME_MOTIF := PAT_BLACK; FOND := PAT_WHITE; REMPLI := PAT_BLACK;
      EN_MEMOIRE := GRAINE mod 3 = 0;									--| LOT 6E : UNE GRAINE SUR TROIS DANS UN PLAN EN MEMOIRE, REMPLI
      if EN_MEMOIRE then										--| AU HASARD
        GRAINES_EN_MEMOIRE := GRAINES_EN_MEMOIRE + 1;
        for V in MEMOIRE'RANGE( 1 ) loop
          for H in MEMOIRE'RANGE( 2 ) loop MEMOIRE( V, H ) := HASARD( 2 ) = 0; end loop;
        end loop;
        SET_PORT_BITS( ( MEMOIRE'ADDRESS, 26, MEMOIRE_BORNES ) );
      else
        SET_PORT_BITS( BITS_ECRAN );
      end if;
      ERASE_RECT( ZONE );										--| LA ZONE EN BLANC, LE TOUR TEL QU'IL EST
      for V in GRILLE'RANGE( 1 ) loop
        for H in GRILLE'RANGE( 2 ) loop ECRAN( V, H ) := GET_PIXEL( H, V ); end loop;
      end loop;
      for V in ZONE.TOP_LEFT.V .. ZONE.BOT_RIGHT.V - 1 loop
        for H in ZONE.TOP_LEFT.H .. ZONE.BOT_RIGHT.H - 1 loop
          if ECRAN( V, H ) then I := -1; end if;
        end loop;
      end loop;
      declare											--| GET_PIXEL SUR UN PLAN EN MEMOIRE
        BITS		  : BITS_PLANE( 10 .. 13, 20 .. 27 );
        PLAN		  : constant BIT_MAP	  := ( BITS'ADDRESS, 1, ( ( H => 20, V => 10 ), ( H => 28, V => 14 ) ) );
        ECRAN_BITS		  : constant BIT_MAP	  := PORT.all.all.O.PORT_BITS;
      begin
        NOTE( "GET_PIXEL SUR UN PLAN EN MEMOIRE" );
        for V in BITS'RANGE( 1 ) loop
          for H in BITS'RANGE( 2 ) loop BITS( V, H ) := HASARD( 2 ) = 0; end loop;
        end loop;
        SET_PORT_BITS( PLAN );
        for V in SHORT range 9 .. 14 loop
          for H in SHORT range 19 .. 28 loop
            if GET_PIXEL( H, V ) /= ( V in BITS'RANGE( 1 ) and then H in BITS'RANGE( 2 ) and then BITS( V, H ) ) then
              SET_PORT_BITS( ECRAN_BITS );
              ECHOUE( "GET_PIXEL (" & IMG( LONG( H ) ) & "," & IMG( LONG( V ) ) & ") DU PLAN EN MEMOIRE" );
            end if;
          end loop;
        end loop;
        SET_PORT_BITS( ECRAN_BITS );
      end;
      NOTE( "ERASE_RECT DE LA ZONE" );
      if I = -1 then ECHOUE( "LA ZONE N'EST PAS BLANCHE APRES ERASE_RECT" ); end if;
      MOVE_TO( ( 0, 0 ) ); PLUME_LIEU := ( 0, 0 );
      for N in 1 .. NB_OPS loop
        I := N;
        UNE_OPERATION( N );
      end loop;
      I := NB_OPS + 1; NOTE( "FIN DE LA GRAINE" );
      CONTROLE( ZONE, TRUE );
      declare
        NOIRS		  : NATURAL		  := 0;
      begin
        for V in ZONE.TOP_LEFT.V .. ZONE.BOT_RIGHT.V - 1 loop
          for H in ZONE.TOP_LEFT.H .. ZONE.BOT_RIGHT.H - 1 loop
            if ECRAN( V, H ) then NOIRS := NOIRS + 1; end if;
          end loop;
        end loop;
        TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " :" & NATURAL'IMAGE( NOIRS ) & " PIXELS NOIRS DANS LA ZONE A LA FIN" );
      end;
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
  TEXT_IO.PUT_LINE( "PIXELS RELUS :" & LONG'IMAGE( PIXELS_LUS ) );
  TEXT_IO.PUT_LINE( "GRAINES EN MEMOIRE :" & NATURAL'IMAGE( GRAINES_EN_MEMOIRE ) );
  TEXT_IO.PUT_LINE( "BILAN" & NATURAL'IMAGE( ECHECS ) & " ECHEC(S) SUR" & INTEGER'IMAGE( NB_GRAINES ) & " GRAINES DE"
                    & INTEGER'IMAGE( NB_OPS ) & " OPERATIONS" );
  ASM_CODE.SLIT;
  ASM_CODE.HALTED := TRUE;

exception
  when others =>
    TEXT_IO.PUT_LINE( "ECHEC  EXCEPTION INATTENDUE (VOIR LE MESSAGE QUI SUIT)" );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;
    raise;
end	ESSAI_TRACE;
