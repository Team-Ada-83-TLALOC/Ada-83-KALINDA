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


  WINDOWS_TOC		:constant DISPATCH.TOC ( 0..42 ) := (				--| TABLE DE SAUT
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
		-- 40  A  42
		CALC_VIS'ADDRESS,		CALC_VIS_BEHIND'ADDRESS,
		INTERACTIVE_TSK_WINS_IN_FRONT'ADDRESS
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
                  DRAW_TEXT   ( NOM.T'ADDRESS, 0, NOM.E );						--| DESSINER LE TITRE AVEC CETTE DECOUPE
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
  begin HIDE_CURSOR;
    if VAR_CODE  = SIMPLE_FRAME then
      declare RGF	: RECT:= ( RPG.TOP_LEFT - (V=> DRAG_BAR_HEIGHT-1, H=> 0), RPG.BOT_RIGHT+(2,2));				--| COORDONNEES DU RECTANGLE A HABILLER
      begin FRAME_RECT ( RGF ); end;							--| ENCADRER LE RECTANGLE DE FENETRE

    elsif VAR_CODE  = SHADED_FRAME then
      declare
        RGF : RECT:= ( RPG.TOP_LEFT - (V=> DRAG_BAR_HEIGHT-1, H=> 0), RPG.BOT_RIGHT+(2,2));				--| COORDONNEES DU RECTANGLE A HABILLER
      begin
        FRAME_RECT ( RGF );							--| ENCADRER LE RECTANGLE DE FENETRE
        MOVE_TO ( (V=> RGF.TOP_LEFT.V+1, H=> RGF.BOT_RIGHT.H) );					--| SURLIGNAGE DU COTE DROIT
        LINE_TO ( (V=> RGF.BOT_RIGHT.V, H=> RGF.BOT_RIGHT.H) );	
        MOVE_TO ( (V=> RGF.BOT_RIGHT.V, H=> RGF.TOP_LEFT.H+1) );					--| SURLIGNAGE DU BAS
        LINE_TO ( (V=> RGF.BOT_RIGHT.V, H=> RGF.BOT_RIGHT.H) );
      end;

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

  elsif  (VAR_CODE = ROUND_CORNER)  then
    null;

  elsif  (ZF = WHOLE)  then							--| FENETRES SIMPLE SHADED OU ALERT
    STD_DRAW_CADRE;
  end if;

  SET_PORT ( SAVE_PORT ); SET_PEN_STATE ( EP );
end STD_DRAW_PROC;
--|-------------------------------------------------------------------------------------------------





--|-------------------------------------------------------------------------------------------------
--|	FUNCTION STD_HIT_PROC
function STD_HIT_PROC ( FE :WINDOW; PT :POINT ) return WIN_ZONE is
  WREC		: WINDOW_REC	renames FE.all.all.O;
  VAR_CODE		: SHORT	:= SHORT(WREC.VAR_CODE);
  WPORT		: GRAF_PORT	renames WREC.PORT;
begin
  if VAR_CODE = DOCUMENT or VAR_CODE = DOCUMENT_NO_GROW then					--| FENETRES DOCUMENT
    declare
      SRECT		: RECT	:= WREC.STRUC_RGN.all.all.E;				--| PRENDRE LE RECTANGLE ENGLOBANT DE LA FENETRE
    begin
      if  not PT_IN_RECT ( PT, SRECT )  then  return IN_DESK;  end if;					--| AU DESSUS DE LA BARRE DE TIRAGE : BUREAU
      if  (PT.V - SRECT.TOP_LEFT.V < DRAG_BAR_HEIGHT)  then						--| LE POINTE EST DANS LA BARRE DE TIRAGE		
        if  (WREC.GO_AWAY_FLAG)  then							--| S'IL Y A UNE CASE DE FERMETURE
          declare
            RG	: RECT:= (SRECT.TOP_LEFT+(V=> 4, H=> 9), SRECT.TOP_LEFT+(V=> 15, H=> 20));				--| CALCULER LE RECTANGLE DE LA CASE DE FERMETURE	
          begin 
            if  PT_IN_RECT ( PT, RG )  then  return IN_CLOSE;  end if;					--| LE POINTE EST DANS LA CASE DE FERMETURE
          end;	
        end if;
        return IN_DRAG;							--| SINON DANS LA BARRE DE TRACTION

      else											--| LE POINTE EST AU DESSOUS DE LA BARRE DE TIRAGE
        if  (VAR_CODE  = DOCUMENT)  then
          declare D	: POINT	:= SRECT.BOT_RIGHT - PT;							--| LA CASE DE RETAILLE D'ABORD : ELLE EST DANS LE CONTENU
          begin
            if  (D.V <= (SCROLLER_WIDTH +1))  and  (D.H <= (SCROLLER_WIDTH +1))  then				--| LES 16 x 16 POINTS DU COIN, TRAITS COMPRIS
              return IN_GROW;
            end if;
          end;
        end if;
        if  PT_IN_RGN ( PT, WREC.CONT_RGN )  then								--| REGION DE CONTENU, GLOBALE COMME PT (LE POINT GLOBAL ETAIT
          return IN_CONTENT;										--| TESTE CONTRE LA VIS_RGN LOCALE, CE QUI NE TOMBAIT JUSTE QUE
        end if;											--| PRES DU COIN HAUT GAUCHE ; LE PORT N'ETAIT PAS RESTAURE)
      end if;
    end;

  elsif VAR_CODE  = ROUND_CORNER then
    null;

  else
    declare
      SAVE_PORT	: GRAF_PORT	:= GET_PORT;
      P	: POINT	:= PT;
    begin
      SET_PORT ( WPORT );
      P := GLOBAL_TO_LOCAL ( P );	

      if PT_IN_RGN ( P, WPORT.all.all.O.VIS_RGN ) then						--| LE POINTE EST DANS LA ZONE DE CONTENU, LE RESULTAT SERA SANS DOUTE INCONTENT
        return IN_CONTENT;
      end if;
    end;	
  end if;

  return IN_DESK;
end STD_HIT_PROC;
--|-------------------------------------------------------------------------------------------------





--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_CALC_PROC		
procedure STD_CALC_PROC ( FE :WINDOW ) is
  WREC	: WINDOW_REC	renames FE.all.all.O;
  VAR_CODE	: SHORT	:= SHORT(WREC.VAR_CODE);
  RPG	: RECT	:= WREC.PORT.all.all.O.PORT_RECT;					--| RECTANGLE DU PORT EN COORDONNEES GLOBALES (INITIALISE EN COORDONNEES LOCALES)
  SRECT	: RECT;							--| RECTANGLE EXTERIEUR DE FENETRE;
  SAVE_PORT	: GRAF_PORT	:= GET_PORT;
begin
  SET_PORT ( WREC.PORT );
  RPG.TOP_LEFT := LOCAL_TO_GLOBAL ( RPG.TOP_LEFT );
  RPG.BOT_RIGHT := LOCAL_TO_GLOBAL ( RPG.BOT_RIGHT );
  SET_PORT ( SAVE_PORT );

  if VAR_CODE = DOCUMENT or VAR_CODE = DOCUMENT_NO_GROW then					--| FENETRES DOCUMENT
    SRECT := (RPG.TOP_LEFT-(V=> DRAG_BAR_HEIGHT, H=> 1), RPG.BOT_RIGHT+(2,2) );					--| RECTANGLE EXTERIEUR DE FENETRE

  elsif VAR_CODE = ROUND_CORNER then
    null;

  elsif VAR_CODE = SIMPLE_FRAME then
    SRECT := (RPG.TOP_LEFT-(1,1), RPG.BOT_RIGHT+(1,1));

  elsif VAR_CODE = SHADED_FRAME then
    SRECT := (RPG.TOP_LEFT-(1,1), RPG.BOT_RIGHT+(2,2));

  else								--| ALERT FRAME
    SRECT:= (RPG.TOP_LEFT-(5,5), RPG.BOT_RIGHT+(5,5));
  end if;

  RECT_RGN ( WREC.CONT_RGN, RPG ); 							--| METTRE LA REGION DE CONTENU AU CADREPORT GLOBALISE
  RECT_RGN ( WREC.STRUC_RGN, SRECT );							--| ET LA REGION DE STRUCTURE A CE RECTANGLE EXTERIEUR	
end STD_CALC_PROC;
--|-------------------------------------------------------------------------------------------------





--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE STD_GROW_PROC			
procedure STD_GROW_PROC ( FE :WINDOW ) is
  WREC	: WINDOW_REC	renames FE.all.all.O;
  VAR_CODE	: SHORT	:= SHORT(WREC.VAR_CODE);
begin
  if  (VAR_CODE  /= DOCUMENT)  then  return;  end if;						--| NE S'APPLIQUE QU'A FENDOCUMENT	
  declare
    PENS		: PEN_STATE	:= GET_PEN_STATE;						--| SAUVER L'ETAT DE PLUME DU PORT COURANT	
    RPG		: RECT		:= WREC.PORT.all.all.O.PORT_RECT;					--| RECTANGLE DE PORT EN COORDONNEES GLOBALES
    SAVE_PORT	: GRAF_PORT	:= GET_PORT;
  begin
    SET_PORT( WREC.PORT );							--| AU PORT FENETRE POUR LE LOCAL_TO_GLOBAL
    PEN_PAT ( GLOBALES.DRAG_PATTERN ); PEN_MODE ( SRC_XOR ); PEN_SIZE ( 1, 1 );					--| TRACE EN INVERSION GRISE DE TAILLE 1
    RPG := ( LOCAL_TO_GLOBAL ( RPG.TOP_LEFT ), LOCAL_TO_GLOBAL ( RPG.BOT_RIGHT ) );	
    declare
      RFG	: RECT	:= (RPG.TOP_LEFT-(V=> DRAG_BAR_HEIGHT, H=> 1), RPG.BOT_RIGHT+(1,1));			--| RECTANGLE ENGLOBANT DE FENETRE EN COORDONNEES GLOBALES
      HTMP	: SHORT	:= RPG.BOT_RIGHT.H - SCROLLER_WIDTH -1;
      VTMP	: SHORT	:= RPG.BOT_RIGHT.V - SCROLLER_WIDTH -1;
    begin
      SET_PORT   ( PGFENETRES );							--| AU PORT FENETRES POUR LE TRACE DE CONTOUR
      FRAME_RECT ( RFG );							--| ENCADRER LE RECTANGLE DE FENETRE
      MOVE_TO ( (V=> RPG.TOP_LEFT.V-1, H=> RPG.TOP_LEFT.H) );					--| TRAIT DU BAS DE LA BARRE DE TIRAGE
      LINE_TO ( (V=> RPG.TOP_LEFT.V-1, H=> RPG.BOT_RIGHT.H-1) );	
      MOVE_TO ( (V=> RPG.TOP_LEFT.V, H=> HTMP) );						--| DIVISION DE DEFILEMENT COTE DROIT
      LINE_TO ( (V=> RPG.BOT_RIGHT.V-1, H=> HTMP) );	
      MOVE_TO ( (V=> VTMP, H=> RPG.TOP_LEFT.H) );						--| DIVISION DE DEFILEMENT EN BAS
      LINE_TO ( (V=> VTMP, H=> RPG.BOT_RIGHT.H-1) );	
    end;
    SET_PEN_STATE ( PENS );
    SET_PORT      ( SAVE_PORT );
  end;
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
--  FUNCTION  "="		( W1, W2 :WINS.HDL)		RETURN BOOLEAN	RENAMES WINS."=";

--|#################################################################################################
--|	FUNCTION NEW_WINDOW			
function NEW_WINDOW ( BOUNDS_RECT :RECT; TITLE :STRING;
 		VISIBLE	: BOOLEAN	:= TRUE;
 		PROC_ID	: SHORT	:= 0;
 		BEHIND	: WINDOW	:= NO_WINDOW;
 		GO_AWAY_FLAG	: BOOLEAN	:= TRUE;
 		REF_CON	: MEMORY.HDL	:= null
 	) return WINDOW is
		  
  W	: WINS.HDL	:= WINS.NEW_HANDLE;
begin
  declare
    WREC	: WINDOW_REC	renames W.all.all.O;
  begin
	--| A FAIRE SOIGNEUSEMENT CAR LE NEW_HANDLE DE MEMORY FOURNIT UN WREC NON INITIALISE ET ERRATIQUE
    WREC := (
		PORT		=> null,
		KIND		=> 0,
		VAR_CODE		=> SBYTE(PROC_ID mod 16),
		VISIBLE		=> VISIBLE,
		HILITED		=> TRUE,						--| PAR DEFAUT ACTIVEE
		GO_AWAY_FLAG	=> GO_AWAY_FLAG,
		SPARE_FLAG	=> FALSE,
		STRUC_RGN		=> NEW_RGN,
		CONT_RGN		=> NEW_RGN,
		UPDATE_RGN	=> null,
		DEF_PROC		=> STANDARD_WDEF_HDL,
		DATA_HDL		=> null,
		TITLE		=> TOOL_UTILS.NEW_STRING( TITLE ),
		TITLE_WIDTH	=> 0,
		CONTROL_LIST	=> null,
		WINDOW_PIC	=> null,
		REF_CON		=> REF_CON,
		OWNER		=> NOYAU.CUR_TSK
		);

    OPEN_PORT ( WREC.PORT );							--| OUVRE LE PORT DE LA FENETRE ET REND CE PORT COURANT
    PORT_SIZE ( (BOUNDS_RECT.BOT_RIGHT - BOUNDS_RECT.TOP_LEFT) );					--| RETAILLER LE PORT SUIVANT LA FENETRE DEMANDEE	
    MOVE_PORT_TO ( BOUNDS_RECT.TOP_LEFT );						--| DEPLACER LE PORT A L'EMPLACEMENT DE LA FENETRE	
    SET_ORIGIN ( (0,0) );							--| METTRE LE TOP_LEFT A (0,0)

    if PROC_ID / 256 /= 0 then
      null;
-- WREC.DEF_PROC:= RESOURCES.GET_RESOURCE (  );
    else
      null;
    end if;	

    if BEHIND = null then							--| LA FENETRE EST MISE DEVANT TOUTES LES AUTRES	
      declare FF		: WINDOW	:= FRONT_WINDOW;					--| POINTER LA FENETE DE DEVANT	
      begin
        if FF /= null then
          HILITE_WINDOW ( FF, FALSE ); INDIQUE_DEACTIVE ( FF );					--| ETEINDRE L'ANCIENNE FRONTALE S'IL Y EN A UNE, INDIQUER SA DESACTIVATION
        end if;
      end;
      W.all.all.NEXT := WIN_LIST; WIN_LIST := W;						--| CHAINER LA NOUVELLE	
      INDIQUE_ACTIVATE ( WINDOW(W) );							--| METTRE EN POSITION D'ACTIVATION
    else								--| FENETRE DERRIERE UNE AUTRE
      declare
        PARCOURS		: WINS.HDL	:= WIN_LIST;
        PREDEDENTE		: WINS.HDL	:= null;
      begin
        while (PARCOURS /= WINS.HDL(BEHIND)) and then (PARCOURS /= null) loop					--| TANT QUE L'ON A PAS LA FENETRE DERRIERELAQUELLE ON DOIT SE PLACER OU QUE L'ON A PAS FINI LA LISTE
          PREDEDENTE := PARCOURS; PARCOURS := PARCOURS.all.all.NEXT;					--| AVANCER SUR LA LISTE
        end loop;
        if PARCOURS = null then							--| ON A PAS TROUVE DERRIERE
          W.all.all.NEXT := null;							--| INITIALISER EN FIN DE LISTE
          if PREDEDENTE /= null then PREDEDENTE.all.all.NEXT := W;					--| CHAINAGE EN FIN D'UNE LISTE NON VIDE
          else WIN_LIST := W;							--| PREMIER ELEMENT D'UNE LISTE VIDE
          end if;
        else W.all.all.NEXT := PARCOURS.all.all.NEXT; PARCOURS.all.all.NEXT := W;				--| ON A TROUVE DERRIERE, INSERER FE
        end if;
        WREC.HILITED := FALSE;							--| INDIQUER QU'ELLE N'EST PAS ALLUMEE	
      end;
    end if;

    CALL_CALC ( WINDOW(W) );

    declare
      WPORT		: GRAF_REC	renames WREC.PORT.all.all.O;
    begin
      if VISIBLE then
        declare
          SAVE_PORT		: GRAF_PORT	:= GET_PORT;
          SAVE_CLIP		: RGN_HDL;
        begin
          SET_PORT ( PGFENETRES );
          GET_CLIP ( SAVE_CLIP );
          CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );						--| PASSER AU PORT DU GESTIONNAIRE DES FENETRES ET METTRE LA DECOUPE INITIALE AU MAX	
          CLIP_ABOVE ( WINDOW(W) );							--| REDUIRE LA DECOUPE SUR LA STRUCTURE EVENTUELLEMENT INTERCEPTEE PAR DES FENETRES DEVANT	
          OFFSET_RGN ( WREC.STRUC_RGN, PGFENETRES.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );				--| METTRE LA STRUC_RGN EN LOCAL DU PORT FENETRES
          FILL_RGN ( WREC.STRUC_RGN, PAT_WHITE );						--| EFFACER EN BLANC TOUTE LA STRUCTURE ET SON CONTENU	
          OFFSET_RGN ( WREC.STRUC_RGN, - PGFENETRES.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );				--| REMETTRE EN GLOBAL
          PEN_MODE ( SRC_COPY );							--| SE METTRE EN MODE COPIE POUR LE CADRE DE FENETRE	
          CALL_DRAW ( WINDOW(W), WHOLE );						--| DESSINER LE CADRE
          SET_CLIP ( SAVE_CLIP );							--| RESTITUER LE CLIP	
          CALC_VIS_BEHIND ( WINDOW(W), WREC.STRUC_RGN );						--| RECALCULER LES REGIONS DE VISIBILITE DERRIERE LA FENETRE ET COMPRIS CELLE DE LA FENETRE	
          COPY_RGN ( WPORT.VIS_RGN, WREC.UPDATE_RGN );						--| LA REGION VISIBLE EST A METTRE A JOUR	
          OFFSET_RGN ( WREC.UPDATE_RGN, - WPORT.PORT_BITS.BOUNDS.TOP_LEFT );					--| EN COORDONNEES GLOBALES (INSIDE MACINTOSH : updateRgn)
          SET_PORT( SAVE_PORT );							--| RESTAURER LE PORT ANTERIEUR	
        end;
      else								--| LA FENETRE N'EST PAS VISIBLE	
        SET_EMPTY_RGN ( WPORT.VIS_RGN );						--| SI LA FENETRE N'EST PAS VISIBLE, LA RGN_HDLDEVISIBILITE EST VIDE
      end if;
    end;
  end;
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
procedure CLOSE_WINDOW ( THE_WINDOW :in out WINDOW ) is
begin
  null;
end;
--|#################################################################################################
--|	PROCEDURE DISPOSE_WINDOW
procedure DISPOSE_WINDOW ( THE_WINDOW :in out WINDOW ) is
  PRECEDENTE		: WINS.HDL	:= null;
  PARCOURS		: WINS.HDL	:= WIN_LIST;
  STARTREPAINT		: WINS.HDL; 
  PG		: GRAF_PORT;
  ESTPORTENCOURS		: BOOLEAN;
  use GLOBALES;
begin

  while (PARCOURS /= null) and then (PARCOURS /= WINS.HDL(THE_WINDOW)) loop					--| SI LA FIN DE LA LISTE OU LA FENETRE DONNEE EST RENCONTREE, TERMINER	
    PRECEDENTE := PARCOURS; PARCOURS := PARCOURS.all.all.NEXT;					--| SINON PASSER A LA FENETRE SUIVANTE	
  end loop;

  ESTPORTENCOURS := (THE_WINDOW.all.all.O.PORT = GET_PORT);						--| INDICATEUR SI LA FENETRE N'EST PAS LE PORT EN COURS	

  CONTROLS.KILL_CONTROLS ( THE_WINDOW );						--| EFFACER ET DESALLOUER TOUS LES CONTR(TM)LES	
  if THE_WINDOW = WIN_ACTIVATE then							--| SI LA FENETRE DETRUITE FAIT L'OBJET D'UNE DEMANDE D'ACTIVATION INSATISFAITE
    CUR_TSK_ACTIVATE := NO_TSK; WIN_ACTIVATE:= null;					--| RETIRER LES INDICATEURS D'ACTIVATION
  end if;	
  if THE_WINDOW = WIN_DEACTIVE then							--| SI LA FENETRE DETRUITE FAIT L'OBJET D'UNE DEMANDE DE DESACTIVATION INSATISFAITE
    CUR_TSK_DEACTIVE := NO_TSK; WIN_DEACTIVE:= null;					--| RETIRER LES INDICATEURS DE DESACTIVATION
  end if;	

--|	FENETRE DETRUITE FRONTALE			
  if PRECEDENTE = null then							--| LA FENETRE TROUVEE EST LA PREMIERE, CHERCHER LA PREMIERE VISIBLE DERRIERE POUR L'AMENER DEVANT	
    WIN_LIST := THE_WINDOW.all.all.NEXT;						--| CONTOURNER LA FENETRE RETIREE	
    PRECEDENTE := null; PARCOURS := WIN_LIST; 						--| POINTER LE DEBUT DE LA LISTE DES FENETRES	
    loop
      exit when PARCOURS = null or else PARCOURS.all.all.O.VISIBLE;					--| SI LA FIN DE LA LISTE OU UNE FENETRE VISIBLE EST RENCONTREE, TERMINER	
      PRECEDENTE := PARCOURS; PARCOURS := PARCOURS.all.all.NEXT;					--| SINON PASSER A LA FENETRE SUIVANTE	
    end loop;
    if  PARCOURS /= null  and then  PARCOURS.all.all.O.OWNER = NOYAU.CUR_TSK  then					--| ON A TROUVE UNE FENETRE DERRIERE ET ELLE APPARTIENT A LA MEME TACHE
      if  PRECEDENTE /= null  then							--| LA FENETRE TROUVEE N'EST PAS LA PREMIERE	
        PRECEDENTE.all.all.NEXT := PARCOURS.all.all.NEXT;						--| CONTOURNER CETTE FENETRE	
        PARCOURS.all.all.NEXT := WIN_LIST; WIN_LIST := PARCOURS;					--| L'AMENER EN TETE	
      end if;
      HILITE_WINDOW ( WINDOW(PARCOURS), TRUE );						--| ILLUMINER LA NOUVELLE FRONTALE	
      INDIQUE_ACTIVATE ( WINDOW(PARCOURS) );						--| INDIQUER L'ACTIVATION DE LA FENETRE	
      PG := PARCOURS.all.all.O.PORT;							--| S'IL FAUT REMPLACER THEPORT ON PRENDRA CELUI CI	
    else
      PG := PGFENETRES;							--| AUCUNE FENETRE VISIBLE DU MEME PROGRAMME, THEPORT_ POINTERA LE EPGFENETRES	
    end if;
    STARTREPAINT := WIN_LIST;							--| LA REPEINTURE DES FENETRES PART DU DEBUT DE LA LISTE SI L'ON A DETRUIT LA FRONTALE	
--|	FENETRE DETRUITE DANS LA LISTE			
  else								--| CONTOURNER LE WREC RETIRE	
    PRECEDENTE.all.all.NEXT:= PARCOURS.all.all.NEXT;
    STARTREPAINT := PARCOURS.all.all.NEXT;						--| REPEINDRE A PARTIR DE LA SUIVANTE DE CELLE RETIREE	
  end if;
--|	REMISE A JOUR DES CADRES ET VISIBILITES DES FENETRES DECOUVERTES	
  declare
    SAVE_PORT		: GRAF_PORT	:= GET_PORT;
    CLOBBEREDRGN		: RGN_HDL	:= NEW_RGN;
    WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
  begin
    SET_PORT   ( PGFENETRES );							--| PASSER AU PORT DU WINDOWMANAGER	
    CLIP_RECT  ( PGFENETRES.all.all.O.PORT_RECT );						--| METTRE LA DECOUPE AU MAX	
    CLIP_ABOVE ( THE_WINDOW );							--| RESTREINDRE LA DECOUPE AUTOUR DES EVENTUELLES FENETRES AU DESSUS DE CELLE SUPPRIMEE	
    COPY_RGN   ( WREC.STRUC_RGN, CLOBBEREDRGN );						--| LA REGION DE BROUILLAGE EST CELLE DE LA FENETRE ENLEVEE (AVEC LA DECOUPE CALCULEE AU DESSUS)	
    PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;						--| ON EFFACE LES INTERIEURS, ON MET LES ZONES DE MISE A JOUR	
    PAINT_BEHIND    ( WINDOW(STARTREPAINT), CLOBBEREDRGN );						--| REPEINDRE LES CADRES DE FENETRES DERRIERE LA FENETRE ENLEVEE DANS LA REGION DE BROUILLAGE AVEC DECOUPE	
    CALC_VIS_BEHIND ( WINDOW(STARTREPAINT), CLOBBEREDRGN );						--| RECALCULER LES REGIONS DE VISIBILITE DES FENETRES DERRIERE CELLE ENLEVEE	
    DISPOSE_RGN     ( CLOBBEREDRGN );							--| LIBERER LA REGION DE BROUILLAGE	
    SET_PORT        ( SAVE_PORT );							--| RESTAURER LE PORT	
    if ESTPORTENCOURS then SET_PORT ( PG ); end if;						--| REMPLACER THEPORT S'IL A ETE FERME	
    CLOSE_PORT  ( WREC.PORT );							--| LIBERER LES ESPACES MEMOIRE DU PORT	
    DISPOSE_RGN ( WREC.STRUC_RGN ); DISPOSE_RGN ( WREC.CONT_RGN ); DISPOSE_RGN ( WREC.UPDATE_RGN );				--| LIBERER LES ESPACES MEMOIRE FENETRE	
  end;
  WINS.DISPOS_HANDLE ( WINS.HDL(THE_WINDOW) );
end DISPOSE_WINDOW;
--|#################################################################################################



--|-------------------------------------------------------------------------------------------------
--|	WINDOW DISPLAY				
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|	PROCEDURE SET_W_TITLE			
procedure SET_W_TITLE ( THE_WINDOW :WINDOW; TITLE :STRING ) is
  use STRS;
begin
  if STRS."=" ( THE_WINDOW.all.all.O.TITLE , null ) then
    THE_WINDOW.all.all.O.TITLE := TOOL_UTILS.NEW_STRING ( TITLE );
  else
    TOOL_UTILS.SET_STRING ( THE_WINDOW.all.all.O.TITLE, TITLE );
  end if;
  PAINT_WHITE := FALSE; SAVE_UPDATE := FALSE;						--| NE PAS EFFACER LE CONTENU, NE PAS AJOUTER DE REGION DE MISE A JOUR	
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );						--| COORDONNEES GLOBALES ET LOCALES CONFONDUES POUR LE PORT FENETRES
  PAINT_ONE ( THE_WINDOW, PGFENETRES.all.all.O.CLIP_RGN );						--| REPEINDRE LE CADRE DE FENETRE	
  PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;						--| RESTAURER LES BANNIERES PAR DEFAUT	  
end SET_W_TITLE;
--|#################################################################################################
--|	FUNCTION GET_W_TITLE			
procedure GET_W_TITLE ( THE_WINDOW :WINDOW; TITLE :out STRING ) is
  CA	: STRS.OBJET	renames THE_WINDOW.all.all.O.TITLE.all.all;
begin
  TITLE := STRING( CA.T(1..CA.E) );
end;
--|#################################################################################################
--|	PROCEDURE SELECT_WINDOW			
procedure SELECT_WINDOW ( THE_WINDOW :WINDOW ) is
  FF	: WINDOW	:= FRONT_WINDOW;
begin
  if THE_WINDOW = FF then							--| SI LA FENETRE A SELECTIONNER EST EN FAIT CELLE DE DEVANT	
    if not FF.all.all.O.HILITED then							--| SI ELLE N'EST PAS ALLUMEE, L'ALLUMER
      HILITE_WINDOW ( FF, TRUE );	
    else								--| SI ELLE EST ALLUMEE ELLE EST CONSIDEREE COMME ACTIVE, TERMINER SANS ACTIVER
      goto FIN;
    end if;	
  else								--| SI LA FENETRE N'EST PAS CELLE DE DEVANT	
    if FF /= null then
      HILITE_WINDOW    ( FF, FALSE );							--| ETEINDRE LA FENETRE DE DEVANT	
      INDIQUE_DEACTIVE ( FF );							--| INDIQUER LA DESACTIVATION DE LA FENETRE FRONTALE	
      BRING_TO_FRONT   ( THE_WINDOW );							--| AMENER LA FENETRE DEVANT	
      HILITE_WINDOW    ( THE_WINDOW, TRUE );						--| ALLUMER LA NOUVELLE FENETRE	
    end if;
  end if;
  INDIQUE_ACTIVATE ( THE_WINDOW );							--| INDIQUER L'ACTIVATION DE LA FENETRE CHOISIE	
<<FIN>>
  SET_PORT ( THE_WINDOW.all.all.O.PORT );						--| PASSER LE PORT GRAPHIQUE SUR LA FENETRE	
end SELECT_WINDOW;
--|#################################################################################################
--|	PROCEDURE HIDE_WINDOW
procedure HIDE_WINDOW ( THE_WINDOW :WINDOW ) is
  WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
  PARCOURS		: WINS.HDL	:= WIN_LIST; 
  PRECEDENTE		: WINS.HDL	:= null; 
  STARTREPAINT		: WINS.HDL;
  CLOBBEREDRGN		: RGN_HDL;
  use GLOBALES;
begin

  while (PARCOURS /= null) and then (PARCOURS /= WINS.HDL(THE_WINDOW)) loop					--| SI LA FIN DE LA LISTE OU LA FENETRE DONNEE EST RENCONTREE, TERMINER	
    PRECEDENTE := PARCOURS; PARCOURS := PARCOURS.all.all.NEXT;					--| SINON PASSER A LA FENETRE SUIVANTE	
  end loop;
  if PARCOURS = null then							--| LA FENETRE N'A PAS ETE TROUVEE, TERMINER
    return;
  end if;	

  WREC.VISIBLE := FALSE; WREC.HILITED := FALSE;						--| INDIQUER QUE LA FENETRE EST CACHEE, DONC PAS EN EXERGUE
  if THE_WINDOW = WIN_ACTIVATE then							--| SI LA FENETRE CACHEE FAIT L'OBJET D'UNE DEMANDE D'ACTIVATION INSATISFAITE
   CUR_TSK_ACTIVATE := NO_TSK; WIN_ACTIVATE := null;					--| RETIRER LES INDICATEURS D'ACTIVATION
  end if;	
  if THE_WINDOW = WIN_DEACTIVE then							--| SI LA FENETRE CACHEE FAIT L'OBJET D'UNE DEMANDE DE DESACTIVATION INSATISFAITE
    CUR_TSK_DEACTIVE:= NO_TSK; WIN_DEACTIVE:= null;					--| RETIRER LES INDICATEURS DE DESACTIVATION	
  end if;

  CLOBBEREDRGN := NEW_RGN;							--| ALLOUER UNE REGION POUR LE BROUILLAGE	
  if PRECEDENTE = null then							--| LA FENETRE TROUVEE EST LA PREMIERE, CHERCHER LA PREMIERE VISIBLE DERRIERE POUR L'AMENER DEVANT	
    PRECEDENTE := null; PARCOURS := WIN_LIST; 						--| POINTER LE DEBUT DE LA LISTE DES FENETRES	
    while (PARCOURS /= null) and then not PARCOURS.all.all.O.VISIBLE loop					--| SI LA FIN DE LA LISTE OU UNE FENETRE VISIBLE EST RENCONTREE, TERMINER	
      PRECEDENTE := PARCOURS; PARCOURS := PARCOURS.all.all.NEXT;					--| SINON PASSER A LA FENETRE SUIVANTE	
    end loop;
    if PARCOURS /= null then							--| ON A TROUVE UNE FENETRE VISIBLE DERRIERE
      if PRECEDENTE /= null then							--| LA FENETRE TROUVEE N'EST PAS LA PREMIERE	
        PRECEDENTE.all.all.NEXT := PARCOURS.all.all.NEXT;						--| CONTOURNER CETTE FENETRE	
        PARCOURS.all.all.NEXT := WIN_LIST; WIN_LIST := PARCOURS;					--| L'AMENER EN TETE	
      end if;
      PARCOURS.all.all.O.HILITED := TRUE;						--| ILLUMINER LA NOUVELLE FRONTALE	
      INDIQUE_ACTIVATE ( WINDOW(PARCOURS) );							--| INDIQUER L'ACTIVATION DE CETTE FENETRE	
      COPY_RGN ( PARCOURS.all.all.O.STRUC_RGN, CLOBBEREDRGN );					--| LA FENETRE AMENEE DEVANT EST INCLUSE DANS LA REGION DE BROUILLAGE (POUR PEINTURE DE L'ILLUMINATION)	
    end if;
    STARTREPAINT := WIN_LIST;							--| REPEINDRE DU DEBUT	
  else								--| CONTOURNER LE WREC RETIRE	
    PRECEDENTE.all.all.NEXT := PARCOURS.all.all.NEXT;
    STARTREPAINT := PARCOURS.all.all.NEXT;						--| REPEINDRE A PARTIR DE LA SUIVANTE DE CELLE RETIREE	
  end if;

  UNION_RGN       ( CLOBBEREDRGN, WREC.STRUC_RGN, CLOBBEREDRGN );
  CALC_VIS_BEHIND ( THE_WINDOW, CLOBBEREDRGN );						--| RECALCULER LES REGIONS DE VISIBILITE DERRIERE LA FENETRE ET COMPRIS CELLE DE LA FENETRE	
  PAINT_BEHIND    ( WINDOW(STARTREPAINT), CLOBBEREDRGN );						--| REPEINDRE TOUT DERRIERE LA FENETRE ENLEVEE DANS LA REGION DE BROUILLAGE	
  DISPOSE_RGN     ( CLOBBEREDRGN );							--| LIBERER LA REGION DE BROUILLAGE	

  SET_EMPTY_RGN ( WREC.PORT.all.all.O.VIS_RGN );						--| PLUS RIEN N'EST VISIBLE, VIDER LA REGION DE CONTENU VISIBLE	
end HIDE_WINDOW;
--|#################################################################################################
--|	PROCEDURE SHOW_WINDOW
procedure SHOW_WINDOW ( THE_WINDOW :WINDOW ) is
  WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
begin
  if WREC.VISIBLE then 
    return; end if;								--| LA FENETRE EST DEJA VISIBLE, TERMINER	
  SHOW_HIDE ( THE_WINDOW, TRUE );							--| MONTRER LA FENETRE, SANS ACTION D'ACTIVATION	
  if THE_WINDOW = WINDOW(WIN_LIST) then							--| SI LA FENETRE ETAIT LA PREMIERE (FRONTALE CACHEE ! DECONSEILLE)	
    if not WREC.HILITED then
      HILITE_WINDOW  ( THE_WINDOW, TRUE );						--| L'ALLUMER SI ELLE NE L'ETAIT PAS
    end if;	
    INDIQUE_ACTIVATE ( THE_WINDOW );							--| INDIQUER SON ACTIVATION	
  end if;
end;
--|#################################################################################################
--|	PROCEDURE SHOW_HIDE				
procedure SHOW_HIDE ( THE_WINDOW :WINDOW; SHOW_FLAG :BOOLEAN ) is
  CLOBBEREDRGN	: RGN_HDL;
  SAVE_PORT	: GRAF_PORT;
begin
  if not SHOW_FLAG then							--| ON DEMANDE A CACHER LA FENETRE
    HIDE_WINDOW ( THE_WINDOW );							--| CACHER LA FENETRE
  elsif not THE_WINDOW.all.all.O.VISIBLE then					--| ON DEMANDE A MONTRER LA FENETRE QUI N'EST PAS DEJA VISIBLE
    CLOBBEREDRGN := NEW_RGN;							--| LOT 5E : ALLOUER D'ABORD (PLUS DE renames DE LA FENETRE
    THE_WINDOW.all.all.O.VISIBLE := TRUE;						--| A TRAVERS L'ALLOCATION) ; INDIQUER QUE LA FENETRE EST VISIBLE
    SAVE_PORT := GET_PORT;							--| LOT 5E : LA DECOUPE SE CALCULE DANS LE PORT DU GESTIONNAIRE DE
    SET_PORT   ( PGFENETRES );							--| FENETRES (ELLE ETAIT POSEE DANS LE PORT COURANT ET CELLE DU PORT
    CLIP_RECT  ( PGFENETRES.all.all.O.PORT_RECT );						--| DES FENETRES, PERIMEE, DONNAIT UNE REGION EXPOSEE FAUSSE : LA
    CLIP_ABOVE ( THE_WINDOW );							--| FENETRE N'ETAIT TRACEE QU'EN PARTIE) ; DECOUPE HORS FENETRES DU DESSUS
    SECT_RGN        ( PGFENETRES.all.all.O.CLIP_RGN, THE_WINDOW.all.all.O.STRUC_RGN, CLOBBEREDRGN );		--| LA REGION DE STRUCTURE VISIBLE A DESSINER (REGION DE BROUILLAGE)
    CALC_VIS_BEHIND ( THE_WINDOW, CLOBBEREDRGN );						--| RECALCULER LES REGIONS DE VISIBILITE DERRIERE LA FENETRE ET COMPRIS CELLE DE LA FENETRE
    PAINT_ONE       ( THE_WINDOW, CLOBBEREDRGN );						--| REPEINDRE LA FENETRE SUR LA REGION DE BROUILLAGE (MET EN MISE A JOUR LE CONTENU EXPOSE)
    DISPOSE_RGN     ( CLOBBEREDRGN );							--| LIBERER LA REGION PERTURBEE
    SET_PORT   ( SAVE_PORT );
  end if;
end;
--|#################################################################################################
--|	PROCEDURE HILITE_WINDOW
procedure HILITE_WINDOW ( THE_WINDOW :WINDOW; F_HILITE :BOOLEAN ) is
  WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
begin
  if  (THE_WINDOW = null)  then  return;  end if;						--| RIEN A FAIRE SI PAS DE FENETRE
  if  (F_HILITE)  then							--| IL FAUT ALLUMER LA FENETRE	
    if  (WREC.HILITED)  then  return;  end if;						--| ELLE L'EST DEJA, TERMINER
    WREC.HILITED := TRUE;							--| SINON INDIQUER L'ALLUMAGE	
  else								--| IL FAUT ETEINDRE LA FENETRE	
    if  (not WREC.HILITED)  then  return;  end if;						--| ELLE L'EST DEJA, TERMINER
    WREC.HILITED := FALSE;							--| INDIQUER L'EXTINCTION	
  end if;

  declare
    SAVE_PORT		: GRAF_PORT	:= GET_PORT;
  begin
    SET_PORT ( PGFENETRES );
    PAINT_WHITE := FALSE; SAVE_UPDATE := FALSE;						--| NE PAS EFFACER LE CONTENU, NE PAS AJOUTER DE REGION DE MISE A JOUR	
    CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );
    PAINT_ONE ( THE_WINDOW, PGFENETRES.all.all.O.CLIP_RGN );					--| REPEINDRE LE CADRE DE FENETRE	
    PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;						--| RESTAURER LES BANNIERES PAR DEFAUT	  
    SET_PORT ( SAVE_PORT );
  end;
end;
--|#################################################################################################
--|	PROCEDURE BRING_TO_FRONT			
procedure BRING_TO_FRONT ( THE_WINDOW :WINDOW ) is
  WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
  SAVE_PORT		: GRAF_PORT	:= GET_PORT;
begin
  SET_PORT ( PGFENETRES );
  declare
    PARCOURS		: WINS.HDL	:= WIN_LIST;
    PRECEDENTE		: WINS.HDL	:= null;
  begin
    while (PARCOURS /= null) and then (WINDOW(PARCOURS) /= THE_WINDOW) loop					--| SI LA FIN DE LA LISTE OU LA FENETRE DONNEE EST RENCONTREE, TERMINER	
      PRECEDENTE := PARCOURS; PARCOURS := PARCOURS.all.all.NEXT;					--| SINON PASSER A LA FENETRE SUIVANTE	
    end loop;
    if PARCOURS = null or PRECEDENTE = null then						--| LA FENETRE N'A PAS ETE TROUVEE, OU LA FENETRE TROUVEE EST LA PREMIERE, RIEN A FAIRE
      goto FIN;
    end if;	
    CLIP_RECT( PGFENETRES.all.all.O.PORT_RECT ); CLIP_ABOVE ( THE_WINDOW );					--| AVANT TOUTE PERMUTATION, METTRE LA DECOUPE DU WINDOW MANAGER AUTOUR DES FENETRES DU DESSUS	
    PRECEDENTE.all.all.NEXT := PARCOURS.all.all.NEXT;						--| CONTOURNER LA FENETRE A METTRE DEVANT	
    PARCOURS.all.all.NEXT := WIN_LIST;							--| METTRE LA LISTE DERRIERE LA NOUVELLE FRONTALE	
    WIN_LIST := PARCOURS;							--| METTRE LA LISTE SUR LA NOUVELLE FRONTALE	
    INDIQUE_ACTIVATE ( WINDOW(PARCOURS) );						--| INDIQUER L'ACTIVATION DE LA FENETRE	
  end;
  if not WREC.VISIBLE then							--| SI LA FENETRE EST INVISIBLE, TERMINER
    goto FIN;
  end if;

  declare PGFCLIP		: RGN_HDL	:= PGFENETRES.all.all.O.CLIP_RGN;
  begin
    DIFF_RGN ( WREC.STRUC_RGN, PGFCLIP, PGFCLIP );						--| CALCULER LA REGION A REDESSINER	
    PAINT_WHITE := TRUE; SAVE_UPDATE := TRUE;
    declare FORSHOWN	: RGN_HDL	:= NEW_RGN;
    begin
      COPY_RGN        ( PGFCLIP, FORSHOWN );						--| CONSERVER L'ANCIEN CLIP_ABOVE 	
      PAINT_ONE       ( THE_WINDOW, FORSHOWN );						--| REPEINDRE CE QU'IL FAUT DE LA FENETRE	
      CALC_VIS_BEHIND ( THE_WINDOW, FORSHOWN );						--| RECALCULER LES REGIONS DE VISIBILITE DERRIERE LA FENETREPOUR LES SECANTES DE LA REGION MONTREE	
      DISPOSE_RGN     ( FORSHOWN );
    end;
  end;
<<FIN>>
  SET_PORT ( SAVE_PORT );
end;
--|#################################################################################################
--|	PROCEDURE SEND_BEHIND			
procedure SEND_BEHIND ( THE_WINDOW, BEHIND_WINDOW :WINDOW ) is
  WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
  PARCOURS		: WINS.HDL	:= WIN_LIST;
  PRECEDENTE		: WINS.HDL	:= null;
begin

  if (BEHIND_WINDOW = NO_WINDOW) then BRING_TO_FRONT ( THE_WINDOW );					--| CAS SPECIAL SI DERRIERE EST "NULL"
    return;
  end if;	

  while (WINDOW(PARCOURS) /= BEHIND_WINDOW) and then (PARCOURS /= null) loop					--| SI LA FIN DE LA LISTE OU LA FENETRE DONNEE EST RENCONTREE, TERMINER	
    PARCOURS:= PARCOURS.all.all.NEXT;							--| SINON PASSER A LA FENETRE SUIVANTE	
  end loop;								--| FIN DE LA RECHERCHE DE "DERRIERE"
  if PARCOURS = null then							--| LA FENETRE "DERRIERE" N'A PAS ETE TROUVEE, TERMINER
    return;
  end if;	

  PARCOURS := WIN_LIST; 							--| REPOINTER LE DEBUT DE LA LISTE DES FENETRES	
  while (PARCOURS /= null) and then (WINDOW(PARCOURS) /= THE_WINDOW) loop					--| SI LA FIN DE LA LISTE OU LA FENETRE DONNEE EST RENCONTREE, TERMINER	
    PRECEDENTE := PARCOURS; PARCOURS := PARCOURS.all.all.NEXT;					--| SINON MEMORISER LE PRECEDENT ET PASSER A LA FENETRE SUIVANTE	
  end loop;								--| FIN DE LA RECHERCHE DE "FE"
  if PARCOURS = null then							--| LA FENETRE FE N'A PAS ETE TROUVEE, TERMINER
    return;
  end if;	

  if WINS.HDL(BEHIND_WINDOW).all.all.NEXT = WINS.HDL(THE_WINDOW) then					--| FE EST DEJA DERRIERE "DERRIERE", TERMINER
    return;
  end if;

  declare
    SHOWNRGN		: RGN_HDL	:= NEW_RGN;
  begin
    declare
      OLDVISSTRUCRGN, NEWVISSTRUCRGN, SHOWNRGNOFTW, SHOWNRGNOFBW	: RGN_HDL := NEW_RGN;
    begin
      CLIP_RECT   ( PGFENETRES.all.all.O.PORT_RECT ); CLIP_ABOVE ( THE_WINDOW );				--| METTRE LA DECOUPE AUTOUR DES FENETRES AU DESSUS DE FE	
      SECT_RGN    ( WREC.STRUC_RGN, PGFENETRES.all.all.O.CLIP_RGN, OLDVISSTRUCRGN );				--| CALCULER LA REGION VISIBLE DE LA STRUCTURE DE THEWINDOW EN L'ETAT ACTUEL	
      CLIP_RECT   ( PGFENETRES.all.all.O.PORT_RECT );
      CLIP_ABOVE  ( WINDOW(BEHIND_WINDOW.all.all.NEXT) );						--| METTRE LA DECOUPE AUTOUR DES FENETRES JUSQU'A "DERRIERE"	
      SECT_RGN    ( WREC.STRUC_RGN, PGFENETRES.all.all.O.CLIP_RGN, NEWVISSTRUCRGN );				--| CALCULER LA NOUVELLE REGION VISIBLE DE LA STRUCTURE DE FE	
      XOR_RGN     ( OLDVISSTRUCRGN, NEWVISSTRUCRGN, SHOWNRGNOFTW );					--| CALCULER LA PARTIE EVENTUELLEMENT MONTREE DE FE ET/OU BROUILLEE DE "DERRIERE"	
      DISPOSE_RGN ( NEWVISSTRUCRGN );							--| LIBERER NEWVISSTRUCRGN	
      SECT_RGN    ( OLDVISSTRUCRGN, BEHIND_WINDOW.all.all.O.STRUC_RGN, SHOWNRGNOFBW );				--| CALCULER LA REGION EVENTUELLEMENT BROUILLEE SUR "DERRIERE"	
      DISPOSE_RGN ( OLDVISSTRUCRGN );							--| LIBERER OLDVISSTRUCRGN	
      UNION_RGN   ( SHOWNRGNOFBW, SHOWNRGNOFTW, SHOWNRGN );						--| CALCULER LA REGION DANS LAQUELLE SE PRODUIT SOIT UNE DECOUVERTE DE FE OU DE "DERRIERE"	
      DISPOSE_RGN ( SHOWNRGNOFBW );
    end;
    if PRECEDENTE = null then							--| LA FENETRE RECULEE EST LA PREMIERE	
      INDIQUE_DEACTIVE ( THE_WINDOW );							--| INDIQUER SA DESACTIVATION	
      PARCOURS := THE_WINDOW.all.all.NEXT;						--| POINTER LA SUIVANTE EVENTUELLE	
      while (PARCOURS /= null) and then not PARCOURS.all.all.O.VISIBLE loop
        PARCOURS := PARCOURS.all.all.NEXT;						--| CHERCHER LA PREMIERE VISIBLE DERRIERE	
      end loop;
      INDIQUE_ACTIVATE ( WINDOW(PARCOURS) );						--| LA MENTIONNER COMME ACTIVEE	
    else PRECEDENTE.all.all.NEXT:= THE_WINDOW.all.all.NEXT;						--| CONTOURNER FE	
    end if;
    THE_WINDOW.all.all.NEXT := BEHIND_WINDOW.all.all.NEXT;						--| METTRE L'ARRIERE DE "DERRIERE" DERRIERE FE	
    WINS.HDL(BEHIND_WINDOW).all.all.NEXT := WINS.HDL(THE_WINDOW);					--| METTRE FE DERRIERE "DERRIERE"	

    PAINT_BEHIND    ( BEHIND_WINDOW, SHOWNRGN );						--| REPEINDRE "DERRIERE" ET AU DESSOUS	
    CALC_VIS_BEHIND ( BEHIND_WINDOW, SHOWNRGN );						--| RECALCULER LES REGIONS DE VISIBILITE	
    DISPOSE_RGN     ( SHOWNRGN );							--| LIBERER SHOWRGN	
  end;
end SEND_BEHIND;
--|#################################################################################################
--|	FUNCTION FRONT_WINDOW			
function FRONT_WINDOW return WINDOW is
  FE		: WINS.HDL	:= WIN_LIST;
begin
  while  FE /= null  loop
    if  FE.all.all.O.OWNER = NOYAU.CUR_TSK  then						--| SI LA FENETRE APPARTIENT A LA TACHE COURANTE
      return  WINDOW(FE);							--| ON LA RETOURNE COMME FRONTALE POUR CETTE TACHE	
    else  FE := FE.all.all.NEXT;							--| SINON PASSER A LA SUIVANTE	
    end if;
  end loop;
  return null;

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
    LIEU := CALL_HIT ( WINDOW(FE), THE_PT );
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
  WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
  SAVE_PORT		: GRAF_PORT	:= GET_PORT;
begin
  if FRONT and (THE_WINDOW /= WINDOW(WIN_LIST)) then
    SELECT_WINDOW ( THE_WINDOW );
  end if;
  SAVE_OLD     ( THE_WINDOW );							--| CONSERVER LA STRUCTURE ET LE CONTENU AVANT DEPLACEMENT	
  SET_PORT     ( WREC.PORT );							--| PASSER AU PORT FENETRE
  declare
    ORIGINE	: POINT	:= WREC.PORT.all.all.O.PORT_RECT.TOP_LEFT;					--| ORIGINE LOCALE, QUI PORTE LE DEFILEMENT DU CONTENU
  begin
    if WREC.UPDATE_RGN /= null then OFFSET_RGN( WREC.UPDATE_RGN, WREC.PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT ); end if; --| LA MISE A JOUR, GLOBALE, SUIT LA FENETRE (MoveWindow) :
    MOVE_PORT_TO ( PT_GLOBAL );									--| POUR DEPLACER CE PORT A SON NOUVEAU GLOBAL
    SET_ORIGIN   ( ORIGINE );										--| LA RETABLIR (ELLE ETAIT REMISE A (0,0) : UNE FENETRE
  end;												--| DEFILEE PERDAIT SA POSITION EN ETANT DEPLACEE)
    if WREC.UPDATE_RGN /= null then OFFSET_RGN( WREC.UPDATE_RGN, - WREC.PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT ); end if; --| EN LOCAL AVANT LE DEPLACEMENT, EN GLOBAL APRES
  CALL_CALC    ( THE_WINDOW  );							--| (RE)CALCULER LES REGIONS DE LA FENETRE PAR RAPPORT AU CADREPORT	
  declare
    CLOBBERED	: RGN_HDL	:= NEW_RGN;
  begin
    UNION_RGN       ( OLDSTRUCTURE, WREC.STRUC_RGN, CLOBBERED );					--| LA REGION DE BROUILLAGE EST L'ANCIENNE STRUCTURE PLUS LA NOUVELLE
    SET_PORT        ( PGFENETRES );							--| PASSER AU PORT FENETRES
    CLIP_RECT       ( PGFENETRES.all.all.O.PORT_RECT );						--| REMETTRE LE CLIP AU MAX
    CLIP_ABOVE      ( THE_WINDOW );							--| ENLEVER LES REGIONS DE FENETRES COUVRANTES
    FILL_RGN        ( CLOBBERED, PAT_WHITE );						--| BLANCHIR LA REGION BROUILLEE
    SET_PORT        ( SAVE_PORT );							--| REMETTRE LE PORT ORIGINAL
    SET_EMPTY_RGN   ( OLDSTRUCTURE );							--| VIDER LES MEMORISATIONS DE L'ANCIENNE POSITION
    SET_EMPTY_RGN   ( OLDCONTENT );
    SAVE_UPDATE := TRUE;
    PAINT_BEHIND    ( THE_WINDOW, CLOBBERED );						--| REPEINDRE LA FENETRE ET AU DESSOUS
    CALC_VIS_BEHIND ( THE_WINDOW, CLOBBERED );						--| RECALCULER LA VISIBILITE
    DISPOSE_RGN     ( CLOBBERED );							--| DETRUIRE LA REGION DE BROUILLAGE DEVENUE INUTILE
  end;
end MOVE_WINDOW;
--|#################################################################################################
--|	PROCEDURE DRAG_WINDOW
procedure DRAG_WINDOW ( THE_WINDOW :WINDOW; START_PT :POINT; BOUNDS_RECT :RECT ) is				--| START_PT EN COORDONNEES GLOBALES (EVT.WHERE)
  SAVE_PORT		: GRAF_PORT	:= GET_PORT; 
  WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
  OFFSETPOINT		: POINT;
begin
  if not GLOBALES.CUR_MODIFIERS( ALT ) then
    if THE_WINDOW /= WINDOW( WIN_LIST ) then SELECT_WINDOW( THE_WINDOW );
    elsif not WREC.HILITED then HILITE_WINDOW ( THE_WINDOW, TRUE );
    end if;
  end if;
  SET_PORT  ( PGFENETRES );							--| SAUVER LE PORT COURANT ET PASSER AU PORT DU WINDOW MANAGER	
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );						--| REMETTRE LA DECOUPE DU WINDOW MANAGER A SON PORT	

  declare
    DEBUTLOCAL		: POINT	:= GLOBAL_TO_LOCAL ( START_PT );
    TEMPRGN		: RGN_HDL	:= NEW_RGN;
  begin
    COPY_RGN ( WREC.STRUC_RGN, TEMPRGN );						--| TEMPRGN CONTIENT LE CONTOUR DE FENETRE A TIRER (EN COORDONNEES DU PORT DES FENETRES)
    OFFSETPOINT := DRAG_GRAY_RGN ( TEMPRGN, DEBUTLOCAL, BOUNDS_RECT, BOUNDS_RECT, NO_CONSTRAINT, NULL_ADDRESS );
    DISPOSE_RGN ( TEMPRGN );							--| LIBERER LE CONTOUR APRES LE TIRAGE
  end;

  if OFFSETPOINT /= (-32768,-32768) then						--| ON A DEPLACE DANS LES LIMITES AUTORISEES
    if (OFFSETPOINT.H /= 0) or (OFFSETPOINT.V /= 0) then
      declare
        HG_LOCAL	: POINT	:= WREC.PORT.all.all.O.PORT_RECT.TOP_LEFT;
        HG_GLOBAL	: POINT;
      begin
        SET_PORT ( WREC.PORT ); 							--| PASSER TEMPORAIREMENT AU PORT FENETRE POUR LA CONVERSION LOCAL_TO_GLOBAL
        HG_GLOBAL := LOCAL_TO_GLOBAL ( HG_LOCAL );						--| LIEU GLOBAL DU POINT HAUT GAUCHE DE LA FENETRE
        SET_PORT ( PGFENETRES );							--| REVENIR AU PORT DU GESTIONNAIRE
        MOVE_WINDOW ( THE_WINDOW, HG_GLOBAL+OFFSETPOINT, FALSE );
      end;
    end if;
  end if;
  SET_PORT ( SAVE_PORT );							--| RESTAURER LE PORT COURANT	
