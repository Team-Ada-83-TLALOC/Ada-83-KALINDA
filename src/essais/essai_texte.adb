--        ESSAI_TEXTE                   BANC DE TEXT_EDIT (LOT 6G), SANS BUREAU
--
--        LANCE PAR scripts/essai_texte.sh (SOUS XVFB). LE FICHIER ESSAI_TEXTE.PARAM DU REPERTOIRE COURANT DONNE LE
--        NOMBRE DE GRAINES, LE NOMBRE D'OPERATIONS PAR GRAINE ET LA PREMIERE GRAINE.
--
--        UN EDITEUR EST OUVERT DANS UN PORT SUR TOUT L'ECRAN, AVEC UNE POLICE, UN STYLE, UNE TAILLE ET UN MODE TIRES AU
--        HASARD, UN DEST_RECT ET UN VIEW_RECT TIRES DANS UNE ZONE ; L'AIRE AUTOUR EST PEINTE D'UN MOTIF. OPERATIONS TIREES
--        AU HASARD : TE_KEY (CARACTERES, RETOURS, EFFACEMENTS, FLECHES AVEC OU SANS MAJUSCULE), TE_INSERT, TE_DELETE,
--        TE_CUT, TE_COPY, TE_PASTE, TE_SET_SELECT, TE_CLICK (SIMPLE, DOUBLE, ETENDU, SUIVI ARRETE PAR CLICK_LOOP),
--        TE_ACTIVATE ET TE_DEACTIVATE, TE_UPDATE (APRES UN GRIBOUILLAGE DANS LA VUE), TE_SCROLL, TE_SET_JUST, TE_SET_TEXT,
--        DEST_RECT ET VIEW_RECT CHANGES PUIS TE_CAL_TEXT, TE_IDLE, LA LONGUEUR DU TESCRAP, TEXT_BOX, SET_WORD_BREAK, CR_ONLY,
--        LA POLICE DU PORT CHANGEE (L'EDITEUR GARDE LA SIENNE), UN EDITEUR NEUF (TE_DISPOSE, TE_NEW, TE_INSERT).
--
--        APRES CHAQUE OPERATION, L'EDITEUR EST COMPARE A UN MODELE : LE TEXTE, SA LONGUEUR, LA SELECTION, LA TABLE DES
--        DEBUTS DE LIGNE, L'ETAT ACTIF ET LE TRAIT D'INSERTION, LE TESCRAP, LE TEXTE DU PORT ; PUIS L'AIRE A L'ECRAN EST
--        COMPAREE PIXEL A PIXEL A UNE IMAGE DU MODELE, TRACEE DANS UN PLAN EN MEMOIRE PAR DRAW : LE MOTIF HORS DE LA VUE ;
--        DANS LA VUE, LE BLANC, LE TEXTE LIGNE A LIGNE (DRAW_TEXT), PUIS LA SELECTION INVERSEE OU LE TRAIT.
--
--        LE MODELE DES LIGNES (LA REGLE DU LOT 6G) : UNE LIGNE QUI COMMENCE EN S VA JUSQU'AU PREMIER RETOUR (COMPRIS) ; UN
--        CARACTERE AUTRE QU'UN BLANC QUI DEPASSERAIT LA LARGEUR DU DEST_RECT LA COUPE APRES LA DERNIERE SUITE DE CASSANTS,
--        OU A DEFAUT AVANT LUI (AU MOINS UN CARACTERE) ; LE RETOUR N'A PAS DE LARGEUR ; APRES UN RETOUR FINAL, UNE LIGNE
--        VIDE. LA JUSTIFICATION DECALE LA LIGNE DE ( LARGEUR - LARGEUR SANS LES BLANCS NI LE RETOUR DE FIN ) / 2 OU DE
--        TOUT. L'ABSCISSE D'UNE POSITION EST RAMENEE ENTRE LES BORDS DU DEST_RECT. LA SELECTION : SUR SA PREMIERE LIGNE DEPUIS
--        SON DEBUT (DEPUIS LE BORD GAUCHE SI ELLE COMMENCE LA LIGNE), SUR SA DERNIERE JUSQU'A SA FIN (JUSQU'AU BORD DROIT SI
--        ELLE FINIT AU DEBUT D'UNE LIGNE, QUI N'EST ALORS PAS PRISE), D'UN BORD A L'AUTRE ENTRE LES DEUX. LE POINT CLIQUE :
--        AU-DESSUS DU TEXTE 0, AU-DESSOUS LA FIN, SINON DANS SA LIGNE AVANT LE CARACTERE DONT LA MOITIE GAUCHE LE CONTIENT,
--        AU PLUS AVANT LE RETOUR DE FIN.

