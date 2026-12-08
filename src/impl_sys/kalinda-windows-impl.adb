--	Vincent MORIN		Universite de Bretagne Occidentale		2018-2025	Licence CC BY-SA 4.0
--	1	2	3	4	5	6	7	8	9	10	11	12


with UNCHECKED_CONVERSION, CALENDAR;
with KALINDA, GLOBALES;

separate( KALINDA.WINDOWS )
--======================================================================================================================

		package body			IMPL

--======================================================================================================================
is

  use SYSTEM, TYPES, MEMORY, NOYAU, DRAW, EVENTS, TOOL_UTILS;

--  WIN_DEACTIVE		: WINDOWS.WINDOW	:= NO_WINDOW;						--| LA FENETRE A DESACTIVER	
--  WIN_ACTIVATE		: WINDOWS.WINDOW	:= NO_WINDOW;						--| LA FENETRE A ACTIVER

--  procedure SET_CONTROL_LIST_OF	( THE_WINDOW :WINDOW; DATA :MEMORY.HDL );				--| POUR CONTROLS
--  function  CONTROL_LIST_OF		( THE_WINDOW :WINDOW )			return MEMORY.HDL;		--| POUR CONTROLS

--   procedure SET_W_KIND		( THE_WINDOW :WINDOW; KIND :SBYTE );					--| POUR DIALOGS
--   function  GET_W_KIND		( THE_WINDOW :WINDOW )			return SBYTE;		--| POUR DIALOGS
--   function  VISIBLE			( THE_WINDOW :WINDOW )			return BOOLEAN;	--| POUR DIALOGS
--   function  GET_W_STRUC_RGN		( THE_WINDOW :WINDOW )			return RGN_HDL;	--| POUR DIALOGS


-- INITIALIZATION AND ALLOCATION

  function  GET_W_MGR_PORT								return GRAF_PORT;	--| (0)
  function  NEW_WINDOW	( BOUNDS_RECT :RECT; TITLE :STRING; VISIBLE :BOOLEAN:= TRUE;			--| (1)
 			  PROC_ID :SHORT:= 0; BEHIND :WINDOW:= NO_WINDOW;
 			  GO_AWAY_FLAG :BOOLEAN:= TRUE; REF_CON :MEMORY.HDL:= null )	return WINDOW;
  function  GET_NEW_WINDOW	( WINDOW_ID :SHORT; BEHIND :WINDOW )				return WINDOW;	--| (2)
  procedure CLOSE_WINDOW	( THE_WINDOW :in out WINDOW );						--| (3)
  procedure DISPOSE_WINDOW	( THE_WINDOW :in out WINDOW );						--| (4)

-- WINDOW_DISPLAY

  procedure SET_W_TITLE	( THE_WINDOW :WINDOW; TITLE :STRING );						--| (5)
  procedure GET_W_TITLE	( THE_WINDOW :WINDOW; TITLE :out STRING );					--| (6)
  procedure SELECT_WINDOW	( THE_WINDOW :WINDOW );							--| (7)
  procedure HIDE_WINDOW	( THE_WINDOW :WINDOW );							--| (8)
  procedure SHOW_WINDOW	( THE_WINDOW :WINDOW );							--| (9)
  procedure SHOW_HIDE	( THE_WINDOW :WINDOW; SHOW_FLAG :BOOLEAN );					--| (10)
  procedure HILITE_WINDOW	( THE_WINDOW :WINDOW; F_HILITE :BOOLEAN );					--| (11)
  procedure BRING_TO_FRONT	( THE_WINDOW :WINDOW );							--| (12)
  procedure SEND_BEHIND	( THE_WINDOW, BEHIND_WINDOW :WINDOW );						--| (13)
  function  FRONT_WINDOW								return WINDOW;	--| (14)
  procedure DRAW_GROW_ICON	( THE_WINDOW :WINDOW );							--| (15)

-- MOUSE LOCATION

  procedure FIND_WINDOW	( THE_PT :POINT; WHICH_WINDOW :out WINDOW; PART :out WIN_ZONE );			--| (16)
  function  TRACK_GO_AWAY	( THE_WINDOW :WINDOW; THE_PT :POINT )				return BOOLEAN;	--| (17)

-- WINDOW MOVEMENT AND SIZING

  procedure MOVE_WINDOW	( THE_WINDOW :WINDOW; PT_GLOBAL :POINT; FRONT :BOOLEAN );				--| (18)
  procedure DRAG_WINDOW	( THE_WINDOW :WINDOW; START_PT :POINT; BOUNDS_RECT :RECT );				--| (19)
  function  GROW_WINDOW	( THE_WINDOW :WINDOW; START_PT :POINT; SIZE_RECT :RECT )		return POINT;	--| (20)
  procedure SIZE_WINDOW	( THE_WINDOW :WINDOW; WIDTH_HEIGHT :POINT; F_UPDATE :BOOLEAN );			--| (21)

-- UPDATE REGION MAINTENANCE

  procedure INVAL_RECT	( BAD_RECT :RECT );								--| (22)
  procedure INVAL_RGN	( BAD_RGN :RGN_HDL );							--| (23)
  procedure VALID_RECT	( GOOD_RECT :RECT );							--| (24)
  procedure VALID_RGN	( GOOD_RGN :RGN_HDL );							--| (25)
  procedure BEGIN_UPDATE	( THE_WINDOW :WINDOW );							--| (26)
  procedure END_UPDATE	( THE_WINDOW :WINDOW );							--| (27)

-- MISCELLANEOUS ROUTINES

  procedure SET_W_REF_CON	( THE_WINDOW :WINDOW; DATA :MEMORY.HDL );					--| (28)
  function  GET_W_REF_CON	( THE_WINDOW :WINDOW )					return MEMORY.HDL;	--| (29)
  procedure SET_WINDOW_PIC	( THE_WINDOW :WINDOW; PIC : PIC_HDL );						--| (30)
  function  GET_WINDOW_PIC	( THE_WINDOW :WINDOW )					return PIC_HDL;	--| (31)
  function  PIN_RECT	( R :RECT; PT :POINT )					return POINT;	--| (32)
  function  DRAG_GRAY_RGN	( THE_RGN :RGN_HDL; START_PT :POINT; LIMIT_RECT, SLOP_RECT :RECT;			--| (33)
 		  AXIS :CONSTRAINT; ACTION_PROC :ADDRESS )				return POINT;

-- LOW LEVEL ROUTINES

  procedure CHECK_UPDATE	( THE_EVENT :out EVENT_RECORD );						--| (34)
  procedure CLIP_ABOVE	( THE_WINDOW :WINDOW );							--| (35)
  procedure SAVE_OLD	( THE_WINDOW :WINDOW );							--| (36)
  procedure DRAW_NEW	( THE_WINDOW :WINDOW; UPDATE :BOOLEAN );					--| (37)
  procedure PAINT_ONE	( THE_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL );					--| (38)
  procedure PAINT_BEHIND	( START_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL );					--| (39)
  procedure CALC_VIS	( THE_WINDOW :WINDOW );							--| (40)
  procedure CALC_VIS_BEHIND	( START_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL );					--| (41)


  procedure INTERACTIVE_TSK_WINS_IN_FRONT;								--| (42)
  procedure DISPOSE_TASK_WINDOWS;									--| (43) LOT 6N : INTERNE, POUR LE
												--| SEGMENT_LOADER (HORS DE kalinda.ads)


  WINDOWS_TOC :constant DISPATCH.TOC ( 0..43 ) := (							--| TABLE DE SAUT
		-- 0  A  7
		GET_W_MGR_PORT'ADDRESS,	NEW_WINDOW'ADDRESS,
		GET_NEW_WINDOW'ADDRESS,	CLOSE_WINDOW'ADDRESS,
		DISPOSE_WINDOW'ADDRESS,	SET_W_TITLE'ADDRESS,
		GET_W_TITLE'ADDRESS,	SELECT_WINDOW'ADDRESS,
		-- 8  A  15	
		HIDE_WINDOW'ADDRESS,	SHOW_WINDOW'ADDRESS,
		SHOW_HIDE'ADDRESS,		HILITE_WINDOW'ADDRESS,
		BRING_TO_FRONT'ADDRESS,	SEND_BEHIND'ADDRESS,
		FRONT_WINDOW'ADDRESS,	DRAW_GROW_ICON'ADDRESS,
		-- 16  A  23
		FIND_WINDOW'ADDRESS,	TRACK_GO_AWAY'ADDRESS,
		MOVE_WINDOW'ADDRESS,	DRAG_WINDOW'ADDRESS,
		GROW_WINDOW'ADDRESS,	SIZE_WINDOW'ADDRESS,
		INVAL_RECT'ADDRESS,		INVAL_RGN'ADDRESS,
		-- 24  A  31
		VALID_RECT'ADDRESS,		VALID_RGN'ADDRESS,
		BEGIN_UPDATE'ADDRESS,	END_UPDATE'ADDRESS,
		SET_W_REF_CON'ADDRESS,	GET_W_REF_CON'ADDRESS,
		SET_WINDOW_PIC'ADDRESS,	GET_WINDOW_PIC'ADDRESS,
		-- 32  A  39
		PIN_RECT'ADDRESS,		DRAG_GRAY_RGN'ADDRESS,
		CHECK_UPDATE'ADDRESS,	CLIP_ABOVE'ADDRESS,
		SAVE_OLD'ADDRESS,		DRAW_NEW'ADDRESS,
		PAINT_ONE'ADDRESS,		PAINT_BEHIND'ADDRESS,
  -- 40 A 43
  CALC_VIS'ADDRESS, CALC_VIS_BEHIND'ADDRESS,
  INTERACTIVE_TSK_WINS_IN_FRONT'ADDRESS, DISPOSE_TASK_WINDOWS'ADDRESS
  );

  PGFENETRES		: GRAF_PORT	:= null;					--| PORT GRAPHIQUE DE TRACE DES FENETRES
  WIN_LIST		: WINS.HDL	:= null;
  ADESK_REDRAW_PROC		: SYSTEM.ADDRESS	:= NULL_ADDRESS;
  STANDARD_WDEF_HDL		: WDEFS.HDL	:= WDEFS.NEW_HANDLE ( 0 );

  procedure DESK_REDRAW_HOOK;	pragma INTERFACE ( ADA, DESK_REDRAW_HOOK );				--| DECLARER COMME INTERFACEE (DONC PAS DE CORPS ICI)
  for DESK_REDRAW_HOOK use at	ADESK_REDRAW_PROC;						--| SON ADRESSE EST DANS LA VARIABLE AU DESSUS
 
  UPDATE_SAVE_PORT		: GRAF_PORT;
  OLDSTRUCTURE, OLDCONTENT	: RGN_HDL	:= NEW_RGN;
  VIS_RGN_SAVE		: RGN_HDL	:= null;
  PAINT_WHITE, SAVE_UPDATE	: BOOLEAN	:= TRUE;

  use DRAW;
  GO_AWAY_STAR_DATA		: BITS_PLANE (0..8, 0..8)	:= (				--| IMAGE DE L'ETOILE DE FERMETURE
		(N,O,O,O,N,O,O,O,N),
		(O,N,O,O,N,O,O,N,O),
		(O,O,N,O,N,O,N,O,O),
		(O,O,O,O,O,O,O,O,O),
		(N,N,N,O,O,O,N,N,N),
		(O,O,O,O,O,O,O,O,O),
		(O,O,N,O,N,O,N,O,O),
		(O,N,O,O,N,O,O,N,O),
		(N,O,O,O,N,O,O,O,N)		);

  DESK_CONTENT, DESK_UPDATE	: RGN_HDL	:= NEW_RGN;					--| RGN_HDL CONTENU ET MISE A JOUR DU FOND DE BUREAU

--  function TO_TSK is new UNCHECKED_CONVERSION( NATURAL, TSK );
--  function TO_NAT is new UNCHECKED_CONVERSION( TSK, NATURAL );