end DRAG_WINDOW;
--|#################################################################################################
--|	FUNCTION GROW_WINDOW
function GROW_WINDOW ( THE_WINDOW :WINDOW; START_PT :POINT; SIZE_RECT :RECT ) return POINT is
  SAVE_PORT		: GRAF_PORT	:= GET_PORT ;					--| SAUVEGARDE DU PORT COURANT
  WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
  HOTPOINT, OLDPOINT	: POINT	:= START_PT;					--| POINT COURANT ET ANCIEN POINT COURANT INITIALISES AU POINT DE DEPART
  RPG		: RECT	:= WREC.PORT.all.all.O.PORT_RECT;				--| CONSERVER LE CADRE GLOBAL DU PORT POUR RESTITUER SA TAILLE A LA FIN
  PENS		: PEN_STATE	:= GET_PEN_STATE;
  LVLH		: POINT	:= RPG.BOT_RIGHT - RPG.TOP_LEFT;				--| DIMENSIONS DU PORT
  DVDH, LVPLHP		: POINT;						--| AGRANDISSEMENT ET DIMENSIONS PROCHAINES
begin
  SET_PORT  ( PGFENETRES );							--| PASSER AU PORT DU WINDOW MANAGER	
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT );						--| REMETTRE LA DECOUPE DU WINDOW MANAGER A SON PORT	
  PEN_PAT   ( PAT_GRAY ); PEN_MODE ( NOT_SRC_XOR ); PEN_SIZE ( 1, 1 );					--| TRACE EN INVERSION GRISE DE TAILLE 1	

  CALL_GROW ( THE_WINDOW  );							--| TRACER LE CONTOUR DE CROISSANCE	

  loop
    DVDH := HOTPOINT - OLDPOINT;							--| DELTA AGRANDISSEMENT
    LVPLHP := LVLH + DVDH;							--| LONGUEURS PROCHAINES

    declare
      MIN_LH	: SHORT	renames SIZE_RECT.TOP_LEFT.H;
      MIN_LV	: SHORT	renames SIZE_RECT.TOP_LEFT.V;
      MAX_LH	: SHORT	renames SIZE_RECT.BOT_RIGHT.H;
      MAX_LV	: SHORT	renames SIZE_RECT.BOT_RIGHT.V;
    begin
    if  (LVPLHP.H > MAX_LH)  then							--| SI LA DIMENSION PROCHAINE EN H DEPASSE LE LH MAX
      DVDH.H := MAX_LH - LVLH.H;  LVLH.H := MAX_LH;						--| LIMITER L'AGRANDISSEMENT ET LA DIMENSION VERS LE HAUT
    elsif  (LVPLHP.H < MIN_LH)  then							--| SI LA DIMENSION PROCHAINE EN H EST INFERIEURE AU MIN LH
      DVDH.H := MIN_LH - LVLH.H;  LVLH.H := MIN_LH;						--| LIMITER LE RETRECISSEMENT ET LA DIMENSION VERS LE BAS
    else LVLH.H := LVPLHP.H;							--| SINON REPORTER LA DIMENSION PROCHAINE EN H
    end if;

    if  (LVPLHP.V > MAX_LV)  then							--| SI LA DIMENSION PROCHAINE EN V DEPASSE LE MAX
      DVDH.V := MAX_LV - LVLH.V;  LVLH.V := MAX_LV;						--| LIMITER L'AGRANDISSEMENT ET LA DIMENSION VERS LE HAUT
    elsif  (LVPLHP.V < MIN_LV)  then							--| SI LA DIMENSION PROCHAINE EN V EST INFERIEURE AU MIN
      DVDH.V := MIN_LV - LVLH.V;  LVLH.V := MIN_LV;						--| LIMITER LE RETRECISSEMENT ET LA DIMENSION VERS LE BAS
    else LVLH.V := LVPLHP.V;							--| SINON REPORTER LA DIMENSION PROCHAINE EN H
    end if;
    end;

    if  (DVDH.V /= 0)  or  (DVDH.H /= 0)  then						--| S'IL Y A UN AGRANDISSEMENT
      CALL_GROW ( THE_WINDOW );							--| EFFACER LE CONTOUR DE CROISSANCE
      SET_PORT  ( WREC.PORT ); PORT_SIZE ( LVLH ); SET_PORT ( PGFENETRES );					--| CHANGER LA TAILLE DU PORT JUSTE POUR LE TRACE DU CADRE	
      CALL_GROW ( THE_WINDOW );							--| RETRACER LE CONTOUR DE CROISSANCE	
      OLDPOINT := HOTPOINT;							--| MEMORISER L'ANCIEN POINT	
    end if;
    HOTPOINT := GET_MOUSE;							--| SUIVRE LA SOURIS	
    exit when  (not EVENTS.WAIT_MOUSE_UP);						--| CONTINUER SI LE BOUTON EST TOUJOURS PRESSE
  end loop;	

  CALL_GROW ( THE_WINDOW );							--| EFFACER LE CONTOUR DE CROISSANCE	

  SET_PORT      ( WREC.PORT ); PORT_SIZE ( RPG.BOT_RIGHT - RPG.TOP_LEFT );					--| RESTITUER LA TAILLE INITIALE DU PORT ELLE N'EST PAS CENSE CHANGER AVEC GROWWINDOW	
  SET_PEN_STATE ( PENS );							--| RESTAURER L'ETAT DE PLUME DU PORT COURANT	
  SET_PORT      ( SAVE_PORT );							--| RESTAURER LE PORT COURANT	
  return LVLH;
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
  SAVE_PORT		: GRAF_PORT	:= GET_PORT;
  WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
  VAR_CODE		: SHORT	:= SHORT(WREC.VAR_CODE);
  CLOBBERED, RGNINTACTE,
  COMPLEMENTUPDATERGN	: RGN_HDL;
