with text_io; use text_io;
separate( KALINDA.DRAW.IMPL )
--======================================================================================================================

		package body			STD_PROCS				is

--======================================================================================================================
   

--______________________________________________________________________________________________________________________

	procedure				STD_TEXT				( BYTE_COUNT :LONG;
									  TEXT_BUF :ADDRESS;
									  NUMER, DENOM :POINT ) is
  use FONTS;
  type CHAR_ARRAY		is array (1 .. BYTE_COUNT) of CHAR;
  THE_CHARS		: CHAR_ARRAY;			for THE_CHARS	 use at TEXT_BUF;
  THE_PORT		: GRAF_PORT	:= GET_PORT;
  PORT			: GRAF_REC	renames THE_PORT.all.all.O;
  FMOP			: FM_OUT_PTR	:= FM_SWAP_FONT ( (
         						FAMILY	=> PORT.TX_FONT,
               					SIZE	=> PORT.TX_SIZE,
               					FACE	=> PORT.TX_FACE,
               					NEED_BITS	=> TRUE,
               					DEVICE	=> 0,
         						NUMER	=> NUMER,
               					DENOM	=> DENOM
         						)
         		               		 );
  FR			: FONT_REC	renames FMOP.all.FNT_HDL.all.all;
      
begin
  for IC in 1 .. BYTE_COUNT loop
    declare
      C		: CHAR		:= THE_CHARS(IC);
      OFS		: SHORT		:= -1;
      STEP	: SHORT		:= -1;
      PS		: PEN_STATE	renames PORT.PN_STATE;
      CHAR_WID	: SHORT;
    begin
      if C >= FR.FIRST_CHAR and C <= FR.LAST_CHAR then							--| CARACTERE COUVERT PAR LA POLICE (UN CARACTERE HORS
        OFS  := SHORT( FR.OW_TABLE(C).OFFSET );								--| DES TABLES, COMME UNE FLECHE CHR(28), LEVAIT
        STEP := SHORT( FR.OW_TABLE(C).WIDTH );								--| CONSTRAINT_ERROR)
      end if;
      if (OFS = -1) and (STEP = -1) then								--| SYMBOLE MANQUANT : LE DERNIER DE LA POLICE
        C := FR.LAST_CHAR;
        OFS := SHORT( FR.OW_TABLE(C).OFFSET );
        STEP := SHORT( FR.OW_TABLE(C).WIDTH );
      end if;
            
      declare											--| LARGEUR DU GRAPHISME : JUSQU'AU SUIVANT QUI A UNE IMAGE,
        CS	:CHAR	:= C;									--| OU JUSQU'AU BOUT DE L'IMAGE POUR LE DERNIER (LA RECHERCHE
      begin											--| SORTAIT DE LA TABLE POUR LE SYMBOLE MANQUANT)
        loop
          if CS = FR.LAST_CHAR then
            CHAR_WID := SHORT( FR.BIT_IMAGE'LAST(2) ) - FR.LOC_TABLE( C );
            exit;
          end if;
          CS := CHAR'SUCC( CS );
          if FR.LOC_TABLE( CS ) /= -1 then
            CHAR_WID := SHORT( FR.LOC_TABLE( CS ) - FR.LOC_TABLE( C ) );
            exit;
          end if;
        end loop;
      end;
            
      declare
        LOC		: SHORT	:= FR.LOC_TABLE( C );
        HEI		: SHORT	:= FR.F_RECT_HEIGHT;
        TEST		: SHORT	:= FR.KERN_MAX;
        TEST2		: POINT	:= PS.PN_LOC;
        DST_TOP_LEFT	: POINT	:= PS.PN_LOC + (V => -FR.ASCENT, H =>FR.KERN_MAX + OFS );
        DST_BOT_RIGHT	: POINT	:= DST_TOP_LEFT + (V =>FR.F_RECT_HEIGHT, H =>CHAR_WID);
      begin
        COPY_BITS ( 
                     SRC_BITS	=> ( 
                     	BASE_ADDR	=> FR.BIT_IMAGE'ADDRESS,
                     	ROW_BYTES	=> (FR.BIT_IMAGE'LAST(2)+7) / 8,
                     	BOUNDS	=> ( ( 0, 0 ) ,
                     		( H =>FR.BIT_IMAGE'LAST(2), V =>FR.BIT_IMAGE'LAST(1) ) )
                     	),
                     DST_BITS	=> PORT.PORT_BITS,
                     SRC_RECT	=> ( (H=> LOC , V=> 0) , (H=> LOC+CHAR_WID , V=> HEI) ),
                     DST_RECT	=> ( DST_TOP_LEFT , DST_BOT_RIGHT ),
                     MODE	=> SRC_COPY,
                     MASK	=> null
                     );
      end;
      PS.PN_LOC.H := PS.PN_LOC.H + STEP; 
    end;
  end loop;

end	STD_TEXT;


--______________________________________________________________________________________________________________________

	function				STD_TX_MEAS			( BYTE_COUNT :LONG;
									  TEXT_BUF :ADDRESS;
									  NUMER, DENOM :POINT )
										return SHORT is
  use FONTS;
  type CHAR_ARRAY		is array (1 .. BYTE_COUNT) of CHAR;
  THE_CHARS		: CHAR_ARRAY;			for THE_CHARS use at TEXT_BUF;
  THE_PORT		: GRAF_PORT	:= GET_PORT;
  L			: SHORT		:= 0;
  
  FMOP		: FM_OUT_PTR	:= FM_SWAP_FONT ( (
         					FAMILY	=> THE_PORT.all.all.O.TX_FONT,
               				SIZE	=> THE_PORT.all.all.O.TX_SIZE,
               				FACE	=> THE_PORT.all.all.O.TX_FACE,
               				NEED_BITS	=> TRUE,
               				DEVICE	=> 0,
         					NUMER	=> NUMER,
               				DENOM	=> DENOM
         					)
				     );
  FR		: FONT_REC	renames FMOP.all.FNT_HDL.all.all;
begin
  for IC in 1..BYTE_COUNT loop
    declare
      C			: CHAR		:= THE_CHARS(IC);
      STEP		: SHORT		:= SHORT( FR.OW_TABLE(C).WIDTH );
    begin
      L := L + STEP;
    end;
  end loop;
  return L;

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

  procedure REMPLIR_RECT	  ( R :RECT; MO :PATTERN; MODE :TRANSFER_MODE ) is				--| LOT 6C : R, LOCAL, NON VIDE ET DANS LE CADRE DU PLAN
    HG			  : constant POINT		  := GET_PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT;
  begin
    HIDE_CURSOR;
    VIDEO_DRVR.WRITE_PAT_LINES( MO, R.TOP_LEFT - HG, NV => R.BOT_RIGHT.V - R.TOP_LEFT.V, NH => R.BOT_RIGHT.H - R.TOP_LEFT.H, MODE => MODE );
    SHOW_CURSOR;
  end REMPLIR_RECT;

  procedure REMPLIR_RGN	  ( S :RGN_HDL; MO :PATTERN; MODE :TRANSFER_MODE ) is				--| LOT 6C : S, LOCALE, NON VIDE ET DANS LE CADRE DU PLAN. CHAQUE
    UN			  : constant SHORT		  := POSITIVE_SHORT'FIRST;				--| BANDE ENTRE DEUX LIGNES DE LA REGION EST REMPLIE PAR SES
  begin												--| INTERVALLES (LE CUMUL DES LIGNES)
    if RECTANGULAIRE( S ) then REMPLIR_RECT( S.all.all.E, MO, MODE ); return; end if;
    declare
      TA			  : constant NATURAL	  := S.all.all.T'LENGTH;				--| UN CUMUL A MOINS DE TA VALEURS
      CQ, CT		  : SEGMENTS		  := RGNS.NEW_HANDLE( TA );
      HG			  : constant POINT		  := GET_PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT;
      LA			  : SHORT			  := UN;
      V, VN, IC, A, B	  : SHORT;
    begin
      CQ.all.all.T( UN ) := END_MARK;
      HIDE_CURSOR;
      V := S.all.all.T( LA );
      while V /= END_MARK loop
        LA := LA + 1;
        XOR_ACCU( S, CQ, CT, LA, UN, UN );								--| LE CONTENU DES LIGNES V .. VN - 1
        VN := S.all.all.T( LA );
        if VN /= END_MARK then
          IC := UN;
          while CQ.all.all.T( IC ) /= END_MARK loop
            A := CQ.all.all.T( IC ); B := CQ.all.all.T( IC + 1 ); IC := IC + 2;
            VIDEO_DRVR.WRITE_PAT_LINES( MO, ( V => V - HG.V, H => A - HG.H ), VN - V, B - A, MODE );
          end loop;
        end if;
        V := VN;
      end loop;
      SHOW_CURSOR;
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

	procedure			UNPROTECTED_FILL_RECT			( R :RECT; MO :PATTERN ) is	--| ECRITURE D'UN RECTANGLE A L'ECRAN SANS PROTECTION
begin												--| LOT 6C : R DOIT ETRE DANS LE CADRE DU PLAN ; LE MODE DE LA PLUME
  if not EMPTY_RECT( R ) then REMPLIR_RECT( R, MO, GET_PORT.all.all.O.PN_STATE.PN_MODE ); end if;
end	UNPROTECTED_FILL_RECT;


--|-------------------------------------------------------------------------------------------
--| LOT 6D : UNPROTECTED_FILL_CONVEX_POLYGON (DU PASCAL EN COMMENTAIRE) EST RETIREE : LES POLYGONES PASSENT PAR UNE REGION
	--------------------------------------------------------------------------------------------------------------


				--------------------
procedure UNPROTECTED_FILL_RGN ( R :RGN_HDL; MO :PATTERN ) is						--| ECRITURE D'UNE REGION A L'ECRAN SANS PROTECTION D'ADRESSAGE (REGION EN COORDONNEES LOCALES DU PORT)
begin												--| LOT 6C : PAR REMPLIR_RGN (LA TABLE DE TRAVAIL DE 512 VALEURS
  if not EMPTY_RGN( R ) then REMPLIR_RGN( R, MO, GET_PORT.all.all.O.PN_STATE.PN_MODE ); end if;			--| DEBORDAIT) ; LE MODE DE LA PLUME. DROITE_BRESENHAM EST RETIREE
end	UNPROTECTED_FILL_RGN;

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
	procedure				STD_BITS			( SRC_BITS	:BIT_MAP;
								  DST_BITS	:in out BIT_MAP;
								  SRC_RECT, DST_RECT:RECT;
								  MODE		:TRANSFER_MODE;
								  MASKRGN		:RGN_HDL )
is
  THE_PORT			: GRAF_PORT	:= GET_PORT;
  PORT				: GRAF_REC	renames THE_PORT.all.all.O;
  RGV				: RGN_HDL		renames PORT.VIS_RGN;
  RGD				: RGN_HDL		renames PORT.CLIP_RGN;
  SRCHEI, SRCWID, DSTHEI, DSTWID	: SHORT;
  LHSRC, LVSRC, LHDST, LVDST, DH, DV	: SHORT;
  TRSFHEI, TRSFWID			: SHORT;
  CHANGEECHELLE			: BOOLEAN;
  HEIRATIO, WIDRATIO		: FIXED;
  INTER_RECTS, INTER_RECTD, SRCSCALEDDST: RECT;
  HG_DST				: POINT;
  HG_SRC				: POINT;
  DVDH_SRC, DVDH_DST		: POINT;
         
  procedure SCALE_RECT_INTER_D ( R :RECT ) is
  begin null;
  end SCALE_RECT_INTER_D;
      
begin
      
  SRCHEI := SRC_RECT.BOT_RIGHT.V - SRC_RECT.TOP_LEFT.V;
  DSTHEI := DST_RECT.BOT_RIGHT.V - DST_RECT.TOP_LEFT.V;							--| HAUTEURS SOURCE ET DESTINATION	
  SRCWID := SRC_RECT.BOT_RIGHT.H - SRC_RECT.TOP_LEFT.H;
  DSTWID := DST_RECT.BOT_RIGHT.H - DST_RECT.TOP_LEFT.H;							--| LARGEURS SOURCE ET DESTINATION	
  CHANGEECHELLE := ( (SRCHEI /= DSTHEI) or (SRCWID /= DSTWID) );

					--|	CALCULER L'INTERSECTION DESTINATION	

  declare
    RECTDST_BITS		: RECT	:= DST_BITS.BOUNDS;
  begin
    HG_DST        := DST_BITS.BOUNDS.TOP_LEFT;
    INTER_RECTD   := N_RECT_INTERSECT (	( DST_RECT,							--| RECTANGLE DESTINATION
                  			  RECTDST_BITS,							--| CADRE IMAGE DESTINATION
                 			  RGV.all.all.E,							--| RECTANGLE DE VISIBILITE
                  			  RGD.all.all.E,							--| RECTANGLE DE DECOUPE
                  			  PORT.PORT_RECT )							--| RECTANGLE DU PORT
                  			);
  end;
  if RGNS."/=" ( MASKRGN , null ) then
    INTER_RECTD:= N_RECT_INTERSECT( (INTER_RECTD, MASKRGN.all.all.E) );
  end if;
  if EMPTY_RECT( INTER_RECTD ) then return; end if;							--| L'INTERSECTION EST VIDE, IL N'Y A RIEN A TRACER	

		--|	CALCULER LE RECTANGLE INTERSECTION DESTINATION REPORTE SUR LA SOURCE	

  SRCSCALEDDST := INTER_RECTD;									--| INITIALISER A INTER_RECTD LE RECTANGLE REPORTE SUR LA SOURCE (EVENTUELLEMENT MIS A L'ECHELLE)	
  if CHANGEECHELLE then SCALE_RECT_INTER_D( SRCSCALEDDST );							--| S'IL Y A EFFECTIVEMENT CHANGEMENT D'ECHELLE	
  else												--| IL N'Y A PAS DE FACTEUR D'ECHELLE ENTRE SOURCE ET DESTINATION	
    DV := SRC_RECT.TOP_LEFT.V - DST_RECT.TOP_LEFT.V;							--| DECALAGES DE REPORT SUR LA SOURCE
    DH := SRC_RECT.TOP_LEFT.H - DST_RECT.TOP_LEFT.H;	
    OFFSET_RECT( SRCSCALEDDST, (V =>DV, H =>DH) );
  end if;

--|	CALCULER L'INTERSECTION SOURCE

  declare
    RECTSRC_BITS		: RECT	:= SRC_BITS.BOUNDS;
  begin
    HG_SRC := SRC_BITS.BOUNDS.TOP_LEFT;
    INTER_RECTS := N_RECT_INTERSECT( (SRC_RECT, RECTSRC_BITS, SRCSCALEDDST) );					--| CALCULER L'INTERSECTION RECTANGULAIRE	
  end;
  if EMPTY_RECT( INTER_RECTS ) then return; end if;							--| L'INTERSECTION EST VIDE, IL N'Y A RIEN A TRACER	
      
  if CHANGEECHELLE then goto SCALING; end if;

  DVDH_SRC := INTER_RECTS.TOP_LEFT - HG_SRC;
  DVDH_DST := INTER_RECTD.TOP_LEFT - HG_DST;
      
  LHSRC := INTER_RECTS.BOT_RIGHT.H - INTER_RECTS.TOP_LEFT.H;
  LVSRC := INTER_RECTS.BOT_RIGHT.V - INTER_RECTS.TOP_LEFT.V;
  LHDST := INTER_RECTD.BOT_RIGHT.H - INTER_RECTD.TOP_LEFT.H;
  LVDST := INTER_RECTD.BOT_RIGHT.V - INTER_RECTD.TOP_LEFT.V;
      
  TRSFHEI := LVSRC; 
  if LVDST < TRSFHEI then TRSFHEI := LVDST; end if;
  TRSFWID := LHSRC; 
  if LHDST < TRSFWID then TRSFWID := LHDST; end if;
  if (TRSFHEI <= 0) or (TRSFWID <= 0) then  return; end if;
      
  if DST_BITS.BASE_ADDR = NULL_ADDRESS then								--| DESTINATION ECRAN
    if SRC_BITS.BASE_ADDR = NULL_ADDRESS then								--| SOURCE ECRAN
      HIDE_CURSOR;
      VIDEO_DRVR.TRANSFER_LINES( DVDH_SRC, DVDH_DST, TRSFHEI, TRSFWID, MODE );
      SHOW_CURSOR;
    else												--| SOURCE MEMOIRE
            
      declare											--| IL Y A UNE REGION COMPLEXE DE DECOUPE OU DE VISIBILITE	
        INTERRGN		: RGN_HDL		:= NEW_RGN;
      begin
        RECT_RGN( INTERRGN, INTER_RECTD );
        if ( (RGV.all.all.T'LENGTH /= 0) or (RGD.all.all.T'LENGTH /= 0) ) then
          if RGV.all.all.T'LENGTH /= 0 then SECT_RGN( INTERRGN, RGV, INTERRGN ); end if;
          if RGD.all.all.T'LENGTH /= 0 then SECT_RGN( INTERRGN, RGD, INTERRGN ); end if;
        end if;
                  
        if not EMPTY_RGN( INTERRGN ) then
          if INTERRGN.all.all.T'LENGTH = 0 then								--| L'INTERSECTION EST RECTANGULAIRE	
                     
            HIDE_CURSOR;
            VIDEO_DRVR.WRITE_LINES( SRC_BITS, DVDH_SRC, DVDH_DST, TRSFHEI, TRSFWID, MODE );
            SHOW_CURSOR;
                     
          else											--| IL Y A UNE REGION COMPLEXE DE DECOUPE OU DE VISIBILITE	
            null;
                        -- TRANSFERT_RGN_MASQUE_NON_PROTEGE ( INTERRGN, TOOL_UTILS.PAT_WHITE, SRC_BITS, SRC_BITS, SRC_RECT, DST_RECT );
          end if;
        end if;
        DISPOSE_RGN( INTERRGN );
      end;
               
    end if;
  else												--| DESTINATION MEMOIRE	
    if SRC_BITS.BASE_ADDR = NULL_ADDRESS then								--| SOURCE ECRAN	
      HIDE_CURSOR;
      VIDEO_DRVR.READ_LINES( DST_BITS, DVDH_SRC, DVDH_DST, TRSFHEI, TRSFWID );
      SHOW_CURSOR;
    else												--| SOURCE MEMOIRE	
      for I in 1..TRSFHEI loop
               --        COPIERDESUS( ASRC, ADST, TRSFWID );
        DVDH_SRC.V := DVDH_SRC.V + 1; DVDH_DST.V:= DVDH_DST.V + 1;	
      end loop;
    end if;
  end if;
  return;
      
<<SCALING>>
  HEIRATIO := FIXED( SRCHEI ) / FIXED( DSTHEI );
  WIDRATIO := FIXED( SRCHEI ) / FIXED( DSTHEI );

end	STD_BITS;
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