--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CALL_CALC
procedure CALL_CALC ( FE :WINDOW ) is
  OFS	: OFFSETS	renames FE.all.all.O.DEF_PROC.all.all.E;				--| ACCES AUX DECALAGES
  procedure CALC_PROC ( FE :WINDOW );							--| MODELE DE LA PROCEDURE DE CALCUL
 	pragma INTERFACE ( ADA, CALC_PROC );						--| DECLARER COMME INTERFACEE
  for CALC_PROC use at OFFSET_ADDRESS ( OFS'ADDRESS, OFS( OP_CALC ) );			--| CALCULER L'ADRESSE DE LA PROCEDURE
			 
begin CALC_PROC ( FE ); end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CALL_DRAW
procedure CALL_DRAW ( FE :WINDOW; ZF :WIN_ZONE := WHOLE ) is
  OFS	: OFFSETS	renames FE.all.all.O.DEF_PROC.all.all.E;				--| ACCES AUX DECALAGES
  procedure DRAW_PROC ( FE :WINDOW; ZF :WIN_ZONE );						--| MODELE DE LA PROCEDURE DE CALCUL
 	pragma INTERFACE ( ADA, DRAW_PROC );						--| DECLARER COMME INTERFACEE
  for DRAW_PROC use at OFFSET_ADDRESS ( OFS'ADDRESS, OFS( OP_DRAW ) );			--| CALCULER L'ADRESSE DE LA PROCEDURE
			 
begin DRAW_PROC ( FE, ZF ); end;
--|-------------------------------------------------------------------------------------------------
--|	FUNCTION CALL_HIT
function CALL_HIT ( FE :WINDOW; PT :POINT ) return WIN_ZONE is
  OFS	: OFFSETS	renames FE.all.all.O.DEF_PROC.all.all.E;				--| ACCES AUX DECALAGES
  function HIT_PROC ( FE :WINDOW; PT :POINT ) return WIN_ZONE;					--| MODELE DE LA FONCTION DE CALCUL
 	pragma INTERFACE ( ADA, HIT_PROC );						--| DECLARER COMME INTERFACEE
  for HIT_PROC use at OFFSET_ADDRESS ( OFS'ADDRESS, OFS( OP_HIT ) );				--| CALCULER L'ADRESSE DE LA PROCEDURE
			 
begin 
  return HIT_PROC ( FE, PT ); end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CALL_GROW
procedure CALL_GROW ( FE :WINDOW ) is
  OFS	: OFFSETS	renames FE.all.all.O.DEF_PROC.all.all.E;				--| ACCES AUX DECALAGES
  procedure GROW_PROC ( FE :WINDOW );							--| MODELE DE LA PROCEDURE DE CALCUL
 	pragma INTERFACE ( ADA, GROW_PROC );						--| DECLARER COMME INTERFACEE
  for GROW_PROC use at OFFSET_ADDRESS ( OFS'ADDRESS, OFS( OP_GROW ) );			--| CALCULER L'ADRESSE DE LA PROCEDURE
			 
begin GROW_PROC ( FE ); end;
--|-------------------------------------------------------------------------------------------------





--|-------------------------------------------------------------------------------------------------
--| FUNCTION DIAMETRE
function DIAMETRE ( VAR_CODE :SHORT ) return SHORT is							--| LOT 6N : LE DIAMETRE DES COINS D'UNE
  type TABLE is array ( SHORT range 0 .. 7 ) of SHORT;							--| FENETRE A COINS RONDS (PROC_ID 16 A 23,
  D : constant TABLE := ( 16, 4, 6, 8, 10, 12, 20, 24 );							--| INSIDE MACINTOSH I-273, rDocProc)
begin
  return D( ( VAR_CODE - ROUND_CORNER ) mod 8 );
end DIAMETRE;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_INIT_PROC
procedure STD_INIT_PROC ( FE :WINDOW ) is begin
null;
end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_DRAW_PROC
procedure STD_DRAW_PROC ( FE :WINDOW; ZF :WIN_ZONE ) is
  SAVE_PORT	: GRAF_PORT	:= GET_PORT;						--| SAUVEGARDER LE PORT COURANT
  EP	: PEN_STATE	:= GET_PEN_STATE;
  WREC	: WINDOW_REC	renames FE.all.all.O;
  CUR_PORT	: GRAF_PORT	:= WREC.PORT;
  RPG	: RECT	:= FE.all.all.O.CONT_RGN.all.all.E;					--| CADRE DU PORT DE LA FENETRE
  VAR_CODE	: SHORT	:= SHORT(WREC.VAR_CODE);

  procedure STD_DRAW_GROW_ICON;	pragma INLINE(STD_DRAW_GROW_ICON);
  procedure STD_DRAW_GO_AWAY;		pragma INLINE(STD_DRAW_GO_AWAY);
  procedure STD_DRAW_DOC;		pragma INLINE(STD_DRAW_DOC);
  procedure STD_DRAW_CADRE;		pragma INLINE(STD_DRAW_CADRE);
  procedure STD_DRAW_RONDE;										--| LOT 6N

  --|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  --|	PROCEDURE STD_DRAW_GROW_ICON
  procedure STD_DRAW_GROW_ICON is
    HGG_CA	: POINT	:= RPG.BOT_RIGHT - (SCROLLER_WIDTH -1, SCROLLER_WIDTH -1);				--| COIN DE LA CASE, SUR LES TRAITS DES BARRES (UN POINT PLUS HAUT A GAUCHE, LE TRAIT DOUBLAIT CELUI DES BARRES)
    RG		: RECT	:= ( HGG_CA + (3,3), HGG_CA + (SCROLLER_WIDTH -3, SCROLLER_WIDTH -3) );		--| CALCULER LE PREMIER RECTANGLE DU SYMBOLE DE RETAILLE
  begin HIDE_CURSOR;
    if  (VAR_CODE  = DOCUMENT)  then									--| SI L'ON A UNE FENETRE DOCUMENT AVEC BARRES DE DEFILEMENT	
      MOVE_TO ( (V=> RPG.TOP_LEFT.V,    H=> HGG_CA.H) );							--| CALCULER, SE PLACER ET TRACER LA DIVISION DE DEFILEMENT COTE DROIT
      LINE_TO ( (V=> RPG.BOT_RIGHT.V-1, H=> HGG_CA.H) );	
      MOVE_TO ( (V=> HGG_CA.V,          H=> RPG.TOP_LEFT.H) );						--| CALCULER, SE PLACER ET TRACER LA DIVISION DE DEFILEMENT EN BAS
      LINE_TO ( (V=> HGG_CA.V,          H=> RPG.BOT_RIGHT.H-1) );	
    end if;

    if  WREC.HILITED  then										--| SI LA FENETRE EST EN EXERGUE
      FRAME_RECT( RG );										--| TRACER LE PREMIER CARRE DU SYMBOLE	
      RG.BOT_RIGHT := RG.BOT_RIGHT - ((SCROLLER_WIDTH -6) / 2, (SCROLLER_WIDTH -6) / 2);				--| CALCULER LE SECOND CARRE DU SYMBOLE EN DEPLAÇANT LE POINT BAS DROIT
      FRAME_RECT( RG );										--| TRACER LE SECOND CARRE DU SYMBOLE	
    else  FILL_RECT( RG, PAT_WHITE );									--| SI LA FENETRE N'EST PAS ALLUMEE REMETTRE LA CASE DE RETAILLE EN BLANC	
    end if;
    SHOW_CURSOR;
  end STD_DRAW_GROW_ICON;
  --|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  --|	PROCEDURE STD_DRAW_GO_AWAY		
  procedure STD_DRAW_GO_AWAY is
    R_IMM	: RECT	:= ((0, 0), (9,9));						--| RECTANGLE D'IMAGE ETOILE
    HG	: POINT	:= RPG.TOP_LEFT - (V=> DRAG_BAR_HEIGHT-5, H=> -9);				--| COINT HAUT GAUCHE DE L'INTERIEUR DU CARRE DE FERMETURE	
    R_DST	: RECT	:= (HG, HG+(9,9));						--| INTERIEUR DU CARRE DE FERMETURE
    STAR_BITS	: DRAW.BIT_MAP := (							--| IMAGE DE SAUVEGARDE
		GO_AWAY_STAR_DATA'ADDRESS,
		(9 + 7)/8,
		R_IMM
		);
  begin
    HIDE_CURSOR;								--| GARER LE CURSEUR	
    COPY_BITS ( STAR_BITS, PGFENETRES.all.all.O.PORT_BITS, R_IMM, R_DST, SRC_XOR, null );				--| TRANSFERER EN OU EXCLUSIF
    SHOW_CURSOR;								--| REMETTRE LE CURSEUR
  end STD_DRAW_GO_AWAY;	
  --|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  --|	PROCEDURE STD_DRAW_DOC			
  procedure STD_DRAW_DOC is
    RGF	: RECT	:= (RPG.TOP_LEFT-(V=> DRAG_BAR_HEIGHT, H=> 1), RPG.BOT_RIGHT+(1,1));				--| COORDONNEES DU RECTANGLE A HABILLER	
  begin HIDE_CURSOR;
    FRAME_RECT ( RGF );										--| ENCADRER LE RECTANGLE DE FENETRE	
    MOVE_TO( RPG.TOP_LEFT + (V=> -1, H=> 0) );								--| TRAIT DU BAS DE LA BARRE DE TIRAGE
    LINE_TO( (V=> RPG.TOP_LEFT.V-1, H=> RPG.BOT_RIGHT.H-1) );	
    MOVE_TO( (V=> RGF.TOP_LEFT.V+1, H=> RGF.BOT_RIGHT.H) );							--| SURLIGNAGE DU COTE DROIT (JUSTE A L'EXTERIEUR DU CADRE DE RECTANGLE GLOBAL)
    LINE_TO( RGF.BOT_RIGHT );
    MOVE_TO( (V=> RGF.BOT_RIGHT.V, H=> RGF.TOP_LEFT.H+1) );							--| SURLIGNAGE DU BAS
    LINE_TO( RGF.BOT_RIGHT );	

    if WREC.HILITED then										--| SI LA FENETRE EST EN EXERGUE, TRACER LES RAYURES DE LA BARRE DE TIRAGE	
      declare
        H1	: SHORT renames RGF.TOP_LEFT.H;
        H2	: SHORT	:= RGF.BOT_RIGHT.H-1;
        V	: SHORT	:= RGF.TOP_LEFT.V;
      begin
        MOVE_TO ( (V=> V+4, H=> H1) ); LINE_TO ( (V=> V+4, H=> H2) );
        MOVE_TO ( (V=> V+6, H=> H1) ); LINE_TO ( (V=> V+6, H=> H2) );
        MOVE_TO ( (V=> V+8, H=> H1) ); LINE_TO ( (V=> V+8, H=> H2) );
        MOVE_TO ( (V=> V+10,H=> H1) ); LINE_TO ( (V=> V+10,H=> H2) );
        MOVE_TO ( (V=> V+12,H=> H1) ); LINE_TO ( (V=> V+12,H=> H2) );
        MOVE_TO ( (V=> V+14,H=> H1) ); LINE_TO ( (V=> V+14,H=> H2) );
      end;
      if WREC.GO_AWAY_FLAG then									--| S'IL Y A UN CARRE DE FERMETURE, LE TRACER	
        declare
          RG : RECT := ( RGF.TOP_LEFT+(V=> 3, H=> 8), RGF.TOP_LEFT+(V=> 16, H=> 21) );				--| CALCULER LE BOUT DES RAYURES A EFFACER A GAUCHE	
        begin
          FILL_RECT ( RG, PAT_WHITE ); INSET_RECT ( RG, (1,1) ); FRAME_RECT ( RG );				--| EFFACER, REDUIRE ET CONTOURER	
        end;
      end if;
    end if;

    if  (VAR_CODE = DOCUMENT)  then STD_DRAW_GROW_ICON;  end if;						--| EN PLUS ZONES AGRANDISSEMENT SI DOCUMENT

    if STRS."/=" ( WREC.TITLE , null ) then
      declare
        NOM	: STRS.OBJET	renames WREC.TITLE.all.all;
      begin
        if WREC.TITLE.all.all.E /= 0 then								--| S'IL Y A UNE CHAINE DE TITRE
TRACE_TITRE:
          declare
            ESPACETITRE	: SHORT := RGF.BOT_RIGHT.H - RGF.TOP_LEFT.H - 60;					--| NOMBRE DE PIXELS DISPONIBLES AU TITRE
          begin
            if ESPACETITRE > 0 then									--| S'IL Y A DE LA PLACE
              declare
                LARGEURTITRE	: SHORT	:= TEXT_WIDTH ( NOM.T'ADDRESS, 0, NOM.E );				--| LARGEUR DU TITRE EN PIXELS
                RECTTITRESTRICT	: RECT;
              begin
                if LARGEURTITRE+10 > ESPACETITRE then							--| SI LA LARGEUR DU TITRE AVEC LES BLANCS LATERAUX EXCEDE L'ESPACE DISPONIBLE, LIMITER
                  LARGEURTITRE := ESPACETITRE;
                end if;
                declare
                  DEMILARGEURTITRE	: SHORT	:= LARGEURTITRE / 2;					--| LE TEXTE VA DE GAUCHE + 1 A GAUCHE + 1 + LARGEURTITRE ; LA
                  CENTREBARRETRACTION	: SHORT	:= (RGF.BOT_RIGHT.H + RGF.TOP_LEFT.H) / 2;			--| DECOUPE ALLAIT DE CENTRE - DEMI A CENTRE + DEMI : POUR UNE
                  GAUCHE	: SHORT		:= CENTREBARRETRACTION - DEMILARGEURTITRE;			--| LARGEUR IMPAIRE ET AVEC LE DECALAGE DE 1, LA DERNIERE LETTRE
                begin										--| PERDAIT UNE OU DEUX COLONNES
                  RECTTITRESTRICT := (
	( V=> RGF.TOP_LEFT.V+1 , H=> GAUCHE - 5 ),
	( V=> RGF.TOP_LEFT.V+DRAG_BAR_HEIGHT-1 , H=> GAUCHE + LARGEURTITRE + 1 + 5 )
	);
                  FILL_RECT  ( RECTTITRESTRICT, PAT_WHITE );						--| EFFACER LA ZONE DE TITRE
                  INSET_RECT ( RECTTITRESTRICT, (V=> 0, H=> 5) );						--| CONTRACTER SUR LE TEXTE STRICTEMENT
                  MOVE_TO    ( (V=> RGF.TOP_LEFT.V+13, H=> GAUCHE+1) );					--| POINT DE DEPART DE LA LIGNE DE BASE DU TEXTE
                end;

                declare
                  RG_TITRE	: RGN_HDL	:= NEW_RGN;
                  SAVE_CLIP	: RGN_HDL;
                begin
                  GET_CLIP    ( SAVE_CLIP );						--| GARER LA DECOUPE DU PORT FENETRES
                  RECT_RGN    ( RG_TITRE, RECTTITRESTRICT );					--| FAIRE UNE REGION DE TITRE
                  SECT_RGN    ( RG_TITRE, SAVE_CLIP, RG_TITRE );				--| DANS LA DECOUPE EN VIGUEUR : UNE FENETRE DE
										--| DEVANT N'EST PAS RECOUVERTE PAR LE TITRE (LOT 5C)
                  SET_CLIP    ( RG_TITRE );						--| METTRE CELLE CALCULEE
  DRAW_TEXT ( FE.all.all.O.TITLE.all.all.T'ADDRESS, 0, FE.all.all.O.TITLE.all.all.E );				--| DESSINER LE TITRE AVEC CETTE DECOUPE (LOT 6N :
												--| RELU APRES LES ALLOCATIONS, NOM POUVAIT
												--| VISER UN BLOC DEPLACE)
                  SET_CLIP    ( SAVE_CLIP );						--| REMETTRE UNE COPIE DU SAVECLIP POUR DECOUPE DU PORT FENETRES
                  DISPOSE_RGN ( RG_TITRE );						--| LIBERER LA REGION INUTILE
                  DISPOSE_RGN ( SAVE_CLIP );						--| DETRUIRE LA COPIE DONNEE PAR RGN_HDLDECOUPE
                end;
              end;
            end if;
          end TRACE_TITRE;
        end if;
      end;
    end if;

    SHOW_CURSOR;
  end STD_DRAW_DOC;
  --|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  --|	PROCEDURE STD_DRAW_CADRE		
  procedure STD_DRAW_CADRE is
    VAR_CODE	: SHORT	:= SHORT(WREC.VAR_CODE);
    RGF	   : constant RECT := ( RPG.TOP_LEFT - (1,1), RPG.BOT_RIGHT + (1,1) );				--| LOT 6N : LE CADRE A LA PLACE DE LA
  begin HIDE_CURSOR;										--| STRUCTURE (IL PARTAIT DE 18 POINTS
    if VAR_CODE = SIMPLE_FRAME then									--| PLUS HAUT ET SUR LA PREMIERE COLONNE DU
      FRAME_RECT ( RGF );										--| CONTENU : LES BORDS HAUT ET GAUCHE
												--| MANQUAIENT)
    elsif VAR_CODE  = SHADED_FRAME then
      FRAME_RECT ( RGF );										--| CADRE PUIS OMBRE D'UN POINT A DROITE ET
      MOVE_TO ( (V=> RGF.TOP_LEFT.V+1, H=> RGF.BOT_RIGHT.H) );						--| EN BAS, DANS LA STRUCTURE
      LINE_TO ( RGF.BOT_RIGHT );
      MOVE_TO ( (V=> RGF.BOT_RIGHT.V, H=> RGF.TOP_LEFT.H+1) );
      LINE_TO ( RGF.BOT_RIGHT );

    elsif VAR_CODE  = ALERT_FRAME then
      declare
        RGF : RECT:= RPG;							--| COORDONNEES DU RECTANGLE A HABILLER
      begin
        INSET_RECT ( RGF , (-2, -2) );
        PEN_SIZE ( 2, 2 ); FRAME_RECT ( RGF );						--| TRAIT DOUBLE INTERIEUR ET CADRE EPAIS	
        PEN_SIZE ( 1, 1 ); INSET_RECT ( RGF, (-3,-3) ); FRAME_RECT ( RGF );					--| TRAIT FIN, CALCUL DU RECTANGLE, CADRE EXTERIEUR FIN	
      end;
    end if;
    SHOW_CURSOR;
  end STD_DRAW_CADRE;
												--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
												--| PROCEDURE STD_DRAW_RONDE
  procedure STD_DRAW_RONDE is										--| LOT 6N : FENETRE A COINS RONDS : LE
    RGF	   : constant RECT := ( RPG.TOP_LEFT - (V=> DRAG_BAR_HEIGHT, H=> 1), RPG.BOT_RIGHT + (1,1) );		--| CONTOUR ARRONDI, UNE BARRE DE TITRE
    D	   : constant SHORT := DIAMETRE( VAR_CODE );							--| NOIRE ET LE TITRE EN BLANC QUAND ELLE
    BARRE	   : RGN_HDL := NEW_RGN;									--| EST ACTIVE, BLANCHE ET LE TITRE EN NOIR
    HAUT	   : RGN_HDL := NEW_RGN;									--| SINON ; LA CASE DE FERMETURE COMME UNE
    STRUC	   : constant RGN_HDL := FE.all.all.O.STRUC_RGN;							--| FENETRE DOCUMENT
    TITRE	   : constant STRING_HDL := FE.all.all.O.TITLE;
    ALLUMEE  : constant BOOLEAN := FE.all.all.O.HILITED;
    MODE	   : constant TRANSFER_MODE := PGFENETRES.all.all.O.TX_MODE;
  begin HIDE_CURSOR;
    RECT_RGN ( HAUT, ( RGF.TOP_LEFT, (V=> RPG.TOP_LEFT.V, H=> RGF.BOT_RIGHT.H) ) );
    SECT_RGN ( STRUC, HAUT, BARRE );									--| LA BARRE DE TITRE, ARRONDIE EN HAUT
    if ALLUMEE then FILL_RGN ( BARRE, PAT_BLACK ); end if;
    FRAME_ROUND_RECT ( RGF, D, D );
    MOVE_TO ( RPG.TOP_LEFT + (V=> -1, H=> 0) );								--| TRAIT DU BAS DE LA BARRE DE TITRE
    LINE_TO ( (V=> RPG.TOP_LEFT.V-1, H=> RPG.BOT_RIGHT.H-1) );
    if STRS."/=" ( TITRE, null ) and then TITRE.all.all.E /= 0 then
      declare
        L : constant SHORT := TEXT_WIDTH ( TITRE.all.all.T'ADDRESS, 0, TITRE.all.all.E );
      begin
        MOVE_TO ( (V=> RGF.TOP_LEFT.V+13, H=> (RGF.TOP_LEFT.H + RGF.BOT_RIGHT.H) / 2 - L / 2) );
        if ALLUMEE then TEXT_MODE ( SRC_BIC ); else TEXT_MODE ( SRC_OR ); end if;
        DRAW_TEXT ( TITRE.all.all.T'ADDRESS, 0, TITRE.all.all.E );
        TEXT_MODE ( MODE );
      end;
    end if;
    if ALLUMEE and FE.all.all.O.GO_AWAY_FLAG then								--| LA CASE DE FERMETURE, BLANCHE
      declare
        RG : RECT := ( RGF.TOP_LEFT+(V=> 3, H=> 8), RGF.TOP_LEFT+(V=> 16, H=> 21) );
      begin
        FILL_RECT ( RG, PAT_WHITE ); INSET_RECT ( RG, (1,1) ); FRAME_RECT ( RG );
      end;
    end if;
    DISPOSE_RGN ( BARRE ); DISPOSE_RGN ( HAUT );
    SHOW_CURSOR;
  end STD_DRAW_RONDE;
 
begin
  SET_PORT ( PGFENETRES );							--| PASSER AU PORT FENETRE (QUI EST EN COORDONNEES GLOBALES)
  PEN_MODE ( SRC_COPY );							--| MODE COPIE POUR TOUT DESSIN	
  PEN_PAT  ( PAT_BLACK );							--| TRACES EN NOIR

  if  (VAR_CODE = DOCUMENT)  or  (VAR_CODE = DOCUMENT_NO_GROW)  then					--| FENETRES DOCUMENT
    if  (ZF = WHOLE)  then							--| TOUT DESSINER
      STD_DRAW_DOC;								--| CADRE TIRAGE ETC
    elsif  (ZF = IN_GROW)  and then  (VAR_CODE = DOCUMENT)  then
      STD_DRAW_GROW_ICON;
    elsif  (ZF = IN_CLOSE)  and then  (WREC.GO_AWAY_FLAG)  and then  (WREC.HILITED)  then
      STD_DRAW_GO_AWAY;
    end if;

  elsif (VAR_CODE >= ROUND_CORNER) then									--| LOT 6N : COINS RONDS (16 A 23)
    if (ZF = WHOLE) then
      STD_DRAW_RONDE;
    elsif (ZF = IN_CLOSE) and then (WREC.GO_AWAY_FLAG) and then (WREC.HILITED) then
      STD_DRAW_GO_AWAY;
    end if;

  elsif  (ZF = WHOLE)  then							--| FENETRES SIMPLE SHADED OU ALERT
    STD_DRAW_CADRE;
  end if;

  SET_PORT ( SAVE_PORT ); SET_PEN_STATE ( EP );
end STD_DRAW_PROC;
--|-------------------------------------------------------------------------------------------------





--|-------------------------------------------------------------------------------------------------
--|	FUNCTION STD_HIT_PROC
function STD_HIT_PROC ( FE :WINDOW; PT :POINT ) return WIN_ZONE is						--| LOT 6N : PAR LES REGIONS GLOBALES, POUR
  WREC	 : WINDOW_REC renames FE.all.all.O;								--| TOUTES LES VARIANTES (POUR LES CADRES
  VAR_CODE : constant SHORT := SHORT(WREC.VAR_CODE);							--| SIMPLES ET D'ALERTE, LE PORT COURANT
  SRECT	 : constant RECT := WREC.STRUC_RGN.all.all.E;							--| DEVENAIT CELUI DE LA FENETRE, POUR UN
begin												--| TEST DANS SA REGION VISIBLE)
  if not PT_IN_RGN ( PT, WREC.STRUC_RGN ) then return IN_DESK; end if;					--| HORS DE LA STRUCTURE (COINS RONDS
												--| COMPRIS) : BUREAU
  if VAR_CODE = DOCUMENT or VAR_CODE = DOCUMENT_NO_GROW or VAR_CODE >= ROUND_CORNER then
    if (PT.V - SRECT.TOP_LEFT.V < DRAG_BAR_HEIGHT) then							--| LE POINTE EST DANS LA BARRE DE TIRAGE
      if (WREC.GO_AWAY_FLAG) then									--| S'IL Y A UNE CASE DE FERMETURE
        declare
          RG : RECT:= (SRECT.TOP_LEFT+(V=> 4, H=> 9), SRECT.TOP_LEFT+(V=> 15, H=> 20));				--| CALCULER LE RECTANGLE DE LA CASE DE FERMETURE
        begin
          if PT_IN_RECT ( PT, RG ) then return IN_CLOSE; end if;						--| LE POINTE EST DANS LA CASE DE FERMETURE
        end;
      end if;
      return IN_DRAG;										--| SINON DANS LA BARRE DE TRACTION
    end if;
    if (VAR_CODE = DOCUMENT) then
      declare D : POINT := SRECT.BOT_RIGHT - PT;								--| LA CASE DE RETAILLE D'ABORD : ELLE EST DANS LE CONTENU
      begin
        if (D.V <= (SCROLLER_WIDTH +1)) and (D.H <= (SCROLLER_WIDTH +1)) then					--| LES 16 x 16 POINTS DU COIN, TRAITS COMPRIS
          return IN_GROW;
        end if;
      end;
    end if;
  end if;
  if PT_IN_RGN ( PT, WREC.CONT_RGN ) then								--| REGION DE CONTENU, GLOBALE COMME PT
    return IN_CONTENT;
  end if;
  return IN_DESK;
end STD_HIT_PROC;
--|-------------------------------------------------------------------------------------------------





--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_CALC_PROC		
procedure STD_CALC_PROC ( FE :WINDOW ) is
  VAR_CODE  : constant SHORT := SHORT(FE.all.all.O.VAR_CODE);
  RPG	  : RECT := FE.all.all.O.PORT.all.all.O.PORT_RECT;						--| RECTANGLE DU PORT EN COORDONNEES GLOBALES (INITIALISE EN COORDONNEES LOCALES)
  SRECT	  : RECT;											--| RECTANGLE EXTERIEUR DE FENETRE
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
  REG	  : RGN_HDL;
begin
  SET_PORT ( FE.all.all.O.PORT );
  RPG.TOP_LEFT := LOCAL_TO_GLOBAL ( RPG.TOP_LEFT );
  RPG.BOT_RIGHT := LOCAL_TO_GLOBAL ( RPG.BOT_RIGHT );
  SET_PORT ( SAVE_PORT );

  if VAR_CODE = DOCUMENT or VAR_CODE = DOCUMENT_NO_GROW then					--| FENETRES DOCUMENT
    SRECT := (RPG.TOP_LEFT-(V=> DRAG_BAR_HEIGHT, H=> 1), RPG.BOT_RIGHT+(2,2) );					--| RECTANGLE EXTERIEUR DE FENETRE

  elsif VAR_CODE >= ROUND_CORNER then									--| LOT 6N : COINS RONDS (LA STRUCTURE ETAIT
    SRECT := (RPG.TOP_LEFT-(V=> DRAG_BAR_HEIGHT, H=> 1), RPG.BOT_RIGHT+(1,1) );					--| UN RECTANGLE NON INITIALISE)

  elsif VAR_CODE = SIMPLE_FRAME then
    SRECT := (RPG.TOP_LEFT-(1,1), RPG.BOT_RIGHT+(1,1));

  elsif VAR_CODE = SHADED_FRAME then
    SRECT := (RPG.TOP_LEFT-(1,1), RPG.BOT_RIGHT+(2,2));

  else								--| ALERT FRAME
    SRECT:= (RPG.TOP_LEFT-(5,5), RPG.BOT_RIGHT+(5,5));
  end if;

  REG := FE.all.all.O.CONT_RGN;
  RECT_RGN ( REG, RPG );										--| METTRE LA REGION DE CONTENU AU CADREPORT GLOBALISE
  REG := FE.all.all.O.STRUC_RGN;
  if VAR_CODE >= ROUND_CORNER then									--| LE RECTANGLE ARRONDI, ENREGISTRE DANS LE
    if REG.all.all.E /= SRECT then									--| PORT DES FENETRES, SEULEMENT QUAND LE CADRE
    declare											--| CHANGE : L'ENREGISTREMENT ALLOUE, ET LE
      RR : RGN_HDL := NEW_RGN;									--| CALCUL EST APPELE PAR CLIP_ABOVE AU MILIEU
    begin												--| D'AUTRES ROUTINES
      SET_PORT ( PGFENETRES );
      OPEN_RGN;
      FRAME_ROUND_RECT ( SRECT, DIAMETRE( VAR_CODE ), DIAMETRE( VAR_CODE ) );
      CLOSE_RGN ( RR );
      SET_PORT ( SAVE_PORT );
      COPY_RGN ( RR, REG );
      DISPOSE_RGN ( RR );
    end;
    end if;
  else
    RECT_RGN ( REG, SRECT );										--| ET LA REGION DE STRUCTURE A CE RECTANGLE EXTERIEUR
  end if;
end STD_CALC_PROC;
--|-------------------------------------------------------------------------------------------------





--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_GROW_PROC			
procedure STD_GROW_PROC ( FE :WINDOW ) is								--| LOT 6N : LE CONTOUR SE TRACE AVEC LE STYLO
  VAR_CODE  : constant SHORT := SHORT(FE.all.all.O.VAR_CODE);						--| DU PORT DES FENETRES, GARDE ET RENDU (LE
  SAVE_PORT : constant GRAF_PORT := GET_PORT;								--| STYLO DE LA FENETRE RESTAIT EN GRIS ET
  RPG	  : RECT := FE.all.all.O.PORT.all.all.O.PORT_RECT;						--| EN OU EXCLUSIF APRES UNE RETAILLE)
  PENS	  : PEN_STATE;
begin
  if  (VAR_CODE  /= DOCUMENT)  then  return;  end if;						--| NE S'APPLIQUE QU'A FENDOCUMENT	
  SET_PORT( FE.all.all.O.PORT );									--| AU PORT FENETRE POUR LE LOCAL_TO_GLOBAL
  RPG := ( LOCAL_TO_GLOBAL ( RPG.TOP_LEFT ), LOCAL_TO_GLOBAL ( RPG.BOT_RIGHT ) );
  SET_PORT ( PGFENETRES );										--| AU PORT FENETRES POUR LE TRACE DE CONTOUR
  PENS := GET_PEN_STATE;
  PEN_PAT ( GLOBALES.DRAG_PATTERN ); PEN_MODE ( SRC_XOR ); PEN_SIZE ( 1, 1 );					--| TRACE EN INVERSION GRISE DE TAILLE 1
  declare
    RFG  : RECT := (RPG.TOP_LEFT-(V=> DRAG_BAR_HEIGHT, H=> 1), RPG.BOT_RIGHT+(1,1));				--| RECTANGLE ENGLOBANT DE FENETRE EN COORDONNEES GLOBALES
    HTMP : SHORT := RPG.BOT_RIGHT.H - SCROLLER_WIDTH -1;
    VTMP : SHORT := RPG.BOT_RIGHT.V - SCROLLER_WIDTH -1;
  begin
    FRAME_RECT ( RFG );										--| ENCADRER LE RECTANGLE DE FENETRE
    MOVE_TO ( (V=> RPG.TOP_LEFT.V-1, H=> RPG.TOP_LEFT.H) );							--| TRAIT DU BAS DE LA BARRE DE TIRAGE
    LINE_TO ( (V=> RPG.TOP_LEFT.V-1, H=> RPG.BOT_RIGHT.H-1) );
    MOVE_TO ( (V=> RPG.TOP_LEFT.V, H=> HTMP) );								--| DIVISION DE DEFILEMENT COTE DROIT
    LINE_TO ( (V=> RPG.BOT_RIGHT.V-1, H=> HTMP) );
    MOVE_TO ( (V=> VTMP, H=> RPG.TOP_LEFT.H) );								--| DIVISION DE DEFILEMENT EN BAS
    LINE_TO ( (V=> VTMP, H=> RPG.BOT_RIGHT.H-1) );
  end;
  SET_PEN_STATE ( PENS );
  SET_PORT ( SAVE_PORT );
end STD_GROW_PROC;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_FINAL_PROC			
procedure STD_FINAL_PROC ( FE :WINDOW ) is
begin
  null;
end STD_FINAL_PROC;
--|-------------------------------------------------------------------------------------------------





--|-------------------------------------------------------------------------------------------------
--|	INITIALIZATION AND ALLOCATION			
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	FUNCTION GET_W_MGR_PORT			
function GET_W_MGR_PORT return GRAF_PORT is
begin 
  return PGFENETRES;
end;
--|#################################################################################################

--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE INDIQUE_DEACTIVE			
procedure INDIQUE_DEACTIVE ( FE :WINDOW ) is
begin
  GLOBALES.WIN_DEACTIVE := FE;							--| MENTIONNER LA FENETRE EN DESACTIVATION
  if FE /= NO_WINDOW then GLOBALES.CUR_TSK_DEACTIVE := FE.all.all.O.OWNER; end if;				--| ET SA TACHE : SANS ELLE, AUCUN EVENEMENT DE DESACTIVATION
												--| N'ETAIT EMIS (LES BARRES RESTAIENT SUR LES FENETRES ARRIERE)
end;


--|---------------------------------------------------------------------------------------------------------------------

	procedure		INDIQUE_ACTIVATE		( FE :WINDOW ) is

begin
  GLOBALES.WIN_ACTIVATE := FE;									--| LA FENETRE A ACTIVER COMME FRONTALE
  if FE /= NO_WINDOW then GLOBALES.CUR_TSK_ACTIVATE := FE.all.all.O.OWNER; end if;				--| ET LA TACHE QUI RECEVRA L'EVENEMENT D'ACTIVATION
end	INDIQUE_ACTIVATE;
--|-------------------------------------------------------------------------------------------------

use DRAW;
use WINS;

--|-------------------------------------------------------------------------------------------------
--| LOT 6N : FONCTIONS INTERNES DE LA LISTE. UNE FENETRE CACHEE RESTE DANS LA LISTE, A SA PLACE, MAIS
--| ELLE EST IGNOREE PARTOUT : FRONT_WINDOW, FIND_WINDOW, LES REGIONS VISIBLES, LES DECOUPES.
function PREMIERE_VISIBLE ( T :NOYAU.TSK ) return WINDOW is							--| LA PREMIERE FENETRE VISIBLE DE LA TACHE T
  FE : WINS.HDL := WIN_LIST;										--| (CELLE QUI DOIT ETRE ALLUMEE ET ACTIVE)
begin
  while FE /= null loop
    if FE.all.all.O.VISIBLE and then FE.all.all.O.OWNER = T then
      return WINDOW( FE );
    end if;
    FE := FE.all.all.NEXT;
  end loop;
  return null;
end PREMIERE_VISIBLE;

function ACTIVE_DE ( T :NOYAU.TSK ) return WINDOW is							--| LA FENETRE ALLUMEE DE LA TACHE T (LA
  FE : WINS.HDL := WIN_LIST;										--| PREMIERE ; APRES BRING_TO_FRONT, CE N'EST
begin												--| PLUS FORCEMENT LA PREMIERE VISIBLE)
  while FE /= null loop
    if FE.all.all.O.HILITED and then FE.all.all.O.OWNER = T then
      return WINDOW( FE );
    end if;
    FE := FE.all.all.NEXT;
  end loop;
  return null;
end ACTIVE_DE;

function DANS_LA_LISTE ( W :WINDOW ) return BOOLEAN is
  FE : WINS.HDL := WIN_LIST;
begin
  while FE /= null loop
    if WINDOW( FE ) = W then return TRUE; end if;
    FE := FE.all.all.NEXT;
  end loop;
  return FALSE;
end DANS_LA_LISTE;

function PRECEDENTE_DE ( W :WINDOW ) return WINDOW is							--| CELLE QUI PRECEDE W (NULL : W EST EN TETE)
  FE : WINS.HDL := WIN_LIST;
begin
  if WINDOW( FE ) = W then return null; end if;
  while FE.all.all.NEXT /= WINS.HDL( W ) loop
    FE := FE.all.all.NEXT;
  end loop;
  return WINDOW( FE );
end PRECEDENTE_DE;

function DERNIERE return WINDOW is
  FE : WINS.HDL := WIN_LIST;
begin
  if FE = null then return null; end if;
  while FE.all.all.NEXT /= null loop
    FE := FE.all.all.NEXT;
  end loop;
  return WINDOW( FE );
end DERNIERE;

procedure DETACHE ( W :WINDOW ) is									--| RETIRE W DE LA LISTE (ELLE Y EST)
  P : constant WINDOW := PRECEDENTE_DE( W );
begin
  if P = null then
    WIN_LIST := W.all.all.NEXT;
  else
    P.all.all.NEXT := W.all.all.NEXT;
  end if;
  W.all.all.NEXT := null;
end DETACHE;

procedure ATTACHE ( W :WINDOW; APRES :WINDOW ) is								--| MET W DERRIERE APRES (NULL : EN TETE)
begin
  if APRES = null then
    W.all.all.NEXT := WIN_LIST; WIN_LIST := WINS.HDL( W );
  else
    W.all.all.NEXT := APRES.all.all.NEXT; APRES.all.all.NEXT := WINS.HDL( W );
  end if;
end ATTACHE;

procedure PARTIE_VISIBLE ( W :WINDOW; R :in out RGN_HDL ) is						--| R : LA STRUCTURE DE W HORS DES FENETRES
  SAVE_PORT : constant GRAF_PORT := GET_PORT;								--| VISIBLES DE DEVANT (GLOBALE)
begin
  SET_PORT ( PGFENETRES );
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT ); CLIP_ABOVE ( W );
  SECT_RGN ( W.all.all.O.STRUC_RGN, PGFENETRES.all.all.O.CLIP_RGN, R );
  SET_PORT ( SAVE_PORT );
end PARTIE_VISIBLE;

procedure TOUTES_VISIBILITES is									--| LES REGIONS VISIBLES DE TOUTES LES FENETRES
begin
  CALC_VIS_BEHIND ( WINDOW( WIN_LIST ), null );
end TOUTES_VISIBILITES;

procedure CHANGE_D_ACTIVE ( T :NOYAU.TSK; ANCIENNE :WINDOW; ANCIENNE_EXISTE :BOOLEAN ) is				--| APRES UNE OPERATION : SI LA PREMIERE
  NOUVELLE : constant WINDOW := PREMIERE_VISIBLE( T );							--| FENETRE VISIBLE DE T N'EST PAS L'ANCIENNE
begin												--| FENETRE ALLUMEE (ACTIVE_DE, PRISE AVANT
  if NOUVELLE = ANCIENNE then return; end if;								--| L'OPERATION), ETEINDRE ET DESACTIVER
  if ANCIENNE /= null and ANCIENNE_EXISTE then								--| L'ANCIENNE (SI ELLE EST ENCORE DANS LA
												--| LISTE), ALLUMER ET ACTIVER LA NOUVELLE
												--| (INSIDE MACINTOSH I-281 A I-285)
    HILITE_WINDOW ( ANCIENNE, FALSE ); INDIQUE_DEACTIVE ( ANCIENNE );
  end if;
  if NOUVELLE /= null and then T = GLOBALES.INTERACTIVE_TSK then						--| UN PROGRAMME EN ARRIERE-PLAN N'ALLUME
    HILITE_WINDOW ( NOUVELLE, TRUE ); INDIQUE_ACTIVATE ( NOUVELLE );						--| RIEN : SA FENETRE DE DEVANT LE SERA
  end if;												--| QUAND IL REVIENDRA DEVANT
end CHANGE_D_ACTIVE;

procedure CACHE ( W :WINDOW; ACTIVER :BOOLEAN ) is							--| CACHER W ; AVEC ACTIVER (HIDE_WINDOW), SI
  T	  : constant NOYAU.TSK := W.all.all.O.OWNER;							--| ELLE ETAIT LA FENETRE ACTIVE, ELLE EST
  ANCIENNE  : constant WINDOW := ACTIVE_DE( T );								--| ETEINTE ET DESACTIVEE, ET LA PREMIERE
  EN_TETE	  : constant BOOLEAN := PREMIERE_VISIBLE( T ) = W;
  NOUVELLE  : WINDOW := null;										--| VISIBLE DE DERRIERE PASSE DEVANT ELLE, ET
  BROUILLEE : RGN_HDL := NEW_RGN;									--| EST ALLUMEE ET ACTIVEE (INSIDE MACINTOSH
  DEBUT	  : WINDOW := W;										--| I-283). SANS ACTIVER (SHOW_HIDE), NI
  VIS	  : RGN_HDL;										--| ALLUMAGE NI ACTIVATION
  use GLOBALES;
begin
  if W = WIN_ACTIVATE then CUR_TSK_ACTIVATE := NO_TSK; WIN_ACTIVATE := null; end if;				--| UNE ACTIVATION EN ATTENTE EST RETIREE
  PARTIE_VISIBLE ( W, BROUILLEE );
  W.all.all.O.VISIBLE := FALSE;
  if ACTIVER then W.all.all.O.HILITED := FALSE; end if;
  VIS := W.all.all.O.PORT.all.all.O.VIS_RGN;
  SET_EMPTY_RGN ( VIS );										--| PLUS RIEN N'EST VISIBLE
  if ACTIVER and EN_TETE then										--| ELLE ETAIT LA PREMIERE VISIBLE
    NOUVELLE := PREMIERE_VISIBLE( T );
    if NOUVELLE /= null then
      DETACHE ( NOUVELLE ); ATTACHE ( NOUVELLE, PRECEDENTE_DE( W ) );						--| JUSTE DEVANT LA FENETRE CACHEE
      DEBUT := NOUVELLE;
    end if;
  end if;
  PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
  PAINT_BEHIND ( DEBUT, BROUILLEE );									--| REPEINDRE CE QUI ETAIT SOUS LA FENETRE
  TOUTES_VISIBILITES;
  DISPOSE_RGN ( BROUILLEE );
  if ACTIVER then
    CHANGE_D_ACTIVE ( T, ANCIENNE, TRUE );
  end if;
end CACHE;

procedure MONTRE ( W :WINDOW ) is									--| MONTRER W, A SA PLACE DANS LA LISTE, SANS
  BROUILLEE : RGN_HDL := NEW_RGN;									--| ALLUMAGE NI ACTIVATION
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
begin
  W.all.all.O.VISIBLE := TRUE;
  SET_PORT ( PGFENETRES );										--| LOT 5E : LA DECOUPE SE CALCULE DANS LE PORT
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );								--| DU GESTIONNAIRE DE FENETRES
  CLIP_ABOVE ( W );											--| DECOUPE HORS FENETRES DU DESSUS
  SECT_RGN ( PGFENETRES.all.all.O.CLIP_RGN, W.all.all.O.STRUC_RGN, BROUILLEE );					--| LA REGION DE STRUCTURE VISIBLE A DESSINER
  CALC_VIS_BEHIND ( W, BROUILLEE );									--| LES REGIONS VISIBLES DE LA FENETRE ET DE DERRIERE
  PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
  PAINT_ONE ( W, BROUILLEE );										--| LA FENETRE ; SON CONTENU EXPOSE EN MISE A JOUR
  DISPOSE_RGN ( BROUILLEE );
  SET_PORT ( SAVE_PORT );
end MONTRE;

--|-------------------------------------------------------------------------------------------------
--| PROCEDURE DISPOSE_TASK_WINDOWS
procedure DISPOSE_TASK_WINDOWS is									--| (43) LOT 6N : TOUTES LES FENETRES DE LA
  FE : WINS.HDL;											--| TACHE COURANTE, CACHEES COMPRISES (POUR
  W  : WINDOW;											--| LE SEGMENT_LOADER, A LA FIN D'UN
begin												--| PROGRAMME : FRONT_WINDOW NE REND PLUS LES
  loop												--| FENETRES CACHEES)
    FE := WIN_LIST;
    while FE /= null and then FE.all.all.O.OWNER /= NOYAU.CUR_TSK loop
      FE := FE.all.all.NEXT;
    end loop;
    exit when FE = null;
    W := WINDOW( FE );
    DISPOSE_WINDOW ( W );
  end loop;
end DISPOSE_TASK_WINDOWS;
--  FUNCTION  "="		( W1, W2 :WINS.HDL)		RETURN BOOLEAN	RENAMES WINS."=";

--|#################################################################################################
--|	FUNCTION NEW_WINDOW
function NEW_WINDOW ( BOUNDS_RECT :RECT; TITLE :STRING;
                     VISIBLE : BOOLEAN := TRUE;
                     PROC_ID : SHORT := 0;
                     BEHIND : WINDOW := NO_WINDOW;
                     GO_AWAY_FLAG : BOOLEAN := TRUE;
                     REF_CON : MEMORY.HDL := null
                   ) return WINDOW is
  STRUC	 : RGN_HDL := NEW_RGN;									--| LOT 6N : TOUT CE QUI S'ALLOUE, AVANT LA
  CONT	 : RGN_HDL := NEW_RGN;									--| FICHE (UN renames DE LA FICHE A TRAVERS
  MAJ	 : RGN_HDL := NEW_RGN;									--| UNE ALLOCATION PEUT VISER UN BLOC
  NOM	 : STRING_HDL := TOOL_UTILS.NEW_STRING( TITLE );							--| DEPLACE) ; LA REGION DE MISE A JOUR
  P	 : GRAF_PORT;										--| EXISTE TOUJOURS
  ANCIENNE : constant WINDOW := ACTIVE_DE( NOYAU.CUR_TSK );
  W	 : WINS.HDL;
  CODE	 : SBYTE;
begin
  if ( PROC_ID / 16 ) mod 16 = 1 then									--| LOT 6N : 16 A 23, COINS RONDS (16 MOD 16
    CODE := SBYTE( ROUND_CORNER + PROC_ID mod 8 );							--| DONNAIT UNE FENETRE DOCUMENT)
  else
    CODE := SBYTE( PROC_ID mod 16 );
  end if;
  OPEN_PORT ( P );											--| OUVRE LE PORT DE LA FENETRE ET REND CE PORT COURANT
  PORT_SIZE ( (BOUNDS_RECT.BOT_RIGHT - BOUNDS_RECT.TOP_LEFT) );						--| RETAILLER LE PORT SUIVANT LA FENETRE DEMANDEE
  MOVE_PORT_TO ( BOUNDS_RECT.TOP_LEFT );								--| DEPLACER LE PORT A L'EMPLACEMENT DE LA FENETRE
  SET_ORIGIN ( (0,0) );										--| METTRE LE TOP_LEFT A (0,0)
  W := WINS.NEW_HANDLE;
  W.all.all.O := (
    PORT	       => P,
    KIND	       => 0,
    VAR_CODE     => CODE,
    VISIBLE      => VISIBLE,
    HILITED      => FALSE,
    GO_AWAY_FLAG => GO_AWAY_FLAG,
    SPARE_FLAG   => FALSE,
    STRUC_RGN    => STRUC,
    CONT_RGN     => CONT,
    UPDATE_RGN   => MAJ,
    DEF_PROC     => STANDARD_WDEF_HDL,
    DATA_HDL     => null,
    TITLE	       => NOM,
    TITLE_WIDTH  => 0,
    CONTROL_LIST => null,
    WINDOW_PIC   => null,
    REF_CON      => REF_CON,
    OWNER	       => NOYAU.CUR_TSK
    );
  W.all.all.NEXT := null;
  if BEHIND = null then										--| DEVANT TOUTES LES AUTRES
    ATTACHE ( WINDOW(W), null );
  elsif DANS_LA_LISTE( BEHIND ) then									--| DERRIERE BEHIND
    ATTACHE ( WINDOW(W), BEHIND );
  else												--| BEHIND INCONNUE : AU FOND
    ATTACHE ( WINDOW(W), DERNIERE );
  end if;
  W.all.all.O.HILITED := VISIBLE and then PREMIERE_VISIBLE( NOYAU.CUR_TSK ) = WINDOW(W)				--| ALLUMEE D'EMBLEE SI ELLE DEVIENT LA
                         and then NOYAU.CUR_TSK = GLOBALES.INTERACTIVE_TSK;					--| (ET SI SON PROGRAMME EST DEVANT)
												--| PREMIERE VISIBLE (CACHEE, ELLE NE CHANGE
  CALL_CALC ( WINDOW(W) );										--| RIEN A L'ACTIVATION)
  if VISIBLE then
    declare
      SAVE_PORT : constant GRAF_PORT := GET_PORT;
      SAVE_CLIP : RGN_HDL;
      VIS	      : RGN_HDL;
    begin
      SET_PORT ( PGFENETRES );
      GET_CLIP ( SAVE_CLIP );
      CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );							--| LA DECOUPE DU GESTIONNAIRE DES FENETRES
      CLIP_ABOVE ( WINDOW(W) );									--| HORS DES FENETRES DE DEVANT
      OFFSET_RGN ( STRUC, PGFENETRES.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );					--| LA STRUC_RGN EN LOCAL DU PORT FENETRES
      FILL_RGN ( STRUC, PAT_WHITE );									--| EFFACER EN BLANC TOUTE LA STRUCTURE
      OFFSET_RGN ( STRUC, - PGFENETRES.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );					--| REMETTRE EN GLOBAL
      PEN_MODE ( SRC_COPY );
      CALL_DRAW ( WINDOW(W), WHOLE );									--| DESSINER LE CADRE
      SET_CLIP ( SAVE_CLIP );										--| RESTITUER LE CLIP
      DISPOSE_RGN ( SAVE_CLIP );									--| LOT 6N : LA COPIE DONNEE PAR GET_CLIP
      CALC_VIS_BEHIND ( WINDOW(W), STRUC );								--| LES REGIONS VISIBLES DERRIERE LA FENETRE, LA SIENNE COMPRISE
      VIS := P.all.all.O.VIS_RGN;
      COPY_RGN ( VIS, MAJ );										--| LA REGION VISIBLE EST A METTRE A JOUR
      OFFSET_RGN ( MAJ, - P.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );						--| EN COORDONNEES GLOBALES
      SET_PORT( SAVE_PORT );										--| RESTAURER LE PORT (CELUI DE LA FENETRE)
    end;
    CHANGE_D_ACTIVE ( NOYAU.CUR_TSK, ANCIENNE, TRUE );							--| L'ANCIENNE ETEINTE ET DESACTIVEE, LA
  else												--| NOUVELLE ACTIVEE (SI ELLE EST DEVANT)
    declare
      VIS : RGN_HDL := P.all.all.O.VIS_RGN;
    begin
      SET_EMPTY_RGN ( VIS );										--| CACHEE : REGION VISIBLE VIDE
    end;
  end if;
  return WINDOW(W);
end NEW_WINDOW;
--|#################################################################################################
--|	PROCEDURE GET_NEW_WINDOW			
function GET_NEW_WINDOW ( WINDOW_ID :SHORT; BEHIND :WINDOW ) return WINDOW is
begin 
  return null;
end;
--|#################################################################################################
--|	PROCEDURE CLOSE_WINDOW
procedure CLOSE_WINDOW ( THE_WINDOW :in out WINDOW ) is							--| LOT 6N : RETIRE LA FENETRE DE L'ECRAN ET
  W : constant WINDOW := THE_WINDOW;									--| DE LA LISTE ET REND TOUT CE QU'ELLE
  use GLOBALES;											--| POSSEDE, SAUF SA FICHE (INSIDE MACINTOSH
begin												--| I-283) ; ELLE NE FAISAIT RIEN. UNE
  if W = null or else not DANS_LA_LISTE( W ) then return; end if;						--| FENETRE DEJA FERMEE EST LAISSEE
  declare
    T	    : constant NOYAU.TSK := W.all.all.O.OWNER;
    ANCIENNE  : constant WINDOW := ACTIVE_DE( T );
    EN_COURS  : constant BOOLEAN := W.all.all.O.PORT = GET_PORT;
    VUE	    : constant BOOLEAN := W.all.all.O.VISIBLE;
    BROUILLEE : RGN_HDL := NEW_RGN;
    SUIVANTE  : WINDOW;
    P	    : GRAF_PORT;
    R	    : RGN_HDL;
    S	    : STRING_HDL;
    F	    : WINDOW;
  begin
    CONTROLS.KILL_CONTROLS ( W );									--| SES CONTROLES
    if W = WIN_ACTIVATE then CUR_TSK_ACTIVATE := NO_TSK; WIN_ACTIVATE := null; end if;				--| LES ACTIVATIONS EN ATTENTE QUI LA VISENT
    if W = WIN_DEACTIVE then CUR_TSK_DEACTIVE := NO_TSK; WIN_DEACTIVE := null; end if;
    if VUE then PARTIE_VISIBLE ( W, BROUILLEE ); end if;							--| CE QU'ELLE MONTRAIT, A REPEINDRE
    SUIVANTE := WINDOW( W.all.all.NEXT );
    DETACHE ( W );
    if VUE then
      PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
      PAINT_BEHIND ( SUIVANTE, BROUILLEE );								--| LES FENETRES DE DERRIERE ET LE BUREAU
      TOUTES_VISIBILITES;
    end if;
    DISPOSE_RGN ( BROUILLEE );
    CHANGE_D_ACTIVE ( T, ANCIENNE, ANCIENNE /= W );							--| LA SUIVANTE ALLUMEE ET ACTIVEE
    P := W.all.all.O.PORT;	     CLOSE_PORT ( P );							--| LE PORT, LES REGIONS, LE TITRE
    R := W.all.all.O.STRUC_RGN;    DISPOSE_RGN ( R );
    R := W.all.all.O.CONT_RGN;     DISPOSE_RGN ( R );
    R := W.all.all.O.UPDATE_RGN;   DISPOSE_RGN ( R );
    S := W.all.all.O.TITLE;
    if STRS."/="( S, null ) then STRS.DISPOS_HANDLE ( S ); end if;
    W.all.all.O.PORT := null; W.all.all.O.STRUC_RGN := null; W.all.all.O.CONT_RGN := null;
    W.all.all.O.UPDATE_RGN := null; W.all.all.O.TITLE := null; W.all.all.O.CONTROL_LIST := null;
    W.all.all.O.VISIBLE := FALSE; W.all.all.O.HILITED := FALSE;
    if EN_COURS then										--| LE PORT COURANT ETAIT LE SIEN : CELUI DE LA
      F := PREMIERE_VISIBLE( NOYAU.CUR_TSK );								--| FENETRE DE DEVANT, SINON CELUI DES
      if F /= null then SET_PORT ( F.all.all.O.PORT ); else SET_PORT ( PGFENETRES ); end if;			--| FENETRES (IL N'ETAIT PAS DONNE QUAND LA
    end if;											--| FENETRE N'ETAIT PAS DEVANT)
  end;
end CLOSE_WINDOW;
--|#################################################################################################
--|	PROCEDURE DISPOSE_WINDOW
procedure DISPOSE_WINDOW ( THE_WINDOW :in out WINDOW ) is							--| LOT 6N : CLOSE_WINDOW, PUIS LA FICHE (LE
  W : WINS.HDL := WINS.HDL( THE_WINDOW );								--| TITRE N'ETAIT PAS RENDU ; UNE FENETRE
begin												--| ABSENTE DE LA LISTE LEVAIT UNE EXCEPTION)
  if THE_WINDOW = null then return; end if;
  CLOSE_WINDOW ( THE_WINDOW );
  WINS.DISPOS_HANDLE ( W );
end DISPOSE_WINDOW;
--|#################################################################################################



--|-------------------------------------------------------------------------------------------------
--|	WINDOW DISPLAY				
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	PROCEDURE SET_W_TITLE			
procedure SET_W_TITLE ( THE_WINDOW :WINDOW; TITLE :STRING ) is
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
  S	  : STRING_HDL;
begin
  if THE_WINDOW = null then return; end if;
  S := THE_WINDOW.all.all.O.TITLE;
  if STRS."=" ( S, null ) then
    S := TOOL_UTILS.NEW_STRING ( TITLE );
  else
    TOOL_UTILS.SET_STRING ( S, TITLE );
  end if;
  THE_WINDOW.all.all.O.TITLE := S;
  if THE_WINDOW.all.all.O.VISIBLE then
    SET_PORT ( PGFENETRES );										--| LOT 6N : DANS LE PORT DES FENETRES (LA
    PAINT_WHITE := FALSE; SAVE_UPDATE := FALSE;								--| DECOUPE ETAIT POSEE DANS LE PORT COURANT,
    CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );								--| SOUVENT UNE FENETRE DU PROGRAMME)
    PAINT_ONE ( THE_WINDOW, PGFENETRES.all.all.O.CLIP_RGN );						--| REPEINDRE LE CADRE DE FENETRE
    PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
    SET_PORT ( SAVE_PORT );
  end if;
end SET_W_TITLE;
--|#################################################################################################
--|	FUNCTION GET_W_TITLE			
procedure GET_W_TITLE ( THE_WINDOW :WINDOW; TITLE :out STRING ) is						--| LOT 6N : COMPLETE A BLANC OU COUPE (UNE
  S : constant STRING_HDL := THE_WINDOW.all.all.O.TITLE;							--| CHAINE D'UNE AUTRE LONGUEUR QUE LE TITRE
  R : STRING( TITLE'RANGE ) := ( others => ' ' );								--| LEVAIT CONSTRAINT_ERROR)
  L : NATURAL := 0;
begin
  if STRS."/="( S, null ) then
    L := S.all.all.E;
    if L > TITLE'LENGTH then L := TITLE'LENGTH; end if;
    R( TITLE'FIRST .. TITLE'FIRST + L - 1 ) := STRING( S.all.all.T( 1 .. L ) );
  end if;
  TITLE := R;
end GET_W_TITLE;
--|#################################################################################################
--|	PROCEDURE SELECT_WINDOW			
procedure SELECT_WINDOW ( THE_WINDOW :WINDOW ) is								--| LOT 6N : DEVANT, ALLUMEE ET ACTIVEE ;
  ANCIENNE : constant WINDOW := ACTIVE_DE( NOYAU.CUR_TSK );							--| L'ANCIENNE ETEINTE ET DESACTIVEE (SANS
begin												--| FENETRE DEVANT, RIEN N'ETAIT FAIT)
  if THE_WINDOW = null then return; end if;
  BRING_TO_FRONT ( THE_WINDOW );
  if ANCIENNE /= THE_WINDOW then
    if ANCIENNE /= null then
      HILITE_WINDOW ( ANCIENNE, FALSE ); INDIQUE_DEACTIVE ( ANCIENNE );
    end if;
    if NOYAU.CUR_TSK = GLOBALES.INTERACTIVE_TSK then							--| EN ARRIERE-PLAN : DEVANT, SANS ALLUMAGE
      HILITE_WINDOW ( THE_WINDOW, TRUE ); INDIQUE_ACTIVATE ( THE_WINDOW );					--| (CHANGE_D_ACTIVE)
    end if;
  elsif not THE_WINDOW.all.all.O.HILITED and NOYAU.CUR_TSK = GLOBALES.INTERACTIVE_TSK then			--| DEJA DEVANT MAIS ETEINTE
    HILITE_WINDOW ( THE_WINDOW, TRUE ); INDIQUE_ACTIVATE ( THE_WINDOW );
  end if;
  SET_PORT ( THE_WINDOW.all.all.O.PORT );						--| PASSER LE PORT GRAPHIQUE SUR LA FENETRE	
end SELECT_WINDOW;
--|#################################################################################################
--|	PROCEDURE HIDE_WINDOW
procedure HIDE_WINDOW ( THE_WINDOW :WINDOW ) is								--| LOT 6N : LA FENETRE RESTE DANS LA LISTE, A
begin												--| SA PLACE (CACHEE DERRIERE UNE AUTRE, ELLE
  if THE_WINDOW = null or else not THE_WINDOW.all.all.O.VISIBLE						--| EN ETAIT RETIREE ET PERDUE) ; SI ELLE
     or else not DANS_LA_LISTE( THE_WINDOW ) then								--| ETAIT ACTIVE, ELLE EST DESACTIVEE ET LA
    return;											--| PREMIERE VISIBLE DE DERRIERE (DE LA MEME
  end if;												--| TACHE) EST ACTIVEE
  CACHE ( THE_WINDOW, TRUE );
end HIDE_WINDOW;
--|#################################################################################################
--|	PROCEDURE SHOW_WINDOW
procedure SHOW_WINDOW ( THE_WINDOW :WINDOW ) is								--| LOT 6N : A SA PLACE ; SI ELLE DEVIENT LA
  T	 : NOYAU.TSK;										--| PREMIERE VISIBLE, L'ANCIENNE EST ETEINTE
  ANCIENNE : WINDOW;										--| ET DESACTIVEE, ELLE ALLUMEE ET ACTIVEE
begin
  if THE_WINDOW = null or else THE_WINDOW.all.all.O.VISIBLE
     or else not DANS_LA_LISTE( THE_WINDOW ) then
    return;											--| DEJA VISIBLE, TERMINER
  end if;
  T := THE_WINDOW.all.all.O.OWNER;
  ANCIENNE := ACTIVE_DE( T );
  MONTRE ( THE_WINDOW );
  CHANGE_D_ACTIVE ( T, ANCIENNE, TRUE );
end SHOW_WINDOW;
--|#################################################################################################
--|	PROCEDURE SHOW_HIDE				
procedure SHOW_HIDE ( THE_WINDOW :WINDOW; SHOW_FLAG :BOOLEAN ) is						--| LOT 6N : SANS ALLUMAGE NI ACTIVATION
begin												--| (INSIDE MACINTOSH I-285) ; CACHER PASSAIT
  if THE_WINDOW = null or else THE_WINDOW.all.all.O.VISIBLE = SHOW_FLAG					--| PAR HIDE_WINDOW
     or else not DANS_LA_LISTE( THE_WINDOW ) then
    return;
  end if;
  if SHOW_FLAG then
    MONTRE ( THE_WINDOW );
  else
    CACHE ( THE_WINDOW, FALSE );
  end if;
end SHOW_HIDE;
--|#################################################################################################
--|	PROCEDURE HILITE_WINDOW
procedure HILITE_WINDOW ( THE_WINDOW :WINDOW; F_HILITE :BOOLEAN ) is
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
begin
  if THE_WINDOW = null then return; end if;								--| LOT 6N : AVANT TOUT ACCES (LE renames DE
  if THE_WINDOW.all.all.O.HILITED = F_HILITE then return; end if;						--| LA FICHE LE PRECEDAIT)
  THE_WINDOW.all.all.O.HILITED := F_HILITE;
  SET_PORT ( PGFENETRES );
  PAINT_WHITE := FALSE; SAVE_UPDATE := FALSE;								--| NE PAS EFFACER LE CONTENU, NE PAS AJOUTER DE REGION DE MISE A JOUR
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );
  PAINT_ONE ( THE_WINDOW, PGFENETRES.all.all.O.CLIP_RGN );							--| REPEINDRE LE CADRE DE FENETRE
  PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;								--| RESTAURER LES BANNIERES PAR DEFAUT
  SET_PORT ( SAVE_PORT );
end HILITE_WINDOW;
--|#################################################################################################
--|	PROCEDURE BRING_TO_FRONT			
procedure BRING_TO_FRONT ( THE_WINDOW :WINDOW ) is							--| LOT 6N : L'ORDRE ET LE TRACE SEULEMENT, NI
  SAVE_PORT : constant GRAF_PORT := GET_PORT;								--| ALLUMAGE NI ACTIVATION (INSIDE MACINTOSH
  COUVERTE  : RGN_HDL;										--| I-286 ; UNE ACTIVATION ETAIT SIGNALEE)
begin
  if THE_WINDOW = null or else WINDOW( WIN_LIST ) = THE_WINDOW
     or else not DANS_LA_LISTE( THE_WINDOW ) then
    return;											--| ABSENTE, OU DEJA EN TETE : RIEN A FAIRE
  end if;
  COUVERTE := NEW_RGN;
  if THE_WINDOW.all.all.O.VISIBLE then									--| LA PARTIE COUVERTE PAR LES FENETRES DE
    PARTIE_VISIBLE ( THE_WINDOW, COUVERTE );								--| DEVANT, A REDESSINER
    DIFF_RGN ( THE_WINDOW.all.all.O.STRUC_RGN, COUVERTE, COUVERTE );
  end if;
  DETACHE ( THE_WINDOW ); ATTACHE ( THE_WINDOW, null );
  if THE_WINDOW.all.all.O.VISIBLE then
    PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
    PAINT_ONE ( THE_WINDOW, COUVERTE );									--| REPEINDRE CE QU'IL FAUT DE LA FENETRE
    TOUTES_VISIBILITES;
  end if;
  DISPOSE_RGN ( COUVERTE );
  SET_PORT ( SAVE_PORT );
end BRING_TO_FRONT;
--|#################################################################################################
--|	PROCEDURE SEND_BEHIND			
procedure SEND_BEHIND ( THE_WINDOW, BEHIND_WINDOW :WINDOW ) is						--| LOT 6N : NO_WINDOW : AU FOND (ELLE ETAIT
  T	  : NOYAU.TSK;										--| AMENEE DEVANT) ; LA FENETRE DE DEVANT
  ANCIENNE  : WINDOW;										--| RECULEE N'ETAIT PAS RETIREE DE LA TETE DE
  VUE	  : BOOLEAN;										--| LA LISTE (DES FENETRES ETAIENT PERDUES) ;
  SUIVANTE  : WINDOW;										--| SI LA PREMIERE VISIBLE CHANGE, L'ANCIENNE
  APRES_QUI : WINDOW := BEHIND_WINDOW;									--| EST ETEINTE ET DESACTIVEE, LA NOUVELLE
  AVANT, APRES, DIFF : RGN_HDL;									--| ALLUMEE ET ACTIVEE (INSIDE MACINTOSH I-286)
begin
  if THE_WINDOW = null or else THE_WINDOW = BEHIND_WINDOW or else not DANS_LA_LISTE( THE_WINDOW ) then
    return;
  end if;	
  if BEHIND_WINDOW = null then
    if THE_WINDOW.all.all.NEXT = null then return; end if;							--| DEJA AU FOND
    APRES_QUI := DERNIERE;
  else
    if not DANS_LA_LISTE( BEHIND_WINDOW ) then return; end if;
    if BEHIND_WINDOW.all.all.NEXT = WINS.HDL( THE_WINDOW ) then return; end if;					--| DEJA DERRIERE
  end if;	
  T := THE_WINDOW.all.all.O.OWNER;
  ANCIENNE := ACTIVE_DE( T );
  VUE := THE_WINDOW.all.all.O.VISIBLE;
  SUIVANTE := WINDOW( THE_WINDOW.all.all.NEXT );
  AVANT := NEW_RGN; APRES := NEW_RGN; DIFF := NEW_RGN;
  if VUE then PARTIE_VISIBLE ( THE_WINDOW, AVANT ); end if;							--| SA PARTIE VISIBLE AVANT
  DETACHE ( THE_WINDOW ); ATTACHE ( THE_WINDOW, APRES_QUI );
  if VUE then
    PARTIE_VISIBLE ( THE_WINDOW, APRES );								--| ET APRES
    PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
    DIFF_RGN ( APRES, AVANT, DIFF );									--| CE QU'ELLE MONTRE DE PLUS (AVANCEE)
    PAINT_ONE ( THE_WINDOW, DIFF );
    DIFF_RGN ( AVANT, APRES, DIFF );									--| CE QU'ELLE DECOUVRE (RECULEE)
    PAINT_BEHIND ( SUIVANTE, DIFF );
    TOUTES_VISIBILITES;
  end if;	
  DISPOSE_RGN ( AVANT ); DISPOSE_RGN ( APRES ); DISPOSE_RGN ( DIFF );
  CHANGE_D_ACTIVE ( T, ANCIENNE, TRUE );
end SEND_BEHIND;
--|#################################################################################################
--|	FUNCTION FRONT_WINDOW			
function FRONT_WINDOW return WINDOW is									--| LOT 6N : LA PREMIERE FENETRE VISIBLE DE LA
begin												--| TACHE COURANTE (UNE FENETRE CACHEE ETAIT
  return PREMIERE_VISIBLE( NOYAU.CUR_TSK );								--| RENDUE ; INSIDE MACINTOSH I-286)
end FRONT_WINDOW;
--|#################################################################################################
--|	PROCEDURE DRAW_GROW_ICON			
procedure DRAW_GROW_ICON ( THE_WINDOW :WINDOW ) is
  SAVE_PORT		: GRAF_PORT	:= GET_PORT;
  PGFCLIP		: RGN_HDL	:= PGFENETRES.all.all.O.CLIP_RGN;
begin
  SET_PORT  ( PGFENETRES );
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT ); CLIP_ABOVE ( THE_WINDOW );
  SECT_RGN  ( PGFCLIP, THE_WINDOW.all.all.O.CONT_RGN, PGFCLIP );
  CALL_DRAW ( THE_WINDOW, IN_GROW );							--| TRACER LES ATTRIBUTS D'AGRANDISSEMENT DE FENETRE	
  SET_PORT  ( SAVE_PORT );
end DRAW_GROW_ICON;
--|#################################################################################################



--|-------------------------------------------------------------------------------------------------
--|	MOUSE LOCATION				
--|-------------------------------------------------------------------------------------------------

--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE FIND_WINDOW			
procedure FIND_WINDOW ( THE_PT :POINT; WHICH_WINDOW :out WINDOW; PART :out WIN_ZONE ) is	--| LOT 5A : UN POINT DANS LA FENETRE D'UNE AUTRE TACHE
  FE		: WINS.HDL	:= WIN_LIST;							--| REND IN_SYS_WIN, ET LE BUREAU (POUR UN PROGRAMME)
  LIEU		: WIN_ZONE;									--| IN_DESK ; CETTE TACHE, OU LE BUREAU, DEVIENT LA
  use GLOBALES;										--| CANDIDATE_INTERACTIVE. LA COMMUTATION EST FAITE PAR
begin											--| GET_NEXT_EVENT SUR UN VRAI CLIC : PAS ICI, CAR LE
  if THE_PT.V <= MBAR_HEIGHT+1 then							--| BUREAU APPELLE AUSSI FIND_WINDOW PENDANT UN TIRAGE
    WHICH_WINDOW := null;
    PART := IN_MENU; 
    return;
  end if;	
  WHICH_WINDOW := null;									--| SI LE POINT N'EST DANS AUCUNE FENETRE, ON REND NULL
  PART := IN_DESK;									--| HYPOTHESE : LE POINT EST DANS LE BUREAU
  while FE /= null loop
    if FE.all.all.O.VISIBLE then									--| LOT 6N : UNE FENETRE CACHEE EST IGNOREE
      LIEU := CALL_HIT ( WINDOW(FE), THE_PT );
    else
      LIEU := IN_DESK;
    end if;
    if LIEU /= IN_DESK then								--| LE POINT TOMBE DANS LA FENETRE	
      if  FE.all.all.O.OWNER = NOYAU.CUR_TSK  then						--| SI LA FENETRE APPARTIENT A LA TACHE COURANTE
        WHICH_WINDOW := WINDOW(FE);							--| RENDRE LA FENETRE ET TERMINER
        PART := LIEU;
      else										--| C'EST UNE AUTRE TACHE QUI S'OCCUPE DE LA FENETRE
        CANDIDATE_INTERACTIVE := FE.all.all.O.OWNER;
        PART := IN_SYS_WIN;
      end if;	
      return;
    end if;
    FE:= FE.all.all.NEXT;								--| LE POINT N'EST PAS DANS CETTE FENETRE, PASSER A LA SUIVANTE	
  end loop;
  if  NOYAU.CUR_TSK /= FINDER_TSK  then							--| UN PROGRAMME A CLIQUE DANS LE BUREAU : LE BUREAU
    CANDIDATE_INTERACTIVE := FINDER_TSK;							--| EST CANDIDAT
  end if;	

end	FIND_WINDOW;
--|#################################################################################################
--| 	FUNCTION TRACKGOAWAY			
function  TRACK_GO_AWAY ( THE_WINDOW :WINDOW; THE_PT :POINT ) return BOOLEAN is
  SAVE_PORT		: GRAF_PORT	:= GET_PORT;
  DANSCASE		: BOOLEAN	:= FALSE;
  OLDPOINT		: POINT	:= (0,0);					--| INITIALISER OLDPOINT POUR FAIRE TRACER L'ETOILE DE LA CASE DE FERMETURE
  POINTSOURIS		: POINT	:= THE_PT;
  DHDV		: POINT;
  LIEU		: WIN_ZONE;

  TEST:INTEGER := 0;

begin
  SET_PORT  ( PGFENETRES );							--| SAUVER LE PORT COURANT ET PASSER AU PORT DU WINDOW MANAGER	
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );						--| REMETTRE LA DECOUPE DU GESTIONNAIRE DES FENETRES A SON PORT	
  loop
    DHDV := POINTSOURIS - OLDPOINT;							--| DIFFERENCE DE POSITION	
    if (DHDV.H /= 0) or (DHDV.V /= 0) then						--| SI L'ON A BOUGE
      LIEU := CALL_HIT ( THE_WINDOW, POINTSOURIS );						--| DEMANDER OÙ L'ON EST	
      if LIEU = IN_CLOSE then							--| DANS LA CASE DE FERMETURE	
        if not DANSCASE then							--| ON Y ETAIT PAS, ON Y EST MAINTENANT	
          CALL_DRAW ( THE_WINDOW, IN_CLOSE );						--| METTRE L'ETOILE	
          DANSCASE := TRUE;							--| INDIQUER QUE L'ON EST DANS LA CASE	
        end if;
      else								--| ON EST EN DEHORS	
        if DANSCASE then							--| SI L'ON Y ETAIT	
          CALL_DRAW ( THE_WINDOW, IN_CLOSE );						--| METTRE L'ETOILE	
          DANSCASE := FALSE;							--| INDIQUER QUE L'ON EST SORTI	
        end if;
      end if;
    end if;
    OLDPOINT := POINTSOURIS;
    POINTSOURIS := EVENTS.GET_MOUSE;							--| SUIVRE LA SOURIS
    exit when not EVENTS.WAIT_MOUSE_UP;							--| CONTINUER SI LE BOUTON EST TOUJOURS PRESSE	
  end loop;
  SET_PORT ( SAVE_PORT );							--| RESTAURER LE PORT COURANT	
  return DANSCASE;								--| RENDRE LE RESULTAT	
end TRACK_GO_AWAY;
--|#################################################################################################



--|-------------------------------------------------------------------------------------------------
--|	WINDOW MOVEMENT AND SIZING			
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	PROCEDURE MOVE_WINDOW
procedure MOVE_WINDOW ( THE_WINDOW :WINDOW; PT_GLOBAL :POINT; FRONT :BOOLEAN ) is 
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
  ORIGINE	  : POINT;										--| ORIGINE LOCALE, QUI PORTE LE DEFILEMENT DU CONTENU
  ANCIEN_HG : POINT;
  MAJ	  : RGN_HDL;
  BROUILLEE : RGN_HDL;
begin
  if THE_WINDOW = null then return; end if;
  if FRONT then SELECT_WINDOW ( THE_WINDOW ); end if;
  SAVE_OLD     ( THE_WINDOW );							--| CONSERVER LA STRUCTURE ET LE CONTENU AVANT DEPLACEMENT	
  SET_PORT ( THE_WINDOW.all.all.O.PORT );								--| PASSER AU PORT FENETRE
  ORIGINE := THE_WINDOW.all.all.O.PORT.all.all.O.PORT_RECT.TOP_LEFT;
  ANCIEN_HG := LOCAL_TO_GLOBAL ( ORIGINE );
  MOVE_PORT_TO ( PT_GLOBAL );										--| POUR DEPLACER CE PORT A SON NOUVEAU GLOBAL
  SET_ORIGIN ( ORIGINE );										--| LA RETABLIR (UNE FENETRE DEFILEE GARDE SA POSITION)
  MAJ := THE_WINDOW.all.all.O.UPDATE_RGN;
  OFFSET_RGN ( MAJ, PT_GLOBAL - ANCIEN_HG );								--| LOT 6N : LA MISE A JOUR, GLOBALE, SUIT LA
  SET_PORT ( SAVE_PORT );										--| FENETRE (ELLE ETAIT DECALEE DU COIN, PAS
  CALL_CALC ( THE_WINDOW );										--| DU DEPLACEMENT)
  if not THE_WINDOW.all.all.O.VISIBLE then								--| LOT 6N : UNE FENETRE CACHEE N'EST PAS
    SET_EMPTY_RGN ( OLDSTRUCTURE ); SET_EMPTY_RGN ( OLDCONTENT );						--| DESSINEE (SA PLACE ETAIT BLANCHIE ET
    return;											--| REPEINTE)
  end if;
  BROUILLEE := NEW_RGN;
  UNION_RGN ( OLDSTRUCTURE, THE_WINDOW.all.all.O.STRUC_RGN, BROUILLEE );					--| L'ANCIENNE STRUCTURE PLUS LA NOUVELLE
  SET_PORT ( PGFENETRES );
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );								--| REMETTRE LE CLIP AU MAX
  CLIP_ABOVE ( THE_WINDOW );										--| ENLEVER LES REGIONS DE FENETRES COUVRANTES
  FILL_RGN ( BROUILLEE, PAT_WHITE );									--| BLANCHIR LA REGION BROUILLEE
  SET_PORT ( SAVE_PORT );
  SET_EMPTY_RGN ( OLDSTRUCTURE ); SET_EMPTY_RGN ( OLDCONTENT );
  PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
  PAINT_BEHIND ( THE_WINDOW, BROUILLEE );								--| REPEINDRE LA FENETRE ET AU DESSOUS
  CALC_VIS_BEHIND ( THE_WINDOW, BROUILLEE );								--| RECALCULER LA VISIBILITE
  DISPOSE_RGN ( BROUILLEE );
end MOVE_WINDOW;
--|#################################################################################################
--|	PROCEDURE DRAG_WINDOW
procedure DRAG_WINDOW ( THE_WINDOW :WINDOW; START_PT :POINT; BOUNDS_RECT :RECT ) is				--| START_PT EN COORDONNEES GLOBALES (EVT.WHERE)
  SAVE_PORT   : constant GRAF_PORT := GET_PORT;
  CONTOUR	    : RGN_HDL;
  OFFSETPOINT		: POINT;
begin
  if not GLOBALES.CUR_MODIFIERS( ALT ) then								--| AVEC COMMANDE, ELLE N'EST PAS CHOISIE
    SELECT_WINDOW ( THE_WINDOW );
  end if;
  SET_PORT ( PGFENETRES );										--| AU PORT DU GESTIONNAIRE DES FENETRES
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );
  CONTOUR := NEW_RGN;										--| LOT 6N : ALLOUE AVANT DE LIRE LA FICHE
  COPY_RGN ( THE_WINDOW.all.all.O.STRUC_RGN, CONTOUR );							--| LE CONTOUR DE LA FENETRE A TIRER
  OFFSETPOINT := DRAG_GRAY_RGN ( CONTOUR, GLOBAL_TO_LOCAL ( START_PT ), BOUNDS_RECT, BOUNDS_RECT, NO_CONSTRAINT, NULL_ADDRESS );
  DISPOSE_RGN ( CONTOUR );
  if OFFSETPOINT /= (-32768,-32768) and then ( (OFFSETPOINT.H /= 0) or (OFFSETPOINT.V /= 0) ) then
    declare
      HG_GLOBAL : POINT;
    begin
      SET_PORT ( THE_WINDOW.all.all.O.PORT );								--| LIEU GLOBAL DU POINT HAUT GAUCHE DE LA FENETRE
      HG_GLOBAL := LOCAL_TO_GLOBAL ( THE_WINDOW.all.all.O.PORT.all.all.O.PORT_RECT.TOP_LEFT );
      SET_PORT ( PGFENETRES );
      MOVE_WINDOW ( THE_WINDOW, HG_GLOBAL+OFFSETPOINT, FALSE );
    end;
  end if;
  SET_PORT ( SAVE_PORT );							--| RESTAURER LE PORT COURANT	
end DRAG_WINDOW;
--|#################################################################################################
--|	FUNCTION GROW_WINDOW
function GROW_WINDOW ( THE_WINDOW :WINDOW; START_PT :POINT; SIZE_RECT :RECT ) return POINT is			--| LOT 6N : LA TAILLE EST CELLE DU DEPART
  SAVE_PORT : constant GRAF_PORT := GET_PORT;								--| PLUS LE DEPLACEMENT DE LA SOURIS DEPUIS
  RPG	  : constant RECT := THE_WINDOW.all.all.O.PORT.all.all.O.PORT_RECT;					--| START_PT, BORNEE PAR SIZE_RECT (INSIDE
  DEPART	  : constant POINT := RPG.BOT_RIGHT - RPG.TOP_LEFT;						--| MACINTOSH I-289). ELLE ETAIT CUMULEE PAS
  ACTUELLE  : POINT := DEPART;									--| A PAS ET BORNEE A CHAQUE PAS : UNE SOURIS
  VOULUE	  : POINT;										--| PASSEE AU-DELA DU MAXIMUM NE RETROUVAIT
  P	  : POINT;										--| PLUS LE COIN DE LA FENETRE. ELLE EST
												--| RENDUE MEME SI ELLE NE CHANGE PAS (ECART)
  function BORNE ( X, MIN, MAX :SHORT ) return SHORT is
  begin
    if X > MAX then return MAX; end if;
    if X < MIN then return MIN; end if;
    return X;
  end BORNE;
begin
  CALL_GROW ( THE_WINDOW  );							--| TRACER LE CONTOUR DE CROISSANCE	
  loop
    P := GET_MOUSE;											--| SUIVRE LA SOURIS
    VOULUE := ( V=> BORNE( DEPART.V + P.V - START_PT.V, SIZE_RECT.TOP_LEFT.V, SIZE_RECT.BOT_RIGHT.V ),
                H=> BORNE( DEPART.H + P.H - START_PT.H, SIZE_RECT.TOP_LEFT.H, SIZE_RECT.BOT_RIGHT.H ) );
    if VOULUE /= ACTUELLE then
      CALL_GROW ( THE_WINDOW );							--| EFFACER LE CONTOUR DE CROISSANCE
      SET_PORT ( THE_WINDOW.all.all.O.PORT ); PORT_SIZE ( VOULUE ); SET_PORT ( SAVE_PORT );			--| LA TAILLE DU PORT, JUSTE POUR LE CONTOUR
      CALL_GROW ( THE_WINDOW );							--| RETRACER LE CONTOUR DE CROISSANCE	
      ACTUELLE := VOULUE;
    end if;
    exit when  (not EVENTS.WAIT_MOUSE_UP);						--| CONTINUER SI LE BOUTON EST TOUJOURS PRESSE
  end loop;	
  CALL_GROW ( THE_WINDOW );							--| EFFACER LE CONTOUR DE CROISSANCE	
  SET_PORT ( THE_WINDOW.all.all.O.PORT ); PORT_SIZE ( DEPART );						--| RESTITUER LA TAILLE INITIALE DU PORT
  SET_PORT      ( SAVE_PORT );							--| RESTAURER LE PORT COURANT	
  return ACTUELLE;
end GROW_WINDOW;


--|-------------------------------------------------------------------------------------------
--|	PROCEDURE LOCALIZE
procedure LOCALIZE ( RG :in out RGN_HDL; DU_PORT :GRAF_PORT ) is
  PORT		: GRAF_REC	renames DU_PORT.all.all.O;
begin
  OFFSET_RGN ( RG, PORT.PORT_BITS.BOUNDS.TOP_LEFT );
end;
--|-------------------------------------------------------------------------------------------
--|	PROCEDURE GLOBALIZE
procedure GLOBALIZE ( RG :in out RGN_HDL; DU_PORT :GRAF_PORT ) is
  PORT		: GRAF_REC	renames DU_PORT.all.all.O;
begin
  OFFSET_RGN ( RG, -PORT.PORT_BITS.BOUNDS.TOP_LEFT );
end;
--|#################################################################################################
--|	PROCEDURE SIZE_WINDOW
procedure SIZE_WINDOW ( THE_WINDOW :WINDOW; WIDTH_HEIGHT :POINT; F_UPDATE :BOOLEAN ) is
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
  VAR_CODE  : SHORT;
  RP	  : RECT;
begin
  if THE_WINDOW = null then return; end if;
  VAR_CODE := SHORT( THE_WINDOW.all.all.O.VAR_CODE );
  RP := THE_WINDOW.all.all.O.PORT.all.all.O.PORT_RECT;
  if RP.BOT_RIGHT - RP.TOP_LEFT = WIDTH_HEIGHT then return; end if;						--| RIEN A FAIRE SI L'ON NE CHANGE PAS LES DIMENSIONS
  SET_PORT ( THE_WINDOW.all.all.O.PORT );								--| LOT 6N : LES INVALIDATIONS DANS LE PORT DE
  if VAR_CODE = DOCUMENT and F_UPDATE then								--| LA FENETRE (ELLES SE FAISAIENT DANS LE
    INVAL_RECT ( ( ( V=> RP.TOP_LEFT.V, H=> RP.BOT_RIGHT.H - SCROLLER_WIDTH - 1 ), RP.BOT_RIGHT ) );		--| PORT COURANT, PEUT-ETRE CELUI D'UNE AUTRE
    INVAL_RECT ( ( ( H=> RP.TOP_LEFT.H, V=> RP.BOT_RIGHT.V - SCROLLER_WIDTH - 1 ), RP.BOT_RIGHT ) );		--| FENETRE) : LES BARRES ET LA CASE DE RETAILLE
  end if;
  SAVE_OLD  ( THE_WINDOW );							--| CONSERVER STRUCRGN ET CONTRGN D'AVANT MODIFICATION	
  PORT_SIZE ( WIDTH_HEIGHT );							--| RETAILLER LE PORT
  SET_PORT  ( SAVE_PORT );
  CALL_CALC ( THE_WINDOW );										--| RECALCULER LES REGIONS DE LA FENETRE
  if not THE_WINDOW.all.all.O.VISIBLE then								--| CACHEE : RIEN A DESSINER
    SET_EMPTY_RGN ( OLDSTRUCTURE ); SET_EMPTY_RGN ( OLDCONTENT );
    return;
  end if;
  declare
    INTACTE    : RGN_HDL := NEW_RGN;									--| LA PARTIE INTACTE, EN COORDONNEES GLOBALES
    COMPLEMENT : RGN_HDL := NEW_RGN;									--| LE COMPLEMENT DE MISE A JOUR
    BROUILLEE  : RGN_HDL := NEW_RGN;
    AVANT	     : RGN_HDL := NEW_RGN;									--| LA MISE A JOUR D'AVANT (F_UPDATE FAUX)
    MAJ	     : RGN_HDL := THE_WINDOW.all.all.O.UPDATE_RGN;
    CONT	     : RGN_HDL := THE_WINDOW.all.all.O.CONT_RGN;
    STRUC	     : RGN_HDL := THE_WINDOW.all.all.O.STRUC_RGN;
  begin
    COPY_RGN ( MAJ, AVANT );
    if (VAR_CODE = DOCUMENT) then									--| LES BARRES ET LA CASE NE SONT PAS INTACTES :
      CONT.all.all.E.BOT_RIGHT := CONT.all.all.E.BOT_RIGHT - (SCROLLER_WIDTH + 1, SCROLLER_WIDTH + 1);		--| LE CONT_RGN, UN RECTANGLE, REDUIT POUR LE CALCUL
    end if;
    SECT_RGN ( CONT, OLDCONTENT, INTACTE );								--| SI L'ON AGRANDIT, C'EST OLDCONTENT, SI L'ON RETRECIT C'EST CONTRGN
    if (VAR_CODE = DOCUMENT) then
      CONT.all.all.E.BOT_RIGHT := CONT.all.all.E.BOT_RIGHT + (SCROLLER_WIDTH + 1, SCROLLER_WIDTH + 1);
    end if;
    DIFF_RGN ( CONT, INTACTE, COMPLEMENT );								--| LE NOUVEAU CONTENU MOINS LA PARTIE INTACTE
    DIFF_RGN ( INTACTE, MAJ, INTACTE );									--| MOINS CE QUI EST DEJA EN MISE A JOUR
    UNION_RGN ( MAJ, COMPLEMENT, MAJ );									--| MISE A JOUR AUGMENTEE DU COMPLEMENT
    UNION_RGN ( OLDSTRUCTURE, STRUC, BROUILLEE );								--| LA REUNION DES STRUCTURES
    DIFF_RGN ( BROUILLEE, INTACTE, BROUILLEE );								--| MOINS LA PARTIE INTACTE
    SET_EMPTY_RGN ( OLDSTRUCTURE ); SET_EMPTY_RGN ( OLDCONTENT );
    PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
    PAINT_BEHIND ( THE_WINDOW, BROUILLEE );
    CALC_VIS_BEHIND ( THE_WINDOW, BROUILLEE );
    if not F_UPDATE then										--| LOT 6N : F_UPDATE FAUX, LA MISE A JOUR DE
      SECT_RGN ( AVANT, CONT, MAJ );									--| LA FENETRE N'EST PAS AUGMENTEE (INSIDE
    end if;											--| MACINTOSH I-290 ; F_UPDATE ETAIT IGNORE)
    DISPOSE_RGN ( INTACTE ); DISPOSE_RGN ( COMPLEMENT ); DISPOSE_RGN ( BROUILLEE ); DISPOSE_RGN ( AVANT );
  end;
end SIZE_WINDOW;
--|#################################################################################################



--|-------------------------------------------------------------------------------------------------
--|	MISE A JOUR
--|-------------------------------------------------------------------------------------------------
--|#################################################################################################
--|	PROCEDURE INVAL_RECT
procedure INVAL_RECT ( BAD_RECT :RECT ) is
  BADRGN		: RGN_HDL	:= NEW_RGN;
begin
  RECT_RGN ( BADRGN, BAD_RECT ); INVAL_RGN ( BADRGN ); DISPOSE_RGN ( BADRGN );
end;
--|#################################################################################################
--|	PROCEDURE INVAL_RGN
procedure INVAL_RGN ( BAD_RGN :RGN_HDL ) is
  TEMPRGN		: RGN_HDL	:= NEW_RGN;					--| ALLOUER UNE REGION TEMPORAIRE POUR EVITER DE MODIFIER RGNINVALIDE
  PC		: GRAF_PORT	:= GET_PORT ;					--| POUR REFERENCE RAPIDE
begin
  if PC = PGFENETRES then							--| SI L'ON EST SUR LE BUREAU ET NON DANS UNE FENETRE	
    SECT_RGN    ( BAD_RGN, DESK_CONTENT, TEMPRGN );						--| RESTREINDRE LA REGION INVALIDE AU CONTENU DU BUREAU EN COORDONNEES LOCALES	
    UNION_RGN   ( DESK_UPDATE, TEMPRGN, DESK_UPDATE );						--| RETIRER LA REGION VALIDE DE LA REGION DE MISE A JOUR DU BUREAU	
    DISPOSE_RGN ( TEMPRGN );							--| LIBERER LA REGION TEMPORAIRE	
  else
    declare
      use WINS, GRAF_PORTS;
      WP		: WINS.HDL	:= WIN_LIST;					--| POINTER LE DEBUT DE LA LISTE DES FENETRES	
    begin
      while (WP /= null)
	and then GRAF_PORTS."/="( WP.all.all.O.PORT, PC) loop					--| SI LA FIN DE LA LISTE OU LA FENETRE CHERCHEE EST RENCONTREE, TERMINER
        WP := WP.all.all.NEXT;							--| SINON PASSER A LA FENETRE SUIVANTE	
      end loop;
      if WP /= null then							--| ON A TROUVE LA FENETRE	
        if WP.all.all.O.UPDATE_RGN = null then WP.all.all.O.UPDATE_RGN := NEW_RGN; end if;				--| ALLOUER UNE UPDATERGN S'IL N'Y EN A PAS	
        LOCALIZE  ( WP.all.all.O.CONT_RGN, WP.all.all.O.PORT );					--| METTRE LA REGION DE CONTENU EN COORDONNEES LOCALES	
        SECT_RGN  ( BAD_RGN, WP.all.all.O.CONT_RGN, TEMPRGN );					--| RESTREINDRE LA REGION INVALIDE AU CONTENU DE LA FENETRE (CALCUL EN COORDONNEES LOCALES)	
        GLOBALIZE ( WP.all.all.O.CONT_RGN, WP.all.all.O.PORT );					--| REMETTRE LA REGION DE CONTENU A SON ETAT NORMAL EN COORDONNEES GLOBALES	
        GLOBALIZE ( TEMPRGN, WP.all.all.O.PORT );								--| LA PARTIE INVALIDE EN COORDONNEES GLOBALES
        declare
          MAJ : RGN_HDL := WP.all.all.O.UPDATE_RGN;							--| LOT 6N : PAR UNE COPIE DE LA POIGNEE
        begin
          UNION_RGN ( TEMPRGN, MAJ, MAJ );								--| ACCUMULER DANS LA REGION DE MISE A JOUR, GLOBALE
        end;
      end if;
    end;
  end if;
  DISPOSE_RGN ( TEMPRGN );							--| LIBERER LA REGION TEMPORAIRE	
end INVAL_RGN;
--|#################################################################################################
--|	PROCEDURE VALID_RECT
procedure VALID_RECT ( GOOD_RECT :RECT ) is
  GOODRGN		: RGN_HDL	:= NEW_RGN;
begin
  RECT_RGN ( GOODRGN, GOOD_RECT ); VALID_RGN ( GOODRGN ); DISPOSE_RGN ( GOODRGN );
end;
--|#################################################################################################
--|	PROCEDURE VALID_RGN
procedure VALID_RGN ( GOOD_RGN :RGN_HDL ) is
  TEMPRGN	: RGN_HDL	:= NEW_RGN;									--| ALLOUER UNE REGION TEMPORAIRE POUR EVITER DE MODIFIER RGNVALIDE
  PC	: GRAF_PORT	:= GET_PORT ;								--| POUR REFERENCE RAPIDE
begin
  if PC = PGFENETRES then										--| SI L'ON EST SUR LE BUREAU ET NON DANS UNE FENETRE
    SECT_RGN ( GOOD_RGN, DESK_CONTENT, TEMPRGN);								--| RESTREINDRE LA REGION INVALIDE AU CONTENU DU BUREAU EN COORDONNEES LOCALES
    DIFF_RGN ( DESK_UPDATE, TEMPRGN, DESK_UPDATE);							--| RETIRER LA REGION VALIDE DE LA REGION DE MISE A JOUR DU BUREAU
  else
    declare
      use GRAF_PORTS;
      W	:WINS.HDL	:= WIN_LIST;									--| POINTER LE DEBUT DE LA LISTE DES FENETRES
    begin
      while WINS."/="( W, null ) and then GRAF_PORTS."/="( W.all.all.O.PORT, PC) loop				--| SI LA FIN DE LA LISTE OU LA FENETRE CHERCHEE EST RENCONTREE, TERMINER
        W := W.all.all.NEXT;							--| SINON PASSER A LA FENETRE SUIVANTE	
      end loop;
      if W /= null then							--| ON A TROUVE LA FENETRE
        if W.all.all.O.UPDATE_RGN = null then W.all.all.O.UPDATE_RGN := NEW_RGN; end if;				--| ALLOUER UNE UPDATERGN S'IL N'Y EN A PAS	
        LOCALIZE ( W.all.all.O.CONT_RGN, W.all.all.O.PORT );					--| METTRE LA REGION DE CONTENU EN COORDONNEES LOCALES	
        SECT_RGN ( GOOD_RGN, W.all.all.O.CONT_RGN, TEMPRGN );					--| RESTREINDRE LA REGION VALIDEE AU CONTENU DE LA FENETRE EN COORDONNEES GLOBALES	
        GLOBALIZE ( W.all.all.O.CONT_RGN, W.all.all.O.PORT );					--| REMETTRE LA REGION DE CONTENU A SON ETAT NORMAL EN COORDONNEES GLOBALES	
        GLOBALIZE ( TEMPRGN, W.all.all.O.PORT );								--| LA PARTIE VALIDE EN COORDONNEES GLOBALES
        declare
          MAJ : RGN_HDL := W.all.all.O.UPDATE_RGN;							--| LOT 6N : PAR UNE COPIE DE LA POIGNEE
        begin
          DIFF_RGN ( MAJ, TEMPRGN, MAJ );								--| LA RETIRER DE LA REGION DE MISE A JOUR, GLOBALE
        end;
      end if;
    end;
  end if;
  DISPOSE_RGN ( TEMPRGN );							--| LIBERER LA REGION TEMPORAIRE	
end VALID_RGN;
--|#################################################################################################
--|	PROCEDURE BEGIN_UPDATE			
procedure BEGIN_UPDATE ( THE_WINDOW :WINDOW ) is
  HVIS, HUPD		: RGN_HDL;
begin
  UPDATE_SAVE_PORT := GET_PORT ;							--| GARER LE PORT COURANT AVANT MISE A JOUR
  if THE_WINDOW /= null then							--| MISE A JOUR POUR UNE FENETRE	
    SET_PORT ( THE_WINDOW.all.all.O.PORT );						--| SE METTRE SUR LE PORT A REDESSINER	
    VIS_RGN_SAVE := THE_WINDOW.all.all.O.PORT.all.all.O.VIS_RGN;					--| GARER LA RGN_HDLDEVISIBILITE D'ORIGINE
    HVIS := NEW_RGN;
    THE_WINDOW.all.all.O.PORT.all.all.O.VIS_RGN := HVIS; 						--| REMPLACER LA RGN_HDLDEVISIBILITE PAR UNE NEUVE	
    HUPD := THE_WINDOW.all.all.O.UPDATE_RGN;
    if HUPD /= null then LOCALIZE( HUPD, THE_WINDOW.all.all.O.PORT ); end if;					--| GLOBALE : EN LOCAL POUR LA DECOUPE (ELLE EST VIDEE ENSUITE)
    CLIP_ABOVE ( THE_WINDOW );							--| DECOUPE AUTOUR D'EVENTUELLES FENETRES AU DESSUS	
  else								--| THEWINDOW EST NULL, ON TRAVAILLE SUR LE FOND DU BUREAU	
    SET_PORT ( PGFENETRES );							--| PASSER AU PORT DU WINDOW MANAGER	
    VIS_RGN_SAVE := PGFENETRES.all.all.O.VIS_RGN;						--| GARER LA RGN_HDLDEVISIBILITE D'ORIGINE
    HVIS := NEW_RGN;
    PGFENETRES.all.all.O.VIS_RGN := HVIS;						--| LA REMPLACER LA RGN_HDLDEVISIBILITE PAR UNE NEUVE	
    HUPD := DESK_UPDATE;
    CLIP_ABOVE  ( null );							--| DECOUPE AUTOUR D'EVENTUELLES FENETRES AU DESSUS	
  end if;
  SECT_RGN      ( VIS_RGN_SAVE, HUPD, HVIS );						--| METTRE LA RGN_HDLDEVISIBILITE A L'INTERSECTION DE LA RGN_HDLDEVISIBILITE D'ORIGINE ET DE LA REGION DE MISE A JOUR	
  SET_EMPTY_RGN ( HUPD );							--| VIDER L'UPDATERGN	
end BEGIN_UPDATE;
--|#################################################################################################
--|	PROCEDURE END_UPDATE			
procedure END_UPDATE ( THE_WINDOW :WINDOW ) is
begin
  if THE_WINDOW /= null then
    declare
      VIS		: RGN_HDL	:= THE_WINDOW.all.all.O.PORT.all.all.O.VIS_RGN;
    begin
      DISPOSE_RGN ( VIS );							--| ENLEVER LA RGN_HDLDEVISIBILITE MODIFIEE AU BEGINUPDATE
      THE_WINDOW.all.all.O.PORT.all.all.O.VIS_RGN := VIS_RGN_SAVE;					--| REMETTRE LA RGN_HDLDEVISIBILITE D'ORIGINE	
    end;
  else								--| THEWINDOW EST NULL, ON TRAVAILLE SUR LE FOND DU BUREAU	
    declare
      VIS		: RGN_HDL	:= PGFENETRES.all.all.O.VIS_RGN;
    begin DISPOSE_RGN ( VIS ); end;							--| ENLEVER LA RGN_HDLDEVISIBILITE MODIFIEE AU BEGINUPDATE
      PGFENETRES.all.all.O.VIS_RGN := VIS_RGN_SAVE;						--| REMETTRE LA RGN_HDLDEVISIBILITE D'ORIGINE	
  end if;
  SET_PORT ( UPDATE_SAVE_PORT );							--| REMETTRE LE PORT EN COURS AVANT LA MISE A JOUR	
end END_UPDATE;
--|#################################################################################################



--|-------------------------------------------------------------------------------------------------
--|	MISCELLANEOUS ROUTINES			
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	PROCEDURE IMAGEFENETRE			
procedure SET_WINDOW_PIC ( THE_WINDOW :WINDOW; PIC : PIC_HDL ) is
begin
  THE_WINDOW.all.all.O.WINDOW_PIC := PIC; 
end;
--|#################################################################################################
--|	FUNCTION IMAGEFENETRE			
function GET_WINDOW_PIC ( THE_WINDOW :WINDOW ) return PIC_HDL is 
begin 
  return THE_WINDOW.all.all.O.WINDOW_PIC;
end;
--|#################################################################################################
--|	FUNCTION PINRECT				
function PIN_RECT ( R :RECT; PT :POINT ) return POINT is							--| LOT 6N : LE POINT LE PLUS PROCHE DANS R ;
  CONFINE : POINT := PT;										--| LES BORDS DROIT ET BAS SONT DEHORS (UN
begin												--| POINT SUR CES BORDS RESTAIT DEHORS)
  if  (PT.H < R.TOP_LEFT.H)   then  CONFINE.H:= R.TOP_LEFT.H;       end if;
  if (PT.H >= R.BOT_RIGHT.H) then CONFINE.H:= R.BOT_RIGHT.H - 1; end if;
  if  (PT.V < R.TOP_LEFT.V)   then  CONFINE.V:= R.TOP_LEFT.V;       end if;
  if (PT.V >= R.BOT_RIGHT.V) then CONFINE.V:= R.BOT_RIGHT.V - 1; end if;
  return CONFINE;
end PIN_RECT;
--|#################################################################################################
--|	FUNCTION DRAG_GRAY_RGN			
function DRAG_GRAY_RGN ( THE_RGN :RGN_HDL; START_PT :POINT; LIMIT_RECT, SLOP_RECT :RECT; AXIS :CONSTRAINT; ACTION_PROC :ADDRESS ) return POINT is
  PENS		: PEN_STATE	:= GET_PEN_STATE;					--| SAUVER L'ETAT DE PLUME DU PORT COURANT
  DH, DV		: SHORT;
  RG		: RGN_HDL;
  HOTPOINT		: POINT;						--| POINT ACTIF EN COORDONNEES LOCALES DU PORT COURANT
  OLDPINPOINT		: POINT	:= PIN_RECT ( LIMIT_RECT, START_PT );				--| POINT CONTRAINT INITIAL
  PINPOINT		: POINT;
  RGNON		: BOOLEAN	:= TRUE;
  OUTSLOP		: BOOLEAN	:= FALSE;
  REMETTRERGN		: BOOLEAN	:= FALSE;
  DECALAGE		: POINT;
begin 
  PEN_PAT ( GLOBALES.DRAG_PATTERN ); PEN_MODE ( NOT_SRC_XOR ); PEN_SIZE( 1, 1 );					--| TRACE EN INVERSION GRISE DE TAILLE 1
  COPY_RGN ( THE_RGN, RG );	
  FRAME_RGN ( RG );								--| TRACER LE CONTOUR	

  loop
    HOTPOINT := GET_MOUSE;
    HOTPOINT := GLOBAL_TO_LOCAL ( HOTPOINT );						--| METTRE LE LIEU SOURIS EN COORDONNEES LOCALES DU PORT COURANT	
    if not PT_IN_RECT ( HOTPOINT, SLOP_RECT ) then						--| LA SOURIS EST HORS DU RECTANGLE DE NON EVANOUISSEMENT	
      if RGNON then FRAME_RGN ( RG ); RGNON := FALSE; end if;					--| EFFACER LE CONTOUR S'IL ETAIT TRACE	
      OUTSLOP := TRUE;							--| ON EST HORS DU SLOPRECT	
    else								--| LA SOURIS EST DANS LE RECTANGLE DE NON EVANOUISSEMENT	
      if OUTSLOP then FRAME_RGN ( RG ); RGNON := TRUE; end if;					--| ON VIENT DE RENTRER DANS LA ZONE DE TRACE, REMETTRE LE CONTOUR	
      OUTSLOP := FALSE;							--| ON EST DANS LE SLOPRECT	
      PINPOINT := PIN_RECT ( LIMIT_RECT, HOTPOINT );						--| CONFINER LE POINT A LIMITRECT	
      if  (AXIS = H_AXIS_ONLY)  then  DV := 0; 
      else  DV := PINPOINT.V - OLDPINPOINT.V;  end if;						--| CONTRAINDRE LE DEPLACEMENT SUIVANT H	
      if  (AXIS = V_AXIS_ONLY)  then  DH:= 0; 
      else  DH:= PINPOINT.H - OLDPINPOINT.H;  end if;						--| CONTRAINDRE LE DEPLACEMENT SUIVANT V	
      if  (DH /= 0)  or  (DV /= 0)  then							--| S'IL Y A DEPLACEMENT, TRAITER LA REGION INDICATRICE	
        if  RGNON  then  FRAME_RGN ( RG );  end if;						--| EFFACER LE CONTOUR S'IL ETAIT TRACE	
        OFFSET_RGN ( RG, (V=> DV, H=> DH) );						--| DECALER LE CONTOUR	
        REMETTRERGN := TRUE;							--| LE CONTOUR EST A RETRACER APRES L'ACTION PERIODIQUE (QUI POURRAIT FAIRE DU TRACE ET TROUBLER LE CONTOUR EN XOR)	
        OLDPINPOINT := PINPOINT;							--| MEMORISER L'ANCIEN POINT	
      end if;
    end if;
--|	DANS TOUS LES CAS DE FIGURE	
    if ACTION_PROC /= NULL_ADDRESS then							--| S'IL Y A UNE ACTION, LA FAIRE PENDANT QUE LA REGION EST EFFACEE AU CAS OÙ IL Y AURAIT DU TRACE
      declare
        procedure ACTION;							--| MODELE DE LA PROCEDURE D'ACTION
        pragma INTERFACE ( ADA, ACTION );						--| DECLARER COMME INTERFACEE
        for ACTION use at ACTION_PROC; 
      begin
        ACTION;
      end;
    end if;	
    if REMETTRERGN then							--| SI LE CONTOUR A ETE ETEINT A LA SUITE D'UN MOUVEMENT DANS LE SLOPRECT	
      FRAME_RGN ( RG );							--| (RE)TRACER LE CONTOUR	
      RGNON := TRUE;	REMETTRERGN := FALSE;					--| LE CONTOUR EST TRACE ET N'EST PLUS A RETRACER ENCORE	
    end if;
    exit when not EVENTS.WAIT_MOUSE_UP;							--| CONTINUER SI LE BOUTON EST TOUJOURS PRESSE
  end loop;	

  if RGNON then FRAME_RGN ( RG ); RGNON := FALSE; end if;						--| EFFACER LE CONTOUR S'IL ETAIT TRACE	
  if OUTSLOP then DECALAGE := (-32768, -32768);
  else
    DECALAGE := OLDPINPOINT - PIN_RECT ( LIMIT_RECT, START_PT );						--| DEPLACEMENT DU CONTOUR, CONTRAINT PAR LIMIT_RECT ET
    if AXIS = H_AXIS_ONLY then DECALAGE.V := 0; end if;							--| PAR L'AXE, COMME DragGrayRgn (C'ETAIT LE DEPLACEMENT
    if AXIS = V_AXIS_ONLY then DECALAGE.H := 0; end if;							--| BRUT DU POINTEUR)
  end if;
  SET_PEN_STATE ( PENS );							--| RESTAURER L'ETAT DE PLUME DU PORT COURANT	
  DISPOSE_RGN   ( RG );
  return DECALAGE;
end DRAG_GRAY_RGN;
--|#################################################################################################


--|-------------------------------------------------------------------------------------------------
--|	BAS NIVEAU
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	FUNCTION CHECK_UPDATE			
procedure CHECK_UPDATE ( THE_EVENT :out EVENT_RECORD ) is
--  function TO_LONG is new UNCHECKED_CONVERSION( WINDOW, LONG );
  WP		: WINS.HDL	:= WIN_LIST;
  NIL_EVENT	: EVENT_RECORD	:= (NULL_EVENT, 0, null, CALENDAR.CLOCK, GET_MOUSE, GLOBALES.CUR_MODIFIERS);	--| INITIALISE A WHAT = NULL_EVENT
  use PICTURES;
begin
  THE_EVENT := NIL_EVENT;
  while WP /= null loop							--| SI LA FIN DE LA LISTE EST RENCONTREE, TERMINER	
  if WP.all.all.O.VISIBLE and then WP.all.all.O.OWNER = NOYAU.CUR_TSK						--| LES FENETRES DE LA TACHE COURANTE SEULEMENT (COMME
     and then RGNS."/="( WP.all.all.O.UPDATE_RGN, null )							--| FRONT_WINDOW) : UNE APPLICATION NE VOIT PAS CELLES DU BUREAU
     and then not EMPTY_RGN ( WP.all.all.O.UPDATE_RGN ) then
      if WP.all.all.O.WINDOW_PIC /= null then						--| LA FENETRE A UNE IMAGE A REDESSINER	
        null;
      else								--| IL N'Y A PAS D'IMAGE	
        THE_EVENT := (	WHAT	=> UPDATE_EVENT,
	VALUE	=> 0,
	MESSAGE	=> WINS.TO_HDL( WINS.HDL( WINDOW( WP ) ) ),
	TIME	=> CALENDAR.CLOCK,
	WHERE	=> GET_MOUSE,
	MODIF	=> GLOBALES.CUR_MODIFIERS
	);
        return;
      end if;
    end if;
    WP := WP.all.all.NEXT;							--| SINON PASSER A LA FENETRE SUIVANTE	
  end loop;
  if NOYAU.CUR_TSK = GLOBALES.FINDER_TSK and then not EMPTY_RGN ( DESK_UPDATE ) then				--| LE FOND DU BUREAU EST L'AFFAIRE DU BUREAU
    THE_EVENT := (	WHAT	=> UPDATE_EVENT,
	VALUE	=> 0,
	MESSAGE	=> null,
	TIME	=> CALENDAR.CLOCK,
	WHERE	=> GET_MOUSE,
  	MODIF	=> GLOBALES.CUR_MODIFIERS
	);
  end if;
end CHECK_UPDATE;
--|#################################################################################################
--|	PROCEDURE CLIP_ABOVE			
procedure CLIP_ABOVE ( THE_WINDOW :WINDOW ) is
  SAVE_PORT		: GRAF_PORT	:= GET_PORT ;
  HRGPORT		: RGN_HDL	:= NEW_RGN;
  WP		: WINS.HDL	:= WIN_LIST;
  PGFCLIP		: RGN_HDL	:= PGFENETRES.all.all.O.CLIP_RGN;
begin
  SET_PORT    ( PGFENETRES );							--| GARER LE PORT COURANT ET PASSER AU PORT DU WINDOWMANAGER	
  RECT_RGN    ( HRGPORT, PGFENETRES.all.all.O.PORT_RECT );						--| FAIRE UNE REGION DU WINDOW MANAGER CADREPORT	
  SECT_RGN    ( HRGPORT, PGFCLIP, PGFCLIP );						--| REDUIRE LE CLIP ACTUEL AU CADREPORT	
  DISPOSE_RGN ( HRGPORT );							--| SE DEBARASSER DE LA REGION DU CADREPORT DEVENUE INUTILE	

  while (WP /= null) and (WINDOW(WP) /= THE_WINDOW) loop						--| SI LA FIN DE LA LISTE OU LA FENETRE DONNEE EST RENCONTREE, TERMINER	
    if WP.all.all.O.VISIBLE then
      CALL_CALC ( WINDOW(WP) );							--| CALCULER LES REGIONS DE LA FENETRE	
      DIFF_RGN  ( PGFCLIP, WP.all.all.O.STRUC_RGN, PGFCLIP );					--| RETIRER DU RGN_HDLDEDECOUPE FENETRAGE	
    end if;
    WP := WP.all.all.NEXT;							--| SINON PASSER A LA FENETRE SUIVANTE
  end loop;
  SET_PORT ( SAVE_PORT );
end CLIP_ABOVE;
--|#################################################################################################
--|	PROCEDURE SAVEOLD				
procedure SAVE_OLD( THE_WINDOW :WINDOW ) is								--| LOT 6N : SANS renames (LA PREMIERE COPIE
begin												--| PEUT ALLOUER)
  COPY_RGN ( THE_WINDOW.all.all.O.STRUC_RGN, OLDSTRUCTURE );						--| SAUVEGARDER STRUCRGN ET CONTRGN
  COPY_RGN ( THE_WINDOW.all.all.O.CONT_RGN, OLDCONTENT );
end SAVE_OLD;
--|#################################################################################################
--|	PROCEDURE DRAW_NEW				
procedure DRAW_NEW ( THE_WINDOW :WINDOW; UPDATE :BOOLEAN ) is						--| LOT 6N : SANS renames DE LA FICHE
  SAVE_PORT : constant GRAF_PORT := GET_PORT;
  MAJ	  : RGN_HDL;
begin
  if UPDATE then
    declare TEMPRGN_1	: RGN_HDL	:= NEW_RGN;
    begin
      UNION_RGN   ( OLDSTRUCTURE, THE_WINDOW.all.all.O.STRUC_RGN, TEMPRGN_1 );					--| STRUCTURES ANCIENNE ET NOUVELLE, GLOBALES COMME LA MISE A JOUR
      MAJ := THE_WINDOW.all.all.O.UPDATE_RGN;
      UNION_RGN   ( TEMPRGN_1, MAJ, MAJ );
      DISPOSE_RGN ( TEMPRGN_1 );
    end;
  end if;
  SET_PORT      ( PGFENETRES );
  CLIP_RECT     ( PGFENETRES.all.all.O.PORT_RECT); CLIP_ABOVE ( THE_WINDOW );
  FILL_RGN      ( THE_WINDOW.all.all.O.STRUC_RGN, PAT_WHITE );
  SET_PORT      ( SAVE_PORT );
  SET_EMPTY_RGN ( OLDSTRUCTURE ); SET_EMPTY_RGN ( OLDCONTENT );
end DRAW_NEW;
--|#################################################################################################
--|	PROCEDURE PAINTONE				
procedure PAINT_ONE ( THE_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL ) is						--| LOT 6N : SANS renames DE LA FICHE (CLIP_ABOVE
  SAVE_PORT  : constant GRAF_PORT := GET_PORT;								--| CALCULE LES FENETRES DE DEVANT, CE QUI PEUT
  RGNTOERASE : RGN_HDL;										--| ALLOUER)
  CLIPPGF		: RGN_HDL	:= PGFENETRES.all.all.O.CLIP_RGN;
  MAJ	   : RGN_HDL;
begin
  if not THE_WINDOW.all.all.O.VISIBLE then								--| RIEN A FAIRE SI LA FENETRE EST INVISIBLE
    return;
  end if;	
  SET_PORT  ( PGFENETRES );							--| REMPLACER PAR LE PORT FENETRAGE	
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT); CLIP_ABOVE ( THE_WINDOW );					--| CALCULER LA REGION HORS FENETRES DEVANT	
  SECT_RGN ( THE_WINDOW.all.all.O.STRUC_RGN, CLIPPGF, CLIPPGF );						--| REDUCTION A LA REGION DE STRUCTURE
  SECT_RGN  ( CLOBBERED_RGN, CLIPPGF, CLIPPGF );						--| REDUCTION A LA REGION DE BROUILLAGE	
  RGNTOERASE := NEW_RGN;
  DIFF_RGN ( CLIPPGF, THE_WINDOW.all.all.O.CONT_RGN, RGNTOERASE );						--| A EFFACER : LE CLIP REDUIT SAUF LE CONTENU
  FILL_RGN  ( RGNTOERASE, PAT_WHITE );							--| EFFACER CELLE CI	
  DISPOSE_RGN ( RGNTOERASE );
  CALL_DRAW ( THE_WINDOW, WHOLE );							--| TRACER LE CADRE DE FENETRE	
  SECT_RGN ( THE_WINDOW.all.all.O.CONT_RGN, CLIPPGF, CLIPPGF );						--| REDUIRE A L'INTERSECTION DU CONTENU
  if PAINT_WHITE then FILL_RGN ( CLIPPGF, PAT_WHITE ); end if;					--| EFFACER LE CONTENU MONTRE SI LA BANNIERE L'AUTORISE	
  if SAVE_UPDATE then										--| LA REGION EXPOSEE DU CONTENU EN MISE A JOUR
    MAJ := THE_WINDOW.all.all.O.UPDATE_RGN;								--| (TOUT EST GLOBAL)
    UNION_RGN ( CLIPPGF, MAJ, MAJ );
  end if;
  SET_PORT ( SAVE_PORT );