begin

  declare
    RP		: RECT	:= WREC.PORT.all.all.O.PORT_RECT;				--| NOUVEAU RECTANGLE DU PORT
    RP_TL		: POINT	renames RP.TOP_LEFT;
    RP_BR		: POINT	renames RP.BOT_RIGHT;
    ANCIEN_LVLH		: POINT	:= RP_BR - RP_TL;
  begin
    if  (ANCIEN_LVLH.H = WIDTH_HEIGHT.H)  and  (ANCIEN_LVLH.V = WIDTH_HEIGHT.V)  then  return;  end if;			--| RIEN A FAIRE SI L'ON NE CHANGE PAS LES DIMENSIONS

    if  (VAR_CODE = DOCUMENT)  then							--| POUR UNE FENETRE DOCUMENT LA ZONE DES BARRES DEVRA ETRE MISE A JOUR
      declare
        RECT_V	: RECT	:= ( ( V=> RP_TL.V  ,  H=> RP_BR.H - SCROLLER_WIDTH - 1) ,	RP_BR );			--| RECTANGLE ZONE DE BARRE VERTICALE PLUS CARRE DE RETAILLE
        RECT_H	: RECT	:= ( ( H=> RP_TL.H  ,  V=> RP_BR.V - SCROLLER_WIDTH - 1) ,	RP_BR );			--| RECTANGLE ZONE DE BARRE HORIZONTALE
      begin
        INVAL_RECT  ( RECT_V );							--| INVALIDER CE CARRE POUR LA MISE A JOUR (EFFACEMENT)
        INVAL_RECT  ( RECT_H );							--| INVALIDER CE CARRE POUR LA MISE A JOUR (EFFACEMENT)
      end;
    end if;
  end;

  SAVE_OLD  ( THE_WINDOW );							--| CONSERVER STRUCRGN ET CONTRGN D'AVANT MODIFICATION	
  SET_PORT  ( WREC.PORT );
  PORT_SIZE ( WIDTH_HEIGHT );							--| RETAILLER LE PORT
  SET_PORT  ( SAVE_PORT );
  CALL_CALC ( THE_WINDOW );							--| RECALCULER LES REGIONS DE LA FENETRE PAR RAPPORT AU CADREPORT	

  RGNINTACTE := NEW_RGN;							--| ALLOUER UNE REGION POUR LA REGION INTACTE EN COORDONNEES GLOBALES	

  if  (VAR_CODE = DOCUMENT)  then							--| POUR UNE FENETRE DOCUMENT INVALIDATION DES NOUVELLES ZONES BARRES ET RETAILLE PPUR RETRACE
    WREC.CONT_RGN.all.all.E.BOT_RIGHT := WREC.CONT_RGN.all.all.E.BOT_RIGHT - (SCROLLER_WIDTH + 1, SCROLLER_WIDTH + 1);			--- REDUIRE LE CONT_RGN QUI EST DANS CE CAS UN RECTANGLE JUSTE POUR LE CALCUL QUI SUIT
  end if;

  SECT_RGN        ( WREC.CONT_RGN, OLDCONTENT, RGNINTACTE );					--| PARTIE A PRIORI INTACTE EN COORDONNEES GLOBALES : SI L'ON AGRANDIT, C'EST OLDCONTENT, SI L'ON RETRECIT C'EST CONTRGN	

  if  (VAR_CODE = DOCUMENT)  then							--| POUR UNE FENETRE DOCUMENT REMETTRE LA CONT_RGN EN PLACE
    WREC.CONT_RGN.all.all.E.BOT_RIGHT := WREC.CONT_RGN.all.all.E.BOT_RIGHT + (SCROLLER_WIDTH + 1, SCROLLER_WIDTH + 1);
  end if;

  COMPLEMENTUPDATERGN := NEW_RGN;							--| ALLOUER UNE REGION POUR LE COMPLEMENT DE MISE A JOUR EN COORDONNEES GLOBALES	
  DIFF_RGN        ( WREC.CONT_RGN, RGNINTACTE, COMPLEMENTUPDATERGN );					--| LE NOUVEAU CONTENU MOINS LA REGION A PRIORI INTACTE FOURINT LE COMPLEMENT DE MISE A JOUR	

  DIFF_RGN        ( RGNINTACTE, WREC.UPDATE_RGN, RGNINTACTE );						--| RETIRER DE LA REGION INTACTE LES EVENTUELLES PARTIES DEJA EN MISE A JOUR
  UNION_RGN       ( WREC.UPDATE_RGN, COMPLEMENTUPDATERGN, WREC.UPDATE_RGN );					--| MISE A JOUR (GLOBALE, COMME LE COMPLEMENT) AUGMENTEE DU COMPLEMENT
  DISPOSE_RGN     ( COMPLEMENTUPDATERGN );						--| SE DEBARRASSER DE LA REGION D'EFFACEMENT DEVENUE INUTILE	

  CLOBBERED := NEW_RGN; UNION_RGN ( OLDSTRUCTURE, WREC.STRUC_RGN, CLOBBERED );					--| LA REGION A REPRENDRE AU TRACE DES FENETRES EST LA REUNION DES STRUCTURES	
  DIFF_RGN        ( CLOBBERED, RGNINTACTE, CLOBBERED );						--| MOINS LA PARTIE INTACTE	
  DISPOSE_RGN     ( RGNINTACTE );							--| SE DEBARRASSER DE LA REGION D'EFFACEMENT DEVENUE INUTILE	
  SET_EMPTY_RGN   ( OLDSTRUCTURE );							--| VIDER OLDSTRUCTURE INUTILE A PRESENT	
  SET_EMPTY_RGN   ( OLDCONTENT );
  PAINT_BEHIND    ( THE_WINDOW, CLOBBERED );
  CALC_VIS_BEHIND ( THE_WINDOW, CLOBBERED );
  DISPOSE_RGN     ( CLOBBERED );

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
        UNION_RGN ( TEMPRGN, WP.all.all.O.UPDATE_RGN, WP.all.all.O.UPDATE_RGN );				--| ACCUMULER DANS LA REGION DE MISE A JOUR, GLOBALE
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
        DIFF_RGN ( W.all.all.O.UPDATE_RGN, TEMPRGN, W.all.all.O.UPDATE_RGN );					--| LA RETIRER DE LA REGION DE MISE A JOUR, GLOBALE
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
function PIN_RECT ( R :RECT; PT :POINT ) return POINT is
  CONFINE		: POINT	:= PT;