with TEXT_IO, CALENDAR, SYSTEM;
with ASM_CODE, TYPES, MEMORY, KALINDA, GLOBALES, ESSAI_TEXTE_AUX;
use  SYSTEM, TYPES, KALINDA;

          procedure		ESSAI_TEXTE	is

  use DRAW, TEXT_EDIT, TOOL_UTILS, EVENTS;

  AIRE			  : constant RECT		  := ( ( H => 88, V => 80 ), ( H => 432, V => 344 ) );	--| MULTIPLES DE 8 : LE
  ZONE			  : constant RECT		  := ( ( H => 100, V => 92 ), ( H => 420, V => 332 ) );	--| MOTIF EST LE MEME A
  BOITE			  : constant RECT		  := ( ( H => 464, V => 80 ), ( H => 720, V => 344 ) );	--| L'ECRAN ET EN MEMOIRE
  subtype PLAN_AIRE		  is BITS_PLANE( 80 .. 343, 88 .. 431 );
  subtype PLAN_BOITE	  is BITS_PLANE( 80 .. 343, 464 .. 719 );
  ATTENDU_A, LU_A		  : PLAN_AIRE;
  ATTENDU_B, LU_B		  : PLAN_BOITE;
  BITS_ECRAN		  : BIT_MAP;

  MAXT			  : constant		  := 1400;
  subtype TEXTE_M		  is STRING( 1 .. MAXT );
  type TABLE_M		  is array ( INTEGER range 1 .. MAXT + 2 ) of NATURAL;
  type LARGEURS		  is array ( CHARACTER ) of SHORT;
  type EDITEUR_M		  is record								--| LE MODELE D'UN EDITEUR
                                    T		: TEXTE_M;
                                    L		: NATURAL;
                                    DEST, VUE	: RECT;
                                    JUST	: JUSTIFICATION;
                                    CR_SEUL	: BOOLEAN;
                                    BLANCS	: BOOLEAN;						--| SET_WORD_BREAK( BLANCS_SEULS )
                                    LH, FA	: SHORT;
                                    D		: TABLE_M;						--| LES DEBUTS DE LIGNE
                                    N		: POSITIVE;
                                  end record;
  type SAVOIR		  is ( OUI, NON, INCONNU );

  M, MB			  : EDITEUR_M;								--| L'EDITEUR ET LA BOITE DE TEXT_BOX
  LARG_TE, LARG_P		  : LARGEURS;								--| DANS LA POLICE DE L'EDITEUR, DANS CELLE DU PORT
  SS, SE			  : NATURAL		  := 0;
  SCRAP			  : TEXTE_M;
  LS			  : NATURAL		  := 0;
  ACTIF			  : BOOLEAN		  := FALSE;
  TRAIT			  : SAVOIR		  := NON;
  CLIC_M			  : INTEGER		  := -1;						--| LA POSITION DU CLIC PRECEDENT

  TEH			  : TE_HDL;
  PORT, PORT_M		  : GRAF_PORT		  := null;
  TF_FONT, TF_SIZE		  : SHORT			  := 0;						--| LE TEXTE DE L'EDITEUR
  TF_FACE			  : STYLE			  := ( others => FALSE );
  TF_MODE			  : TRANSFER_MODE		  := SRC_COPY;
  PF_FONT, PF_SIZE		  : SHORT			  := 0;						--| LE TEXTE DU PORT
  PF_FACE			  : STYLE			  := ( others => FALSE );
  PF_MODE			  : TRANSFER_MODE		  := SRC_COPY;
  PF_EXTRA		  : FIXED			  := 0;
  FOND			  : PATTERN		  := PAT_GRAY;

  GERME			  : LONG			  := 1;
  NB_GRAINES, NB_OPS	  : INTEGER		  := 1;
  PREMIERE		  : INTEGER		  := 1;
  ECHECS			  : NATURAL		  := 0;
  ECHEC			  : exception;
  RAISON			  : STRING( 1 .. 300 );
  LR			  : NATURAL		  := 0;
  DERNIERE		  : STRING( 1 .. 200 );
  LD			  : NATURAL		  := 0;
  COMPTES			  : array ( 0 .. 24 ) of NATURAL := ( others => 0 );
  PIXELS_LUS		  : LONG_LONG		  := 0;
  LIGNES_VUES		  : LONG			  := 0;
  MAX_LIGNES		  : NATURAL		  := 0;						--| LE PLUS GRAND NOMBRE DE LIGNES VU
  CARACTERES		  : constant STRING( 1 .. 11 )  := ",.;:!?-'()/";
  JAMBAGES		  : constant STRING( 1 .. 8 )	  := "gjpqy_,;";


  function  HASARD		  ( N :LONG ) return LONG is
    HI			  : constant LONG		  := GERME / 127_773;
    LO			  : constant LONG		  := GERME mod 127_773;
  begin
    GERME := 16_807 * LO - 2_836 * HI;
    if GERME <= 0 then GERME := GERME + 2_147_483_647; end if;
    return GERME mod N;
  end HASARD;

  function  ENTRE		  ( A, B :INTEGER ) return INTEGER is
  begin
    return A + INTEGER( HASARD( LONG( B - A + 1 ) ) );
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

  function  BORNE		  ( X :INTEGER ) return SHORT is
  begin
    if X > 32_000 then return 32_000; elsif X < -32_000 then return -32_000; end if;
    return SHORT( X );
  end BORNE;


												--| - - - - - - - - - - - - - - - - - - - - - - - LE MODELE DES LIGNES - - - - - - - - - - - - - - - - - - - - - - -

  function  CASSE_M		  ( E :EDITEUR_M; I :NATURAL ) return BOOLEAN is
    C			  : constant CHARACTER	  := E.T( I + 1 );
  begin
    if E.BLANCS then
      return C = ' ' or C = ASCII.CR;
    end if;
    return not ( C in 'a' .. 'z' or C in 'A' .. 'Z' or C in '0' .. '9' or C = '_' or C = '.' or C = '''
                 or C >= CHARACTER'VAL( 192 ) );
  end CASSE_M;

  function  FIN_M		  ( E :EDITEUR_M; W :LARGEURS; S :NATURAL ) return NATURAL is
    LARGE			  : constant INTEGER	  := INTEGER( E.DEST.BOT_RIGHT.H - E.DEST.TOP_LEFT.H );
    X			  : INTEGER		  := 0;
    COUPE			  : NATURAL		  := S;
    C			  : CHARACTER;
  begin
    for I in S .. E.L - 1 loop
      C := E.T( I + 1 );
      if C = ASCII.CR then
        return I + 1;
      end if;
      if not E.CR_SEUL then
        if C /= ' ' and then X + INTEGER( W( C ) ) > LARGE then
          if COUPE > S then return COUPE; elsif I > S then return I; else return I + 1; end if;
        end if;
        X := X + INTEGER( W( C ) );
        if CASSE_M( E, I ) and then ( I + 1 = E.L or else not CASSE_M( E, I + 1 ) ) then
          COUPE := I + 1;
        end if;
      end if;
    end loop;
    return E.L;
  end FIN_M;

  procedure LIGNES_M	  ( E :in out EDITEUR_M; W :LARGEURS ) is
    S, F			  : NATURAL		  := 0;
  begin
    E.N := 1;
    E.D( 1 ) := 0;
    loop
      F := FIN_M( E, W, S );
      exit when F >= E.L;
      E.N := E.N + 1;
      E.D( E.N ) := F;
      S := F;
    end loop;
    if E.L > 0 and then E.T( E.L ) = ASCII.CR then
      E.N := E.N + 1;
      E.D( E.N ) := E.L;
    end if;
    E.D( E.N + 1 ) := E.L;
  end LIGNES_M;

  function  LIGNE_M		  ( E :EDITEUR_M; P :NATURAL ) return POSITIVE is
  begin
    for I in reverse 1 .. E.N loop
      if E.D( I ) <= P then return I; end if;
    end loop;
    return 1;
  end LIGNE_M;

  function  LARGEUR_M	  ( E :EDITEUR_M; W :LARGEURS; A, B :NATURAL ) return INTEGER is
    X			  : INTEGER		  := 0;
  begin
    for I in A + 1 .. B loop X := X + INTEGER( W( E.T( I ) ) ); end loop;
    return X;
  end LARGEUR_M;

  function  DECALAGE_M	  ( E :EDITEUR_M; W :LARGEURS; I :POSITIVE ) return INTEGER is
    S			  : constant NATURAL	  := E.D( I );
    F			  : NATURAL		  := E.D( I + 1 );
    RESTE			  : INTEGER;
  begin
    if E.JUST = LEFT_JUST then return 0; end if;
    while F > S and then ( E.T( F ) = ' ' or E.T( F ) = ASCII.CR ) loop F := F - 1; end loop;
    RESTE := INTEGER( E.DEST.BOT_RIGHT.H - E.DEST.TOP_LEFT.H ) - LARGEUR_M( E, W, S, F );
    if E.JUST = CENTER_JUST then return RESTE / 2; end if;
    return RESTE;
  end DECALAGE_M;

  function  HAUT_M		  ( E :EDITEUR_M; I :POSITIVE ) return INTEGER is
  begin
    return INTEGER( E.DEST.TOP_LEFT.V ) + ( I - 1 ) * INTEGER( E.LH );
  end HAUT_M;

  function  X_M		  ( E :EDITEUR_M; W :LARGEURS; P :NATURAL ) return SHORT is
    I			  : constant POSITIVE	  := LIGNE_M( E, P );
    X			  : INTEGER;
  begin
    X := INTEGER( E.DEST.TOP_LEFT.H ) + DECALAGE_M( E, W, I ) + LARGEUR_M( E, W, E.D( I ), P );
    if X > INTEGER( E.DEST.BOT_RIGHT.H ) then X := INTEGER( E.DEST.BOT_RIGHT.H ); end if;
    if X < INTEGER( E.DEST.TOP_LEFT.H ) then X := INTEGER( E.DEST.TOP_LEFT.H ); end if;
    return BORNE( X );
  end X_M;

  function  POINT_M		  ( E :EDITEUR_M; W :LARGEURS; PT :POINT ) return NATURAL is
    DV			  : constant INTEGER	  := INTEGER( PT.V ) - INTEGER( E.DEST.TOP_LEFT.V );
    I			  : POSITIVE;
    S, F			  : NATURAL;
    X			  : INTEGER;
  begin
    if DV < 0 then return 0; end if;
    if DV / INTEGER( E.LH ) + 1 > E.N then return E.L; end if;
    I := DV / INTEGER( E.LH ) + 1;
    S := E.D( I );
    F := E.D( I + 1 );
    if F > S and then E.T( F ) = ASCII.CR then F := F - 1; end if;
    X := INTEGER( E.DEST.TOP_LEFT.H ) + DECALAGE_M( E, W, I );
    for P in S .. F - 1 loop
      if INTEGER( PT.H ) < X + INTEGER( W( E.T( P + 1 ) ) ) / 2 then return P; end if;
      X := X + INTEGER( W( E.T( P + 1 ) ) );
    end loop;
    return F;
  end POINT_M;

  procedure MOT_M		  ( E :EDITEUR_M; P :NATURAL; S, F :out NATURAL ) is
    X, Y			  : NATURAL		  := P;
  begin
    while X > 0 and then not CASSE_M( E, X - 1 ) loop X := X - 1; end loop;
    while Y < E.L and then not CASSE_M( E, Y ) loop Y := Y + 1; end loop;
    if X = Y and Y < E.L then Y := Y + 1; end if;
    S := X; F := Y;
  end MOT_M;


												--| - - - - - - - - - - - - - - - - - - - - - - - L'IMAGE DU MODELE - - - - - - - - - - - - - - - - - - - - - - - -

  procedure MESURER		  ( FONT, SIZE :SHORT; FACE :STYLE; W :out LARGEURS; LH, FA :out SHORT ) is		--| DANS PORT_M
    X			  : LARGEURS;
    FI			  : FONT_INFO;
  begin
    TEXT_FONT( FONT ); TEXT_SIZE( SIZE ); TEXT_FACE( FACE ); SPACE_EXTRA( 0 );
    for C in CHARACTER loop X( C ) := CHAR_WIDTH( C ); end loop;
    X( ASCII.CR ) := 0;
    W := X;
    FI := GET_FONT_INFO;
    LH := FI.ASCENT + FI.DESCENT + FI.LEADING;
    FA := FI.ASCENT + FI.LEADING;
  end MESURER;

  procedure PLAGE_M		  ( E :EDITEUR_M; W :LARGEURS; A, B :NATURAL ) is
    LA, LB		  : POSITIVE;
    BORD			  : BOOLEAN		  := FALSE;
    G, D			  : SHORT;
    HAUT			  : INTEGER;
  begin
    if A >= B then return; end if;
    LA := LIGNE_M( E, A ); LB := LIGNE_M( E, B );
    if LB > LA and then E.D( LB ) = B then LB := LB - 1; BORD := TRUE; end if;
    for I in LA .. LB loop
      HAUT := HAUT_M( E, I );
      if HAUT < INTEGER( E.VUE.BOT_RIGHT.V ) and HAUT + INTEGER( E.LH ) > INTEGER( E.VUE.TOP_LEFT.V ) then
        G := E.DEST.TOP_LEFT.H; D := E.DEST.BOT_RIGHT.H;
        if I = LA and A /= E.D( LA ) then G := X_M( E, W, A ); end if;
        if I = LB and not BORD then D := X_M( E, W, B ); end if;
        if G < D then
          INVERT_RECT( ( ( V => SHORT( HAUT ), H => G ), ( V => SHORT( HAUT ) + E.LH, H => D ) ) );
        end if;
      end if;
    end loop;
  end PLAGE_M;

  procedure RENDRE		  ( E :EDITEUR_M; W :LARGEURS; FONT, SIZE :SHORT; FACE :STYLE; MODE :TRANSFER_MODE;
                                  MARQUES :BOOLEAN; S1, S2 :NATURAL; AVEC_TRAIT :BOOLEAN ) is			--| DANS PORT_M : LA VUE
    HAUT			  : INTEGER;
    S, F			  : NATURAL;
  begin
    TEXT_FONT( FONT ); TEXT_SIZE( SIZE ); TEXT_FACE( FACE ); TEXT_MODE( MODE ); SPACE_EXTRA( 0 );
    CLIP_RECT( E.VUE );
    ERASE_RECT( E.VUE );
    for I in 1 .. E.N loop
      HAUT := HAUT_M( E, I );
      exit when HAUT >= INTEGER( E.VUE.BOT_RIGHT.V );
      if HAUT + INTEGER( E.LH ) > INTEGER( E.VUE.TOP_LEFT.V ) then
        LIGNES_VUES := LIGNES_VUES + 1;
        S := E.D( I ); F := E.D( I + 1 );
        if F > S and then E.T( F ) = ASCII.CR then F := F - 1; end if;
        if F > S then
          MOVE_TO( ( H => BORNE( INTEGER( E.DEST.TOP_LEFT.H ) + DECALAGE_M( E, W, I ) ), V => BORNE( HAUT + INTEGER( E.FA ) ) ) );
          DRAW_TEXT( E.T( S + 1 )'ADDRESS, 0, F - S );
        end if;
      end if;
    end loop;
    if MARQUES then
      if S1 < S2 then
        PLAGE_M( E, W, S1, S2 );
      elsif AVEC_TRAIT then
        HAUT := HAUT_M( E, LIGNE_M( E, S1 ) );
        if HAUT < INTEGER( E.VUE.BOT_RIGHT.V ) and HAUT + INTEGER( E.LH ) > INTEGER( E.VUE.TOP_LEFT.V ) then
          INVERT_RECT( ( ( V => SHORT( HAUT ), H => X_M( E, W, S1 ) ), ( V => SHORT( HAUT ) + E.LH, H => X_M( E, W, S1 ) + 1 ) ) );
        end if;
      end if;
    end if;
    CLIP_RECT( ( ( -30_000, -30_000 ), ( 30_000, 30_000 ) ) );
  end RENDRE;

  procedure MONTRE		  ( ATT, LU :BITS_PLANE; V0, H0 :SHORT ) is					--| LES DEUX IMAGES AUTOUR DU PREMIER ECART
    LIGNE			  : STRING( 1 .. 61 );
  begin
    for V in V0 - 6 .. V0 + 6 loop
      if V in ATT'RANGE( 1 ) then
        for H in H0 - 30 .. H0 + 30 loop
          if H not in ATT'RANGE( 2 ) then
            LIGNE( INTEGER( H - H0 + 31 ) ) := ' ';
          elsif ATT( V, H ) = LU( V, H ) then
            if ATT( V, H ) then LIGNE( INTEGER( H - H0 + 31 ) ) := '#'; else LIGNE( INTEGER( H - H0 + 31 ) ) := '.'; end if;
          elsif ATT( V, H ) then
            LIGNE( INTEGER( H - H0 + 31 ) ) := 'A';							--| ATTENDU NOIR, LU BLANC
          else
            LIGNE( INTEGER( H - H0 + 31 ) ) := 'L';							--| ATTENDU BLANC, LU NOIR
          end if;
        end loop;
        TEXT_IO.PUT_LINE( "    " & SHORT'IMAGE( V ) & " " & LIGNE );
      end if;
    end loop;
  end MONTRE;

  procedure COMPARER	  ( ATT, LU :BITS_PLANE; QUOI :STRING ) is
    ECARTS		  : NATURAL		  := 0;
    V1, H1		  : SHORT			  := 0;
  begin
    for V in ATT'RANGE( 1 ) loop
      for H in ATT'RANGE( 2 ) loop
        if ATT( V, H ) /= LU( V, H ) then
          if ECARTS = 0 then V1 := V; H1 := H; end if;
          ECARTS := ECARTS + 1;
        end if;
      end loop;
    end loop;
    PIXELS_LUS := PIXELS_LUS + LONG_LONG( ATT'LENGTH( 1 ) ) * LONG_LONG( ATT'LENGTH( 2 ) );
    if ECARTS > 0 then
      TEXT_IO.PUT_LINE( "  ECART " & QUOI & " (A : ATTENDU NOIR, L : LU NOIR)" );
      MONTRE( ATT, LU, V1, H1 );
      ECHOUE( QUOI & " :" & NATURAL'IMAGE( ECARTS ) & " PIXELS DIFFERENTS, LE PREMIER EN (" & IMG( LONG( H1 ) ) & ","
              & IMG( LONG( V1 ) ) & ")" );
    end if;
  end COMPARER;

  procedure LIRE_ECRAN	  ( R :RECT; PLAN :BIT_MAP ) is						--| L'ECRAN DANS UN PLAN, PAR COPY_BITS
    DST			  : BIT_MAP		  := PLAN;
  begin
    COPY_BITS( BITS_ECRAN, DST, R, R, SRC_COPY, null );
  end LIRE_ECRAN;


												--| - - - - - - - - - - - - - - - - - - - - - - - - LE CONTROLE - - - - - - - - - - - - - - - - - - - - - - - - - - -

  procedure VERIFIER is
    TER			  : TE_REC		  renames TEH.all.all.E;
    O			  : GRAF_REC		  renames PORT.all.all.O;
  begin
    if not GRAF_PORTS."="( GET_PORT, PORT ) then ECHOUE( "LE PORT COURANT A CHANGE" ); end if;
    if O.TX_FONT /= PF_FONT or O.TX_SIZE /= PF_SIZE or O.TX_FACE /= PF_FACE or O.TX_MODE /= PF_MODE or O.SP_EXTRA /= PF_EXTRA then
      ECHOUE( "LE TEXTE DU PORT A CHANGE" );
    end if;
    if TER.H_TEXT.all.all.E /= M.L or TER.TE_LENGTH /= M.L then
      ECHOUE( "LONGUEUR" & NATURAL'IMAGE( TER.H_TEXT.all.all.E ) & " (TE_LENGTH" & NATURAL'IMAGE( TER.TE_LENGTH ) & ") POUR"
              & NATURAL'IMAGE( M.L ) );
    end if;
    for I in 1 .. M.L loop
      if TER.H_TEXT.all.all.T( I ) /= M.T( I ) then
        ECHOUE( "TEXTE : CARACTERE" & NATURAL'IMAGE( I ) & " CODE" & INTEGER'IMAGE( CHARACTER'POS( TER.H_TEXT.all.all.T( I ) ) )
                & " POUR" & INTEGER'IMAGE( CHARACTER'POS( M.T( I ) ) ) );
      end if;
    end loop;
    if TER.SEL_START /= SS or TER.SEL_END /= SE then
      ECHOUE( "SELECTION" & NATURAL'IMAGE( TER.SEL_START ) & NATURAL'IMAGE( TER.SEL_END ) & " POUR" & NATURAL'IMAGE( SS )
              & NATURAL'IMAGE( SE ) );
    end if;
    if TER.LINE_HEIGHT /= M.LH or TER.FONT_ASCENT /= M.FA then
      ECHOUE( "LINE_HEIGHT" & SHORT'IMAGE( TER.LINE_HEIGHT ) & " FONT_ASCENT" & SHORT'IMAGE( TER.FONT_ASCENT ) & " POUR"
              & SHORT'IMAGE( M.LH ) & SHORT'IMAGE( M.FA ) );
    end if;
    if TER.NLINES > MAX_LIGNES then MAX_LIGNES := TER.NLINES; end if;
    if not STRS."="( TE_GET_TEXT( TEH ), TER.H_TEXT ) then ECHOUE( "TE_GET_TEXT" ); end if;
    if TER.NLINES /= M.N then
      ECHOUE( "NLINES" & NATURAL'IMAGE( TER.NLINES ) & " POUR" & NATURAL'IMAGE( M.N ) );
    end if;
    for I in 1 .. M.N + 1 loop
      if TEH.all.all.T( I ) /= M.D( I ) then
        ECHOUE( "DEBUT DE LA LIGNE" & NATURAL'IMAGE( I ) & " :" & NATURAL'IMAGE( TEH.all.all.T( I ) ) & " POUR"
                & NATURAL'IMAGE( M.D( I ) ) );
      end if;
    end loop;
    if TER.ACTIVE /= ACTIF then ECHOUE( "ACTIVE" ); end if;
    if TER.CARET_STATE and not ( ACTIF and SS = SE ) then ECHOUE( "TRAIT TRACE SANS POINT D'INSERTION ACTIF" ); end if;
    if TRAIT = OUI and not TER.CARET_STATE then ECHOUE( "TRAIT ETEINT, ATTENDU ALLUME" ); end if;
    if TRAIT = NON and TER.CARET_STATE then ECHOUE( "TRAIT ALLUME, ATTENDU ETEINT" ); end if;
    if TER.CARET_BUSY then ECHOUE( "CARET_BUSY RESTE VRAI" ); end if;
    if TER.DEST_RECT /= M.DEST or TER.VIEW_RECT /= M.VUE then ECHOUE( "DEST_RECT OU VIEW_RECT" ); end if;
    if TER.JUST /= M.JUST then ECHOUE( "JUST" ); end if;
    if TE_GET_SCRAP_LENGTH /= LONG( LS ) then
      ECHOUE( "LONGUEUR DU TESCRAP" & LONG'IMAGE( TE_GET_SCRAP_LENGTH ) & " POUR" & NATURAL'IMAGE( LS ) );
    end if;
    declare
      H			  : constant STRING_HDL	  := STRS.TO_HDL( TE_SCRAP_HDL );
    begin
      for I in 1 .. LS loop
        if H.all.all.T( I ) /= SCRAP( I ) then ECHOUE( "TESCRAP : CARACTERE" & NATURAL'IMAGE( I ) ); end if;
      end loop;
    end;
    SET_PORT( PORT_M );										--| L'IMAGE ATTENDUE
    SET_PORT_BITS( ( ATTENDU_A'ADDRESS, 43, AIRE ) );
    CLIP_RECT( AIRE );
    FILL_RECT( AIRE, FOND );
    RENDRE( M, LARG_TE, TF_FONT, TF_SIZE, TF_FACE, TF_MODE, ACTIF, SS, SE, TER.CARET_STATE );
    SET_PORT( PORT );
    LIRE_ECRAN( AIRE, ( LU_A'ADDRESS, 43, AIRE ) );
    COMPARER( ATTENDU_A, LU_A, "L'AIRE" );
  end VERIFIER;


												--| - - - - - - - - - - - - - - - - - - - - - - - - LES OPERATIONS - - - - - - - - - - - - - - - - - - - - - - - - -

  function  CARACTERE_TIRE	  return CHARACTER is
    K			  : constant LONG		  := HASARD( 100 );
  begin
    if K < 55 then
      if HASARD( 4 ) = 0 then return CHARACTER'VAL( CHARACTER'POS( 'A' ) + INTEGER( HASARD( 26 ) ) ); end if;
      return CHARACTER'VAL( CHARACTER'POS( 'a' ) + INTEGER( HASARD( 26 ) ) );
    elsif K < 60 then
      return JAMBAGES( INTEGER( HASARD( 8 ) ) + 1 );
    elsif K < 75 then
      return ' ';
    elsif K < 82 then
      return CARACTERES( INTEGER( HASARD( 11 ) ) + 1 );
    elsif K < 86 then
      return CHARACTER'VAL( CHARACTER'POS( '0' ) + INTEGER( HASARD( 10 ) ) );
    elsif K < 91 then
      return CHARACTER'VAL( 192 + INTEGER( HASARD( 64 ) ) );
    elsif K < 97 or ( K < 99 and HASARD( 2 ) = 0 ) then
      return ASCII.CR;
    elsif K < 98 then
      return ASCII.HT;
    else
      return CHARACTER'VAL( 128 + INTEGER( HASARD( 64 ) ) );
    end if;
  end CARACTERE_TIRE;

  function  CHAINE_TIREE	  ( MAX :NATURAL ) return STRING is
    N			  : NATURAL		  := NATURAL( HASARD( LONG( MAX ) + 1 ) );
    S			  : STRING( 1 .. MAX + 60 );
  begin
    if HASARD( 6 ) = 0 then										--| UN MOT LONG
      N := ENTRE( 15, 60 );
      for I in 1 .. N loop S( I ) := CHARACTER'VAL( CHARACTER'POS( 'a' ) + INTEGER( HASARD( 26 ) ) ); end loop;
      return S( 1 .. N );
    end if;
    declare
      I			  : NATURAL		  := 0;
    begin
      while I < N loop
        I := I + 1;
        S( I ) := CARACTERE_TIRE;
        if S( I ) = ' ' and HASARD( 3 ) = 0 then								--| UNE SUITE DE BLANCS (ILS PEUVENT DEPASSER LE BORD DROIT)
          for J in 1 .. ENTRE( 1, 7 ) loop
            exit when I >= N;
            I := I + 1; S( I ) := ' ';
          end loop;
        end if;
      end loop;
    end;
    return S( 1 .. N );
  end CHAINE_TIREE;

  procedure REMPLACER_M	  ( A, B :NATURAL; S :STRING; NS, NE :NATURAL ) is				--| LE MODELE DE REMPLACER
    L			  : constant NATURAL	  := S'LENGTH;
    NL			  : constant NATURAL	  := M.L - ( B - A ) + L;
  begin
    M.T( A + L + 1 .. NL ) := M.T( B + 1 .. M.L );
    M.T( A + 1 .. A + L ) := S;
    M.L := NL;
    LIGNES_M( M, LARG_TE );
    SS := NS; SE := NE;
    if ACTIF and SS = SE then TRAIT := OUI; else TRAIT := NON; end if;
  end REMPLACER_M;

  procedure APRES_SELECTION is									--| LE TRAIT APRES CHANGER_SELECTION
  begin
    if ACTIF and SS = SE then TRAIT := OUI; else TRAIT := NON; end if;
  end APRES_SELECTION;

  procedure CHOIX_M		  ( AS, AE :NATURAL; MOTS :BOOLEAN; Q :NATURAL ) is
    X, Y			  : NATURAL		  := Q;
  begin
    if MOTS then MOT_M( M, Q, X, Y ); end if;
    if AS < X then SS := AS; else SS := X; end if;
    if AE > Y then SE := AE; else SE := Y; end if;
  end CHOIX_M;

  function  RECT_TIRE	  ( DANS :RECT; LMIN, LMAX, HMIN, HMAX :INTEGER ) return RECT is
    L			  : constant INTEGER	  := ENTRE( LMIN, LMAX );
    H			  : constant INTEGER	  := ENTRE( HMIN, HMAX );
    X			  : constant INTEGER	  := ENTRE( INTEGER( DANS.TOP_LEFT.H ), INTEGER( DANS.BOT_RIGHT.H ) - L );
    Y			  : constant INTEGER	  := ENTRE( INTEGER( DANS.TOP_LEFT.V ), INTEGER( DANS.BOT_RIGHT.V ) - H );
  begin
    return ( ( H => SHORT( X ), V => SHORT( Y ) ), ( H => SHORT( X + L ), V => SHORT( Y + H ) ) );
  end RECT_TIRE;

  procedure RECTS_TIRES is										--| DEST_RECT ET VIEW_RECT DANS LA ZONE
  begin
    if HASARD( 12 ) = 0 then										--| PARFOIS PLUS ETROIT QU'UN CARACTERE
      M.DEST := RECT_TIRE( ZONE, 3, 10, 10, 200 );
    else
      M.DEST := RECT_TIRE( ZONE, 12, 300, 10, 200 );
    end if;
    case HASARD( 4 ) is
      when 0 | 1  => M.VUE := M.DEST;
      when 2      =>
        if HASARD( 2 ) = 0 then
          M.VUE := RECT_TIRE( ZONE, 20, 320, 12, 240 );
        else											--| LA VUE DEPASSE LE DEST_RECT A DROITE
          M.VUE := M.DEST;
          M.VUE.BOT_RIGHT.H := SHORT( ENTRE( INTEGER( M.DEST.BOT_RIGHT.H ), INTEGER( ZONE.BOT_RIGHT.H ) ) );
        end if;
      when others => M.VUE := M.DEST; M.VUE.BOT_RIGHT.V := ZONE.BOT_RIGHT.V;					--| LA VUE DESCEND JUSQU'AU BAS DE LA ZONE
    end case;
  end RECTS_TIRES;

  procedure POLICE_TIREE	  ( FONT, SIZE :out SHORT; FACE :out STYLE; MODE :out TRANSFER_MODE ) is
    F			  : STYLE			  := ( others => FALSE );
  begin
    case HASARD( 5 ) is
      when 0 | 1  => FONT := 0;
      when 2      => FONT := 3;
      when 3      => FONT := 4;
      when others => FONT := 1;									--| APPL_FONT, REMPLACEE PAR GENEVA
    end case;
    case HASARD( 4 ) is
      when 0      => SIZE := 0;
      when 1      => SIZE := 9;
      when 2      => SIZE := 12;
      when others => SIZE := 10;									--| TAILLE ABSENTE
    end case;
    if HASARD( 3 ) = 0 then
      case HASARD( 5 ) is
        when 0	=> F( BOLD ) := TRUE;
        when 1	=> F( ITALIC ) := TRUE;
        when 2	=> F( UNDERLINE ) := TRUE;
        when 3	=> F( CONDENSE ) := TRUE;
        when others => F( EXTEND ) := TRUE;
      end case;
    end if;
    FACE := F;
    if HASARD( 3 ) = 0 then MODE := SRC_OR; else MODE := SRC_COPY; end if;
  end POLICE_TIREE;

  procedure PORT_AU_TEXTE	  ( FONT, SIZE :SHORT; FACE :STYLE; MODE :TRANSFER_MODE; EXTRA :FIXED ) is
  begin
    TEXT_FONT( FONT ); TEXT_SIZE( SIZE ); TEXT_FACE( FACE ); TEXT_MODE( MODE ); SPACE_EXTRA( EXTRA );
  end PORT_AU_TEXTE;

  procedure MESURER_TE is
  begin
    SET_PORT( PORT_M );
    MESURER( TF_FONT, TF_SIZE, TF_FACE, LARG_TE, M.LH, M.FA );
    SET_PORT( PORT );
  end MESURER_TE;

  procedure NOUVEL_EDITEUR is										--| 24 : TE_DISPOSE, PUIS TE_NEW ET TE_INSERT
  begin
    if TEH /= null then
      if ACTIF and HASARD( 2 ) = 0 then TE_DEACTIVATE( TEH ); end if;
      declare
        H			  : STRING_HDL		  := TEH.all.all.E.H_TEXT;
      begin
        STRS.DISPOS_HANDLE( H );
      end;
      TE_DISPOSE( TEH );
      if GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).all.ACTIVE_TE_HDL /= null then
        ECHOUE( "TE_DISPOSE LAISSE UN EDITEUR ACTIF" );
      end if;
    end if;
    ACTIF := FALSE; TRAIT := NON; CLIC_M := -1;
    FILL_RECT( AIRE, FOND );
    POLICE_TIREE( TF_FONT, TF_SIZE, TF_FACE, TF_MODE );
    MESURER_TE;
    RECTS_TIRES;
    M.JUST := LEFT_JUST; M.CR_SEUL := FALSE; M.BLANCS := FALSE;
    M.L := 0; SS := 0; SE := 0;
    LIGNES_M( M, LARG_TE );
    PORT_AU_TEXTE( TF_FONT, TF_SIZE, TF_FACE, TF_MODE, PF_EXTRA );
    TEH := TE_NEW( M.DEST, M.VUE );
    PORT_AU_TEXTE( PF_FONT, PF_SIZE, PF_FACE, PF_MODE, PF_EXTRA );
    NOTE( "TE_NEW " & IMG_RECT( M.DEST ) & " " & IMG_RECT( M.VUE ) & " POLICE" & SHORT'IMAGE( TF_FONT ) & SHORT'IMAGE( TF_SIZE ) );
    TE_UPDATE( M.VUE, TEH );										--| LA VUE EFFACEE (LE TEXTE EST VIDE)
    VERIFIER;
  exception
    when ECHEC => raise;
  end NOUVEL_EDITEUR;


  procedure UNE_OPERATION	  ( NUMERO :INTEGER ) is
    TER			  : TE_REC		  renames TEH.all.all.E;
    K			  : constant LONG		  := HASARD( 1000 );
    GENRE			  : INTEGER;
  begin
    if	K < 220 then GENRE := 0;									--| UN CARACTERE
    elsif K < 290 then GENRE := 1;									--| EFFACEMENT
    elsif K < 360 then GENRE := 2;									--| FLECHES
    elsif K < 420 then GENRE := 3;									--| TE_INSERT
    elsif K < 440 then GENRE := 4;									--| TE_DELETE
    elsif K < 470 then GENRE := 5;									--| TE_CUT
    elsif K < 490 then GENRE := 6;									--| TE_COPY
    elsif K < 530 then GENRE := 7;									--| TE_PASTE
    elsif K < 590 then GENRE := 8;									--| TE_SET_SELECT
    elsif K < 670 then GENRE := 9;									--| CLIC SIMPLE OU ETENDU
    elsif K < 710 then GENRE := 10;									--| DOUBLE CLIC
    elsif K < 740 then GENRE := 11;									--| CLIC SUIVI
    elsif K < 790 then GENRE := 12;									--| ACTIVATION
    elsif K < 830 then GENRE := 13;									--| TE_UPDATE
    elsif K < 860 then GENRE := 14;									--| TE_SCROLL
    elsif K < 875 then GENRE := 15;									--| TE_SET_JUST
    elsif K < 890 then GENRE := 16;									--| TE_SET_TEXT
    elsif K < 905 then GENRE := 17;									--| RECTANGLES ET TE_CAL_TEXT
    elsif K < 910 then GENRE := 18;									--| TE_IDLE
    elsif K < 925 then GENRE := 19;									--| LONGUEUR DU TESCRAP
    elsif K < 950 then GENRE := 20;									--| TEXT_BOX
    elsif K < 960 then GENRE := 21;									--| SET_WORD_BREAK
    elsif K < 970 then GENRE := 22;									--| CR_ONLY
    elsif K < 990 then GENRE := 23;									--| LE TEXTE DU PORT
    else		   GENRE := 24;									--| EDITEUR NEUF
    end if;
    if M.L > MAXT - 120 and GENRE in 0 .. 3 then GENRE := 1; end if;						--| LE TEXTE NE DEPASSE PAS MAXT
    if GENRE = 7 and then M.L - ( SE - SS ) + LS > MAXT - 120 then GENRE := 5; end if;				--| LE COLLAGE AUSSI
    COMPTES( GENRE ) := COMPTES( GENRE ) + 1;

    case GENRE is

      when 0 =>
        declare
          C		  : CHARACTER		  := CARACTERE_TIRE;
        begin
          if HASARD( 50 ) = 0 then									--| NUL : RIEN
            C := ASCII.NUL;
            NOTE( "TE_KEY NUL" );
            TRAIT := INCONNU;
            TE_KEY( C, TEH );
            goto FIN_TOUCHE;
          end if;
          NOTE( "TE_KEY CODE" & INTEGER'IMAGE( CHARACTER'POS( C ) ) & " SELECTION" & NATURAL'IMAGE( SS ) & NATURAL'IMAGE( SE ) );
          REMPLACER_M( SS, SE, ( 1 => C ), SS + 1, SS + 1 );
          TE_KEY( C, TEH );
        <<FIN_TOUCHE>> null;
        end;

      when 1 =>
        if HASARD( 4 ) = 0 then
          NOTE( "TE_KEY DEL SELECTION" & NATURAL'IMAGE( SS ) & NATURAL'IMAGE( SE ) );
          if SS < SE then REMPLACER_M( SS, SE, "", SS, SS );
          elsif SE < M.L then REMPLACER_M( SS, SS + 1, "", SS, SS );
          else APRES_SELECTION;
          end if;
          TE_KEY( ASCII.DEL, TEH );
        else
          NOTE( "TE_KEY BS SELECTION" & NATURAL'IMAGE( SS ) & NATURAL'IMAGE( SE ) );
          if SS < SE then REMPLACER_M( SS, SE, "", SS, SS );
          elsif SS > 0 then REMPLACER_M( SS - 1, SS, "", SS - 1, SS - 1 );
          else APRES_SELECTION;
          end if;
          TE_KEY( ASCII.BS, TEH );
        end if;

      when 2 =>
        declare
          F		  : constant LONG		  := HASARD( 4 );
          MAJ		  : constant BOOLEAN	  := HASARD( 3 ) = 0;
          P		  : NATURAL;
          I		  : POSITIVE;
        begin
          GLOBALES.CUR_MODIFIERS( MAJUSCULE ) := MAJ;
          NOTE( "FLECHE" & LONG'IMAGE( F ) & " MAJUSCULE " & BOOLEAN'IMAGE( MAJ ) & " SELECTION" & NATURAL'IMAGE( SS )
                & NATURAL'IMAGE( SE ) );
          if F >= 2 then										--| HAUT (2), BAS (3)
            if F = 2 then P := SS; else P := SE; end if;
            I := LIGNE_M( M, P );
            if F = 2 and I = 1 then SS := 0;
            elsif F = 3 and I = M.N then SS := M.L;
            else
              if F = 2 then I := I - 1; else I := I + 1; end if;
              SS := POINT_M( M, LARG_TE, ( H => X_M( M, LARG_TE, P ), V => BORNE( HAUT_M( M, I ) + INTEGER( M.LH ) / 2 ) ) );
            end if;
            SE := SS;
          elsif not MAJ then
            if SS /= SE then
              if F = 1 then SE := SS; else SS := SE; end if;
            elsif F = 1 then
              if SS > 0 then SS := SS - 1; SE := SS; end if;
            else
              if SE < M.L then SE := SE + 1; SS := SE; end if;
            end if;
          else
            if F = 1 then
              if SE > SS then SE := SE - 1; elsif SS > 0 then SS := SS - 1; end if;
            else
              if SE < M.L then SE := SE + 1; end if;
            end if;
          end if;
          APRES_SELECTION;
          case F is
            when 0	    => TE_KEY( ASCII.GS, TEH );
            when 1	    => TE_KEY( ASCII.FS, TEH );
            when 2	    => TE_KEY( ASCII.RS, TEH );
            when others => TE_KEY( ASCII.US, TEH );
          end case;
          GLOBALES.CUR_MODIFIERS( MAJUSCULE ) := FALSE;
        end;

      when 3 =>
        declare
          S		  : constant STRING		  := CHAINE_TIREE( 25 );
        begin
          NOTE( "TE_INSERT DE" & NATURAL'IMAGE( S'LENGTH ) & " CARACTERES SELECTION" & NATURAL'IMAGE( SS ) & NATURAL'IMAGE( SE ) );
          if S'LENGTH > 0 then
            REMPLACER_M( SS, SS, S, SS + S'LENGTH, SE + S'LENGTH );
          end if;
          TE_INSERT( S, TEH );
        end;

      when 4 =>
        NOTE( "TE_DELETE SELECTION" & NATURAL'IMAGE( SS ) & NATURAL'IMAGE( SE ) );
        if SS < SE then REMPLACER_M( SS, SE, "", SS, SS ); end if;
        TE_DELETE( TEH );

      when 5 =>
        NOTE( "TE_CUT SELECTION" & NATURAL'IMAGE( SS ) & NATURAL'IMAGE( SE ) );
        LS := SE - SS;
        SCRAP( 1 .. LS ) := M.T( SS + 1 .. SE );
        if SS < SE then REMPLACER_M( SS, SE, "", SS, SS ); end if;
        TE_CUT( TEH );

      when 6 =>
        if HASARD( 3 ) = 0 then									--| PARFOIS TOUT LE TEXTE (UN TESCRAP DE PLUS DE 256 CARACTERES)
          NOTE( "TE_SET_SELECT DE TOUT LE TEXTE" );
          SS := 0; SE := M.L; APRES_SELECTION;
          TE_SET_SELECT( 0, M.L, TEH );
          VERIFIER;
        end if;
        NOTE( "TE_COPY SELECTION" & NATURAL'IMAGE( SS ) & NATURAL'IMAGE( SE ) );
        LS := SE - SS;
        SCRAP( 1 .. LS ) := M.T( SS + 1 .. SE );
        TE_COPY( TEH );

      when 7 =>
        NOTE( "TE_PASTE DE" & NATURAL'IMAGE( LS ) & " SELECTION" & NATURAL'IMAGE( SS ) & NATURAL'IMAGE( SE ) );
        REMPLACER_M( SS, SE, SCRAP( 1 .. LS ), SS + LS, SS + LS );
        TE_PASTE( TEH );

      when 8 =>
        declare
          A		  : NATURAL		  := ENTRE( 0, M.L + 3 );
          B		  : NATURAL		  := ENTRE( 0, M.L + 3 );
        begin
          if HASARD( 4 ) = 0 then B := A; end if;
          if HASARD( 5 ) = 0 then A := 0; B := M.L; end if;							--| TOUT LE TEXTE
          NOTE( "TE_SET_SELECT" & NATURAL'IMAGE( A ) & NATURAL'IMAGE( B ) );
          SS := A; SE := B;
          if SS > M.L then SS := M.L; end if;
          if SE > M.L then SE := M.L; end if;
          if SS > SE then declare X : constant NATURAL := SS; begin SS := SE; SE := X; end; end if;
          APRES_SELECTION;
          TE_SET_SELECT( A, B, TEH );
        end;

      when 9 | 10 | 11 =>
        declare
          PT		  : constant POINT		  := ( H => SHORT( ENTRE( INTEGER( M.VUE.TOP_LEFT.H ) - 15, INTEGER( M.VUE.BOT_RIGHT.H ) + 15 ) ),
                                                                   V => SHORT( ENTRE( INTEGER( M.VUE.TOP_LEFT.V ) - 20, INTEGER( M.VUE.BOT_RIGHT.V ) + 20 ) ) );
          EXT		  : BOOLEAN		  := HASARD( 4 ) = 0;
          DOUBLE		  : BOOLEAN		  := FALSE;
          P		  : constant NATURAL	  := POINT_M( M, LARG_TE, PT );
          AS, AE		  : NATURAL;
          use CALENDAR;
        begin
          if GENRE = 10 then										--| UN PREMIER CLIC SIMPLE AU MEME POINT
            NOTE( "PREMIER CLIC DU DOUBLE CLIC (" & IMG( LONG( PT.H ) ) & "," & IMG( LONG( PT.V ) ) & ")" );
            TER.CLICK_TIME := CALENDAR.CLOCK - 100.0;
            POST_EVENT( MOUSE_UP, 0, null );
            TE_CLICK( PT, FALSE, TEH );
            SS := P; SE := P; CLIC_M := P; APRES_SELECTION;
            VERIFIER;
            DOUBLE := TRUE;
            EXT := HASARD( 5 ) = 0;
          elsif GENRE = 11 then
            DOUBLE := HASARD( 3 ) = 0;
          end if;
          if SS < SE and GENRE /= 10 then								--| UNE SELECTION : LE CLIC ETENDU UNE FOIS SUR DEUX
            EXT := HASARD( 2 ) = 0;
          end if;
          if DOUBLE then
            TER.CLICK_TIME := CALENDAR.CLOCK;
          else
            TER.CLICK_TIME := CALENDAR.CLOCK - 100.0;
          end if;
          DOUBLE := DOUBLE and CLIC_M = P;
          NOTE( "TE_CLICK (" & IMG( LONG( PT.H ) ) & "," & IMG( LONG( PT.V ) ) & ") ETENDU " & BOOLEAN'IMAGE( EXT ) & " DOUBLE "
                & BOOLEAN'IMAGE( DOUBLE ) & " SUIVI " & BOOLEAN'IMAGE( GENRE = 11 ) & " SELECTION" & NATURAL'IMAGE( SS )
                & NATURAL'IMAGE( SE ) & " POSITION" & NATURAL'IMAGE( P ) );
          if EXT then
            if P < SS then AS := SE; else AS := SS; end if;
            AE := AS;
          elsif DOUBLE then
            MOT_M( M, P, AS, AE );
          else
            AS := P; AE := P;
          end if;
          CHOIX_M( AS, AE, DOUBLE, P );
          if GENRE = 11 then										--| SUIVI : PAS DE RELACHE, CLICK_LOOP ARRETE APRES 1 A 3 TOURS ; LA
            ESSAI_TEXTE_AUX.TOURS := 0;									--| SOURIS NE BOUGE PAS
            ESSAI_TEXTE_AUX.ARRET := ENTRE( 1, 3 );
            POST_EVENT( MOUSE_DOWN, 0, null );								--| LOT 6M : LE BOUTON ENFONCE, COMME APRES UN VRAI CLIC (WAIT_MOUSE_UP
            FLUSH_EVENTS( NONE + MOUSE_DOWN, NONE );							--| REGARDE LE BOUTON) ; LE CLIC LUI-MEME EST DEJA PRIS
            SET_CLICK_LOOP( ESSAI_TEXTE_AUX.BOUCLE_DE_CLIC'ADDRESS, TEH );
            CHOIX_M( AS, AE, DOUBLE, POINT_M( M, LARG_TE, GLOBAL_TO_LOCAL( GET_MOUSE ) ) );
          else
            POST_EVENT( MOUSE_UP, 0, null );
          end if;
          APRES_SELECTION;
          CLIC_M := P;
          TE_CLICK( PT, EXT, TEH );
          if GENRE = 11 then
            SET_CLICK_LOOP( NULL_ADDRESS, TEH );
            if ESSAI_TEXTE_AUX.TOURS /= ESSAI_TEXTE_AUX.ARRET then
              ECHOUE( "CLICK_LOOP APPELEE" & NATURAL'IMAGE( ESSAI_TEXTE_AUX.TOURS ) & " FOIS POUR"
                      & NATURAL'IMAGE( ESSAI_TEXTE_AUX.ARRET ) );
            end if;
          end if;
        end;

      when 12 =>
        if ACTIF then
          NOTE( "TE_DEACTIVATE" );
          ACTIF := FALSE; TRAIT := NON;
          TE_DEACTIVATE( TEH );
          if GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).all.ACTIVE_TE_HDL /= null then
            ECHOUE( "ACTIVE_TE_HDL APRES TE_DEACTIVATE" );
          end if;
        else
          NOTE( "TE_ACTIVATE" );
          ACTIF := TRUE; APRES_SELECTION;
          TE_ACTIVATE( TEH );
          if GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).all.ACTIVE_TE_HDL /= TEH then
            ECHOUE( "ACTIVE_TE_HDL APRES TE_ACTIVATE" );
          end if;
        end if;

      when 13 =>
        declare
          R		  : RECT			  := RECT_TIRE( AIRE, 4, 200, 4, 150 );
          G		  : RECT			  := ( ( 0, 0 ), ( 0, 0 ) );
        begin
          if HASARD( 4 ) = 0 then R := M.VUE; end if;
          G := SECT_RECT( R, M.VUE );
          if not EMPTY_RECT( G ) then									--| GRIBOUILLER DANS R INTER VUE
            G := RECT_TIRE( G, 1, INTEGER( G.BOT_RIGHT.H - G.TOP_LEFT.H ), 1, INTEGER( G.BOT_RIGHT.V - G.TOP_LEFT.V ) );
            if HASARD( 2 ) = 0 then FILL_RECT( G, PAT_BLACK ); else INVERT_RECT( G ); end if;
          end if;
          NOTE( "TE_UPDATE " & IMG_RECT( R ) & " APRES GRIBOUILLAGE " & IMG_RECT( G ) );
          TRAIT := INCONNU;
          TE_UPDATE( R, TEH );
        end;

      when 14 =>
        declare
          DH		  : SHORT			  := SHORT( ENTRE( -40, 40 ) );
          DV		  : SHORT			  := SHORT( ENTRE( -40, 40 ) );
        begin
          case HASARD( 4 ) is
            when 0	    => DH := 0;
            when 1	    => DV := 0;
            when 2	    => if HASARD( 3 ) = 0 then DV := M.VUE.BOT_RIGHT.V - M.VUE.TOP_LEFT.V + 5; end if;
            when others => null;
          end case;
          NOTE( "TE_SCROLL" & SHORT'IMAGE( DH ) & SHORT'IMAGE( DV ) );
          OFFSET_RECT( M.DEST, ( H => DH, V => DV ) );
          TRAIT := INCONNU;
          TE_SCROLL( DH, DV, TEH );
        end;

      when 15 =>
        case HASARD( 3 ) is
          when 0	  => M.JUST := LEFT_JUST;
          when 1	  => M.JUST := CENTER_JUST;
          when others => M.JUST := RIGHT_JUST;
        end case;
        NOTE( "TE_SET_JUST " & JUSTIFICATION'IMAGE( M.JUST ) & " PUIS TE_UPDATE" );
        TRAIT := INCONNU;
        TE_SET_JUST( M.JUST, TEH );
        TE_UPDATE( M.VUE, TEH );

      when 16 =>
        declare
          S		  : constant STRING		  := CHAINE_TIREE( ENTRE( 0, 300 + 700 * INTEGER( HASARD( 4 ) / 3 ) ) );
          ANCIEN		  : STRING_HDL		  := TER.H_TEXT;
          H		  : STRING_HDL		  := NEW_STRING( S );
        begin
          NOTE( "TE_SET_TEXT DE" & NATURAL'IMAGE( S'LENGTH ) & " CARACTERES PUIS TE_UPDATE" );
          M.T( 1 .. S'LENGTH ) := S; M.L := S'LENGTH;
          LIGNES_M( M, LARG_TE );
          SS := M.L; SE := M.L; TRAIT := NON;
          TE_SET_TEXT( H, TEH );									--| H PEUT ETRE NULLE (CHAINE VIDE) : L'EDITEUR
          STRS.DISPOS_HANDLE( ANCIEN );									--| PREND ALORS UN TEXTE VIDE
          TE_UPDATE( M.VUE, TEH );
        end;

      when 17 =>
        NOTE( "NOUVEAUX RECTANGLES PUIS TE_CAL_TEXT ET TE_UPDATE" );
        FILL_RECT( M.VUE, FOND );
        RECTS_TIRES;
        LIGNES_M( M, LARG_TE );
        TER.DEST_RECT := M.DEST;
        TER.VIEW_RECT := M.VUE;
        TRAIT := INCONNU;
        TE_CAL_TEXT( TEH );
        TE_UPDATE( M.VUE, TEH );

      when 18 =>
        NOTE( "TE_IDLE APRES 0,6 S" );
        delay 0.6;
        if ACTIF and SS = SE then
          if TER.CARET_STATE then TRAIT := NON; else TRAIT := OUI; end if;
        else
          TRAIT := INCONNU;
        end if;
        TE_IDLE( TEH );

      when 19 =>
        declare
          N		  : constant NATURAL	  := ENTRE( 0, LS );
        begin
          NOTE( "TE_SET_SCRAP_LENGTH" & NATURAL'IMAGE( N ) );
          LS := N;
          TE_SET_SCRAP_LENGTH( LONG( N ) );
        end;

      when 20 =>
        declare
          S		  : constant STRING		  := CHAINE_TIREE( ENTRE( 0, 120 + 180 * INTEGER( HASARD( 3 ) / 2 ) ) );
          B		  : constant RECT		  := RECT_TIRE( BOITE, 8, 250, 8, 250 );
          LH, FA		  : SHORT;
        begin
          case HASARD( 3 ) is
            when 0	    => MB.JUST := LEFT_JUST;
            when 1	    => MB.JUST := CENTER_JUST;
            when others => MB.JUST := RIGHT_JUST;
          end case;
          NOTE( "TEXT_BOX DE" & NATURAL'IMAGE( S'LENGTH ) & " CARACTERES DANS " & IMG_RECT( B ) & " " & JUSTIFICATION'IMAGE( MB.JUST ) );
          FILL_RECT( BOITE, FOND );
          TEXT_BOX( S, B, MB.JUST );
          MB.T( 1 .. S'LENGTH ) := S; MB.L := S'LENGTH; MB.DEST := B; MB.VUE := B; MB.CR_SEUL := FALSE; MB.BLANCS := FALSE;
          SET_PORT( PORT_M );
          SET_PORT_BITS( ( ATTENDU_B'ADDRESS, 32, BOITE ) );
          MESURER( PF_FONT, PF_SIZE, PF_FACE, LARG_P, LH, FA );
          MB.LH := LH; MB.FA := FA;
          LIGNES_M( MB, LARG_P );
          CLIP_RECT( BOITE );
          FILL_RECT( BOITE, FOND );
          RENDRE( MB, LARG_P, PF_FONT, PF_SIZE, PF_FACE, PF_MODE, FALSE, 0, 0, FALSE );
          SET_PORT( PORT );
          LIRE_ECRAN( BOITE, ( LU_B'ADDRESS, 32, BOITE ) );
          COMPARER( ATTENDU_B, LU_B, "LA BOITE DE TEXT_BOX" );
        end;

      when 21 =>
        M.BLANCS := not M.BLANCS;
        NOTE( "SET_WORD_BREAK BLANCS SEULS " & BOOLEAN'IMAGE( M.BLANCS ) & " PUIS TE_CAL_TEXT ET TE_UPDATE" );
        if M.BLANCS then
          SET_WORD_BREAK( ESSAI_TEXTE_AUX.BLANCS_SEULS'ADDRESS, TEH );
        else
          SET_WORD_BREAK( NULL_ADDRESS, TEH );
        end if;
        LIGNES_M( M, LARG_TE );
        TRAIT := INCONNU;
        TE_CAL_TEXT( TEH );
        TE_UPDATE( M.VUE, TEH );

      when 22 =>
        M.CR_SEUL := not M.CR_SEUL;
        NOTE( "CR_ONLY " & BOOLEAN'IMAGE( M.CR_SEUL ) & " PUIS TE_CAL_TEXT ET TE_UPDATE" );
        if M.CR_SEUL then TER.CR_ONLY := 1; else TER.CR_ONLY := 0; end if;
        LIGNES_M( M, LARG_TE );
        TRAIT := INCONNU;
        TE_CAL_TEXT( TEH );
        TE_UPDATE( M.VUE, TEH );

      when 23 =>
        POLICE_TIREE( PF_FONT, PF_SIZE, PF_FACE, PF_MODE );
        PF_EXTRA := FIXED( HASARD( 4 ) );
        NOTE( "LE TEXTE DU PORT :" & SHORT'IMAGE( PF_FONT ) & SHORT'IMAGE( PF_SIZE ) & FIXED'IMAGE( PF_EXTRA ) );
        PORT_AU_TEXTE( PF_FONT, PF_SIZE, PF_FACE, PF_MODE, PF_EXTRA );
        TRAIT := INCONNU;

      when others =>
        NOUVEL_EDITEUR;
        declare
          S		  : constant STRING		  := CHAINE_TIREE( ENTRE( 0, 200 ) );
        begin
          NOTE( "TE_INSERT DE" & NATURAL'IMAGE( S'LENGTH ) & " CARACTERES DANS L'EDITEUR NEUF, TE_UPDATE" );
          if S'LENGTH > 0 then REMPLACER_M( 0, 0, S, S'LENGTH, S'LENGTH ); end if;
          TE_INSERT( S, TEH );
          TRAIT := INCONNU;
          TE_UPDATE( M.VUE, TEH );
          if HASARD( 2 ) = 0 then
            VERIFIER;
            NOTE( "TE_ACTIVATE DE L'EDITEUR NEUF" );
            ACTIF := TRUE; APRES_SELECTION;
            TE_ACTIVATE( TEH );
          end if;
        end;

    end case;
    VERIFIER;
  end UNE_OPERATION;


begin
  declare
    package ENTIERS		  is new TEXT_IO.INTEGER_IO( INTEGER );
    F			  : TEXT_IO.FILE_TYPE;
  begin
    TEXT_IO.OPEN( F, TEXT_IO.IN_FILE, "ESSAI_TEXTE.PARAM" );
    ENTIERS.GET( F, NB_GRAINES ); ENTIERS.GET( F, NB_OPS );
    begin
      ENTIERS.GET( F, PREMIERE );
    exception
      when TEXT_IO.END_ERROR => null;
    end;
    TEXT_IO.CLOSE( F );
  end;
  TEXT_IO.PUT_LINE( "ESSAI_TEXTE :" & INTEGER'IMAGE( NB_GRAINES ) & " GRAINES DE" & INTEGER'IMAGE( NB_OPS ) & " OPERATIONS" );
  OPEN_PORT( PORT_M );
  OPEN_PORT( PORT );
  BITS_ECRAN := PORT.all.all.O.PORT_BITS;
  declare												--| LE PILOTE DE LA SOURIS (DRVR 0), POUR GET_MOUSE
    PILOTE		  : DEVICES.DRIVER;
  begin
    DEVICES.OPEN_DRIVER( PILOTE, 0 );
  end;
  HIDE_CURSOR;											--| LE CURSEUR NE DOIT PAS SE MELER AUX PIXELS
  GLOBALES.CARET_MENU_STOPPED := FALSE;

  for GRAINE in PREMIERE .. PREMIERE + NB_GRAINES - 1 loop
    GERME := LONG( GRAINE );
    declare
      I			  : INTEGER		  := 0;
    begin
      SET_PORT( PORT );
      CLIP_RECT( ( ( 0, 0 ), ( H => 1000, V => 800 ) ) );
      BACK_PAT( PAT_WHITE );
      case HASARD( 4 ) is
        when 0	=> FOND := PAT_GRAY;
        when 1	=> FOND := PAT_LTGRAY;
        when 2	=> FOND := PAT_BLACK; FOND( 0, 0 ) := FALSE; FOND( 4, 4 ) := FALSE;
        when others => FOND := PAT_BLACK;
      end case;
      POLICE_TIREE( PF_FONT, PF_SIZE, PF_FACE, PF_MODE );
      PF_EXTRA := 0;
      PORT_AU_TEXTE( PF_FONT, PF_SIZE, PF_FACE, PF_MODE, PF_EXTRA );
      FILL_RECT( BOITE, FOND );
      LS := NATURAL( TE_GET_SCRAP_LENGTH );								--| LE TESCRAP D'UNE GRAINE A L'AUTRE
      declare
        H			  : constant STRING_HDL	  := STRS.TO_HDL( TE_SCRAP_HDL );
      begin
        for J in 1 .. LS loop SCRAP( J ) := H.all.all.T( J ); end loop;
      end;
      NOUVEL_EDITEUR;
      for N in 1 .. NB_OPS loop
        I := N;
        UNE_OPERATION( N );
      end loop;
      I := NB_OPS + 1; NOTE( "FIN DE LA GRAINE" );
      TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " : TEXTE DE" & NATURAL'IMAGE( M.L ) & " CARACTERES EN"
                        & NATURAL'IMAGE( M.N ) & " LIGNES A LA FIN" );
    exception
      when ECHEC =>
        ECHECS := ECHECS + 1;
        TEXT_IO.PUT_LINE( "  MODELE : DEST " & IMG_RECT( M.DEST ) & " VUE " & IMG_RECT( M.VUE ) & " " & JUSTIFICATION'IMAGE( M.JUST )
                          & " ACTIF " & BOOLEAN'IMAGE( ACTIF ) & " SELECTION" & NATURAL'IMAGE( SS ) & NATURAL'IMAGE( SE ) );
        for J in 1 .. M.N loop
          declare
            S		  : STRING( 1 .. M.D( J + 1 ) - M.D( J ) ) := M.T( M.D( J ) + 1 .. M.D( J + 1 ) );
          begin
            for K in S'RANGE loop if S( K ) < ' ' then S( K ) := '~'; end if; end loop;
            TEXT_IO.PUT_LINE( "  LIGNE" & NATURAL'IMAGE( J ) & " DE" & NATURAL'IMAGE( M.D( J ) ) & " : [" & S & "]" );
          end;
        end loop;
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
      when PROGRAM_ERROR =>
        ECHECS := ECHECS + 1;
        TEXT_IO.PUT_LINE( "GRAINE" & INTEGER'IMAGE( GRAINE ) & " OPERATION" & INTEGER'IMAGE( I ) & " : " & DERNIERE( 1 .. LD ) );
        TEXT_IO.PUT_LINE( "  PROGRAM_ERROR" );
    end;
    if TEH /= null then										--| L'EDITEUR SUIVANT SERA NEUF ; UN ECHEC A PU LAISSER LE PORT
      SET_PORT( PORT );										--| AILLEURS
      GLOBALES.CUR_MODIFIERS( MAJUSCULE ) := FALSE;
      TEH.all.all.E.CLICK_LOOP := NULL_ADDRESS;
      TEH.all.all.E.ACTIVE := FALSE;
      GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).all.ACTIVE_TE_HDL := null;
      TE_DISPOSE( TEH );
      TEH := null;
    end if;
  end loop;

  TEXT_IO.PUT( "OPERATIONS :" );
  for G in COMPTES'RANGE loop TEXT_IO.PUT( NATURAL'IMAGE( COMPTES( G ) ) ); end loop;
  TEXT_IO.NEW_LINE;
  TEXT_IO.PUT_LINE( "PIXELS RELUS :" & LONG_LONG'IMAGE( PIXELS_LUS ) & ", LIGNES TRACEES PAR LE MODELE :" & LONG'IMAGE( LIGNES_VUES )
                    & ", AU PLUS" & NATURAL'IMAGE( MAX_LIGNES ) & " LIGNES" );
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
end	ESSAI_TEXTE;