end PAINT_ONE;
--|#################################################################################################
--|	PROCEDURE PAINT_BEHIND			
procedure PAINT_BEHIND ( START_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL ) is
  SAVE_PORT		: GRAF_PORT	:= GET_PORT ;
  CLIPPGF		: RGN_HDL	:= PGFENETRES.all.all.O.CLIP_RGN;
begin
  SET_PORT   ( PGFENETRES );
  PEN_MODE   ( SRC_COPY );
  CLIP_RECT  ( PGFENETRES.all.all.O.PORT_RECT );
  CLIP_ABOVE ( START_WINDOW );							--| CALCULER LA REGION HORS FENETRES DEVANT	
  declare CLIPCLOB		: RGN_HDL	:= NEW_RGN;
  begin
    SECT_RGN    ( CLIPPGF, CLOBBERED_RGN, CLIPCLOB );						--| REDUCTION A LA REGION DE BROUILLAGE HORS FENETRES DEVANT	
    SET_CLIP    ( CLIPCLOB );
    FILL_RGN    ( CLIPCLOB, PAT_WHITE );
    DISPOSE_RGN ( CLIPCLOB );
  end;

  declare
    PRECEDENTE		: WINS.HDL	:= null;
    WP		: WINS.HDL	:= WINS.HDL(START_WINDOW);
  begin
    while WP /= null loop							--| SI LA FIN DE LA LISTE EST RENCONTREE, TERMINER	
      if WP.all.all.O.VISIBLE then							--| RIEN A FAIRE SI LA FENETRE EST INVISIBLE	
        if PAINT_WHITE then
          FILL_RGN ( WP.all.all.O.CONT_RGN, PAT_WHITE );						--| EFFACER LE CONTENU MONTRE SI LA BANNIERE L'AUTORISE
        end if;	
        CALL_DRAW( WINDOW(WP) );							--| TRACER LE CADRE DE FENETRE	
        if SAVE_UPDATE then							--| SI LA BANNIERE DE SAUVEGARDE DES REGIONS A METTRE A JOUR EST VRAIE	
          declare TEMPRGN	: RGN_HDL	:= NEW_RGN;
                  MAJ		: RGN_HDL;
          begin
            SECT_RGN ( PGFENETRES.all.all.O.CLIP_RGN, WP.all.all.O.CONT_RGN, TEMPRGN );				--| AJOUTER LA REGION EXPOSEE DU CONTENU	
            MAJ := WP.all.all.O.UPDATE_RGN;								--| LOT 6N : PAR UNE COPIE DE LA POIGNEE (UNE
            UNION_RGN ( TEMPRGN, MAJ, MAJ );								--| ALLOCATION PEUT DEPLACER LA FICHE)
            DISPOSE_RGN ( TEMPRGN );
          end;											--| LA MISE A JOUR RESTE GLOBALE
        end if;
        DIFF_RGN ( CLIPPGF,  WP.all.all.O.STRUC_RGN, CLIPPGF );					--| REDUCTION A LA REGION DE STRUCTURE	
      end if;
      PRECEDENTE := WP; WP := WP.all.all.NEXT;						--| SINON PASSER A LA FENETRE SUIVANTE
    end loop;
  end;
  FILL_RGN ( PGFENETRES.all.all.O.CLIP_RGN, PAT_GRAY );						--| EFFACER LA PARTIE BROUILLEE DU BUREAU AVEC LE MOTIF DE FOND DE BUREAU	
  if SAVE_UPDATE then							--| SI LA BANNIERE DE SAUVEGARDE DES REGIONS A METTRE A JOUR EST VRAIE	
    UNION_RGN ( PGFENETRES.all.all.O.CLIP_RGN, DESK_UPDATE, DESK_UPDATE);					--| AJOUTER LA REGION EXPOSEE DU CONTENU	
  end if;

  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT); SET_PORT ( SAVE_PORT );					--| REPLACER LE CLIP A SON MAX ET REMETTRE LE PORT ANTERIEUR	