begin
  if  (PT.H < R.TOP_LEFT.H)   then  CONFINE.H:= R.TOP_LEFT.H;       end if;
  if  (PT.H > R.BOT_RIGHT.H)  then  CONFINE.H:= R.BOT_RIGHT.H - 1;  end if;
  if  (PT.V < R.TOP_LEFT.V)   then  CONFINE.V:= R.TOP_LEFT.V;       end if;
  if  (PT.V > R.BOT_RIGHT.V)  then  CONFINE.V:= R.BOT_RIGHT.V - 1;  end if;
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
    if WP.all.all.O.VISIBLE and then WP.all.all.O.OWNER = NOYAU.CUR_TSK					--| LES FENETRES DE LA TACHE COURANTE SEULEMENT (COMME
       and then not EMPTY_RGN ( WP.all.all.O.UPDATE_RGN ) then						--| FRONT_WINDOW) : UNE APPLICATION NE VOIT PAS CELLES DU BUREAU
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
procedure SAVE_OLD( THE_WINDOW :WINDOW ) is
  WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
begin
  COPY_RGN ( WREC.STRUC_RGN, OLDSTRUCTURE ); COPY_RGN ( WREC.CONT_RGN, OLDCONTENT );				--| SAUVEGARDER STRUCRGN ET CONTRGN
