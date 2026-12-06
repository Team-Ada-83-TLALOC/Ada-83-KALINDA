with text_io; use text_io;
with UNCHECKED_DEALLOCATION;
separate( KALINDA.DRAW.IMPL )
--======================================================================================================================

		package body			STD_PROCS				is

--======================================================================================================================
   

--______________________________________________________________________________________________________________________

  procedure GLYPHE ( FR :FONTS.FONT_REC; C :CHAR; LOC, OFS, PAS, LARG :out SHORT ) is				--| LOT 6F : LE DESSIN DU CARACTERE C : SA COLONNE DANS L'IMAGE
    G			  : CHAR			  := C;						--| DE LA POLICE, SON DECALAGE, SON AVANCE ET SA LARGEUR (JUSQU'AU
    CS			  : CHAR;									--| DESSIN SUIVANT, OU AU BOUT DE L'IMAGE). UN CARACTERE QUE LA
    L			  : SHORT;								--| POLICE N'A PAS PREND LE SYMBOLE MANQUANT, LE DERNIER DE LA
  begin												--| POLICE (STD_TX_MEAS LISAIT SA TABLE SANS CE CONTROLE)
    if G < FR.FIRST_CHAR or G > FR.LAST_CHAR then
      G := FR.LAST_CHAR;
    elsif FR.OW_TABLE( G ).OFFSET = -1 and FR.OW_TABLE( G ).WIDTH = -1 then
      G := FR.LAST_CHAR;
    end if;
    OFS := SHORT( FR.OW_TABLE( G ).OFFSET );
    PAS := SHORT( FR.OW_TABLE( G ).WIDTH );
    LOC := FR.LOC_TABLE( G );
    L := FR.COL - FR.LOC_TABLE( G );
    CS := G;
    while CS < FR.LAST_CHAR loop
      CS := CHAR'SUCC( CS );
      if FR.LOC_TABLE( CS ) /= -1 then L := FR.LOC_TABLE( CS ) - FR.LOC_TABLE( G ); exit; end if;
    end loop;
    if FR.LOC_TABLE( G ) < 0 or L < 0 then L := 0; end if;
    LARG := L;
  end GLYPHE;

  function  AVANCE ( FO :FONTS.FM_OUTPUT; SP_EXTRA :FIXED; C :CHAR; PAS :SHORT ) return SHORT is			--| LOT 6F : L'AVANCE DE LA PLUME : LA LARGEUR DU CARACTERE, LE
  begin												--| SUPPLEMENT DU STYLE (GRAS, CONTOUR, OMBRE, ETENDU, CONDENSE) ET,
    if C = ' ' then return PAS + SHORT( FO.EXTRA ) + SHORT( SP_EXTRA ); end if;					--| POUR UN BLANC, SPACE_EXTRA (EN PIXELS)
    return PAS + SHORT( FO.EXTRA );
  end AVANCE;

  function  POLICE ( PORT :GRAF_REC; NUMER, DENOM :POINT ) return FONTS.FM_OUTPUT is				--| LOT 6F : LA POLICE DU PORT, PAR LE GESTIONNAIRE DES POLICES
  begin
    return FONTS.FM_SWAP_FONT( ( FAMILY => PORT.TX_FONT, SIZE => PORT.TX_SIZE, FACE => PORT.TX_FACE, NEED_BITS => TRUE,
                                 DEVICE => 0, NUMER => NUMER, DENOM => DENOM ) ).all;
  end POLICE;
--______________________________________________________________________________________________________________________

procedure STD_TEXT ( BYTE_COUNT :LONG; TEXT_BUF :ADDRESS; NUMER, DENOM :POINT ) is				--| LOT 6F : RECRITE. LA CHAINE EST COMPOSEE DANS DEUX PLANS : L'ENCRE
  use FONTS;											--| (LES DESSINS DES CARACTERES, EN OU) ET LE CADRE (LEURS
  type CHAR_ARRAY		  is array ( 1 .. BYTE_COUNT ) of CHAR;						--| RECTANGLES). LE STYLE S'Y APPLIQUE (GRAS, ITALIQUE, CONTOUR,
  type ACCES_PLAN		  is access BITS_PLANE;							--| OMBRE, SOULIGNE, SURLIGNE), PUIS L'ENCRE EST TRANSFEREE AU PORT
  procedure LIBERER		  is new UNCHECKED_DEALLOCATION( BITS_PLANE, ACCES_PLAN );				--| AVEC LE MODE DU TEXTE, SUR LE CADRE SEULEMENT (EN SRC_COPY, LE
  THE_CHARS		  : CHAR_ARRAY;		  for THE_CHARS use at TEXT_BUF;			--| FOND DES DESSINS EST ECRIT, PAS L'ENTRE-DEUX). LA PLUME
  PORT			  : GRAF_REC		  renames GET_PORT.all.all.O;				--| AVANCE DE LA SOMME DES AVANCES ; CACHEE, ELLE AVANCE SANS
  FO			  : constant FM_OUTPUT	  := POLICE( PORT, NUMER, DENOM );			--| TRACER. C'ETAIT UN TRANSFERT PAR CARACTERE, TOUJOURS EN
  FR			  : FONT_REC		  renames FO.FNT_HDL.all.all;				--| SRC_COPY, SANS STYLE NI SPACE_EXTRA, MEME LA PLUME CACHEE
  P0			  : constant POINT		  := PORT.PN_STATE.PN_LOC;
  ASC			  : constant SHORT		  := FR.ASCENT;
  HT			  : constant SHORT		  := FR.F_RECT_HEIGHT;
  MARGE			  : constant SHORT		  := 6 + ( HT + 4 ) / 2 + SHORT( FO.BOLD );
  T			  : constant SHORT		  := -ASC - 3;					--| LES LIGNES DES PLANS, PAR RAPPORT A LA LIGNE DE BASE
  B			  : constant SHORT		  := HT - ASC + 3;
  TOTAL, GMIN, GMAX, X, G	  : SHORT			  := 0;
  LOC, OFS, PAS, LARG	  : SHORT;
  L, R			  : SHORT;
  ENCRE, CADRE		  : ACCES_PLAN		  := null;

  procedure DECALE ( P :ACCES_PLAN; V, D :SHORT ) is							--| LA LIGNE V DE P, DECALEE DE D COLONNES VERS LA DROITE
  begin
    if D > 0 then
      for H in reverse P'FIRST( 2 ) .. P'LAST( 2 ) loop
        if H - D >= P'FIRST( 2 ) then P( V, H ) := P( V, H - D ); else P( V, H ) := FALSE; end if;
      end loop;
    elsif D < 0 then
      for H in P'FIRST( 2 ) .. P'LAST( 2 ) loop
        if H - D <= P'LAST( 2 ) then P( V, H ) := P( V, H - D ); else P( V, H ) := FALSE; end if;
      end loop;
    end if;
  end DECALE;

  function  PENTE ( V :SHORT ) return SHORT is								--| LE DECALAGE DE L'ITALIQUE : PLANCHER( -V / 2 )
  begin
    if V <= 0 then return ( -V ) / 2; end if;
    return -( ( V + 1 ) / 2 );
  end PENTE;

  procedure GRAISSE ( P :ACCES_PLAN ) is								--| CHAQUE POINT S'ETEND D'UNE COLONNE VERS LA DROITE
  begin
    for V in P'RANGE( 1 ) loop
      for H in reverse P'FIRST( 2 ) + 1 .. P'LAST( 2 ) loop P( V, H ) := P( V, H ) or P( V, H - 1 ); end loop;
    end loop;
  end GRAISSE;

  function  ELARGI ( P :ACCES_PLAN; OMBRE :BOOLEAN ) return ACCES_PLAN is					--| P ELARGI D'UN POINT DANS TOUS LES SENS ; POUR L'OMBRE, AUSSI
    Q			  : constant ACCES_PLAN	  := new BITS_PLANE( P'RANGE( 1 ), P'RANGE( 2 ) );	--| DEPUIS LE POINT EN HAUT A GAUCHE (L'ELARGI DECALE D'UN POINT
    E			  : BOOLEAN;								--| VERS LA DROITE ET LE BAS)
  begin
    for V in P'RANGE( 1 ) loop
      for H in P'RANGE( 2 ) loop
        E := FALSE;
        for DV in SHORT range -2 .. 1 loop
          for DH in SHORT range -2 .. 1 loop
            if ( ( DV >= -1 and DH >= -1 ) or ( OMBRE and DV <= 0 and DH <= 0 ) )
               and then ( V + DV in P'RANGE( 1 ) and H + DH in P'RANGE( 2 ) ) and then P( V + DV, H + DH ) then
              E := TRUE;
            end if;
          end loop;
        end loop;
        Q( V, H ) := E;
      end loop;
    end loop;
    return Q;
  end ELARGI;

begin
  X := 0; GMIN := 0; GMAX := 0;									--| LES AVANCES, ET L'ETENDUE DES DESSINS
  for IC in 1 .. BYTE_COUNT loop
    GLYPHE( FR, THE_CHARS( IC ), LOC, OFS, PAS, LARG );
    if LARG > 0 then
      if X + FR.KERN_MAX + OFS < GMIN then GMIN := X + FR.KERN_MAX + OFS; end if;
      if X + FR.KERN_MAX + OFS + LARG > GMAX then GMAX := X + FR.KERN_MAX + OFS + LARG; end if;
    end if;
    X := X + AVANCE( FO, PORT.SP_EXTRA, THE_CHARS( IC ), PAS );
  end loop;
  TOTAL := X;
  L := GMIN - MARGE; if L > -MARGE then L := -MARGE; end if;
  R := GMAX + MARGE; if R < TOTAL + MARGE then R := TOTAL + MARGE; end if;
  if PORT.PN_VIS >= 0 and BYTE_COUNT > 0
     and LONG( P0.H ) + LONG( L ) > -32000 and LONG( P0.H ) + LONG( R ) < 32000
     and LONG( P0.V ) + LONG( T ) > -32000 and LONG( P0.V ) + LONG( B ) < 32000 then
    ENCRE := new BITS_PLANE( T .. B - 1, L .. R - 1 );
    CADRE := new BITS_PLANE( T .. B - 1, L .. R - 1 );
    for V in T .. B - 1 loop
      for H in L .. R - 1 loop ENCRE( V, H ) := FALSE; CADRE( V, H ) := FALSE; end loop;
    end loop;
    X := 0;
    for IC in 1 .. BYTE_COUNT loop									--| LES DESSINS, EN OU, ET LEURS RECTANGLES
      GLYPHE( FR, THE_CHARS( IC ), LOC, OFS, PAS, LARG );
      G := X + FR.KERN_MAX + OFS;
      for V in 0 .. HT - 1 loop
        for K in 0 .. LARG - 1 loop
          CADRE( V - ASC, G + K ) := TRUE;
          if FR.BIT_IMAGE( V + 1, LOC + K + 1 ) then ENCRE( V - ASC, G + K ) := TRUE; end if;
        end loop;
      end loop;
      X := X + AVANCE( FO, PORT.SP_EXTRA, THE_CHARS( IC ), PAS );
    end loop;
    for K in 1 .. FO.BOLD loop GRAISSE( ENCRE ); GRAISSE( CADRE ); end loop;					--| GRAS : ETALE VERS LA DROITE
    if PORT.TX_FACE( ITALIC ) then									--| ITALIQUE : LA LIGNE V DECALEE DE PLANCHER( -V / 2 ) VERS LA
      for V in T .. B - 1 loop									--| DROITE (V < 0 AU-DESSUS DE LA LIGNE DE BASE)
        DECALE( ENCRE, V, PENTE( V ) ); DECALE( CADRE, V, PENTE( V ) );
      end loop;
    end if;
    if FO.SHADOW > 0 then										--| CONTOUR, OMBRE : L'ELARGI MOINS LE DESSIN ; LE CADRE ELARGI
      declare
        E1		  : ACCES_PLAN		  := ELARGI( ENCRE, FO.SHADOW > 1 );
        E2		  : ACCES_PLAN		  := ELARGI( CADRE, FO.SHADOW > 1 );
      begin
        for V in T .. B - 1 loop
          for H in L .. R - 1 loop ENCRE( V, H ) := E1( V, H ) and not ENCRE( V, H ); CADRE( V, H ) := E2( V, H ); end loop;
        end loop;
        LIBERER( E1 ); LIBERER( E2 );
      end;
    end if;
    if PORT.TX_FACE( UNDERLINE ) and TOTAL > 0 then							--| SOULIGNE : LA LIGNE V = UL_OFFSET SOUS LA LIGNE DE BASE, DE LA
      declare											--| PLUME DE DEPART A LA PLUME D'ARRIVEE, INTERROMPUE D'UN POINT
        U			  : constant SHORT		  := SHORT( FO.UL_OFFSET );				--| AUTOUR DES JAMBAGES QUI LA CROISENT
        TROU		  : array ( SHORT range 0 .. TOTAL - 1 ) of BOOLEAN;
      begin
        for H in 0 .. TOTAL - 1 loop
          TROU( H ) := ENCRE( U, H ) or ( H > L and then ENCRE( U, H - 1 ) ) or ( H < R - 1 and then ENCRE( U, H + 1 ) );
        end loop;
        for H in 0 .. TOTAL - 1 loop
          if not TROU( H ) then ENCRE( U, H ) := TRUE; end if;
          CADRE( U, H ) := TRUE;
        end loop;
      end;
    end if;
    if PORT.TX_FACE( OVERLINE ) and TOTAL > 0 then							--| SURLIGNE (KALINDA) : LA LIGNE AU-DESSUS DES DESSINS
      for H in 0 .. TOTAL - 1 loop ENCRE( -ASC - 1, H ) := TRUE; CADRE( -ASC - 1, H ) := TRUE; end loop;
    end if;
    declare
      Z			  : constant RECT		  := ( ( H => P0.H + L, V => P0.V + T ), ( H => P0.H + R, V => P0.V + B ) );
    begin
      TRANSFERER( ( ENCRE.all'ADDRESS, 0, Z ), TRUE, ( CADRE.all'ADDRESS, 0, Z ), PORT.PORT_BITS, Z, Z, Z, PORT.TX_MODE, null );
    end;
    LIBERER( ENCRE ); LIBERER( CADRE );
  end if;
  PORT.PN_STATE.PN_LOC.H := P0.H + TOTAL;
end	STD_TEXT;
--______________________________________________________________________________________________________________________

function STD_TX_MEAS ( BYTE_COUNT :LONG; TEXT_BUF :ADDRESS; NUMER, DENOM :POINT ) return SHORT is			--| LOT 6F : RECRITE. LA SOMME DES AVANCES DE STD_TEXT (STYLE ET
  type CHAR_ARRAY		  is array ( 1 .. BYTE_COUNT ) of CHAR;						--| SPACE_EXTRA COMPRIS), BORNEE AUX SHORT. UN CARACTERE ABSENT DE
  THE_CHARS		  : CHAR_ARRAY;		  for THE_CHARS use at TEXT_BUF;			--| LA POLICE COMPTE POUR LE SYMBOLE MANQUANT (IL COMPTAIT -1)
  PORT			  : GRAF_REC		  renames GET_PORT.all.all.O;
  FO			  : constant FONTS.FM_OUTPUT	  := POLICE( PORT, NUMER, DENOM );
  FR			  : FONTS.FONT_REC		  renames FO.FNT_HDL.all.all;
  S			  : LONG			  := 0;
  LOC, OFS, PAS, LARG	  : SHORT;
begin
  for IC in 1 .. BYTE_COUNT loop
    GLYPHE( FR, THE_CHARS( IC ), LOC, OFS, PAS, LARG );
    S := S + LONG( AVANCE( FO, PORT.SP_EXTRA, THE_CHARS( IC ), PAS ) );
  end loop;
  if S > LONG( SHORT'LAST ) then return SHORT'LAST; end if;
  if S < LONG( SHORT'FIRST ) then return SHORT'FIRST; end if;
  return SHORT( S );
end	STD_TX_MEAS;


--______________________________________________________________________________________________________________________

  function  RECTANGULAIRE	  ( R :RGN_HDL ) return BOOLEAN is						--| LOT 6C : SANS EFFET DE DECOUPE AU-DELA DE SON CADRE (NULLE
  begin												--| OU SANS DONNEES)
    return RGNS."="( R, null ) or else RGNS."="( R.all, null ) or else R.all.all.T'LENGTH = 0;
  end RECTANGULAIRE;

  function  CADRE_DE_TRACE	  ( R :RECT ) return RECT is							--| LOT 6C : R REDUIT AU CADRE DU PLAN, AU PORT_RECT ET AUX CADRES
    PORT			  : GRAF_REC		  renames GET_PORT.all.all.O;				--| DE LA VISIBILITE ET DE LA DECOUPE (UNE REGION NULLE NE
    C			  : RECT			  := N_RECT_INTERSECT( ( PORT.PORT_BITS.BOUNDS,		--| RESTREINT RIEN : PORT FAIT PAR INIT_PORT SEUL)
                                                                                     PORT.PORT_RECT, R ) );
  begin
    if not RGNS."="( PORT.VIS_RGN, null ) then C := N_RECT_INTERSECT( ( C, PORT.VIS_RGN.all.all.E ) ); end if;
    if not RGNS."="( PORT.CLIP_RGN, null ) then C := N_RECT_INTERSECT( ( C, PORT.CLIP_RGN.all.all.E ) ); end if;
    return C;
  end CADRE_DE_TRACE;

  procedure RESTREINDRE	  ( X :in out RGN_HDL ) is							--| LOT 6C : X INTERSECTE LA VISIBILITE ET LA DECOUPE QUAND ELLES
    PORT			  : GRAF_REC		  renames GET_PORT.all.all.O;				--| NE SONT PAS RECTANGULAIRES
  begin
    if not RECTANGULAIRE( PORT.VIS_RGN ) then SECT_RGN( X, PORT.VIS_RGN, X ); end if;
    if not RECTANGULAIRE( PORT.CLIP_RGN ) then SECT_RGN( X, PORT.CLIP_RGN, X ); end if;
  end RESTREINDRE;

  procedure CHOISIR		  ( VERB :GRAF_VERB; MO :out PATTERN; MODE :out TRANSFER_MODE ) is			--| LOT 6C : LE MOTIF ET LE MODE DE CHAQUE VERBE (INSIDE MACINTOSH
    PORT			  : GRAF_REC		  renames GET_PORT.all.all.O;				--| I-153) : CADRE ET PEINTURE AVEC LA PLUME, EFFACEMENT AVEC LE
  begin												--| FOND EN COPIE, INVERSION PAR OU EXCLUSIF DU NOIR, REMPLISSAGE
    case VERB is											--| AVEC LE MOTIF DONNE EN COPIE
      when VFRAME | VPAINT	  => MO := PORT.PN_STATE.PN_PAT; MODE := PORT.PN_STATE.PN_MODE;
      when VERASE		  => MO := PORT.BK_PAT;	   MODE := SRC_COPY;
      when VINVERT		  => MO := PAT_BLACK;	   MODE := SRC_XOR;
      when VFILL		  => MO := PORT.FILL_PAT;	   MODE := SRC_COPY;
    end case;
  end CHOISIR;

  function  APPLIQUE	  ( D, S :BOOLEAN; MODE :TRANSFER_MODE ) return BOOLEAN is				--| LOT 6E : LE PIXEL D DE LA DESTINATION ET S DE LA SOURCE (OU DU
  begin												--| MOTIF), SELON LE MODE DE TRANSFERT, COMME LE PILOTE VIDEO
    case MODE is
      when SRC_COPY		  => return S;
      when SRC_OR		  => return D or S;
      when SRC_XOR		  => return D xor S;
      when SRC_BIC		  => return D and not S;
      when NOT_SRC_COPY	  => return not S;
      when NOT_SRC_OR	  => return D or not S;
      when NOT_SRC_XOR	  => return D xor not S;
      when NOT_SRC_BIC	  => return D and S;
    end case;
  end APPLIQUE;

  procedure REMPLIR_RECT	  ( R :RECT; MO :PATTERN; MODE :TRANSFER_MODE ) is				--| LOT 6C : R, LOCAL, NON VIDE ET DANS LE CADRE DU PLAN. LOT 6E :
    PB			  : constant BIT_MAP	  := GET_PORT.all.all.O.PORT_BITS;			--| UN PLAN EN MEMOIRE EST REMPLI DIRECTEMENT (C'ETAIT TOUJOURS
    HG			  : constant POINT		  := PB.BOUNDS.TOP_LEFT;				--| L'ECRAN) ; LE MOTIF Y EST CALE SUR LE COIN DU PLAN, COMME A
  begin												--| L'ECRAN
    if PB.BASE_ADDR = NULL_ADDRESS then
      HIDE_CURSOR;
      VIDEO_DRVR.WRITE_PAT_LINES( MO, R.TOP_LEFT - HG, NV => R.BOT_RIGHT.V - R.TOP_LEFT.V, NH => R.BOT_RIGHT.H - R.TOP_LEFT.H, MODE => MODE );
      SHOW_CURSOR;
      return;
    end if;
    declare
      type PLAN		  is new BITS_PLANE( PB.BOUNDS.TOP_LEFT.V .. PB.BOUNDS.BOT_RIGHT.V - 1,
                                                   PB.BOUNDS.TOP_LEFT.H .. PB.BOUNDS.BOT_RIGHT.H - 1 );
      BITS		  : PLAN;			  for BITS use at PB.BASE_ADDR;
    begin
      for V in R.TOP_LEFT.V .. R.BOT_RIGHT.V - 1 loop
        for H in R.TOP_LEFT.H .. R.BOT_RIGHT.H - 1 loop
          BITS( V, H ) := APPLIQUE( BITS( V, H ), MO( ( V - HG.V ) mod 8, ( H - HG.H ) mod 8 ), MODE );
        end loop;
      end loop;
    end;
  end REMPLIR_RECT;

  procedure REMPLIR_RGN	  ( S :RGN_HDL; MO :PATTERN; MODE :TRANSFER_MODE ) is				--| LOT 6C : S, LOCALE, NON VIDE ET DANS LE CADRE DU PLAN. CHAQUE
    UN			  : constant SHORT		  := POSITIVE_SHORT'FIRST;				--| BANDE ENTRE DEUX LIGNES DE LA REGION EST REMPLIE PAR SES
  begin												--| INTERVALLES (LE CUMUL DES LIGNES)
    if RECTANGULAIRE( S ) then REMPLIR_RECT( S.all.all.E, MO, MODE ); return; end if;
    declare
      TA			  : constant NATURAL	  := S.all.all.T'LENGTH;				--| UN CUMUL A MOINS DE TA VALEURS
      CQ, CT		  : SEGMENTS		  := RGNS.NEW_HANDLE( TA );
      ECRAN		  : constant BOOLEAN	  := GET_PORT.all.all.O.PORT_BITS.BASE_ADDR = NULL_ADDRESS;	--| LOT 6E
      LA			  : SHORT			  := UN;
      V, VN, IC, A, B	  : SHORT;
    begin
      CQ.all.all.T( UN ) := END_MARK;
      if ECRAN then HIDE_CURSOR; end if;
      V := S.all.all.T( LA );
      while V /= END_MARK loop
        LA := LA + 1;
        XOR_ACCU( S, CQ, CT, LA, UN, UN );								--| LE CONTENU DES LIGNES V .. VN - 1
        VN := S.all.all.T( LA );
        if VN /= END_MARK then
          IC := UN;
          while CQ.all.all.T( IC ) /= END_MARK loop
            A := CQ.all.all.T( IC ); B := CQ.all.all.T( IC + 1 ); IC := IC + 2;
            REMPLIR_RECT( ( ( V => V, H => A ), ( V => VN, H => B ) ), MO, MODE );				--| LOT 6E : L'ECRAN OU UN PLAN EN MEMOIRE
          end loop;
        end if;
        V := VN;
      end loop;
      if ECRAN then SHOW_CURSOR; end if;
      RGNS.DISPOS_HANDLE( CQ ); RGNS.DISPOS_HANDLE( CT );
    end;
  end REMPLIR_RGN;

  procedure TRACER_RECT	  ( R :RECT; MO :PATTERN; MODE :TRANSFER_MODE ) is				--| LOT 6C : TRACER LE RECTANGLE R (LOCAL), DECOUPE COMPRISE
    PORT			  : GRAF_REC		  renames GET_PORT.all.all.O;
    C			  : constant RECT		  := CADRE_DE_TRACE( R );
    X			  : RGN_HDL;
  begin
    if EMPTY_RECT( C ) then return; end if;
    if RECTANGULAIRE( PORT.VIS_RGN ) and RECTANGULAIRE( PORT.CLIP_RGN ) then
      REMPLIR_RECT( C, MO, MODE );
    else
      X := NEW_RGN; RECT_RGN( X, C );
      RESTREINDRE( X );
      if not EMPTY_RGN( X ) then REMPLIR_RGN( X, MO, MODE ); end if;
      DISPOSE_RGN( X );
    end if;
  end TRACER_RECT;

  procedure TRACER_RGN	  ( F :RGN_HDL; MO :PATTERN; MODE :TRANSFER_MODE ) is				--| LOT 6C : TRACER LA REGION F (LOCALE), DECOUPE COMPRISE ; F
    C			  : RECT;									--| N'EST PAS MODIFIEE
    X			  : RGN_HDL;
  begin
    if EMPTY_RGN( F ) then return; end if;
    if F.all.all.T'LENGTH = 0 then TRACER_RECT( F.all.all.E, MO, MODE ); return; end if;
    C := CADRE_DE_TRACE( F.all.all.E );
    if EMPTY_RECT( C ) then return; end if;
    X := NEW_RGN; RECT_RGN( X, C );
    SECT_RGN( X, F, X );
    RESTREINDRE( X );
    if not EMPTY_RGN( X ) then REMPLIR_RGN( X, MO, MODE ); end if;
    DISPOSE_RGN( X );
  end TRACER_RGN;

  function  PLUME_NULLE	  return BOOLEAN is								--| LOT 6C : UNE PLUME DE LARGEUR OU DE HAUTEUR NULLE NE TRACE
    PORT			  : GRAF_REC		  renames GET_PORT.all.all.O;				--| NI LIGNE NI CADRE
  begin
    return PORT.PN_STATE.PN_SIZE.H <= 0 or PORT.PN_STATE.PN_SIZE.V <= 0;
  end PLUME_NULLE;

--______________________________________________________________________________________________________________________

--| LOT 6E : UNPROTECTED_FILL_RECT EST RETIREE (ELLE NE SERVAIT QU'A L'ANCIEN SCROLL_RECT)


--|-------------------------------------------------------------------------------------------
--| LOT 6D : UNPROTECTED_FILL_CONVEX_POLYGON (DU PASCAL EN COMMENTAIRE) EST RETIREE : LES POLYGONES PASSENT PAR UNE REGION
	--------------------------------------------------------------------------------------------------------------


				--------------------
--| LOT 6E : UNPROTECTED_FILL_RGN EST RETIREE (ELLE NE SERVAIT QU'A L'ANCIEN SCROLL_RECT)

					-----------
--| LOT 6D : SAVE_IN_RGN EST RETIREE (ELLE CALCULAIT EN FIXED, QUI EST UN ENTIER) : STD_LINE DONNE L'ARETE A AJOUTE_ARETE


procedure STD_LINE ( NEW_PT :POINT ) is									--| LOT 6C : RECRITE
  THE_PORT			: GRAF_PORT	:= GET_PORT;
  PORT			  : GRAF_REC		  renames THE_PORT.all.all.O;				--| LE PORT EST VERROUILLE (LOT 6B)
  P0			  : constant POINT		  := PORT.PN_STATE.PN_LOC;
  PW			  : constant SHORT		  := PORT.PN_STATE.PN_SIZE.H;
  PH			  : constant SHORT		  := PORT.PN_STATE.PN_SIZE.V;
  A, B			  : POINT;								--| LES BOUTS, A EN HAUT (A GAUCHE SI LA LIGNE EST HORIZONTALE)
  C			  : RECT;
begin
  if COLLECTEURS."/="( PORT.RGN_SAVE, null ) then AJOUTE_ARETE( PORT.RGN_SAVE, P0, NEW_PT ); end if;		--| LOT 6D : LA REGION EN CONSTRUCTION, L'ARETE EN ESCALIER
  if POLYGONS."/="( PORT.POLY_SAVE, null ) then AJOUTE_AU_POLYGONE( PORT.POLY_SAVE, P0, NEW_PT ); end if;		--| LOT 6D : LE POLYGONE EN CONSTRUCTION
  if PORT.PN_VIS < 0 or PLUME_NULLE then PORT.PN_STATE.PN_LOC := NEW_PT; return; end if;

  if P0.V < NEW_PT.V or ( P0.V = NEW_PT.V and P0.H <= NEW_PT.H ) then A := P0; B := NEW_PT; else A := NEW_PT; B := P0; end if;
  if A.H <= B.H then C := ( ( V => A.V, H => A.H ), ( V => B.V + PH, H => B.H + PW ) );
  else C := ( ( V => A.V, H => B.H ), ( V => B.V + PH, H => A.H + PW ) ); end if;
  C := CADRE_DE_TRACE( C );										--| SEULES LES LIGNES VISIBLES SONT CONSTRUITES
  if EMPTY_RECT( C ) then PORT.PN_STATE.PN_LOC := NEW_PT; return; end if;

  declare
    VL1			  : SHORT			  := C.TOP_LEFT.V - PH + 1;				--| LES LIGNES DU SEGMENT QUI TOUCHENT LES LIGNES VISIBLES
    VL2			  : SHORT			  := C.BOT_RIGHT.V - 1;
  begin
    if VL1 < A.V then VL1 := A.V; end if;
    if VL2 > B.V then VL2 := B.V; end if;
    declare
      HMIN, HMAX		  : TABLE_RANGEES( VL1 .. VL2 ) := ( others => 0 );				--| LES PIXELS DU SEGMENT SUR CHAQUE LIGNE : HMIN .. HMAX
      VU			  : array ( VL1 .. VL2 ) of BOOLEAN := ( others => FALSE );
      GA, DA		  : TABLE_RANGEES( C.TOP_LEFT.V .. C.BOT_RIGHT.V - 1 );
      X			  : SHORT			  := A.H;
      Y			  : SHORT			  := A.V;
      SX			  : SHORT			  := 1;
      DX			  : constant LONG		  := abs( LONG( B.H ) - LONG( A.H ) );
      DY			  : constant LONG		  := -( LONG( B.V ) - LONG( A.V ) );
      ERR, E2		  : LONG;
      LO, HI		  : SHORT;
      FORME		  : RGN_HDL;
    begin
      if B.H < A.H then SX := -1; end if;
      ERR := DX + DY;
      loop											--| BRESENHAM
        if Y >= VL1 and Y <= VL2 then
          if not VU( Y ) then HMIN( Y ) := X; HMAX( Y ) := X; VU( Y ) := TRUE;
          elsif X < HMIN( Y ) then HMIN( Y ) := X;
          elsif X > HMAX( Y ) then HMAX( Y ) := X; end if;
        end if;
        exit when X = B.H and Y = B.V;
        E2 := 2 * ERR;
        if E2 >= DY then ERR := ERR + DY; X := X + SX; end if;
        if E2 <= DX then ERR := ERR + DX; Y := Y + 1; end if;
      end loop;
      for R in GA'RANGE loop										--| LA LIGNE R : LA PLUME POSEE SUR LES PIXELS DES
        GA( R ) := SHORT'LAST; DA( R ) := SHORT'FIRST;							--| LIGNES R - PH + 1 .. R
        LO := R - PH + 1; if LO < VL1 then LO := VL1; end if;
        HI := R; if HI > VL2 then HI := VL2; end if;
        for VV in LO .. HI loop
          if VU( VV ) then
            if HMIN( VV ) < GA( R ) then GA( R ) := HMIN( VV ); end if;
            if HMAX( VV ) + PW > DA( R ) then DA( R ) := HMAX( VV ) + PW; end if;
          end if;
        end loop;
        if DA( R ) <= GA( R ) then GA( R ) := 0; DA( R ) := 0; end if;
      end loop;
      FORME := NEW_RGN;
      REGION_DE_RANGEES( FORME, GA, DA );
      TRACER_RGN( FORME, PORT.PN_STATE.PN_PAT, PORT.PN_STATE.PN_MODE );
      DISPOSE_RGN( FORME );
    end;
  end;
  PORT.PN_STATE.PN_LOC := NEW_PT;
end	STD_LINE;  ---------------------------------------------------------------------------------------------------
   
   
procedure STD_RECT ( VERB :GRAF_VERB; R :RECT ) is							--| LOT 6C : RECRITE
  THE_PORT			: GRAF_PORT	:= GET_PORT;
  PORT				: GRAF_REC	renames THE_PORT.all.all.O;
  MO				: PATTERN;
  MODE			  : TRANSFER_MODE;
  I			  : RECT;
begin
  if EMPTY_RECT( R ) then  return; end if;
  if COLLECTEURS."/="( PORT.RGN_SAVE, null ) and VERB = VFRAME then						--| LOT 6B : IL Y A UNE SAUVEGARDE DE REGION, ET C'EST UN CADRE
    AJOUTE_SEGMENT( R.TOP_LEFT, ( V => R.TOP_LEFT.V, H => R.BOT_RIGHT.H ) );
    AJOUTE_SEGMENT( ( V => R.BOT_RIGHT.V, H => R.TOP_LEFT.H ), R.BOT_RIGHT );
  end if;
  if PORT.PN_VIS < 0 then return; end if;								--| LA PLUME N'EST PAS VISIBLE, TERMINER
  CHOISIR( VERB, MO, MODE );
  if VERB /= VFRAME then TRACER_RECT( R, MO, MODE ); return; end if;
  if PLUME_NULLE then return; end if;
  I := R; INSET_RECT( I, PORT.PN_STATE.PN_SIZE );								--| L'INTERIEUR DU CADRE
  if EMPTY_RECT( I ) then TRACER_RECT( R, MO, MODE ); return; end if;						--| LA PLUME REMPLIT TOUT
  TRACER_RECT( ( R.TOP_LEFT, ( V => I.TOP_LEFT.V, H => R.BOT_RIGHT.H ) ), MO, MODE );				--| QUATRE COTES DISJOINTS : HAUT, BAS,
  TRACER_RECT( ( ( V => I.BOT_RIGHT.V, H => R.TOP_LEFT.H ), R.BOT_RIGHT ), MO, MODE );				--| GAUCHE, DROITE (L'OU EXCLUSIF N'INVERSE
  TRACER_RECT( ( ( V => I.TOP_LEFT.V, H => R.TOP_LEFT.H ), ( V => I.BOT_RIGHT.V, H => I.TOP_LEFT.H ) ), MO, MODE );	--| QU'UNE FOIS)
  TRACER_RECT( ( ( V => I.TOP_LEFT.V, H => I.BOT_RIGHT.H ), ( V => I.BOT_RIGHT.V, H => R.BOT_RIGHT.H ) ), MO, MODE );
end	STD_RECT;
  --------------------------------------------------------------------------------------------------------------

  procedure TRACER_FORME	  ( VERB :GRAF_VERB; R :RECT; OVALE_SEUL :BOOLEAN; OW, OH :SHORT ) is			--| LOT 6C : L'OVALE OU LE RECTANGLE ARRONDI
    THE_PORT		  : GRAF_PORT		  := GET_PORT;
    PORT			  : GRAF_REC		  renames THE_PORT.all.all.O;
    PW			  : constant SHORT		  := PORT.PN_STATE.PN_SIZE.H;
    PH			  : constant SHORT		  := PORT.PN_STATE.PN_SIZE.V;
    MO			  : PATTERN;
    MODE			  : TRANSFER_MODE;
    C, INT		  : RECT;
    FORME, DEDANS		  : RGN_HDL;
    procedure CONSTRUIRE ( Q :RECT; L, H :SHORT; X :in out RGN_HDL; VMIN, VMAX :SHORT ) is
    begin
      if OVALE_SEUL then OVALE( Q, X, VMIN, VMAX ); else RECT_ARRONDI( Q, L, H, X, VMIN, VMAX ); end if;
    end CONSTRUIRE;
  begin
    if EMPTY_RECT( R ) then return; end if;
    if COLLECTEURS."/="( PORT.RGN_SAVE, null ) and VERB = VFRAME then						--| SA FORME VA A LA REGION EN CONSTRUCTION
      FORME := NEW_RGN; CONSTRUIRE( R, OW, OH, FORME, SHORT'FIRST, SHORT'LAST );
      AJOUTE_REGION( FORME ); DISPOSE_RGN( FORME );
    end if;
    if PORT.PN_VIS < 0 then return; end if;
    if VERB = VFRAME and PLUME_NULLE then return; end if;
    CHOISIR( VERB, MO, MODE );
    C := CADRE_DE_TRACE( R );
    if EMPTY_RECT( C ) then return; end if;
    FORME := NEW_RGN; CONSTRUIRE( R, OW, OH, FORME, C.TOP_LEFT.V, C.BOT_RIGHT.V );				--| SEULES LES LIGNES VISIBLES
    if VERB = VFRAME then
      INT := R; INSET_RECT( INT, PORT.PN_STATE.PN_SIZE );
      if not EMPTY_RECT( INT ) then									--| MOINS LA FORME RENTREE DE LA PLUME (COINS
        DEDANS := NEW_RGN; CONSTRUIRE( INT, OW - 2 * PW, OH - 2 * PH, DEDANS, C.TOP_LEFT.V, C.BOT_RIGHT.V );		--| DIMINUES D'AUTANT)
        DIFF_RGN( FORME, DEDANS, FORME ); DISPOSE_RGN( DEDANS );
      end if;
    end if;
    TRACER_RGN( FORME, MO, MODE );
    DISPOSE_RGN( FORME );
  end TRACER_FORME;

  ---------
	procedure				STD_RRECT				( VERB	:GRAF_VERB; R :RECT; OVAL_WIDTH, OVAL_HEIGHT :SHORT ) is
begin
  TRACER_FORME( VERB, R, FALSE, OVAL_WIDTH, OVAL_HEIGHT );							--| LOT 6C : C'ETAIT UN BOUCHON
end	STD_RRECT;
  --------------------------------------------------------------------------------------------------------------

  --------
	procedure				STD_OVAL				( VERB	:GRAF_VERB; R :RECT ) is
begin
  TRACER_FORME( VERB, R, TRUE, 0, 0 );									--| LOT 6C : C'ETAIT UNE EBAUCHE QUI NE TRACAIT RIEN
end	STD_OVAL; 
	--------------------------------------------------------------------------------------------------------------


					-------
procedure STD_ARC ( VERB :GRAF_VERB; R :RECT; START_ANGLE, ARC_ANGLE :SHORT ) is				--| LOT 6D : C'ETAIT UN BOUCHON. LE SECTEUR DE L'OVALE ; LE CADRE
  THE_PORT		  : GRAF_PORT		  := GET_PORT;					--| EST L'ANNEAU DE L'OVALE (LA PLUME DEDANS) DANS LE SECTEUR. UN
  PORT			  : GRAF_REC		  renames THE_PORT.all.all.O;				--| ARC N'ENTRE PAS DANS LA REGION EN CONSTRUCTION (INSIDE
  DEBUT			  : LONG			  := LONG( START_ANGLE );				--| MACINTOSH). UNE ETENDUE NEGATIVE VA EN SENS INVERSE, UNE
  ETENDUE			  : LONG			  := LONG( ARC_ANGLE );				--| ETENDUE NULLE NE TRACE RIEN, 360 OU PLUS TRACE L'OVALE
  MO			  : PATTERN;
  MODE			  : TRANSFER_MODE;
  C, INT			  : RECT;
  FORME, AUTRE		  : RGN_HDL;
begin
  if EMPTY_RECT( R ) or ETENDUE = 0 then return; end if;
  if PORT.PN_VIS < 0 then return; end if;
  if VERB = VFRAME and PLUME_NULLE then return; end if;
  CHOISIR( VERB, MO, MODE );
  C := CADRE_DE_TRACE( R );
  if EMPTY_RECT( C ) then return; end if;
  if ETENDUE < 0 then DEBUT := DEBUT + ETENDUE; ETENDUE := -ETENDUE; end if;
  DEBUT := DEBUT mod 360;
  FORME := NEW_RGN; OVALE( R, FORME, C.TOP_LEFT.V, C.BOT_RIGHT.V );						--| SEULES LES LIGNES VISIBLES
  if VERB = VFRAME then
    INT := R; INSET_RECT( INT, PORT.PN_STATE.PN_SIZE );
    if not EMPTY_RECT( INT ) then
      AUTRE := NEW_RGN; OVALE( INT, AUTRE, C.TOP_LEFT.V, C.BOT_RIGHT.V );
      DIFF_RGN( FORME, AUTRE, FORME ); DISPOSE_RGN( AUTRE );
    end if;
  end if;
  if ETENDUE < 360 then
    AUTRE := NEW_RGN;
    if ETENDUE <= 180 then										--| UN SECTEUR CONVEXE : L'INTERSECTION
      SECTEUR( R, DEBUT, ETENDUE, AUTRE, C.TOP_LEFT.V, C.BOT_RIGHT.V, C.TOP_LEFT.H, C.BOT_RIGHT.H );
      SECT_RGN( FORME, AUTRE, FORME );
    else												--| PLUS D'UN DEMI-TOUR : MOINS LE SECTEUR COMPLEMENTAIRE
      SECTEUR( R, DEBUT + ETENDUE, 360 - ETENDUE, AUTRE, C.TOP_LEFT.V, C.BOT_RIGHT.V, C.TOP_LEFT.H, C.BOT_RIGHT.H );
      DIFF_RGN( FORME, AUTRE, FORME );
    end if;
    DISPOSE_RGN( AUTRE );
  end if;
  TRACER_RGN( FORME, MO, MODE );
  DISPOSE_RGN( FORME );
end	STD_ARC; 
	--------------------------------------------------------------------------------------------------------------


					--------
procedure STD_POLY ( VERB :GRAF_VERB; POLY :POLY_HDL ) is							--| LOT 6D : C'ETAIT UN BOUCHON. LE CADRE REJOUE LES LIGNES DU
  THE_PORT		  : GRAF_PORT		  := GET_PORT;					--| POLYGONE AVEC LA PLUME (ELLE REVIENT ENSUITE A SA PLACE) ; LES
  PORT			  : GRAF_REC		  renames THE_PORT.all.all.O;				--| AUTRES VERBES REMPLISSENT LA REGION DU POLYGONE FERME (INSIDE
  MO			  : PATTERN;								--| MACINTOSH : UNE REGION TEMPORAIRE)
  MODE			  : TRANSFER_MODE;
  C			  : RECT;
  DEPART, Q		  : POINT;
  FORME			  : RGN_HDL;
  PREMIER, DERNIER		  : SHORT;
begin
  if POLYGONS."="( POLY, null ) then return; end if;
  if POLY.all.all.T'LENGTH < 2 then return; end if;
  PREMIER := POLY.all.all.T'FIRST; DERNIER := POLY.all.all.T'LAST;
  if VERB = VFRAME then
    DEPART := PORT.PN_STATE.PN_LOC;
    PORT.PN_STATE.PN_LOC := POLY.all.all.T( PREMIER );
    for K in PREMIER + 1 .. DERNIER loop
      Q := POLY.all.all.T( K );									--| UNE COPIE : LE TRACE ALLOUE, LE POLYGONE PEUT BOUGER
      STD_LINE( Q );
    end loop;
    PORT.PN_STATE.PN_LOC := DEPART;
    return;
  end if;
  if PORT.PN_VIS < 0 then return; end if;
  CHOISIR( VERB, MO, MODE );
  C := CADRE_DE_TRACE( CADRE_DU_POLYGONE( POLY ) );
  if EMPTY_RECT( C ) then return; end if;
  FORME := NEW_RGN;
  REGION_DU_POLYGONE( POLY, FORME, C.TOP_LEFT.V, C.BOT_RIGHT.V );						--| SEULES LES LIGNES VISIBLES
  TRACER_RGN( FORME, MO, MODE );
  DISPOSE_RGN( FORME );
end	STD_POLY;
	--------------------------------------------------------------------------------------------------------------


					-------
procedure STD_RGN ( VERB :GRAF_VERB; RGN :RGN_HDL ) is							--| LOT 6C : RECRITE
  THE_PORT		: GRAF_PORT		:= GET_PORT;
  PORT			: GRAF_REC		renames THE_PORT.all.all.O;
  MO			: PATTERN;
  MODE			  : TRANSFER_MODE;
  F			  : RGN_HDL;
begin
  if EMPTY_RGN( RGN ) then  return; end if;
  if COLLECTEURS."/="( PORT.RGN_SAVE, null ) and VERB = VFRAME then AJOUTE_REGION( RGN ); end if;			--| LA REGION VA A LA REGION EN CONSTRUCTION
  if PORT.PN_VIS < 0 then return; end if;								--| LA PLUME N'EST PAS VISIBLE, TERMINER	
  CHOISIR( VERB, MO, MODE );
  if VERB /= VFRAME then TRACER_RGN( RGN, MO, MODE ); return; end if;
  if PLUME_NULLE then return; end if;
  F := NEW_RGN; COPY_RGN( RGN, F );									--| LE CADRE : LA REGION MOINS LA REGION
  INSET_RGN( F, PORT.PN_STATE.PN_SIZE );								--| RENTREE DE LA PLUME
  DIFF_RGN( RGN, F, F );
  TRACER_RGN( F, MO, MODE );
  DISPOSE_RGN( F );
end	STD_RGN;
	--------------------------------------------------------------------------------------------------------------


					--------
procedure TRANSFERER ( SRC_BITS :BIT_MAP; AVEC_MASQUE :BOOLEAN; MSK_BITS, DST_BITS :BIT_MAP;
                       SRC_RECT, MSK_RECT, DST_RECT :RECT; MODE :TRANSFER_MODE; MASK_RGN :RGN_HDL ) is
												--| LOT 6E : LE MOTEUR DE COPY_BITS ET DE COPY_MASK (INSIDE
												--| MACINTOSH). LE RESULTAT EST DECOUPE PAR LE CADRE DU PLAN
												--| DESTINATION ET PAR MASK_RGN (EN COORDONNEES DE LA
												--| DESTINATION) ; SI LA DESTINATION EST LE PLAN DU PORT COURANT,
												--| COMME TOUT TRACE (PORT_RECT, VISIBILITE, DECOUPE). LE PIXEL
												--| (H, V) DE LA DESTINATION PREND LE PIXEL SOURCE
												--| (S.L + (H - D.L) * LARGEUR S / LARGEUR D, DE MEME EN V),
												--| DIVISIONS ENTIERES : MISE A L'ECHELLE. SI CE PIXEL SOURCE
												--| (OU SON PIXEL DU MASQUE) EST HORS DE SON PLAN, OU SI LE
												--| MASQUE Y VAUT 0, LE PIXEL DESTINATION NE CHANGE PAS. LA
												--| SOURCE ET LE MASQUE SONT D'ABORD COPIES : UN RECOUVREMENT DE
												--| LA SOURCE ET DE LA DESTINATION EST SANS EFFET
  type ACCES_PLAN		  is access BITS_PLANE;
  procedure LIBERER		  is new UNCHECKED_DEALLOCATION( BITS_PLANE, ACCES_PLAN );
  PORT			  : GRAF_REC		  renames GET_PORT.all.all.O;
  DU_PORT			  : constant BOOLEAN	  := DST_BITS = PORT.PORT_BITS;
  A_L_ECRAN		  : constant BOOLEAN	  := DST_BITS.BASE_ADDR = NULL_ADDRESS or SRC_BITS.BASE_ADDR = NULL_ADDRESS
                                                                 or ( AVEC_MASQUE and then MSK_BITS.BASE_ADDR = NULL_ADDRESS );
  SW			  : constant LONG_LONG	  := LONG_LONG( SRC_RECT.BOT_RIGHT.H ) - LONG_LONG( SRC_RECT.TOP_LEFT.H );
  SH			  : constant LONG_LONG	  := LONG_LONG( SRC_RECT.BOT_RIGHT.V ) - LONG_LONG( SRC_RECT.TOP_LEFT.V );
  DW			  : constant LONG_LONG	  := LONG_LONG( DST_RECT.BOT_RIGHT.H ) - LONG_LONG( DST_RECT.TOP_LEFT.H );
  DH			  : constant LONG_LONG	  := LONG_LONG( DST_RECT.BOT_RIGHT.V ) - LONG_LONG( DST_RECT.TOP_LEFT.V );
  C, SB, MB		  : RECT;									--| DESTINATION UTILE, SOURCE UTILE, MASQUE UTILE
  X			  : RGN_HDL		  := null;					--| LA DESTINATION UTILE, SI ELLE N'EST PAS UN RECTANGLE
  SOURCE, MASQUE		  : ACCES_PLAN		  := null;

  function  COLONNE ( H :SHORT ) return SHORT is								--| LA COLONNE SOURCE DE LA COLONNE H DE LA DESTINATION
  begin
    return SHORT( LONG_LONG( SRC_RECT.TOP_LEFT.H ) + ( LONG_LONG( H ) - LONG_LONG( DST_RECT.TOP_LEFT.H ) ) * SW / DW );
  end COLONNE;

  function  RANGEE ( V :SHORT ) return SHORT is								--| LA LIGNE SOURCE DE LA LIGNE V DE LA DESTINATION
  begin
    return SHORT( LONG_LONG( SRC_RECT.TOP_LEFT.V ) + ( LONG_LONG( V ) - LONG_LONG( DST_RECT.TOP_LEFT.V ) ) * SH / DH );
  end RANGEE;

  function  SAISIR ( B :BIT_MAP; R :RECT ) return ACCES_PLAN is						--| UNE COPIE DU RECTANGLE R (DANS LE CADRE) DU PLAN B : L'ECRAN
    P			  : constant ACCES_PLAN	  := new BITS_PLANE( R.TOP_LEFT.V .. R.BOT_RIGHT.V - 1,	--| EN UNE LECTURE DU PILOTE, UN PLAN EN MEMOIRE DIRECTEMENT
                                                                                 R.TOP_LEFT.H .. R.BOT_RIGHT.H - 1 );
  begin
    if B.BASE_ADDR = NULL_ADDRESS then
      VIDEO_DRVR.READ_LINES( ( P.all'ADDRESS, 0, R ), R.TOP_LEFT - B.BOUNDS.TOP_LEFT, R.TOP_LEFT,
                             R.BOT_RIGHT.V - R.TOP_LEFT.V, R.BOT_RIGHT.H - R.TOP_LEFT.H );
      return P;
    end if;
    declare
      type PLAN		  is new BITS_PLANE( B.BOUNDS.TOP_LEFT.V .. B.BOUNDS.BOT_RIGHT.V - 1,
                                                   B.BOUNDS.TOP_LEFT.H .. B.BOUNDS.BOT_RIGHT.H - 1 );
      BITS		  : PLAN;			  for BITS use at B.BASE_ADDR;
    begin
      for V in R.TOP_LEFT.V .. R.BOT_RIGHT.V - 1 loop
        for H in R.TOP_LEFT.H .. R.BOT_RIGHT.H - 1 loop P( V, H ) := BITS( V, H ); end loop;
      end loop;
    end;
    return P;
  end SAISIR;

  procedure LIGNE ( V, A, B :SHORT ) is									--| LES PIXELS A .. B - 1 DE LA LIGNE V DE LA DESTINATION
    N			  : constant SHORT		  := B - A;
    VAL, OK		  : BITS_PLANE( 0 .. 0, 0 .. N - 1 );						--| LES VALEURS SOURCE, ET LES PIXELS A CHANGER
    SV			  : constant SHORT		  := RANGEE( V );
    MV			  : constant SHORT		  := SV - SRC_RECT.TOP_LEFT.V + MSK_RECT.TOP_LEFT.V;
    HG			  : constant POINT		  := DST_BITS.BOUNDS.TOP_LEFT;
    SC, MH		  : SHORT;
    TOUS			  : BOOLEAN		  := TRUE;
    UN			  : BOOLEAN		  := FALSE;
  begin
    if SV < SB.TOP_LEFT.V or SV >= SB.BOT_RIGHT.V then return; end if;
    for K in 0 .. N - 1 loop
      SC := COLONNE( A + K );
      OK( 0, K ) := SC >= SB.TOP_LEFT.H and SC < SB.BOT_RIGHT.H;
      if OK( 0, K ) and AVEC_MASQUE then
        MH := SC - SRC_RECT.TOP_LEFT.H + MSK_RECT.TOP_LEFT.H;
        OK( 0, K ) := PT_IN_RECT( ( V => MV, H => MH ), MB ) and then MASQUE( MV, MH );
      end if;
      if OK( 0, K ) then VAL( 0, K ) := SOURCE( SV, SC ); UN := TRUE; else VAL( 0, K ) := FALSE; TOUS := FALSE; end if;
    end loop;
    if not UN then return; end if;
    if DST_BITS.BASE_ADDR = NULL_ADDRESS then								--| L'ECRAN : UNE ECRITURE DU PILOTE, MASQUEE S'IL LE FAUT
      if TOUS then
        VIDEO_DRVR.WRITE_LINES( ( VAL'ADDRESS, 0, ( ( V => 0, H => 0 ), ( V => 1, H => N ) ) ), ( V => 0, H => 0 ),
                                ( V => V - HG.V, H => A - HG.H ), 1, N, MODE );
      else
        VIDEO_DRVR.WRITE_MASKED_LINES( ( VAL'ADDRESS, 0, ( ( V => 0, H => 0 ), ( V => 1, H => N ) ) ), ( V => 0, H => 0 ),
                                       ( V => V - HG.V, H => A - HG.H ), 1, N, MODE,
                                       ( OK'ADDRESS, 0, ( ( V => 0, H => 0 ), ( V => 1, H => N ) ) ) );
      end if;
      return;
    end if;
    declare											--| UN PLAN EN MEMOIRE : DIRECTEMENT
      type PLAN		  is new BITS_PLANE( DST_BITS.BOUNDS.TOP_LEFT.V .. DST_BITS.BOUNDS.BOT_RIGHT.V - 1,
                                                   DST_BITS.BOUNDS.TOP_LEFT.H .. DST_BITS.BOUNDS.BOT_RIGHT.H - 1 );
      BITS		  : PLAN;			  for BITS use at DST_BITS.BASE_ADDR;
    begin
      for K in 0 .. N - 1 loop
        if OK( 0, K ) then BITS( V, A + K ) := APPLIQUE( BITS( V, A + K ), VAL( 0, K ), MODE ); end if;
      end loop;
    end;
  end LIGNE;

begin
  if EMPTY_RECT( SRC_RECT ) or EMPTY_RECT( DST_RECT ) then return; end if;
  C := N_RECT_INTERSECT( ( DST_RECT, DST_BITS.BOUNDS ) );
  if DU_PORT then C := CADRE_DE_TRACE( C ); end if;
  if RGNS."/="( MASK_RGN, null ) then C := N_RECT_INTERSECT( ( C, MASK_RGN.all.all.E ) ); end if;
  if EMPTY_RECT( C ) then return; end if;
  if ( DU_PORT and then not ( RECTANGULAIRE( PORT.VIS_RGN ) and RECTANGULAIRE( PORT.CLIP_RGN ) ) )
     or else not RECTANGULAIRE( MASK_RGN ) then								--| UNE DESTINATION UTILE QUI N'EST PAS UN RECTANGLE
    X := NEW_RGN; RECT_RGN( X, C );
    if DU_PORT then RESTREINDRE( X ); end if;
    if not RECTANGULAIRE( MASK_RGN ) then SECT_RGN( X, MASK_RGN, X ); end if;
    if EMPTY_RGN( X ) then DISPOSE_RGN( X ); return; end if;
    C := X.all.all.E;
    if RECTANGULAIRE( X ) then DISPOSE_RGN( X ); X := null; end if;						--| UN RECTANGLE APRES TOUT : C SUFFIT
  end if;
  SB := ( ( V => RANGEE( C.TOP_LEFT.V ), H => COLONNE( C.TOP_LEFT.H ) ),					--| LA SOURCE UTILE (LE REPORT EST CROISSANT)
          ( V => RANGEE( C.BOT_RIGHT.V - 1 ) + 1, H => COLONNE( C.BOT_RIGHT.H - 1 ) + 1 ) );
  SB := N_RECT_INTERSECT( ( SB, SRC_BITS.BOUNDS, SRC_RECT ) );
  if AVEC_MASQUE then										--| LE MASQUE UTILE (MEME TAILLE QUE LA SOURCE)
    MB := SB; OFFSET_RECT( MB, MSK_RECT.TOP_LEFT - SRC_RECT.TOP_LEFT );
    MB := N_RECT_INTERSECT( ( MB, MSK_BITS.BOUNDS, MSK_RECT ) );
  end if;
  if EMPTY_RECT( SB ) or ( AVEC_MASQUE and then EMPTY_RECT( MB ) ) then
    if RGNS."/="( X, null ) then DISPOSE_RGN( X ); end if;
    return;
  end if;
  if A_L_ECRAN then HIDE_CURSOR; end if;
  SOURCE := SAISIR( SRC_BITS, SB );
  if AVEC_MASQUE then MASQUE := SAISIR( MSK_BITS, MB ); end if;
  if RGNS."="( X, null ) then
    for V in C.TOP_LEFT.V .. C.BOT_RIGHT.V - 1 loop LIGNE( V, C.TOP_LEFT.H, C.BOT_RIGHT.H ); end loop;
  else
    declare											--| PAR BANDES DE LA REGION, COMME REMPLIR_RGN
      UN			  : constant SHORT		  := POSITIVE_SHORT'FIRST;
      TA			  : constant NATURAL	  := X.all.all.T'LENGTH;
      CQ, CT		  : SEGMENTS		  := RGNS.NEW_HANDLE( TA );
      LA			  : SHORT			  := UN;
      V, VN, IC, A, B	  : SHORT;
    begin
      CQ.all.all.T( UN ) := END_MARK;
      V := X.all.all.T( LA );
      while V /= END_MARK loop
        LA := LA + 1;
        XOR_ACCU( X, CQ, CT, LA, UN, UN );
        VN := X.all.all.T( LA );
        if VN /= END_MARK then
          IC := UN;
          while CQ.all.all.T( IC ) /= END_MARK loop
            A := CQ.all.all.T( IC ); B := CQ.all.all.T( IC + 1 ); IC := IC + 2;
            for VV in V .. VN - 1 loop LIGNE( VV, A, B ); end loop;
          end loop;
        end if;
        V := VN;
      end loop;
      RGNS.DISPOS_HANDLE( CQ ); RGNS.DISPOS_HANDLE( CT );
    end;
    DISPOSE_RGN( X );
  end if;
  if A_L_ECRAN then SHOW_CURSOR; end if;
  LIBERER( SOURCE );
  if MASQUE /= null then LIBERER( MASQUE ); end if;
end TRANSFERER;
--______________________________________________________________________________________________________________________

procedure STD_BITS ( SRC_BITS :BIT_MAP; DST_BITS :in out BIT_MAP; SRC_RECT, DST_RECT :RECT;			--| LOT 6E : RECRITE. LA MISE A L'ECHELLE ETAIT UN BOUCHON, UNE
                     MODE :TRANSFER_MODE; MASKRGN :RGN_HDL ) is						--| DECOUPE QUELCONQUE NE TRACAIT RIEN, ET UN PLAN EN MEMOIRE VERS
begin												--| UN PLAN EN MEMOIRE NON PLUS
  TRANSFERER( SRC_BITS, FALSE, SRC_BITS, DST_BITS, SRC_RECT, SRC_RECT, DST_RECT, MODE, MASKRGN );
end	STD_BITS;
--______________________________________________________________________________________________________________________

procedure DEFILER ( R :RECT; DH, DV :SHORT; MAJ :RGN_HDL ) is						--| LOT 6E : SCROLL_RECT (INSIDE MACINTOSH). VU : LA PARTIE DE R OU
  PORT			  : GRAF_REC		  renames GET_PORT.all.all.O;				--| L'ON TRACE (CADRE DU PLAN, PORT_RECT, VISIBILITE, DECOUPE).
  VU, MU, EF		  : RGN_HDL;								--| MU : LES PIXELS DE VU DONT LA SOURCE (A -DH, -DV) EST DANS VU ;
  X			  : RGN_HDL		  := MAJ;						--| ILS LA RECOIVENT. EF : LE RESTE DE VU, EFFACE AU MOTIF DU FOND
  D			  : RECT			  := R;						--| EN COPIE, ET RENDU DANS MAJ (SI ELLE N'EST PAS NULLE). LES
begin												--| BITS SORTIS DE R SONT PERDUS
  VU := NEW_RGN; RECT_RGN( VU, CADRE_DE_TRACE( R ) ); RESTREINDRE( VU );
  MU := NEW_RGN; COPY_RGN( VU, MU ); OFFSET_RGN( MU, ( V => DV, H => DH ) ); SECT_RGN( MU, VU, MU );
  EF := NEW_RGN; DIFF_RGN( VU, MU, EF );
  OFFSET_RECT( D, ( V => DV, H => DH ) );
  if not EMPTY_RGN( MU ) and ( DH /= 0 or DV /= 0 ) then
    TRANSFERER( PORT.PORT_BITS, FALSE, PORT.PORT_BITS, PORT.PORT_BITS, R, R, D, SRC_COPY, MU );
  end if;
  if not EMPTY_RGN( EF ) then TRACER_RGN( EF, PORT.BK_PAT, SRC_COPY ); end if;
  if RGNS."/="( X, null ) then COPY_RGN( EF, X ); end if;
  DISPOSE_RGN( VU ); DISPOSE_RGN( MU ); DISPOSE_RGN( EF );
end DEFILER;
	--------------------------------------------------------------------------------------------------------------


					-----------
	procedure				STD_COMMENT			( KIND, DATASIZE	:LONG;
									  DATAHANDLE	:HDL )
is
begin null;

end	STD_COMMENT;
	--------------------------------------------------------------------------------------------------------------


					-----------
	procedure				STD_GET_PIC			( ADATA		:PTR;
									  BYTECOUNT	:LONG )
is
begin null;

end	STD_GET_PIC;
	--------------------------------------------------------------------------------------------------------------


					-----------
	procedure				STD_PUT_PIC			( ADATA		:PTR;
									  BYTECOUNT	:LONG )
is
begin null;

end	STD_PUT_PIC;
	--------------------------------------------------------------------------------------------------------------


--======================================================================================================================
end	STD_PROCS;