end PAINT_BEHIND;
--|#################################################################################################
--|	PROCEDURE CALC_VIS				
procedure CALC_VIS ( THE_WINDOW :WINDOW ) is								--| LOT 6N : SANS renames DE LA FICHE (LE
  VIS : RGN_HDL;											--| CALCUL DES FENETRES DE DEVANT PEUT
  S   : RGN_HDL;											--| ALLOUER, ET LA FICHE BOUGER) ; UNE FENETRE
  WP  : WINS.HDL := WIN_LIST;										--| CACHEE NE RETIRE RIEN
begin
  VIS := THE_WINDOW.all.all.O.PORT.all.all.O.VIS_RGN;
  if not THE_WINDOW.all.all.O.VISIBLE then								--| SI LA FENETRE EST INVISIBLE, REGION DE VISIBILITE VIDE
    SET_EMPTY_RGN ( VIS );
    return;
  end if;
  RECT_RGN ( VIS, THE_WINDOW.all.all.O.PORT.all.all.O.PORT_RECT );						--| METTRE LA REGION DE VISIBILITE AU RECTANGLE DU PORT
  while (WP /= null) and then (WINDOW(WP) /= THE_WINDOW) loop						--| JUSQU'A LA FENETRE DONNEE
    if WP.all.all.O.VISIBLE then
      CALL_CALC ( WINDOW(WP) );									--| CALCULER LES REGIONS DE LA FENETRE
      S := WP.all.all.O.STRUC_RGN;
      LOCALIZE ( S, THE_WINDOW.all.all.O.PORT );								--| LA STRUCTURE EN COORDONNEES LOCALES DE LA FENETRE
      DIFF_RGN ( VIS, S, VIS );									--| RETIREE DE LA REGION VISIBLE
      GLOBALIZE ( S, THE_WINDOW.all.all.O.PORT );								--| REMISE EN COORDONNEES GLOBALES
    end if;	
    WP := WP.all.all.NEXT;										--| PASSER A LA FENETRE SUIVANTE
  end loop;