end SAVE_OLD;
--|#################################################################################################
--|	PROCEDURE DRAW_NEW				
procedure DRAW_NEW ( THE_WINDOW :WINDOW; UPDATE :BOOLEAN ) is
  SAVE_PORT		: GRAF_PORT	:= GET_PORT ;
  WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
begin
  if UPDATE then
    declare TEMPRGN_1	: RGN_HDL	:= NEW_RGN;
    begin
      UNION_RGN   ( OLDSTRUCTURE, WREC.STRUC_RGN, TEMPRGN_1 );						--| STRUCTURES ANCIENNE ET NOUVELLE, GLOBALES COMME LA MISE A JOUR
      UNION_RGN   ( TEMPRGN_1, WREC.UPDATE_RGN, WREC.UPDATE_RGN ); 
      DISPOSE_RGN ( TEMPRGN_1 );
    end;
  end if;
  SET_PORT      ( PGFENETRES );
  CLIP_RECT     ( PGFENETRES.all.all.O.PORT_RECT); CLIP_ABOVE ( THE_WINDOW );
  FILL_RGN      ( WREC.STRUC_RGN, PAT_WHITE );
  SET_PORT      ( SAVE_PORT );
  SET_EMPTY_RGN ( OLDSTRUCTURE ); SET_EMPTY_RGN ( OLDCONTENT );