end CALC_VIS;
--|#################################################################################################
--|	PROCEDURE CALC_VIS_BEHIND			
procedure CALC_VIS_BEHIND ( START_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL ) is
  FE		: WINS.HDL	:= WINS.HDL(START_WINDOW);				--| PRENDRE LE DEBUT DE LA LISTE DES FENETRES
begin
  while FE /= null loop							--| SI LA FIN DE LA LISTE EST RENCONTREE, TERMINER	
    CALC_VIS ( WINDOW(FE) );							--| CALCULER LA REGION DE VISIBILITE
    FE := FE.all.all.NEXT;							--| PASSER A LA FENETRE SUIVANTE	
  end loop;
end CALC_VIS_BEHIND;
--|#################################################################################################
--|	PROCEDURE INTERACTIVE_TSK_WINS_IN_FRONT			
procedure INTERACTIVE_TSK_WINS_IN_FRONT is						--| LOT 5A : LES FENETRES (VISIBLES) DE LA TACHE INTERACTIVE
  T		: constant NOYAU.TSK	:= GLOBALES.INTERACTIVE_TSK;				--| PASSENT DEVANT, DANS LEUR ORDRE ; L'ANCIENNE FRONTALE
  ANCIENNE : WINS.HDL := WIN_LIST;									--| EST ETEINTE ET DESACTIVEE (POUR SA TACHE), LA
  LES_SIENNES	: array( 1 .. 64 ) of WINS.HDL;						--| NOUVELLE ALLUMEE ET ACTIVEE (TRADUCTION DU PASCAL
  N		: NATURAL		:= 0;							--| QUI ETAIT EN COMMENTAIRE)
  FE		: WINS.HDL		:= WIN_LIST;
begin
  while ANCIENNE /= null and then not ANCIENNE.all.all.O.VISIBLE loop						--| LOT 6N : L'ANCIENNE FENETRE DE DEVANT EST
    ANCIENNE := ANCIENNE.all.all.NEXT;									--| LA PREMIERE VISIBLE
  end loop;
  while FE /= null and N < LES_SIENNES'LAST loop
  if FE.all.all.O.OWNER = T and then FE.all.all.O.VISIBLE then
      N := N + 1;
      LES_SIENNES( N ) := FE;
    end if;
    FE := FE.all.all.NEXT;
  end loop;
  if ANCIENNE /= null and then ANCIENNE.all.all.O.OWNER /= T then
    HILITE_WINDOW( WINDOW( ANCIENNE ), FALSE );
    INDIQUE_DEACTIVE( WINDOW( ANCIENNE ) );
  end if;
  for I in reverse 1 .. N loop
    BRING_TO_FRONT( WINDOW( LES_SIENNES( I ) ) );
  end loop;
  if N > 0 then
    HILITE_WINDOW( WINDOW( LES_SIENNES( 1 ) ), TRUE );
    INDIQUE_ACTIVATE( WINDOW( LES_SIENNES( 1 ) ) );
  end if;
end INTERACTIVE_TSK_WINS_IN_FRONT;
--|#################################################################################################
--|	PROCEDURE SET_W_REF_CON			
procedure SET_W_REF_CON ( THE_WINDOW :WINDOW; DATA :MEMORY.HDL ) is
begin
  THE_WINDOW.all.all.O.REF_CON := DATA;