end DRAW_NEW;
--|#################################################################################################
--|	PROCEDURE PAINTONE				
procedure PAINT_ONE ( THE_WINDOW :WINDOW; CLOBBERED_RGN :RGN_HDL ) is
  SAVE_PORT		: GRAF_PORT	:= GET_PORT ;					--| SAUVER LE PORT COURANT
  RGNTOERASE		: RGN_HDL;
  CLIPPGF		: RGN_HDL	:= PGFENETRES.all.all.O.CLIP_RGN;
  WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
begin
  if not WREC.VISIBLE then							--| RIEN A FAIRE SI LA FENETRE EST INVISIBLE
    return;
  end if;	
  SET_PORT  ( PGFENETRES );							--| REMPLACER PAR LE PORT FENETRAGE	
  CLIP_RECT ( PGFENETRES.all.all.O.PORT_RECT); CLIP_ABOVE ( THE_WINDOW );					--| CALCULER LA REGION HORS FENETRES DEVANT	
  SECT_RGN  ( WREC.STRUC_RGN, CLIPPGF, CLIPPGF );						--| REDUCTION A LA REGION DE STRUCTURE	
  SECT_RGN  ( CLOBBERED_RGN, CLIPPGF, CLIPPGF );						--| REDUCTION A LA REGION DE BROUILLAGE	
  RGNTOERASE := NEW_RGN;
  DIFF_RGN  ( CLIPPGF, WREC.CONT_RGN, RGNTOERASE );						--| RGN_HDL A EFFACER : LE CLIP REDUIT SAUF LE CONTENU ACTUEL	
  FILL_RGN  ( RGNTOERASE, PAT_WHITE );							--| EFFACER CELLE CI	
  DISPOSE_RGN ( RGNTOERASE );							--| SE DEBARRASSER DE LA REGION A EFFACER	

  CALL_DRAW ( THE_WINDOW, WHOLE );							--| TRACER LE CADRE DE FENETRE	
  SECT_RGN  ( WREC.CONT_RGN, CLIPPGF, CLIPPGF );						--| REDUIRE A L'INTERSECTION DU CONTENU	
  if PAINT_WHITE then FILL_RGN ( CLIPPGF, PAT_WHITE ); end if;					--| EFFACER LE CONTENU MONTRE SI LA BANNIERE L'AUTORISE	
  if SAVE_UPDATE then							--| SI LA BANNIERE DE SAUVEGARDE DES REGIONS A METTRE A JOUR EST VRAIE	
    if WREC.UPDATE_RGN = null then WREC.UPDATE_RGN := NEW_RGN; end if;					--| ALLOUER UNE UPDATERGN S'IL N'Y EN A PAS	
    UNION_RGN ( CLIPPGF, WREC.UPDATE_RGN, WREC.UPDATE_RGN );						--| AJOUTER LA REGION EXPOSEE DU CONTENU (TOUT EST GLOBAL)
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
          begin
            SECT_RGN ( PGFENETRES.all.all.O.CLIP_RGN, WP.all.all.O.CONT_RGN, TEMPRGN );				--| AJOUTER LA REGION EXPOSEE DU CONTENU	
            UNION_RGN ( TEMPRGN, WP.all.all.O.UPDATE_RGN,  WP.all.all.O.UPDATE_RGN );				--| AJOUTER LA REGION EXPOSEE DU CONTENU	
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
procedure CALC_VIS ( THE_WINDOW :WINDOW ) is
begin
  declare
    WREC		: WINDOW_REC	renames THE_WINDOW.all.all.O;
    RP		: RECT	:=  WREC.PORT.all.all.O.PORT_RECT;
    VIS		: RGN_HDL	:= WREC.PORT.all.all.O.VIS_RGN;
  begin
    if not WREC.VISIBLE then							--| SI LA FENETRE EST INVISIBLE, REGION DE VISIBILITE VIDE
      SET_EMPTY_RGN ( VIS ); 
      return;
    end if;	
    RECT_RGN ( VIS, RP );							--| METTRE LA REGION DE VISIBILITE AU RECTANGLE DU PORT	
    declare
      WP		: WINS.HDL	:= WIN_LIST;					--| POINTER LE DEBUT DE LA LISTE DES FENETRES	
    begin
      while (WP /= null) and then (WINDOW(WP) /= THE_WINDOW) loop					--| SI LA FIN DE LA LISTE OU LA FENETRE DONNEE EST RENCONTREE, TERMINER	
        CALL_CALC ( WINDOW(WP) );							--| CALCULER LES REGIONS DE LA FENETRE	
        LOCALIZE  ( WP.all.all.O.STRUC_RGN, WREC.PORT );						--| METTRE LA REGION DE STRUCTURE EN COORDONNEES LOCALES DE LA FENETRE	
        DIFF_RGN  ( VIS, WP.all.all.O.STRUC_RGN, VIS );						--| RETIRER DU RGN_HDLDEVISIBILITE FENETRAGE	
        GLOBALIZE ( WP.all.all.O.STRUC_RGN, WREC.PORT );						--| REMETTRE LA REGION DE STRUCTURE EN COORDONNEES GLOBALES	
        WP := WP.all.all.NEXT;							--| SINON PASSER A LA FENETRE SUIVANTE	
      end loop;
    end;
  end;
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
  ANCIENNE	: constant WINS.HDL	:= WIN_LIST;						--| EST ETEINTE ET DESACTIVEE (POUR SA TACHE), LA
  LES_SIENNES	: array( 1 .. 64 ) of WINS.HDL;						--| NOUVELLE ALLUMEE ET ACTIVEE (TRADUCTION DU PASCAL
  N		: NATURAL		:= 0;							--| QUI ETAIT EN COMMENTAIRE)
  FE		: WINS.HDL		:= WIN_LIST;
begin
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
    PORT_SIZE    ( RFOND.BOT_RIGHT - RFOND.TOP_LEFT  );						--| REDUIRE LA TAILLE DU PORT FENETRES A CELLE DE LA ZONE GRISEE
    MOVE_PORT_TO ( (H=> 0, V=> MBAR_HEIGHT) );						--| METTRE LE HAUT GAUCHE DU PORT FENETRES AU COIN DE LA ZONE GRISEE (LES COORDONNEES RESTANT GLOBALES)
    BACK_PAT     ( GLOBALES.DRAG_PATTERN );							--| MEME MOTIF GRIS
    ERASE_RECT   ( RFOND );							--| GRISER LE BUREAU
    RECT_RGN     ( PGFENETRES.all.all.O.VIS_RGN, RFOND );						--| METTRE LA REGION DE VISIBILITE AU RECTANGLE GRISE	
    RECT_RGN     ( DESK_CONTENT, RFOND );						--| RGN_HDL GRISE DU BUREAU	
  end;

  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_WINDOWS ) := WINDOWS_TOC'ADDRESS;					--| PORTER L'ADRESSE DE TOC WINDOWS DANS LA TABLE DES TOCS DU SYSTEME
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
end IMPL;