end;
--|#################################################################################################
--|	FUNCTION GET_W_REF_CON			
function GET_W_REF_CON ( THE_WINDOW :WINDOW ) return MEMORY.HDL is
begin 
  return THE_WINDOW.all.all.O.REF_CON;
end;
-- --|#################################################################################################
-- --|	PROCEDURE SET_W_KIND			
-- procedure SET_W_KIND ( THE_WINDOW :WINDOW; KIND :SBYTE ) is
-- begin
--   THE_WINDOW.all.all.O.KIND := KIND;
-- end SET_W_KIND;
-- --|#################################################################################################
-- --|	FUNCTION GET_W_KIND			
-- function GET_W_KIND ( THE_WINDOW :WINDOW ) return SBYTE is
-- begin
--   return THE_WINDOW.all.all.O.KIND;
-- end GET_W_KIND;
-- --|#################################################################################################
-- --|	FUNCTION VISIBLE			
-- function VISIBLE ( THE_WINDOW :WINDOW ) return BOOLEAN is
-- begin
--   return THE_WINDOW.all.all.O.VISIBLE;
-- end VISIBLE;
-- --|#################################################################################################
-- --|	FUNCTION GET_W_STRUC_RGN			
-- function GET_W_STRUC_RGN ( THE_WINDOW :WINDOW ) return RGN_HDL is
-- begin
--   return THE_WINDOW.all.all.O.STRUC_RGN;
-- end GET_W_STRUC_RGN;




begin
  OPEN_PORT ( PGFENETRES );
  HLOCK ( WDEFS.TO_HDL ( STANDARD_WDEF_HDL ) );
  STANDARD_WDEF_HDL.all.all.E := (
	OP_INIT	=> DIFF_ADDRESS( STD_INIT_PROC'ADDRESS,  STANDARD_WDEF_HDL.all.all.E'ADDRESS ),
	OP_DRAW	=> DIFF_ADDRESS( STD_DRAW_PROC'ADDRESS,  STANDARD_WDEF_HDL.all.all.E'ADDRESS ),
	OP_HIT	=> DIFF_ADDRESS( STD_HIT_PROC'ADDRESS,   STANDARD_WDEF_HDL.all.all.E'ADDRESS ),
	OP_CALC	=> DIFF_ADDRESS( STD_CALC_PROC'ADDRESS,  STANDARD_WDEF_HDL.all.all.E'ADDRESS ),
	OP_GROW	=> DIFF_ADDRESS( STD_GROW_PROC'ADDRESS,  STANDARD_WDEF_HDL.all.all.E'ADDRESS ),
	OP_FINAL	=> DIFF_ADDRESS( STD_FINAL_PROC'ADDRESS, STANDARD_WDEF_HDL.all.all.E'ADDRESS )
	);
  declare
    RE	: RECT	:= GET_PORT.all.all.O.PORT_RECT;					--| RECTANGLE CADRE D'ECRAN
    BOT_MBAR	: SHORT	:= RE.TOP_LEFT.V + MBAR_HEIGHT-1;
    RIGHT_MBAR	: SHORT	:= RE.BOT_RIGHT.H;
    RBAR	: RECT	:= ( RE.TOP_LEFT, (H=> RIGHT_MBAR, V=> BOT_MBAR) );				--| RECTANGLE DE BARRE DES MENUS
    RFOND	: RECT	:= ( (H=> RE.TOP_LEFT.H, V=> BOT_MBAR+1), RE.BOT_RIGHT );				--| RECTANGLE DE FOND GRIS DANS SES COORDONNEES DEFINITIVES
  begin
    FILL_RECT    ( RBAR, PAT_WHITE );							--| RECTANGLE POUR LA BARRE DE MENU MIS EN BLANC
    MOVE_TO      ( (H=> 0, V=> BOT_MBAR) );						--| LIGNE DE SEPARATION SOUS LA BARRE DE MENU
    LINE_TO      ( (H=> RIGHT_MBAR-1, V=> BOT_MBAR) );	
    GET_PORT.all.all.O.PORT_RECT := RFOND;								--| LOT 6F : LE PORT FENETRES REDUIT A LA ZONE GRISEE, SES COORDONNEES
												--| RESTANT CELLES DE L'ECRAN (MOVE_PORT_TO, A LA REGLE D'INSIDE
												--| MACINTOSH, LES DECALERAIT)
    BACK_PAT     ( GLOBALES.DRAG_PATTERN );							--| MEME MOTIF GRIS
    ERASE_RECT   ( RFOND );							--| GRISER LE BUREAU
    RECT_RGN     ( PGFENETRES.all.all.O.VIS_RGN, RFOND );						--| METTRE LA REGION DE VISIBILITE AU RECTANGLE GRISE	
    RECT_RGN     ( DESK_CONTENT, RFOND );						--| RGN_HDL GRISE DU BUREAU	
  end;

  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_WINDOWS ) := WINDOWS_TOC'ADDRESS;					--| PORTER L'ADRESSE DE TOC WINDOWS DANS LA TABLE DES TOCS DU SYSTEME
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
end IMPL;
