with CALENDAR, VIDEO_DRVR;
separate( FINDER_CODE )
--======================================================================================================================

		package body			LISTS			is

--======================================================================================================================
   
  use FONTS, TOOL_UTILS;

  TYPE_STR		: STRING( 1 .. 7 )		:= "TYPE : ";
  TAILLE_STR		: STRING( 1 .. 9 )		:= "TAILLE : ";
  ACCES_STR		: STRING( 1 .. 8 )		:= "ACCES : ";
  CREE_LE_STR		: STRING( 1 .. 10 )		:= "CREE LE : ";
  MODIFIE_LE_STR		: STRING( 1 .. 13 )		:= "MODIFIE LE : ";
  MEMOIRE_STR		: STRING( 1 .. 10 )		:= "MEMOIRE : ";

  procedure TRACK_LIST_OVER_ELT;

--|------------------------------------------------------------------------------------------------- 
--|	OPERATIONS SUR LES ELEMENTS
--|------------------------------------------------------------------------------------------------- 

--|#################################################################################################
--|	FUNCTION NEW_LOC_IN_LIST
function NEW_LOC_IN_LIST ( DL :FLIST; ELT :FELT_IDX; VIS :RECT ) return POINT is
  SEARCH_RECT		: RECT		:= VIS;
  ELTRGN			: RGN_HDL		:= BOUNDARY ( (DL,ELT) );
  V,H, V0,H0		: SHORT;
  NV,NH			: SHORT;
  DV,DH			: SHORT;
  NDIRPRIO, NDIRSECOND	: SHORT;
  FOUND			: BOOLEAN		:= FALSE;
      
  procedure EXPLORE_GRID ( FOUND :out BOOLEAN ) is
    RGN_BLOCAGE		: RGN_HDL;
    BLOCK_SECT		: RGN_HDL		:= NEW_RGN;						--| ALLOUER LA REGION POUR LE CALCUL DE L'INTERSECTION ENTRE REGION ELEMENT ET REGION DE BLOCAGE
    --|---------------------------------------------------------------------------------------------
    --|	PROCEDURE RGNELTSSUROUVERTURE
    procedure RGN_ELTS_SUR_OUVERTURE ( LB :FLIST; OUVERTURE :RECT; ICONES_SANS_NOM :BOOLEAN; RGNELTS :out RGN_HDL ) is
      RGN_UNION	: RGN_HDL	:= NEW_RGN;						--| ALLOUER UNE REGION NEUVE POUR L'UNION DES ELEMENTS
      T	: FLISTS.TABLE_ELEMENTS	renames LB.all.all.T;
    begin
PARCOURSELEMENTS:
      for IDX in T'range loop							--| POUR TOUS LES ELEMENTS DU MORCEAU
        if IDX /= ELT and not T(IDX).INFO.FLAGS( INVISIBLE ) then					--| SI L'ELEMENT EST VISIBLE ET N'EST PAS CELUI A PLACER
UNION:
          declare
            RGN_ELT	: RGN_HDL;							--| REGION DE L ELEMENT EN COURS
          begin
            if ICONES_SANS_NOM then							--| CALCULER LA REGION DE L'ICONE SANS LE NOM
              declare
                ICN		: ICON_HDL;
                INUTILE	: SHORT;
              begin
                ICONS.SET_ICON ( T(IDX).INFO, ICN, INUTILE );					--| PRENDRE L ICONE
                ICONS.BOUNDARY ( ICN, RGN_ELT );						--| CALCULER SA FRONTIERE
              end;
            else
              RGN_ELT := LISTS.BOUNDARY ( (LB,IDX) );						--| CALCULER LA REGION DE L'ICONE AVEC LE NOM
            end if;
            OFFSET_RGN ( RGN_ELT, T(IDX).INFO.ICON_LOCUS );						--| PLACER LA REGION DE L'ELEMENT DE LA LISTE A SON LIEU
            declare
              R	: RECT := SECT_RECT( RGN_ELT.all.all.E, OUVERTURE );					--| RECTANGLE INTERSECTION ENGLOBANT ELEMENT ET OUVERTURE
            begin
              if not EMPTY_RECT ( R ) then						--| SI INTERSECTION
                DRAW.UNION_RGN ( RGN_UNION, RGN_ELT, RGN_UNION );					--| L'INTEGRER A LA REGION DE BLOCAGE
              end if;
            end;                     
            DISPOSE_RGN ( RGN_ELT );							--| LIBERER LA REGION TEMPORAIRE D ELEMENT UNE FOIS INTEGREE
          end UNION;
        end if;
      end loop PARCOURSELEMENTS;
      RGNELTS := RGN_UNION;							--| REGION DE BLOCAGE
    end RGN_ELTS_SUR_OUVERTURE;
         
  begin
    RGN_ELTS_SUR_OUVERTURE ( DL, SEARCH_RECT, FALSE, RGN_BLOCAGE );					--| FABRIQUER UNE REGION D'ENCOMBREMENT AVEC LES ICONES QUI COUPENT LE PORTRECT

BOUCLE_DIR_SECONDAIRE:							--| PARCOURIR LA GRILLE DE PLACEMENT DANS LE PORTRECT POUR ESSAYER DE TROUVER UNE PLACE
    for IDS in 1..NDIRSECOND loop
      if NDIRPRIO = NH then NH := H0; else V := V0; end if;						--| RETOUR SUR UN PREMIER POINT DE LA DIRECTION PRIORITAIRE

BOUCLE_DIR_PRIMAIRE:
      for IDP in 1..NDIRPRIO loop
        OFFSET_RGN ( ELTRGN, (V=> V, H=> H) );						--| PLACER LA REGION D'ICONE A PLACER SUR LA GRILLE DU PORTRECT
        SECT_RGN ( ELTRGN, RGN_BLOCAGE, BLOCK_SECT );						--| CALCULER L'INTERSECTION AVEC LA REGION DE BLOCAGE
        if EMPTY_RGN ( BLOCK_SECT ) then						--| SI PAS DE RECOUPEMENT ON A TROUVE UNE PLACE
          FOUND := TRUE;							--| PLACE TROUVEE
          return;								--| RETOUR DIRECT
        end if;
        OFFSET_RGN ( ELTRGN, (V=> -V, H=> -H) );						--| REPLACER LA REGION D'ICONE AU ZERO
        if NDIRPRIO = NH then H := H + DH; else V := V + DV; end if;					--| PASSER AU POINT DE GRILLE SUIVANT SUR LA DIRECTION PRIORITAIRE
      end loop BOUCLE_DIR_PRIMAIRE;

      if NDIRSECOND = NV then V := V + DV; else H := H + DH; end if;					--| PASSER A LA LIGNE DE GRILLE SUIVANTE SUIVANT LES DIRECTIONS
    end loop BOUCLE_DIR_SECONDAIRE;

  end EXPLORE_GRID;

begin
  if DL = DESKTOP_LIST then							--| POUR LA LISTE BUREAU LES PARAMETRES DE PLACEMENT SONT DIFFERENTS
    declare
      CPF	: RECT	:= GET_W_MGR_PORT.all.all.O.PORT_RECT;					--| RECT PORT DES FENETRES
      use ICONS;
    begin
      V := ICON_DISTANCE;							--| POSITION V INIT A UNE DISTANCE INTER ICONES
      H := CPF.BOT_RIGHT.H - ICON_DISTANCE;						--| POSITION H INIT A UNE DISTANCE DE LA DROITE
      NH := VIDEO_DRVR.SCREEN_WIDTH / ICON_DISTANCE -1;						--| NOMBRE DE POINTS DE GRILLE DANS LES DEUX DIRECTIONS
      NV := VIDEO_DRVR.SCREEN_HEIGHT / ICON_DISTANCE -1;
      NDIRPRIO := NV;							--| NB DE POINTS SUR LES DIRECTIONS PRIORITAIRE ET SECONDAIRE SUIVANT LA DIRECTION DE PARCOURS. RECHERCHE EN VERTICAL D ABORD
      NDIRSECOND := NH;							--| PUIS HORIZONTAL ENSUITE
      DV := ICON_DISTANCE;							--| INCREMENTS DE GRILLE. VERS LE BAS EN VERTICAL
      DH := - ICON_DISTANCE;							--| VERS LA GAUCHE EN HORIZONTAL
      V0:= V;								--| VALEUR DE RETOUR EN DEBUT DE LIGNE SUIVANT LA DIRECTION PRIORITAIRE
      EXPLORE_GRID ( FOUND );
    end;

  else
    declare
      DECALH	: SHORT;
    begin
      declare
        VGRID		: constant SHORT	:= 50;
        HGRID		: constant SHORT	:= 64;
        DEMILARGEUR		: SHORT	:= (ELTRGN.all.all.E.BOT_RIGHT.H - ELTRGN.all.all.E.TOP_LEFT.H) / 2;		--| DEMI LARGEUR DE L'ELEMENT
      begin
        DECALH := DEMILARGEUR + 3;
        H  := SEARCH_RECT.TOP_LEFT.H + DECALH;						--| COORDONNEES DU PREMIER POINT DE GRILLE
        V  := SEARCH_RECT.TOP_LEFT.V + 3;
        DV := VGRID;
        DH := HGRID;							--| INCREMENTS DE GRILLE
        NV := 1+ (SEARCH_RECT.BOT_RIGHT.V - SEARCH_RECT.TOP_LEFT.V - 3) / VGRID;				--| NOMBRE DE POINTS DE GRILLE DANS LES DEUX DIRECTIONS
        NH := 1+ (SEARCH_RECT.BOT_RIGHT.H - SEARCH_RECT.TOP_LEFT.H - DECALH) / HGRID;
      end;
      NDIRPRIO   := NH;							--| NB DE POINTS SUR LES DIRECTIONS PRIORITAIRE ET SECONDAIRE SUIVANT LA DIRECTION DE PARCOURS
      NDIRSECOND := NV;
      loop
        H0 := H;								--| VALEUR DE RETOUR EN DEBUT DE LIGNE SUIVANT LA DIRECTION PRIORITAIRE
        EXPLORE_GRID ( FOUND );
        exit when FOUND;
        OFFSET_RECT ( SEARCH_RECT,
                     (V=> SEARCH_RECT.BOT_RIGHT.V - SEARCH_RECT.TOP_LEFT.V, H=> 0) );				--| DECALER LE RECTANGLE DE RECHERCHE D'ESPACE D'UNE HAUTEUR
        H := SEARCH_RECT.TOP_LEFT.H + DECALH;
        V := SEARCH_RECT.TOP_LEFT.V + 3;						--| COORDONNEES DU PREMIER POINT DE GRILLE
      end loop;
    end;
  end if;
      --|	UNE PLACE A ETE DETERMINEE
<<FIN>>
  DISPOSE_RGN ( ELTRGN );							--| LIBERER LA REGION DE L'ELEMENT
  return (V=> V, H=> H);							--| RENDRE LE POINT DE GRILLE TROUVE
end NEW_LOC_IN_LIST;
--|#################################################################################################
--|	PROCEDURE NAME_RECT
procedure NAME_RECT ( OF_ELEMENT :FELT_REF; NAMESTART :out POINT; R :out RECT ) is
  FI	: FONT_INFO	:= GET_FONT_INFO;						--| INFORMATIONS SUR LA POLICE POUR LE NOM
begin
  declare
    FLE	: FLIST_ELT	renames OF_ELEMENT.LST.all.all.T(OF_ELEMENT.IDX);				--| INFO BUREAU POUR LE LIEU ET LE NOM
    L	: UBYTE	:= FLE.NAME.LEN;
    LONGCHN	: SHORT	:= STRING_WIDTH ( FLE.NAME.S(1..NATURAL(L)) );				--| LARGEUR DU NOM EN PIXELS
    HDEBCHN	: SHORT 	:= (COTE_ICONE - LONGCHN + 1) / 2;					--| COORDONNEE H DE DEBUT DU NOM
    LINHEI	: SHORT	:= FI.LEADING + FI.ASCENT + FI.DESCENT;
    HG	: POINT	:= FLE.INFO.ICON_LOCUS
            		   + (V=> COTE_ICONE, H=> HDEBCHN);					--| HAUT GAUCHE DU RECTANGLE ENGLOBANT LE NOM
    BD	: POINT	:= HG
            		   + (V=> LINHEI, H=> LONGCHN);					--| BAS DROIT DU MEME RECTANGLE
  begin
    NAMESTART := (V=> BD.V-FI.DESCENT, H=> HG.H);						--| RETOURNER LES VALEURS DEMANDEES
    R := (HG, BD);
  end;
end;
--|#################################################################################################
--|	FUNCTION FIND_ELEMENT
procedure FIND_ELEMENT ( HIT_POINT :POINT; IN_LIST :FLIST; IN_NAME :out BOOLEAN; FOUND :out FELT_REF ) is
--|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
--|	FUNCTION MASKOFICON
begin
  FOUND := (null,1);
  for NELT in IN_LIST.all.all.T'range loop
    declare
      FI	: FINFO	renames IN_LIST.all.all.T(NELT).INFO;
      BASECHN	: POINT;
      RNOM	: RECT;
      function TO_ICON_HDL is new UNCHECKED_CONVERSION ( MEMORY.HDL, ICON_HDL );
      ICN	: ICON_HDL	:= TO_ICON_HDL ( GET_RESOURCE ( ('I','C','O','N'), FI.ICON_ID ) );
            
    begin
      if not FI.FLAGS(INVISIBLE) then
        if ICONS.IS_IN_ICON ( ICN.all.all.O.MSK, FI.ICON_LOCUS, HIT_POINT ) then
          IN_NAME := FALSE; FOUND := (IN_LIST, NELT);
          return;
        else
          NAME_RECT ( (IN_LIST, NELT), BASECHN, RNOM );
          if PT_IN_RECT ( HIT_POINT, RNOM ) then
            IN_NAME := TRUE; FOUND := (IN_LIST, NELT);
            return;
          end if;
        end if;
      end if;
    end;
  end loop;
end;
--|#################################################################################################
--|	FUNCTION BOX
function BOX ( OF_ELEMENT :FELT_REF ) return RECT is
  FLE	: FLIST_ELT	renames OF_ELEMENT.LST.all.all.T(OF_ELEMENT.IDX);
  FI	: FONT_INFO	:= GET_FONT_INFO;						--| PRENDRE LES CARACTERISTIQUES DE LA POLICE
begin
  declare
    L	: NATURAL	:= NATURAL( FLE.NAME.LEN );
    LONGCHN	: SHORT	:= STRING_WIDTH ( FLE.NAME.S(1..L) );
    TOP	: SHORT	:= 0;
    LEFT	: SHORT	:= COTE_ICONE / 2 - (LONGCHN / 2) - 3;
    BOTTOM	: SHORT	:= COTE_ICONE + FI.LEADING + FI.ASCENT + FI.DESCENT;
    RIGHT	: SHORT	:= LEFT + LONGCHN + 6;
  begin
    if LEFT > 0 then LEFT := 0; end if;							--| SI LE NOM NE DEPASSE PAS A GAUCHE DE L'ICONE, METTRE LA GAUCHE A CELLE DU CARRE D'ICONE
    if RIGHT < COTE_ICONE then RIGHT := COTE_ICONE; end if;						--| SI LE NOM NE DEPASSE PAS A DROITE DU CARRE D'ICONE
    return ( (V=> TOP, H=> LEFT), (V=> BOTTOM, H=> RIGHT) );
  end;
end;
--|#################################################################################################
--|	FUNCTION BOUNDARY
function BOUNDARY ( OF_ELEMENT :FELT_REF ) return RGN_HDL is
  FLE	: FLIST_ELT	renames OF_ELEMENT.LST.all.all.T(OF_ELEMENT.IDX);
  RGNELT	: RGN_HDL	:= NEW_RGN;
  FI	: FONT_INFO	:= GET_FONT_INFO;						--| INFORMATIONS SUR LA POLICE POUR LE NOM
begin
  declare
    RGNICON	: RGN_HDL;
  begin
    CALCRGNICON:								--| CALCULER LA REGION DE L'ICONE
    declare
      IC	: ICON_HDL;
      INUTILE	: SHORT;
      use ICONS;
    begin
      SET_ICON( FLE.INFO, IC, INUTILE );
      ICONS.BOUNDARY ( IC, RGNICON );
    end CALCRGNICON;

CALCRGNELT:
    declare
      L		: NATURAL	:= NATURAL( FLE.NAME.LEN  );
      LONGCHN		: SHORT	:= STRING_WIDTH ( FLE.NAME.S(1..L) );				--| LARGEUR DU NOM EN PIXELS
      HDEBCHN		: SHORT	:= (COTE_ICONE - LONGCHN + 1) / 2;				--| COORDONNEE H DE DEBUT DU NOM
      LINEHEIGHT		: SHORT	:= FI.LEADING + FI.ASCENT + FI.DESCENT;
      HG		: POINT	:= (V=> COTE_ICONE, H=> HDEBCHN -3);				--| HAUT GAUCHE DU RECTANGLE ENGLOBANT LE NOM
      BD		: POINT	:= HG + (V=> LINEHEIGHT, H=> LONGCHN +6);			--| BAS DROIT DU MEME RECTANGLE
    begin
      RECT_RGN ( RGNELT, (HG,BD) );							--| CONSTITUER LE RECTANGLE DU NOM
    end CALCRGNELT;
    UNION_RGN ( RGNICON, RGNELT, RGNELT );						--| ASSEMBLER LA REGION DE L'ICONE ET CELLE DU NOM
    DISPOSE_RGN ( RGNICON );
  end;
  return RGNELT;								--| LIBERER LA POIGNEE DE L'ICONE DEVENUE INUTILE
end;
--|#################################################################################################
--|	PROCEDURE DO_ERASE
procedure DO_ERASE ( THE_ELEMENT :FELT_REF ) is
  FLE	: FLIST_ELT	renames THE_ELEMENT.LST.all.all.T(THE_ELEMENT.IDX);
  RGNELT	: RGN_HDL	:= BOUNDARY ( THE_ELEMENT );
  FI	: FINFO	renames FLE.INFO;
begin
  OFFSET_RGN  ( RGNELT, FI.ICON_LOCUS );						--| LA PLACER AU BON ENDROIT SUR LE PORT GRAPHIQUE
  ERASE_RGN   ( RGNELT );							--| L'EFFACER
  DISPOSE_RGN ( RGNELT );							--| ET SE DEBARRASSER DE LA REGION TRAITEE
end;
--|#################################################################################################
--|	PROCEDURE DO_INVERT
procedure DO_INVERT ( THE_ELEMENT :FELT_REF ) is
  FLE	: FLIST_ELT	renames THE_ELEMENT.LST.all.all.T(THE_ELEMENT.IDX);
  RGNELT	: RGN_HDL	:= BOUNDARY ( THE_ELEMENT );
  FI	: FINFO	renames FLE.INFO;
begin
  OFFSET_RGN  ( RGNELT, FI.ICON_LOCUS );						--| LA PLACER AU BON ENDROIT SUR LE PORT GRAPHIQUE
  INVERT_RGN  ( RGNELT );							--| L'INVERSER
  DISPOSE_RGN ( RGNELT );							--| ET SE DEBARRASSER DE LA REGION TRAITEE
end;
--|#################################################################################################
--|	PROCEDURE DO_SELECT
procedure DO_SELECT ( THE_ELEMENT :FELT_REF ) is
  FLE	: FLIST_ELT	renames THE_ELEMENT.LST.all.all.T(THE_ELEMENT.IDX);
  FI	: FINFO	renames FLE.INFO;
begin
  if not FI.FLAGS(SELECTED) then
    FI.FLAGS(SELECTED) := TRUE;
    DO_INVERT ( THE_ELEMENT );
    MENUS.ENABLE_ITEM ( M_FICHIER, ELT_MENU_FICHIER'POS ( INFO ) );					--| AU MOINS UN ELEMENT SELECTIONNE PERMET DE DEMANDER DES INFORMATIONS
  end if;
end;
--|#################################################################################################
--|	PROCEDURE DO_DRAW
procedure DO_DRAW ( THE_ELEMENT :FELT_REF ) is
  FLE		: FLIST_ELT	renames THE_ELEMENT.LST.all.all.T(THE_ELEMENT.IDX);			--| INFO BUREAU POUR LE LIEU ET LE NOM
  ICN		: ICON_HDL;
  ICNID		: SHORT;
  use FONTS;
begin
  TEXT_FONT ( FONTS.STANDARD_FONT'POS ( FONTS.GENEVA ) );						--| PASSER A LA POLICE GENEVA
  TEXT_SIZE ( 9 );								--| TAILLE 9 PTS

  ICONS.SET_ICON ( FLE.INFO, ICN, ICNID );						--| CHERCHER L'ICONE MENTIONNEE DANS L'FINFO
  if ICNID /= FLE.INFO.ICON_ID then							--| SI L'ID DE L'ICONE TROUVEE DIFFERE C'EST QU'IL N'Y EN AVAIT PAS ET QU'ON L'A DETERMINEE PAR DEFAUT OU TYPE DE FICHIER
    FLE.INFO.ICON_ID:= ICNID;							--| MENTIONNER CET ID CORRECT DANS L'FINFO
    FLE.INFO.FLAGS(MODIFIED) := TRUE;							--| INDIQUER LA MODIFICATION DE L'ELEMENT
  end if;
      
      
  declare
    NAMESTART		: POINT;
    RNOM		: RECT;
    L		: NATURAL	:= NATURAL( FLE.NAME.LEN );
  begin
    NAME_RECT   ( THE_ELEMENT, NAMESTART, RNOM );						--| DETERMINER LE RECTANGLE DU NOM
    INSET_RECT  ( RNOM, (V=> 0, H=> -3) );						--| ELARGIR LEGEREMENT A GAUCHE ET A DROITE
    FILL_RECT   ( RNOM, PAT_WHITE );							--| REMPLIR EN BLANC LE RECTANGLE NOM LEGEREMENT ELARGI
    MOVE_TO     ( NAMESTART );
    DRAW_STRING ( FLE.NAME.S(1..L) );							--| SE PLACER ET TRACER LE NOM
  end;

  if FLE.INFO.FLAGS(OPENED) then
    declare
      RGNICON	: RGN_HDL;
    begin
      ICONS.BOUNDARY ( ICN, RGNICON );
      OFFSET_RGN  ( RGNICON, FLE.INFO.ICON_LOCUS );					--| LA PLACER AU BON ENDROIT SUR LE PORT GRAPHIQUE
      FILL_RGN    ( RGNICON, PAT_LTGRAY );						--| LA GRISER
      DISPOSE_RGN ( RGNICON );							--| ET SE DEBARRASSER DE LA REGION TRAITEE
    end;
  else
    declare
      RICN	: RECT	:= (FLE.INFO.ICON_LOCUS ,
           	    	    FLE.INFO.ICON_LOCUS + (COTE_ICONE, COTE_ICONE));
    begin
      TOOL_UTILS.PLOT_ICON ( RICN, ICN );						--| TRACER L'ICONE (EVENTUELLEMENT INVERSEE PREALABLEMENT)
    end;

    if FLE.INFO.FLAGS(IS_OFF_LINE) then
    declare
      RGNICON	: RGN_HDL;
      PS	: PEN_STATE	:= GET_PEN_STATE;
    begin
      ICONS.BOUNDARY ( ICN, RGNICON );
      OFFSET_RGN  ( RGNICON, FLE.INFO.ICON_LOCUS );					--| LA PLACER AU BON ENDROIT SUR LE PORT GRAPHIQUE
      PEN_MODE    ( SRC_OR );
      PEN_PAT     ( PAT_LTGRAY );
      PAINT_RGN   ( RGNICON );						--| LA GRISER
      DISPOSE_RGN ( RGNICON );							--| ET SE DEBARRASSER DE LA REGION TRAITEE
      SET_PEN_STATE ( PS );
    end;
    end if;

     --|	INVERSER S'IL LE FAUT
    if FLE.INFO.FLAGS(SELECTED) then							--| SI L'ELEMENT EST SELECTIONNE, INVERSER TOUT L'ELEMENT (LE DESSIN D'ICONE ET LE RECT NOM)
      DO_INVERT ( THE_ELEMENT );
    end if;
  end if;
end;
--|#################################################################################################
--|	PROCEDURE DESELECT
procedure DESELECT ( THE_ELEMENT :FELT_REF ) is
  FLE	: FLIST_ELT	renames THE_ELEMENT.LST.all.all.T(THE_ELEMENT.IDX);
  FI	: FINFO	renames FLE.INFO;
begin
  if FI.FLAGS(SELECTED) then
    FI.FLAGS(SELECTED) := FALSE;
    DO_DRAW ( THE_ELEMENT );
  end if;
end;
--|#################################################################################################
--|	PROCEDURE SHOW_OPENED
procedure SHOW_OPENED ( THE_ELEMENT :FELT_REF ) is
  FI	: FINFO	renames THE_ELEMENT.LST.all.all.T(THE_ELEMENT.IDX).INFO;
begin
  if not FI.FLAGS(OPENED) then
    FI.FLAGS(OPENED) := TRUE;
    DO_DRAW ( THE_ELEMENT );
  end if;
end;
--|#################################################################################################
--|	PROCEDURE SHOW_CLOSED
procedure SHOW_CLOSED ( THE_ELEMENT :FELT_REF ) is
  FI	: FINFO	renames THE_ELEMENT.LST.all.all.T(THE_ELEMENT.IDX).INFO;
begin
  if FI.FLAGS(OPENED) then
    FI.FLAGS(OPENED) := FALSE;
    DO_DRAW ( THE_ELEMENT );
  end if;
end;
--|#################################################################################################
--|	PROCEDURE SET_MODIFIED
procedure SET_MODIFIED ( THE_ELEMENT: FELT_REF ) is
  FI	:FINFO	renames THE_ELEMENT.LST.all.all.T(THE_ELEMENT.IDX).INFO;
begin
  FI.FLAGS(MODIFIED) := TRUE;
end;
--|#################################################################################################
--|	PROCEDURE NEW_WIN_INFO
procedure NEW_WIN_INFO ( WTYPE :WIN_TYPE; FOR_WINDOW :WINDOW ) is
  INFO	: WIN_INFO	:= WIN_INFO( WINFOS.NEW_HANDLE );
begin
  if WTYPE = CLIP_WIN then
    INFO.all.all.O := (WTYPE=> CLIP_WIN, CLIP_TE_HDL=> null);
    SET_W_REF_CON ( FOR_WINDOW, TO_HDL( INFO ) );
  end if;
end;
   
function TO_WIN_INFO is new UNCHECKED_CONVERSION ( MEMORY.HDL, WIN_INFO );
   
--|#################################################################################################
--|	FUNCTION INFO
function INFO ( OF_WINDOW :WINDOW ) return WIN_INFO is
begin
  return TO_WIN_INFO ( GET_W_REF_CON ( OF_WINDOW ) );
end;
--|#################################################################################################
--|	PROCEDURE DISPOSE
procedure DISPOSE ( THE_WIN_INFO :in out WIN_INFO ) is
begin
  WINFOS.DISPOS_HANDLE ( WINFOS.HDL( THE_WIN_INFO ) );
end;
--|#################################################################################################
--|	FUNCTION TYPE_OF
function TYPE_OF ( THE_WINDOW :WINDOW ) return WIN_TYPE is
begin
  return TO_WIN_INFO ( GET_W_REF_CON ( THE_WINDOW ) ).all.all.O.WTYPE;
end;
--|#################################################################################################
--|	FUNCTION LIST_OF
function LIST_OF ( THE_WINDOW :WINDOW ) return FLIST is
begin
  return TO_WIN_INFO ( GET_W_REF_CON ( THE_WINDOW ) ).all.all.O.LIST_OF_WINDOW;
end;
--|#################################################################################################
--|	PROCEDURE SET_EDIT_OF
procedure SET_EDIT_OF ( THE_WINDOW :WINDOW; EDITEUR :TE_HDL ) is
  INFO	: WIN_INFO_REC	renames  TO_WIN_INFO ( GET_W_REF_CON ( THE_WINDOW ) ).all.all.O;
begin
  if INFO.WTYPE = CLIP_WIN then
    INFO.CLIP_TE_HDL := EDITEUR;
  elsif INFO.WTYPE = INFO_WIN then
    INFO.HEAP_SIZE_TEXT := EDITEUR;
  end if;
end;
--|#################################################################################################
--|	FUNCTION EDIT_OF
function EDIT_OF ( THE_WINDOW :WINDOW ) return TE_HDL is
  INFO	: WIN_INFO_REC	renames  TO_WIN_INFO ( GET_W_REF_CON ( THE_WINDOW ) ).all.all.O;
begin
  if INFO.WTYPE = CLIP_WIN then
    return INFO.CLIP_TE_HDL;
  elsif INFO.WTYPE = INFO_WIN then
    return INFO.HEAP_SIZE_TEXT;
  else
    return null;
  end if;
end;
--|#################################################################################################
--|	PROCEDURE ACTIVATE_SCROLLERS
procedure ACTIVATE_SCROLLERS ( FOR_WINDOW :WINDOW ) is
  use CONTROLS;
  HBARREHORIZ	: CONTROL	:= CONTROL_LIST_OF ( FOR_WINDOW );
  HBARREVERTIC	: CONTROL	:= NEXT_OF ( HBARREHORIZ );
  HCTLVAL, HCTLMAX	: SHORT;
  VCTLVAL, VCTLMAX	: SHORT;
begin
  CALCCTLVALS:
  declare
    PORT	: GRAF_PORT	:= PORT_OF ( FOR_WINDOW );
    PR	: RECT	:= PORT.all.all.O.PORT_RECT;					--| PORT DE LA FENETRE
    BX	: RECT	:= LIST_OF ( FOR_WINDOW ).all.all.E.BOX;				--| ENGLOBANT DES ELEMENTS FENETRE
    DEROULHAUT	: SHORT	:= PR.TOP_LEFT.V - BX.TOP_LEFT.V;
    DEROULGAUCHE	: SHORT	:= PR.TOP_LEFT.H - BX.TOP_LEFT.H;
    DEROULBAS	: SHORT	:= BX.BOT_RIGHT.V - PR.BOT_RIGHT.V + SCROLLER_WIDTH -1;
    DEROULDROITE	: SHORT	:= BX.BOT_RIGHT.H - PR.BOT_RIGHT.H + SCROLLER_WIDTH -1;
  begin
    if DEROULHAUT < 0 then DEROULHAUT:= 0; end if;
    if DEROULGAUCHE < 0 then DEROULGAUCHE:= 0; end if;
    if DEROULBAS < 0 then DEROULBAS:= 0; end if;
    if DEROULDROITE < 0 then DEROULDROITE:= 0; end if;
    HCTLVAL := DEROULGAUCHE; HCTLMAX := DEROULGAUCHE + DEROULDROITE;
    VCTLVAL := DEROULHAUT; VCTLMAX := DEROULHAUT + DEROULBAS;
  end CALCCTLVALS;
      
  if HCTLMAX <= 0 then
    HILITE_CONTROL ( HBARREHORIZ, INACTIVE );			--| PAS BESOIN DE CURSEUR SI PAS DE DEROULEMENT
  else
    SET_CTL_MAX ( HBARREHORIZ, HCTLMAX ); SET_CTL_VALUE ( HBARREHORIZ, HCTLVAL );
    HILITE_CONTROL ( HBARREHORIZ, NOTHING );			--| PAS D'EXERGUE MAIS ACTIVE
  end if;
  SHOW_CONTROL ( HBARREHORIZ );
      
  if VCTLMAX <= 0 then
    HILITE_CONTROL ( HBARREVERTIC, INACTIVE );			--| PAS BESOIN DE CURSEUR SI PAS DE DEROULEMENT
  else
    SET_CTL_MAX ( HBARREVERTIC, VCTLMAX ); SET_CTL_VALUE ( HBARREVERTIC, VCTLVAL );
    HILITE_CONTROL ( HBARREVERTIC, NOTHING );			--| PAS D'EXERGUE MAIS ACTIVE
  end if;
  SHOW_CONTROL ( HBARREVERTIC );
end ACTIVATE_SCROLLERS;
--|#################################################################################################
--|	FUNCTION FILE_OSTYPE
function FILE_OSTYPE ( INFO :WIN_INFO ) return OS_TYPE is
  WIR	: WIN_INFO_REC	renames INFO.all.all.O;
begin
  if WIR.FI.ELTYP = FILE_ELT then
    return WIR.FI.FILETYPE;
  else
    return ('?','?','?','?');
  end if;
end FILE_OSTYPE;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE CHERCHER_PARTIE_POUR_HOOK_BUREAU
--PROCEDURE CHERCHER_PARTIE_POUR_HOOK_BUREAU (VOL: VOLUME; REP: FOLDER; LB:OUT FLIST; SL: SECTION);
--  F	: FENETRE	:= FENETREFRONTALE;			--| PREMIERE FENETRE DE LA LISTE DES FENETRES APPARTENANT A LA TƒCHE EN COURS (BUREAU)
--BEGIN
   --VOIRFENETRE:
   --  WHILE NOT (F = NO_WINDOW) LOOP
   --VOIRINFO:
   --    DECLARE
   --      INFOFEN	: INFOFENETRE	:= CLASSE_INFOFENETRE.L_OBJET( DONNEEFENETRE( F ) );	--| PRENDRE L'OBJET INFO ASSOCIE
   --      AINFOFEN	: AINFOFENETRE	:= CLASSE_INFOFENETRE.ACCESENTETEDE( INFOFEN );	--| ACCEDER A L'INFORMATION
   --    BEGIN
   --      IF (AINFOFEN.ALL.GENRE = FENETREFOLDER) THEN			--| SI L'ON A UNE FENETRE FOLDER
   --VOIRLISTE:DECLARE
   --          LDF	: FLIST	:= AINFOFEN.ALL.LISTEDEFENETRE;		--| PRENDRE L'OBJET LISTE DE LA FENETRE
   --          ALDF	: AENTETEDELISTE	:= CLASSE_FLIST.ACCESENTETEDE( LDF );	--| ACCEDER A L'ENTETE DE LISTE
   --        BEGIN
   --          IF (ALDF.ALL.REP = REP) THEN				--| SI LE FOLDER CORRESPOND
   --VOIRSECTION:DECLARE
   --              SDL	: SECTION	:= ALDF.ALL.SL1;			--| PRENDRE LE PREMIER OBJET SECTION DE LISTE
   --              ASDL: AENTETESECTION:= CLASSE_SECTION.ACCESENTETEDE( SDL );	--| ACCEDER A L'ENTETE DE SECTION
   --            BEGIN
   --              WHILE (SDL /= NO_SECTION) LOOP			--| POUR TOUTES LES SECTIONS EXISTANTES
   --                IF (ASDL.ALL.VOL = VOL) THEN LB:= LDF; SL:= SDL; RETURN; END IF;	--| SI LE VOLUME CORRESPOND, TERMINER AVEC LA LISTE ET LA SECTION TROUVEES
   --                ELSE SDL:= SUIVANTEDE( SDL );			--| SINON PASSER A LA SECTION SUIVANTE
   --                END IF;
   --              END LOOP;
   --            END VOIRSECTION;
   --          END IF;
   --        END VOIRLISTE;
   --      END IF;
   --    END VOIRINFO;
   --    F:= SUIVANTEDE( F );				--| PASSAGE A LA FENETRE SUIVANTE
   --  END LOOP TESTESIBONNEFENETRE;				--| REFAIRE LES TESTS
   --  LB:= NOFLIST; SL:= NO_SECTION;				--| RIEN TROUV
   --END;
   --|-------------------------------------------------------------------------------------------------
   --|	PROCEDURE CHERCHER_ELEMENT_PAR_ACCES_FICHIER_POUR_HOOK_BUREAU
   --PROCEDURE CHERCHER_ELEMENT_PAR_IOID_POUR_HOOK_BUREAU(SL: SECTION; ACFICH: ACCESFICHIER; TROUVE:OUT BOOLEAN; EL:OUT ELTLISTE) IS
   --  NELT: N32;
   --  ASDL: AENTETESECTION:= CLASSE_SECTION.ACCESENTETEDE( SL );		--| ACCEDER A L'ENTETE DE SECTION
   --BEGIN
   --  EL:= @SL^^.ELT0; NELT:= SL^^.NBELTS;			--| POINTER L'ELEMENT DE DEBUT DE PARTIE DE LISTE, METTRE UN COMPTEUR
   --  FOR NELT IN 1..ASDL.ALL.NBELTS LOOP				--| POUR LES ELEMENTS DE LA SECTION
   --    DECLARE EL_COURANT	: ELTLISTE	:= LIRE( SDL, NELT );
   --    BEGIN
   --      IF (EL_COURANT.ACFICH = ACFICH) THEN TROUVE:= TRUE; EL:= EL_COURANT; RETURN; END IF;				--| SI L'ELEMENT EST CELUI CHERCHE, TERMINER AVEC EL
   --    END;
   --  END LOOP;
   --  TROUVE:= FALSE;					--| ON A RIEN TROUVE
   --END;
   --|-------------------------------------------------------------------------------------------------
   --|	PROCEDURE CHERCHER_ELEMENT_PAR_NOM_POUR_HOOK_BUREAU
   --PROCEDURE CHERCHER_ELEMENT_PAR_NOM_POUR_HOOK_BUREAU(SL: SECTION; ACH: ACHN; TROUVE:OUT BOOLEAN; EL:OUT ELTLISTE) IS
   --  NELT: N32; COMPARAISON: Z16;
   --BEGIN
   --  EL:= @SL^^.ELT0; NELT:= SL^^.NBELTS;			--| POINTER L'ELEMENT DE DEBUT DE PARTIE DE LISTE, METTRE UN COMPTEUR
   --  FOR NELT IN 1..ASDL.ALL.NBELTS LOOP				--| POUR LES ELEMENTS DE LA SECTION
   --    COMPARAISON:= _RELSTRING(ACH, @EL^.FDNAME, CASEYES, DIACYES);		--| COMPARER LES NOMS
   --    IF (COMPARAISON = SORTSEQUAL) THEN GOTO FIN;			--| SI L'ELEMENT EST CELUI CHERCHE, TERMINER AVEC EL
   --    EL:= ELTLISTE(ADR(EL) + SIZEOF(LISTELT) - SIZEOF(FDNAME) + AU1(@FDNAME)^ + 1); DEC(NELT);	--| SINON, PASSER A L'ELEMENT SUIVANT
   --  END LOOP;
   --  TROUVE:= FALSE;					--| ON A RIEN TROUVE
   --END;
   --|-------------------------------------------------------------------------------------------------
   --|	PROCEDURE HOOK_BUREAU
   --PROCEDURE HOOK_BUREAU (MESSAGE: N32; VOL: VOLUME; REP: FOLDER; PARAM: ADR);
   --  LB: FLIST; SL: SECTION; EL: ELTLISTE; SAVE_PORT: HGRAF_PORT;
   --BEGIN
   --  IF (MESSAGE = ORD(OFFLINEVOL)) THEN
   --    RETURN;
   --  END IF;
   --
   --  CHERCHER_PARTIE_POUR_HOOK_BUREAU ( VOL, REP, LB, SL ); IF (SL = NIL) THEN GOTO FIN;	--| CHERCHER LA PARTIE DE LISTE CORRESPONDANT AU VOL ET DIR, TERMINER S'IL N'Y EN A PAS
   --
   --  IF (MESSAGE = ORD(CATNEW)) THEN
   --    GOTO FIN;
   --  END;
   --
   --  CHERCHER_ELEMENT_PAR_NOM_POUR_HOOK_BUREAU (SL, ACHN(PARAM), EL); IF (EL = NIL) THEN GOTO FIN;	--| CHERCHER L'ELEMENT PAR LE IOID FOURNI EN PARAMETRE, TERMINER S'IL N'Y EN A PAS
   --  IF (MESSAGE = ORD(OPENFICH)) THEN 			--| OUVERTURE D'UN FICHIER
   --    INC(EL^.OPENCOUNT); IF (EL^.OPENCOUNT = 1) THEN		--| COMPTER UNE OUVERTURE DE PLUS, ET SI C'EST LA PREMIERE
   --      _GET_PORT(SAVE_PORT); _SET_PORT (LB^^.DRAW_PORT); MONTREOUVERT(EL); _SET_PORT (SAVE_PORT);	--| INDIQUER QUE L'ELEMENT EST JUSTE OUVERT
   --    END;
   --    GOTO FIN;
   --  END;
   --
   --  IF (MESSAGE = ORD(CATDEL)) THEN BEGIN
   --    GOTO FIN;
   --  END;
   --
   --  IF (MESSAGE = ORD(CLOSEFICH)) THEN BEGIN
   --    DEC(EL^.OPENCOUNT); IF (EL^.OPENCOUNT <= 0) THEN BEGIN		--| DECOMPTER UNE OUVERTURE, SI C'EST LA DERNIERE
   --      _GET_PORT(SAVE_PORT); _SET_PORT (LB^^.DRAW_PORT); _SHOWCLOSEELT(EL); _SET_PORT (SAVE_PORT);	--| INDIQUER QUE L'ELEMENT EST FERME
   --    END;
   --  END;
   --FIN: END;
   --|-------------------------------------------------------------------------------------------------
   
   
--|#################################################################################################
--|	CREATION ET DESTRUCTION DE LISTES
--|#################################################################################################
   
--|#################################################################################################
--|	FUNCTION NEW_DESK_LIST
function NEW_DESK_LIST ( OF_FOLDER :FOLDER ) return FLIST is
  DL	: FLIST	:= FLISTS.NEW_HANDLE ( 0 );
begin
  DL.all.all.E := (
	MODIFIED	=> FALSE,
	FOLD	=> OF_FOLDER,
	EDIT_NAME	=> null,
	ORIG_ELT_IDX	=> 1,
	DRAW_PORT	=> null,
	BOX	=> ((0,0),(0,0))
	);
  DL.all.all.NEXT := null;							--| A INTERPRETER COMME LISTE PARENTE
  return DL;
end;
--|#################################################################################################
--|	PROCEDURE DISPOSE
procedure DISPOSE ( THE_LIST :in out FLIST ) is
begin
  if THE_LIST /= DESKTOP_LIST then							--| POUR LES LISTES AUTRES QUE LA LISTE DU FOND DE BUREAU
UPDATEFORORIGIN:								--| REPERER UNE EVENTUELLE LISTE QUI FAIT REFERENCE A CELLE DETRUITE POUR MODIFIER SES ORIGINES
    declare
      F_PARCOURS	: WINDOW	:= FRONT_WINDOW;						--| PREMIERE FENETRE DU BUREAU
    begin
      while F_PARCOURS /= NO_WINDOW loop						--| PARCOURIR TOUTES LES FENETRES
        if TYPE_OF ( F_PARCOURS ) = FOLDER_WIN then						--| SI C'EST UNE FENETRE FOLDER
          declare
            LOF		: FLIST	:= LIST_OF ( F_PARCOURS );
            ORIGLIST	: FLIST	:= LOF.all.all.NEXT;				--| LE CHAMP NEXT CONTIENT LA LISTE ORIGINE
          begin
            if ORIGLIST = THE_LIST then							--| SI LA LISTE ORIGINE EST CELLE QUE L'ON DETRUIT
              LOF.all.all.E.ORIG_ELT_IDX:= ORIGLIST.all.all.E.ORIG_ELT_IDX;					--| REMONTER AU GRAND PARENT (UTILE POUR LES ALLUMAGES D'ICONES)
              LOF.all.all.NEXT:= ORIGLIST.all.all.NEXT;						--| REMONTER AU GRAND PARENT (UTILE POUR LES ALLUMAGES D'ICONES)
              exit;								--| TERMINER LA BOUCLE IL N'Y A QU'UNE LISTE FILLE
            end if;
          end;
        end if;
        F_PARCOURS := NEXT_OF ( F_PARCOURS );						--| PASSER A LA FENETRE SUIVANTE
      end loop;
    end UPDATEFORORIGIN;
  end if;
      
-- DETRUIRELESSECTIONS:							--| DETRUIRE LA SECTION (OU LES SECTIONS POUR LA CORBEILLE)
-- DECLARE
-- PROCEDURE FREE IS NEW UNCHECKED_DEALLOCATION(FLISTRECORD, FLIST);
-- PROCEDURE FREE IS NEW UNCHECKED_DEALLOCATION(SECTIONRECORD, SECTION);
-- SL	: SECTION	:= THELIST.SEC;			--| PREMIERE SECTION
-- SLSUIV	: SECTION;				--| CONSERVE POUR LA DESTRUCTION
-- BEGIN
-- WHILE SL /= NOSECTION LOOP				--| POUR TOUT MORCEAU EXISTANT
-- SLSUIV:= SL.NEXT; FILES.DFCS.DISPOSHANDLE( SL.DFOLD ); FREE( SL ); SL:= SLSUIV;	--| CONSERVER UN POINTEUR SUR SON SUIVANT, DETRUIRE LE MORCEAU, PRENDRE LE SUIVANT
-- END LOOP;
-- FREE( THELIST );				--| LIBERER LA LISTE
-- END DETRUIRELESSECTIONS;
end;
--|#################################################################################################
   
   
--|#################################################################################################
--|	OPERATIONS SUR LES LISTES
--|#################################################################################################
   
--|#################################################################################################
--|	PROCEDURE DO_DRAW
procedure DO_DRAW ( THE_LIST :FLIST ) is
  SAVE_PORT	: GRAF_PORT		:= GET_PORT;
  TDL	: FLISTS.TABLE_ELEMENTS	renames THE_LIST.all.all.T;				--| TABLE DE LISTE
begin
  for NELT in TDL'range loop							--| POUR TOUS LES ELEMENTS DE LA TABLE DE LISTE
    declare
      FLE	: FLIST_ELT	renames TDL( NELT );
    begin
      if not FLE.INFO.FLAGS(INVISIBLE) then						--| SI L'ELEMENT EST VISIBLE
        DO_DRAW ( (THE_LIST, NELT) );							--| TRACER
      end if;
      if FLE.INFO.FLAGS(MODIFIED) then
        THE_LIST.all.all.E.MODIFIED := TRUE;
      end if;
    end;
  end loop;
  SET_PORT ( SAVE_PORT );
end;
--|#################################################################################################
--|	PROCEDURE INVAL
procedure INVAL ( THE_LIST :FLIST ) is
  SAVE_PORT	: GRAF_PORT		:= GET_PORT;					--| SAUVER LE PORT COURANT
  TDL	: FLISTS.TABLE_ELEMENTS	renames THE_LIST.all.all.T;				--| TABLE DE LISTE
begin
  SET_PORT ( THE_LIST.all.all.E.DRAW_PORT );						--| PASSER AU PORT FENETRE DE LA LISTE
  if THE_LIST = DESKTOP_LIST then		    					--| SI LISTE BUREAU (SOUS LES FENETRES)
    CLIP_RECT ( GET_W_MGR_PORT.all.all.O.PORT_RECT );						--| INIT LE CLIP AU PORTRECT FOND DE BUREAU
    CLIP_ABOVE ( NO_WINDOW );							--| RECONSTITUER LA DECOUPE AUTOUR DES FENETRES EVENTUELLES (FREQUEMMENT MODIFIE)
  end if;
  for NELT in TDL'range loop							--| POUR TOUT ELEMENT
    declare
      ELTRGN	: RGN_HDL	:= BOUNDARY ( (THE_LIST,NELT) );					--| DEMANDER SA FRONTIERE
      FI	: FINFO	renames TDL(NELT).INFO;					--| RENOMMAGE COMMODE
    begin
      OFFSET_RGN ( ELTRGN, FI.ICON_LOCUS );						--| PLACER LA REGION DE L'ELEMENT SUR SON LIEU
      INVAL_RGN ( ELTRGN );							--| METTRE EN REGION A REPEINDRE
      DISPOSE_RGN ( ELTRGN );							--| LIBERER LA REGION FRONTIERE TEMPORAIRE
    end;
  end loop;
  SET_PORT ( SAVE_PORT );							--| REMETTRE LE PORT
end;
--|#################################################################################################
--|	PROCEDURE OFF_LINE
procedure OFF_LINE ( THE_LIST :FLIST ) is
  TDL	: FLISTS.TABLE_ELEMENTS	renames THE_LIST.all.all.T;				--| TABLE DE LISTE
begin
  for NELT in TDL'range loop
    TDL(NELT).INFO.FLAGS( IS_OFF_LINE ) := TRUE;						--| MARQUER OFFLINE TOUS LES ELEMENTS DE LA LISTE
  end loop;
end;
--|#################################################################################################
--|	PROCEDURE ON_LINE
procedure ON_LINE ( THE_LIST :FLIST ) is
  TDL	: FLISTS.TABLE_ELEMENTS	renames THE_LIST.all.all.T;				--| TABLE DE LISTE
begin
  for NELT in TDL'range loop
    TDL(NELT).INFO.FLAGS( IS_OFF_LINE ) := FALSE;						--| MARQUER ONLINE TOUS LES ELEMENTS DE LA LISTE
  end loop;
end;

				--------
procedure				CALC_BOX			( OF_LIST :FLIST )
is
  ENGLOBANT	: RECT			:= ( (0,0), (0,0) );					--| L ENGLOBANT A CALCULER INIT VIDE
  TDL		: FLISTS.TABLE_ELEMENTS	renames OF_LIST.all.all.T;
begin
  for NELT in TDL'range loop										--| POUR TOUS LES ELEMENTS
    declare
      FI	: FINFO	renames TDL(NELT).INFO;								--| RENOMMAGE COMMODE
    begin
      if not FI.FLAGS( INVISIBLE ) then									--| SI L'ELEMENT EST VISIBLE
        declare
          RECTELT	: RECT	:= BOX ( (OF_LIST, NELT) );							--| CALCULER SON ENGLOBANT NON SITUE
        begin
          DRAW.OFFSET_RECT ( RECTELT, FI.ICON_LOCUS );							--| LE PLACER EN POSITION AU LIEU DE L ICONE
          ENGLOBANT:= DRAW.UNION_RECT( ENGLOBANT, RECTELT );						--| ENGLOBANT DE L'EXISTANT ET DU NOUVEAU
        end;
      end if;
    end;
  end loop;
  OF_LIST.all.all.E.BOX := ENGLOBANT;									--| ACTUALISER L ENGLOBANT

end	CALC_BOX;
	--------


--|#################################################################################################
--|	PROCEDURE OPEN_ELEMENTS
procedure OPEN_ELEMENTS ( IN_LIST :FLIST ) is
  SAVE_PORT	: GRAF_PORT	:= GET_PORT;
         -- SL	: SECTION	:= INLIST.SEC;
      --|-------------------------------------------------------------------------------------------
      --|	PROCEDURE PLACELESNONPLACES
      --PROCEDURE PLACELESNONPLACES (HLIST: FLIST; SL: SECTION; NBELTSEFFECTIF: Z32; WPORTRECT: RECT);
      --  VAR EL: ELTLISTE; INDEX: Z32; WMP: HGRAF_PORT;
      --BEGIN
      --  EL:= @SL^^.ELT0;				--| POINTER LE PREMIER ELEMENT DE LA LISTE
      --  FOR INDEX:= 1 TO NBELTSEFFECTIF DO BEGIN			--| POUR TOUS LES ELEMENTS
      --    IF (Z32(EL^.FI.FDLOCATION) = $80008000) THEN BEGIN			--| SI L'ELEMENT N'A PAS DE LIEU
      --      IF (HLIST = LISTOFDESKTOP) THEN BEGIN
      --        _GETWMGRPORT(WMP); WPORTRECT:= WMP^^.PORTRECT;
      --      END
      --      ELSE BEGIN
      --        WITH WPORTRECT DO BEGIN RIGHT:= RIGHT - SCROLLBARWIDTH +1; BOTTOM:= BOTTOM - SCROLLBARWIDTH +1; END;--| DIMINUER LE RECTANGLE PORT DE FENETRE DES BARRES DE DEFILEMENT ET LE TRANSLATER AVEC TOPLEFT EN 0,0
      --      END;
      --      EL^.FI.FDLOCATION:= _NEWLOCINLIST(HLIST, EL, WPORTRECT);		--| DONNER UN NOUVEL EMPLACEMENT FENETRE DANS LE RECTANGLE FENETRE
      --      BSET(SL^^.FLAGS, MODIFIEDBIT);				--| INDIQUER QUE LA LISTE SERA A INSCRIRE
      --      BSET(EL^.FI.FDFLAGS, MODIFIEDBIT);			--| INDIQUER QUE L'ELEMENT SERA A INSCRIRE
      --    END;
      --    EL:= ELTLISTE( ADR(EL) + SIZEOF(LISTELT) - SIZEOF(LISTELT.FDNAME) + LENGTH(EL^.FDNAME)+1);	--| AVANCER AU SUIVANT
      --  END;
      --END;
      --|-------------------------------------------------------------------------------------------------
      --|	PROCEDURE CREEBARRES
      --PROCEDURE CREEBARRES (LBDEFENETRE: FLIST; HW: HWINDOW);
      --  VAR APR: ARECT; BOUNDSRECT: RECT; TITREVIDE: U1; INVISIBLE: BIN; HBARREVERTIC, HBARREHORIZ: HCONTROL;
      --BEGIN
      --  APR:= @HW^^.PORT.PORTRECT; 				--| POINTER LE PORTRECT COMME RECTANGLE DE TRACE A PRIORI
      --  TITREVIDE:= 0; INVISIBLE:= 0;
      --  WITH LBDEFENETRE^^ DO BEGIN
      --| CREER UNE BARRE VERTICEL INVISIBLE POUR LE MOMENT
      --    WITH BOUNDSRECT DO BEGIN
      --      RIGHT:= APR^.RIGHT +1; LEFT:= RIGHT - SCROLLBARWIDTH;
      --      TOP:= APR^.TOP -1; BOTTOM:= APR^.BOTTOM - SCROLLBARWIDTH +2;
      --    END;
      --    HBARREVERTIC:= _NEWCONTROL (HW, @BOUNDSRECT, ACHN(@TITREVIDE), INVISIBLE, 0, 0, 0, SCROLLBARPROC, 0);
      --| CREER UNE BARRE HORIZONTEL INVISIBLE POUR LE MOMENT
      --    WITH BOUNDSRECT DO BEGIN
      --      BOTTOM:= APR^.BOTTOM +1; TOP:= BOTTOM - SCROLLBARWIDTH;
      --      LEFT:= APR^.LEFT -1; RIGHT:= APR^.RIGHT - SCROLLBARWIDTH +2;
      --    END;
      --    HBARREHORIZ:= _NEWCONTROL (HW, @BOUNDSRECT, ACHN(@TITREVIDE), INVISIBLE, 0, 0, 0, SCROLLBARPROC, 0);
      --  END;
      --END;
  --|-------------------------------------------------------------------------------------------------
      --|	PROCEDURE CREE_FENETRE
  procedure CREE_FENETRE ( HLISTORIGINE: FLIST; WRECT: RECT; POUR_EL: FLIST_ELT; LEDIRID: FELT_IDX; LBDEFENETRE: FLIST; NUMEROELT: FELT_IDX ) is
      --  VAR NW: HWINDOW; HWLI: HWINDOWLISTINFO; ELPARENT: ELTLISTE; APR: ARECT;
  begin null;
      --  NW:= NIL; _NEWWINDOW (NW, AWRECT, @POUR_EL^.FDNAME, 1, 0, POINTER(-1), 1, ENT(NIL));	--| CREER LA FENETRE POUR LE FOLDER (UN UPDATEEVENT EST GENERE POUR TRACER LE CONTENU)
      --  HWLI:= HWINDOWLISTINFO(_NEWHANDLE(FINDERTHZ, SIZEOF(WINDOWLISTINFO)));		--| ALLOUER LE BLOC D'INFORMATIONS DE LA FENETRE
      --  WITH HWLI^^ DO BEGIN
      --    TYPEOFWINDOWINFO:= FENETREREPERTOIRE;			--| FENETRE FOLDER
      --    LIST_OF_WINDOW:= LBDEFENETRE;				--| METTRE LA LISTE POUR LA FENETRE
      --    WITH LIST_OF_WINDOW^^ DO BEGIN
      --      NOMEDITE:= NIL;				--| PAS DE NOM EN EDITION
      --      ORIGINLIST:= HLISTORIGINE; ORIGINPART:= SLORIGINE; ORIGININDEX:= NUMEROELT;	--| LA LISTE D'OUVERTURE EST L'ORIGINE DE CETTE NOUVELLE LISTE ET L'ELEMENT OUVERT D'ORIGINE DONNE SON INDICE
      --      DRAW_PORT:= HGRAF_PORT(NW);				--| LA FENETRE DONNE SON PORT POUR LE TRACE
      --      ELPARENT:= _GETELTBYINDEX(ORIGININDEX, ORIGINPART);			--| POINTER L'ELEMENT ORIGINE
      --    END;
      --    CURELTLIST:= LIST_OF_WINDOW;				--| LA LISTE COURANTE EST CELLE DE LA FENETRE OUVERTE
      --  END;
      --  WITH ELPARENT^.FI.FRSCROLL DO _SETORIGIN(H, V);			--| PLACER LE PORTRECT EN FONCTION DE LA POSITION DE DEROULEMENT POUR LE TRACE
      --  CREEBARRES (LBDEFENETRE, NW);				--| CREER LES BARRES DE DEFILEMENT
      --  NW^^.REFCON:= Z32(HWLI);				--| PLACER LA HDL DANS LE REFCON DE LA FENETRE
      --  POUR_EL^.FENETRE:= NW;				--| INDIQUER LA FENETRE OUVERTE DE L'ELEMENT EL
  end CREE_FENETRE;

--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE TROUVE_CREATEUR
procedure TROUVE_CREATEUR ( CREATEUR :OS_TYPE; DIRID :in out FOLDER; NOMEXE :in out FILNAM; AB:in out NOYAU.PROG ) is
   --  LABEL VOLUMESUIVANT, FIN;
   --  VAR SIGNATURE: OS_TYPE;
  OLDCURRESFILE: FILES.FILE_TYPE; -- PB: PARAMBLOCKREC_; ERR: ERREUR;
   --    HDLVERS: HDL; LONGCHNVERS: Z32; AINFOEXE: ADR; EXEDIRID: Z32; ACHN_NOM: ACHN;
begin
  AB := NOYAU.FIND_PROG ( CREATEUR );				--| CHERCHER SI LE PROGRAMME A DEJA ETE LANCE
  OLDCURRESFILE := CUR_RES_FILE;				--| CONSERVER LA REFERENCE DU FICHIER RESSOURCE EN COURS
   --  VOLID:= -1; DIRID:= -1; NOMEXE[0]:= CHR(0);			--| VELURS SI L'ON NE TROUVE RIEN
   --  WITH PB DO BEGIN					--| PREPARER LE BLOC POUR LE _PB_GETVINFO
   --    PBASYNC:= FALSE; PBCOMPLETION:= NIL; PBINDEX:= 0;
   --  END;
VOLUMESUIVANT:
  loop
   --  INC(PB.PBINDEX);					--| INDICE DU VOLUME A CONSIDERER				--| PASSER AU VOLUME SUIVANT
   --  ERR := _PB_GETVOLINFO(@PB);			--| TENTER DE PRENDRE SES INFORMATIONS, TERMINER S'IL Y A ERREUR
   --  IF (PB.VOLDESKTOPREFNUM <> -1) THEN BEGIN			--| S'IL Y A UN DESKTOP
   --    _USERESFILE ( PB.VOLDESKTOPREFNUM );				--| SE PLACER SUR LE DESKTOP
   --    GETVERS ( OS_TYPE(CREATEUR), HDLVERS, TRUE );			--| PRENDRE LE VERS PAR INDICE 1
   --    LONGCHNVERS:= AU1(HDLVERS^)^ +1;				--| LONGUEUR DE LA CHAINE VERSION PROPREMENT DITE
   --    AINFOEXE:= HDLVERS^ + LONGCHNVERS;				--| DEBUT DE L'INFORMATION DIRID ET NOM EVENTUEL SI DIRID EST <> -1
   --    EXEDIRID:= AZ32(AINFOEXE)^;				--| POINTER L'ID DE FOLDER DE L'EXECUTABLE
   --    IF (EXEDIRID <> -1) THEN BEGIN				--| S'IL EST VALIDE, L'EXECUTABLE EST SUR LE VOLUME
   --      ACHN_NOM:= ACHN(AINFOEXE + SIZEOF(Z32));			--| POINTER LA CHAINE NOM DE L'EXECUTABLE
   --      VOLID:= PB.PBVOLID; DIRID:= EXEDIRID;			--| DONNER LE VOLID ET LE DIRID
   --      _BLOCKMOVE(ADR(ACHN_NOM), ADR(@NOMEXE), AU1(ACHN_NOM)^ +1);		--| RECOPIER LE NOM
    exit;   --      GOTO FIN;					--| TERMINER
   --    END IF;
   --  END IF;
  end loop VOLUMESUIVANT;				--| ESSAYER UN AUTRE VOLUME

   --FIN:
   --  _USERESFILE(OLDCURRESFILE);				--| SE REMETTRE SUR LE FICHIER RESSOURCE DU DEPART
  end TROUVE_CREATEUR;
  --|-------------------------------------------------------------------------------------------------
  --|	PROCEDURE TRAITE_UN_MORCEAU
  --|-------------------------------------------------------------------------------------------------
  procedure TRAITE_UN_MORCEAU ( DL :FLIST ) is
  -- USE  ICONS;
  begin
TRAITE_LES_ELEMENTS:
    for NELT in DL.all.all.T'range loop				--| PARCOURS SUR LES INDEX D'ELEMENTS DE LA LISTE

TRAITE_UN_ELEMENT:
      declare
        DII	: FINFO	renames DL.all.all.T ( NELT ).INFO;
      begin
        if DII.FLAGS ( SELECTED ) then				--| SI L'ELEMENT EST SELECTIONNE

          if DII.ELTYP = FILE_ELT then				--| C'EST UN FICHIER OU UN EXE
--
--	CAS DE SELECTION D UN FICHIER DATA OU D UN EXECUTABLE (FICHIER EXE)
--
TRAITE_FICHIER: 
            declare
              AB		: NOYAU.PROG;
              CREATFOLD	: FOLDER;
              NOMEXE	: FILNAM;
              use NOYAU;           
            begin
              if DII.FILETYPE /= "APPL" then			--| SI C'EST UN FICHIER (PAS UNE APPLICATION)
                TROUVE_CREATEUR ( DII.CREATOR, CREATFOLD, NOMEXE, AB );		--| TROUVER LES PARAMETRES DE L'EXECUTABLE CREATEUR
                if AB = NOYAU.NO_PROG then			--| SI LE PROGRAMME CREATEUR N EST PAS LANCE
                  null;
             -- LAUNCH ( CREATFOLD, NOMEXE, AB );			--| LANCER L'APPLICATION
                end if;
                if not DII.FLAGS ( OPENED ) then			--| S'IL N'EST PAS DEJA OUVERT
                  null;
--                AMSG := GETMESSAGE; AMSG^.WHAT:= OPENEVENT;			--| PREPARER UN MESSAGE D'OUVERTURE POUR LA TACHE APPLICATION
--                TAILLENOM := AU1(@EL^.FDNAME)^+1;			--| TAILLE DU NOM DE FICHIER
--                HDLVOLDIRNOM := _NEWHANDLE(NIL, 2*SIZEOF(Z32) + TAILLENOM);		--| ALLOUER LA POIGNEE POUR LES COORDONNEES VOL DIR NOM DU FICHIER A OUVRIR
--                AZ32(HDLVOLDIRNOM^)^:= SL^^.VOLREF;			--| METTRE L'ID VOLUME
--                AZ32(Z32(HDLVOLDIRNOM^)+SIZEOF(Z32))^:= HLIST^^.DIRID;		--| METTRE L'ID FOLDER
--                BLOCKMOVE ( ADR(@EL^.FDNAME), ADR(Z32(HDLVOLDIRNOM^)+2*SIZEOF(Z32)), TAILLENOM);	--| METTRE LE NOM
--                AMSG^.PMESSAGE := HDLVOLDIRNOM;			--| ADJOINDRE LES COORDONNEES DU FICHIER A OUVRIR AU MESSAGE
--                ERR := _SENDINTERRUPTMSG(@AB^.TACHEPRINCIPEL^.EVENTQUEUE, AQELEM(AMSG));	--| L'ENVOYER
                end if;
  --            COMMMUTEPAR_ATCB (AB^.TACHEPRINCIPEL);			--| REMETTRE LE PROGRAMME EN PREMIER PLAN
              else					--| SI C'EST UN PROGRAMME
                if not DII.FLAGS ( OPENED ) then			--| S'IL N'EST PAS DEJA OUVERT
                  null;
           --     LAUNCH( SL.FOLD, DL.DFOLD.O.T(NELT).NAME, AB );		--| LE LANCER
                end if;
              end if;
            end TRAITE_FICHIER;
--
--	CAS DE SELECTION D UN DOSSIER, D UN VOLUME OU DE LA CORBEILLE
--
          else					--| FOLDER, VOLUME OU CORBEILLE
            if not DII.FLAGS(OPENED) then			--| SI L'ELEMENT N'EST PAS OUVERT
              declare
                WRECT	: RECT;
                WPORTRECT	: RECT;
              begin
                if DII.ICON_ID = TOOL_UTILS.TRASH_ICON_ID then		--| LE CAS DE LA CORBEILLE EST SPECIAL CAR ELLE CONTIENT AUTANT DE MORCEAUX QUE DE VOLUMES MONTES
                  null;
  -- --              FOLDERCONTENT( FOLDERHAVING( NAME=> "TRASHSTR", FOLDERBASE=> NOFOLDER );	--| SI LA LISTE CORBEILLE N'EXISTE PAS, LA CREER

                  WRECT.TOP_LEFT := (400, 50); WRECT.BOT_RIGHT := (460, 600);
                  WPORTRECT := WRECT;
                  OFFSET_RECT ( WPORTRECT, DII.SCROLL_POS-WRECT.TOP_LEFT );		--| PLACER LE RECTANGLE SUR LE PLAN DE COORDONNEES DE LA LISTE				--| RECTANGLE DE LA FENETRE DU FOLDER
                           -- --              PLACELESNONPLACES( TRASHLIST, TRASHLIST.SEC, WPORTRECT);
                           -- --              LB:= LISTOFTRASH;
                else
                  null;
                           -- --              LEDIRID:= EL^.REFID; LEVOLID:= SL^^.VOLREF;			--| ID DU FOLDER ET ID DU VOLUME
                           -- --              LB:= NIL; _BUILDDIRLIST( LEVOLID, LEDIRID, LB, DII.WIN_PORT_RECT );		--| CONSTRUIRE LA LISTE TOUTE NEUVE DU FOLDER OUVERT
                  WRECT := DII.WIN_PORT_RECT;
                end if;
                SHOW_OPENED ( (DL,NELT) );			--| INDIQUER L'OUVERTURE (AVANT DE CREER LA FENETRE CE QUI CHANGE DE PORT)
    --          CREE_FENETRE ( DL, WRECT, EL, LEDIRID, LB, SL, NUMEROELT );		--| CREER UNE FENETRE POUR L'AFFICHAGE DU FOLDER
                MENUS.DISABLE_ITEM ( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );	--| UNE FENETRE EST OUVERTE, PLUS RIEN A OUVRIR
                MENUS.ENABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( RANGE_WINDOW ) );	--| UNE FENETRE FOLDER PEUT ETRE RANGEE
                if DL.all.all.T'LENGTH /= 0 then			--| SI LISTE NON VIDE
                  MENUS.ENABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS( TOUT_SELECTIONNER ) );	--| SELECTALL POSSIBLE
                else MENUS.DISABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS( TOUT_SELECTIONNER ) );	--| S'IL N'Y A RIEN, PAS DE SELECTALL
                end if;
              end;
            else BRING_TO_FRONT ( DII.WIN );			--| L'ELEMENT EST DEJA OUVERT AMENER LA FENETRE EN PREMIER PLAN
            end if;
          end if;
        end if;
      end TRAITE_UN_ELEMENT;

    end loop TRAITE_LES_ELEMENTS;
  end TRAITE_UN_MORCEAU;
      
begin
  SET_PORT ( IN_LIST.all.all.E.DRAW_PORT );			--| CHANGER DE PORT DE TRACE EN CONSERVANT L'ANCIEN EST CONSERVE DANS SAVE_PORT
  TRAITE_UN_MORCEAU ( IN_LIST );
  SET_PORT ( SAVE_PORT );				--| RESTITUER L ANCIEN PORT
end OPEN_ELEMENTS;
--|#################################################################################################
   
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE SET_LIST_DRAW_CLIP
procedure SET_LIST_DRAW_CLIP is
  CUR_PORT	: GRAF_PORT	:= GET_PORT;
  CUR_PORTRECT	: RECT	:= CUR_PORT.all.all.O.PORT_RECT;
begin
  if CUR_PORT = GET_W_MGR_PORT then							--| SI L'ON TRACE DANS LE PORT DU BUREAU
    CLIP_RECT ( CUR_PORTRECT );							--| REMETTRE LE CLIP DU PORT FENETRES A SON MAX
    CLIP_ABOVE( NO_WINDOW );							--| ET RAMENER CETTE DECOUPE AUTOUR DES FENETRES
  else								--| POUR TOUT AUTRE PORT FENETRE
    CUR_PORTRECT.BOT_RIGHT := CUR_PORTRECT.BOT_RIGHT - (SCROLLER_WIDTH +1, SCROLLER_WIDTH +1);				--| RETIRER LES BARRES DU PORTRECT
    CLIP_RECT ( CUR_PORTRECT );							--| METTRE LA DECOUPE SUR LE PORT AJUSTE
  end if;
end;
--|#################################################################################################
--|	PROCEDURE SELECT_ALL
procedure SELECT_ALL ( IN_LIST :FLIST ) is
  SAVE_PORT	: GRAF_PORT	:= GET_PORT;
begin
  SET_PORT ( IN_LIST.all.all.E.DRAW_PORT );
  SET_LIST_DRAW_CLIP;
  for NELT in IN_LIST.all.all.T'range loop
    DO_SELECT ( (IN_LIST, NELT) );
  end loop;
  SET_PORT ( SAVE_PORT );
end;
--|#################################################################################################
--|	PROCEDURE DESELECT_ALL
procedure DESELECT_ALL ( IN_LIST :FLIST ) is
  SAVE_PORT	: GRAF_PORT	:= GET_PORT;
begin
  SET_PORT ( IN_LIST.all.all.E.DRAW_PORT );
  SET_LIST_DRAW_CLIP;
  for NELT in IN_LIST.all.all.T'range loop
    DESELECT ( (IN_LIST, NELT) );
  end loop;
  SET_PORT ( SAVE_PORT );
end;
--|#################################################################################################
--|	PROCEDURE ADD
procedure ADD ( FI :FINFO; NAME :STRING; TO :FLIST; ELT :out FELT_REF ) is
begin
  ELT.LST := TO;
  if TO /= null then							--| S'IL Y A UNE LISTE
    declare
      NEW_SIZE	: NATURAL	:= GET_HANDLE_SIZE( TO ) + 1;					--| L'INDICE D'INSERTION ET LA TAILLE ACTUELLE CORRESPONDENT
      INSERT	: FELT_IDX	:= FELT_IDX( NEW_SIZE );					--| INDICE D'INSERTION
    begin
      SET_HANDLE_SIZE ( TO, NEW_SIZE );							--| AGRANDIR D'UNE UNITE
      TO.all.all.T( INSERT ).INFO := FI;						--| ECRIRE L'INFO
--      TO.all.all.T( INSERT ).NAME := COPY( NAME );						--| ECRIRE LE NOM
      ELT.IDX := INSERT;
    end;
  else
    ELT.IDX := 1;
  end if;
end;
--|#################################################################################################
--|	PROCEDURE DRAG
procedure DRAG ( THELIST :FLIST; START :POINT; LIMIT, EXTINCT :RECT;
  AXIS :WINDOWS.CONSTRAINT; LISTRGN :in out RGN_HDL; OFFSETVECT :out POINT; DRAGOK :out BOOLEAN ) is
begin
  DRAGOK := FALSE;								--| VALEUR RENDUE SI LE DEPLACEMENT N'EST PAS A PRENDRE EN COMPTE
  if THELIST = null then
    return;
  end if;

TOLERANCE:
  loop
    if not EVENTS.STILL_DOWN then							--| SI LE BOUTON N'EST PLUS ENFONCE
      return;								--| TERMINER
    end if;
    declare
      D	: POINT	:= GLOBAL_TO_LOCAL ( EVENTS.GET_MOUSE ) - START;				--| ECART DE DEPLACEMENT
    begin
      if (D.H < 0) then D.H:= -D.H; end if;
      if (D.V < 0) then D.V:= -D.V; end if;						--| ECARTS AU POINT DE DEPART MIS EN VALUR ABSOLUE
      exit TOLERANCE when (D.H > 4) or (D.V > 4);						--| SORTIR SI L'ECART EST SUFFISANT
    end;
  end loop TOLERANCE;
      
  LISTRGN := NEW_RGN;							--| PRENDRE UNE NOUVELLE REGION POUR L'ENTOURAGE DE LA LISTE DES ELEMENTS TIRES
FAIRE_RGN_SELEC:
  for NELT in 1..FLISTS.GET_HANDLE_SIZE ( THELIST ) loop						--| PARCOURS SUR LES INDEX D'ELEMENTS DE LA LISTE
    declare
      NE	: FELT_IDX	:= FELT_IDX(NELT);
      EL	: FLIST_ELT renames THELIST.all.all.T( NE );
    begin
      if EL.INFO.FLAGS(SELECTED) then							--| SI L'ELEMENT EST SELECTIONNE
        declare ELTRGN : RGN_HDL := BOUNDARY ( (THELIST, NE) );					--| CALCULER LA REGION NON SITUEE DE L'ELEMENT
        begin
          OFFSET_RGN( ELTRGN, EL.INFO.ICON_LOCUS );						--| PLACER LA REGION DE L'ELEMENT AU LIEU ICONE
          UNION_RGN ( LISTRGN, ELTRGN, LISTRGN );						--| COMPLETER LA REGION DES SELECTIONS
          DISPOSE_RGN ( ELTRGN );							--| LIBERER LA REGION DE L'ELEMENT AJOUTE
        end;
      end if;
    end;
  end loop FAIRE_RGN_SELEC;
      
  INVAL_RGN ( LISTRGN );							--| METTRE LA REGION DES SELECTIONS EN REGION DE MISE A JOUR SUR LE PORT COURANT
      
  declare
    START_PT	: POINT	:= GLOBAL_TO_LOCAL (  START );					--| POINT CLIC DEPART
    WP	: GRAF_PORT	:= GET_W_MGR_PORT;						--| PORT DU GESTIONNAIRE FENETRE (LE GLOBAL)
    WP_PR	: RECT	:= WP.all.all.O.PORT_RECT;
    CP	: GRAF_PORT	:= GET_PORT;						--| PORT COURANT
    LIMITRECT	: RECT	:= WP_PR;
  begin
    if CP /= WP then							--| POUR LES PORTS FENETRES
      OFFSET_RGN ( LISTRGN, -CP.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );					--| METTRE MAINTENANT LA LISTRGN EN COORDONNEES GLOBALES (CELLES DU WINDOWMANAGER), ELLE Y RESTERA
    end if;
    SET_PORT ( WP ); CLIP_RECT ( WP_PR );						--| PASSER AU PORT DU GESTIONNAIRE FENETRES
    LIMITRECT.TOP_LEFT := LIMITRECT.TOP_LEFT + (START_PT - LISTRGN.all.all.E.TOP_LEFT);
    LIMITRECT.BOT_RIGHT := LIMITRECT.BOT_RIGHT + (START_PT - LISTRGN.all.all.E.BOT_RIGHT);
    OFFSETVECT := DRAG_GRAY_RGN ( LISTRGN, START_PT, LIMITRECT, WP_PR, NO_CONSTRAINT, TRACK_LIST_OVER_ELT'ADDRESS );
    SET_PORT ( CP );
  end;
end;
--|#################################################################################################
   
   
--|#################################################################################################
--|	OPERATIONS SUR LES SECTIONS
--|#################################################################################################
   
   
--|#################################################################################################
   --|	PROCEDURE SETMODIFIED
       -- PROCEDURE SETMODIFIED (THESECTION: SECTION) IS
      -- BEGIN THESECTION.DFOLD.O.E.FLAGS(MODIFIED):= TRUE; END;
   --|#################################################################################################


   --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
   --
   --|-------------------------------------------------------------------------------------------------
   --|	CONSTRUCTION ET MODIFICATION DE LISTES
   --|-------------------------------------------------------------------------------------------------
   --
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE TRACK_LIST_OVER_ELT
procedure TRACK_LIST_OVER_ELT is
      --  LABEL FIN;
  OU	:WIN_ZONE;
  MOUSEPT	:POINT;
  WP	:WINDOW; -- LISTEEXPLOREE: FLIST; HPART: SECTION; HWLI: HWINDOWLISTINFO;
  SAVE_PORT, SAVE_PORT_FOR_INVERT :GRAF_PORT;
      --    EL: ELTLISTE;
      --    INDEX: Z32; DANSNOM: BOOLEAN;
begin null;
  MOUSEPT := EVENTS.GET_MOUSE; FIND_WINDOW( MOUSEPT, WP, OU );		--| PRENDRE LE LIEUR DE LA SOURIS ET TESTER SUR QUEL ENDROIT ON EST
--  IF (OU = ORD(INDESK)) THEN LISTEEXPLOREE:= LISTOFDESKTOP		--| DANS LE BUREAU, PRENDRE LE PORT ADEQUAT
--  ELSE IF (OU <> ORD(INCONTENT)) THEN GOTO FIN			--| SINON, HORS D'UN CONTENU, RIEN A FAIRE
--  ELSE BEGIN
--    HWLI:= HWINDOWLISTINFO(WP^^.REFCON);			--| PRENDRE SON REFCON
--    IF (HWLI = NIL) THEN GOTO FIN;
--    WITH HWLI^^ DO BEGIN				--| S'IL EST NON NIL, CE DOIT ETRE L'INFORMATION DE FENETRE
--      IF (TYPEOFWINDOWINFO <> FENETREREPERTOIRE) THEN GOTO FIN;		--| ON EST SUR UNE FENETRE FOLDER
--      LISTEEXPLOREE:= LIST_OF_WINDOW;			--| LA LISTE A EXPLORER EST CELLE DE LA FENETRE
--    END;
--  END;
      --
  SAVE_PORT := GET_PORT;
--  IF (OU <> ORD(INDESK)) THEN THEPORT_:= HGRAF_PORT(WP) ELSE THEPORT_:= HWMANAGERPORT;	--| SE PLACER SUR LE PORT TOUCHE POUR CONVERTIR LE POINT SOURIS
--  _GLOBALTOLOCAL(MOUSEPT);				--| CONVERTIR LE POINTE EN COORDONNEES LOCELS
--  EL:= _FINDELT(MOUSEPT, LISTEEXPLOREE, HPART, INDEX, DANSNOM);		--| CHERCHER UN EVENTUEL ELEMENT SOUS LE CURSEUR
--  IF (EL <> ELTLISTE(NIL)) THEN WITH EL^.FI DO BEGIN			--| ON EST SUR UN ELEMENT
--    IF NOT(BTST(FDFLAGS, SELECTBIT)) THEN BEGIN			--| L'ELEMENT TROUVE NE FAIT PAS DEJA PARTIE DE LA SELECTION
--      IF ((FDICONID = DIRICNID) OR (FDICONID = FLOPPYICNID) OR (FDICONID = TRASHICNID)) THEN BEGIN--| C'EST UN FOLDER
--        IF (DROPLIST = NIL) THEN BEGIN			--| S'IL N'Y A PAS D'ELEMENT MIS EN EVIDENCE
--          DROPLIST:= LISTEEXPLOREE;
-- DROPPART:= HPART;	--| LA LISTE INTERESSEE PAR LA POSITION DE LA SOURIS DEVIENT LA LISTE DE DROP
-- DROPELTINDEX:= INDEX;	--| L'INDEX TROUVE DEVIENT CELUI DE L'ELEMENT DE DROP
-- ADROPELT:= EL;		--| L'ELEMENT TROUVE EST CELUI DE DROP
--          BSET(FDFLAGS, MOUSEOVERBIT); _INVERTELEMENT(EL);			--| INDIQUE L'ELEMENT COMME SURVOLE ET L'INVERSER
--        END
--        ELSE BEGIN					--| IL Y A DEJA UNE LISTE DE DROP, DONC UN ELEMENT SUR LEQUEL ON ETAIT
--          ADROPELT:= _GETELTBYINDEX(DROPELTINDEX, DROPPART);		--| RETROUVER CET ELEMENT
--          IF (ADROPELT <> EL) THEN BEGIN			--| SI L'ON EST SUR UN ELEMENT DIFFERENT DE CELUI SUR LEQUEL ON ETAIT (OU SUR RIEN)
            SAVE_PORT_FOR_INVERT := GET_PORT; SET_PORT( DROP_LIST.all.all.E.DRAW_PORT );	--| SE PLACER SUR LE PORT DE L'ELEMENT SURVOLE
--            BCLR(ADROPELT^.FI.FDFLAGS, MOUSEOVERBIT); _INVERTELEMENT(ADROPELT);		--| DECLARER L'ANCIEN COMME NON SURVOLE ET L'INVERSER
            SET_PORT( SAVE_PORT_FOR_INVERT );			--| RESTAURER L'ANCIEN PORT
--            BSET(FDFLAGS, MOUSEOVERBIT); _INVERTELEMENT(EL);		--| DECLARER LE NOUVEL ELEMENT COMME SURVOLE ET L'INVERSER
--            DROPLIST:= LISTEEXPLOREE; DROPPART:= HPART; DROPELTINDEX:= INDEX; ADROPELT:= EL;	--| METTRE LA LISTE, L'INDICE D'ELEMENT ET L'ELEMENT SURVOLE QUI ONT PU CHANGER
--          END;
--        END;
--      END;
--    END;
--  END
--  ELSE BEGIN					--| ON EST HORS DE TOUT ELEMENT
--    IF (DROPLIST <> NIL) THEN BEGIN				--| MAIS ON ETAIT SUR UN ELEMENT
--      ADROPELT:= _GETELTBYINDEX(DROPELTINDEX, DROPPART);			--| RETROUVER CET ELEMENT
--      SAVE_PORTFORINVERT:= THEPORT_; THEPORT_:= DROPLIST^^.DRAW_PORT;		--| SE PLACER SUR LE PORT DE L'ELEMENT SURVOLE
--      BCLR(ADROPELT^.FI.FDFLAGS, MOUSEOVERBIT); _INVERTELEMENT(ADROPELT);		--| DECLARER L'ELEMENT PRECEDEMMENT ALLUME COMME NON SURVOLE ET L'INVERSER
--      DROPLIST:= NIL; DROPPART:= NIL; ADROPELT:= NIL;			--| ANNULER LE POINTEUR DE LISTE ET L'ELEMENT POINTE
--      THEPORT_:= SAVE_PORTFORINVERT;				--| RESTAURER L'ANCIEN PORT
--    END;
--  END;
  SET_PORT ( SAVE_PORT );
      --FIN:
end TRACK_LIST_OVER_ELT;
   --
   --
   --|-------------------------------------------------------------------------------------------------
   --|	FENETRES INFORMATIONS
   --|-------------------------------------------------------------------------------------------------
   --
--|#################################################################################################
--|	PROCEDURE DRAW_INFO_CONTENT
procedure DRAW_INFO_CONTENT ( FOR_WINDOW :WINDOW ) is
  WI	: WIN_INFO	:= INFO ( FOR_WINDOW );
  FI	: FONT_INFO;
  HAUTEURLIGNE, V	: SHORT;
  INUTILE	: SHORT;
  IC	: ICON_HDL;
begin
  TEXT_FONT ( STANDARD_FONT'POS ( SYSTEM_FONT ) );
  FI := GET_FONT_INFO; HAUTEURLIGNE := FI.LEADING + FI.ASCENT + FI.DESCENT;		--| INFORMATION SUR LA HAUTEUR DE TEXTE SYSTEME
      
  ICONS.SET_ICON ( WI.all.all.O.FI, IC, INUTILE );
  PLOT_ICON ( ((10,10), (10+COTE_ICONE, 10+COTE_ICONE )), IC );				--| PLACER ET TRACER L'ICONE
      
  MOVE_TO ( (26,52) ); TEXT_FONT ( STANDARD_FONT'POS ( GENEVA ) );
  DRAW_STRING ( WI.all.all.O.CHN_NOM );				--| ECRIRE LA CHAINE DU NOM DE L'ELEMENT
      
  V := HAUTEURLIGNE+40;
  TEXT_FONT ( STANDARD_FONT'POS ( SYSTEM_FONT ) ); MOVE_TO ( (V,10) ); DRAW_STRING ( TYPE_STR );
  TEXT_FONT ( STANDARD_FONT'POS ( GENEVA ) ); DRAW_STRING ( WI.all.all.O.CHN_TYPE );
  V := V + HAUTEURLIGNE;
      
  TEXT_FONT ( STANDARD_FONT'POS ( SYSTEM_FONT ) ); MOVE_TO ( (V,10) ); DRAW_STRING ( TAILLE_STR );
  TEXT_FONT ( STANDARD_FONT'POS ( GENEVA ) ); DRAW_STRING ( WI.all.all.O.CHN_TAILLES );
  V := V + 2 * HAUTEURLIGNE;
      
  TEXT_FONT ( STANDARD_FONT'POS ( SYSTEM_FONT ) ); MOVE_TO ( (V,10) ); DRAW_STRING ( ACCES_STR );
  V := V + 3 * HAUTEURLIGNE;
     
  TEXT_FONT ( STANDARD_FONT'POS ( SYSTEM_FONT ) ); MOVE_TO ( (V,10) ); DRAW_STRING ( CREE_LE_STR );
  V := V + HAUTEURLIGNE;
     
  TEXT_FONT ( STANDARD_FONT'POS ( SYSTEM_FONT ) ); MOVE_TO ( (V,10) ); DRAW_STRING ( MODIFIE_LE_STR );
  V := V + 2 * HAUTEURLIGNE;
     
  if WI.all.all.O.FI.FILETYPE = "APPL" then				--| SI L'ON A UN EXECUTABLE
    TEXT_FONT ( STANDARD_FONT'POS ( SYSTEM_FONT ) ); MOVE_TO ( (V,10) ); DRAW_STRING ( MEMOIRE_STR );
    V := V + HAUTEURLIGNE;
    declare RTAILLEMEM	: RECT	:= WI.all.all.O.HEAP_SIZE_TEXT.all.all.E.DEST_RECT;
    begin INSET_RECT ( RTAILLEMEM, (-3, -3) ); FRAME_RECT ( RTAILLEMEM ); end;
  end if;
end DRAW_INFO_CONTENT;
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
--|	PROCEDURE TREEINFO
procedure TREEINFO (FORFOLDER :FOLDER; NBFOL, NBFIL, TOTALPHYSIZE, TOTALLOGSIZE :out LONG) is
  NBELEMENTS	:NATURAL;
  ICI	:constant STRING(1..1)	:= ":";		--| CHAINE ":" POUR LES GET_CAT_INFO
  CI	:CATINFO;
  NFOL, NFIL	:LONG	:= 0;
  TLOG, TPHY	:LONG	:= 0;
begin
--  CI := GET_CAT_INFO ( ICI, FORFOLDER );			--| LIRE L'INFORMATION DU FOLDER A EXPLORER
  NBELEMENTS := NATURAL(CI.VALENCE);				--| NOMBRE D'ELEMENTS DANS LE FOLDER CORBEILLE
  for INDEX in 1..NBELEMENTS loop				--| BOUCLE D'EXPLORATION
--    CI := GET_CAT_INFO( ICI, FORFOLDER, INDEX);			--| LIRE PAR INDEX 1 L'INFORMATION DE L'ELEMENT
    if CI.ELTTYPE = FOLDER_ELT then
      NFOL:= NFOL + 1;				--| UN FOLDER EN PLUS
--    INFOSARBORESCENCE(APB, DRID, NBDIRS, NBFICHS, CUMULTAILLEPHY, CUMULTAILLELOG);	--| PARCOURIR L'ARBORESCENCE
    else
      NFIL := NFIL + 1;				--| UN FICHIER EN PLUS
      TPHY := TPHY + CI.DAT_PHYLEN + CI.RES_PHYLEN;
      TLOG := TLOG + CI.DAT_LOGLEN + CI.RES_LOGLEN;
    end if;
  end loop;
  NBFOL := NFOL; NBFIL := NFIL; TOTALPHYSIZE := TPHY; TOTALLOGSIZE := TLOG;
end;
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
--|	PROCEDURE DO_LIRE_INFOS
procedure DO_LIRE_INFOS is
      --  VAR NW: HWINDOW; WRECT, RTAILLEMEM: RECT; TROUVEQUELQUECHOSE: BOOLEAN;
      --    HWLI: HWINDOWLISTINFO; EL: ELTLISTE; NELT: Z32; SL: SECTION;
      --    CHNDEUXPOINTS: STRING[1];
      --    FNTI: FONTINFO; HAUTEURLIGNE, V: Z16;
      --
      --  PROCEDURE COLLECTEINFOS (SL: SECTION; EL: ELTLISTE; HWLI: HWINDOWLISTINFO);
      --    VAR VOLID, DIRID: ENT; PB: PARAMBLOCKREC_; ERR: ERREUR;
      --      TAILLEPHYSIQUEENMULTIPLE, TAILLELOGIQUEENOCTETS, NBDIRS, NBFICHS, NBTOTELLTS: Z32; NBDIV: ENT;
      --      ACH: ACHN; CHN1: STRING[63]; NOMEXE: STRING[31];
      --      RT_CREATEUR: RESTYPE;
      --      REPERTOIRE, VOLUME: BOOLEAN;
      --      AB: ABCP;
      --      RESFILEID: ENT; SIZEHDL: HDL; ASRR: ASIZE_RESRECORD;
      --  BEGIN
      --    VOLID:= SL^^.VOLREF; DIRID:= CURELTLIST^^.DIRID;			--| ID DE VOLUME ET ID DE FOLDER DE L'ELEMENT
      --    WITH PB DO BEGIN				--| PREPARER LE BLOC POUR LE _GETCATINFO
      --      PBASYNC:= FALSE; PBCOMPLETION:= NIL;
      --      PBINDEX:= -1; PBVOLID:= VOLID; PBDIRID:= DIRID;
      --      IF (EL^.REFID = 1) THEN BEGIN				--| SI L'ON A UN ELEMENT RACINE (UN VOLUME)
      --        VOLUME:= TRUE;
      --        CHNDEUXPOINTS[0]:= CHR(1); CHNDEUXPOINTS[1]:= CHR(ORD(SEP_DEUXPOINTS));	--| METTRE ':' DANS LE NOM POUR LE _PB_GETCATINFO
      --        PBNAMEPTR:= @CHNDEUXPOINTS;
      --      END
      --      ELSE BEGIN VOLUME:= FALSE; PBNAMEPTR:= @EL^.FDNAME; END;		--| SINON METTRE LE NOM DE L'ELEMENT
      --    END;
      --    ERR:= _PB_GETCATINFO(@PB);				--| INFORMATIONS CONCERNANT L'ELEMENT
      --
      --    IF (PB.PBT = DIRPARAM) THEN BEGIN				--| SI C'EST UN FOLDER
      --      REPERTOIRE:= TRUE;
      --      ACH:= PB.DR_ANAME;				--| ADRESSE DE LA CHAINE NOM
      --      WITH HWLI^^ DO BEGIN
      --        DATECREAT:= PB.DRCREATION; DATEMODIF:= PB.DRMODIFICATION;
      --      END;
      --      NBDIRS:= 0; NBFICHS:= 0; NBTOTELLTS:= 0; TAILLEPHYSIQUEENMULTIPLE:= 0; TAILLELOGIQUEENOCTETS:= 0;
      --      _INFOSARBORESCENCE(@PB, PB.DRID, NBDIRS, NBFICHS, TAILLEPHYSIQUEENMULTIPLE, TAILLELOGIQUEENOCTETS);
      --      NBTOTELLTS:= NBTOTELLTS + NBDIRS + NBFICHS;
      --    END
      --    ELSE IF (PB.PBT = FILEPARAM) THEN BEGIN			--| SI C'EST UN FICHIER
      --      REPERTOIRE:= FALSE;
      --      ACH:= PB.FL_ANAME;				--| ADRESSE DE LA CHAINE NOM
      --      TAILLEPHYSIQUEENMULTIPLE:= PB.FLDPHYLEN + PB.FLRPHYLEN;		--| TAILLE PHYSIQUE TOTEL EN OCTETS
      --      TAILLELOGIQUEENOCTETS:= PB.FLDLOGLEN + PB.FLRLOGLEN;			--| TAILLE LOGIQUE TOTEL EN OCTETS
      --      WITH HWLI^^ DO BEGIN
      --        DATECREAT:= PB.FLCREATION; DATEMODIF:= PB.FLMODIFICATION;
      --      END;
      --    END;
      --
      --    _BLOCKMOVE(ADR(ACH), ADR(@HWLI^^.CHN_NOM), AU1(ACH)^+1);			--| RECOPIER LA CHAINE NOM
      --
      --    NBDIV:= 0;					--| TAILLE NON DIVISEE, EN OCTETS
      --    WHILE (TAILLEPHYSIQUEENMULTIPLE > 1024) DO BEGIN			--| SI LA TAILLE PHYSIQUE DEPASSE UN FACTEUR MULTIPLICATEUR K
      --      TAILLEPHYSIQUEENMULTIPLE:= TAILLEPHYSIQUEENMULTIPLE DIV 1024;		--| DIVISER PAR LE FACTEUR
      --      NBDIV:= NBDIV + 1;				--| CONSERVER LE NB DE DIVISIONS
      --    END;
      --
      --    ACH:= @HWLI^^.CHN_TAILLES;				--| POINTE LA CHAINE DES TAILLES DU BLOC INFORMATIONS DE LA FENETRE
      --    AU1(ACH)^:= 0;					--| CHAINE DE CONCATENATION VIDE AU DEBUT
      --    IF (NBDIV > 0) THEN BEGIN				--| S'IL Y A UNE TAILLE PHYSIQUE EN MULTIPLE DE L'OCTET (C'EST NORMELMENT LE CAS)
      --      CHN1:= CHNOFINTEGER(TAILLEPHYSIQUEENMULTIPLE);			--| CHAINE DU NOMBRE DE MULTIPLES
      --      STRCAT(ACH, @CHN1, ACH);				--| EXEMPLE : '125 KO'
      --      _GETINDSTRING (CHN1, 129, NBDIV);				--| CHAINE DU MULTIPLE (KO, MO OU GO)
      --      STRCAT(ACH, @CHN1, ACH);				--| EXEMPLE : '125 KO'
      --      _GETINDSTRING (CHN1, 129, 4);				--| CHAINE ', '
      --      STRCAT(ACH, @CHN1, ACH);				--| EXEMPLE : '125 KO, '
      --    END;
      --    CHN1:= CHNOFINTEGER(TAILLELOGIQUEENOCTETS);			--| CHAINE DU NOMBRE D'OCTETS
      --    STRCAT(ACH, @CHN1, ACH);				--| EXEMPLE : '125 KO, 121657'
      --    _GETINDSTRING (CHN1, 129, 5);				--| CHAINE ' OCTET(S) '
      --    STRCAT(ACH, @CHN1, ACH);				--| EXEMPLE : '125 KO, 121657 OCTET(S)'
      --    IF (REPERTOIRE) THEN BEGIN				--| SI C'EST UN DOSSIER
      --      _GETINDSTRING (CHN1, 129, 6);				--| CHAINE ' POUR '
      --      STRCAT(ACH, @CHN1, ACH);				--| EXEMPLE : '125 KO, 121657 OCTET(S) POUR '
      --      CHN1:= CHNOFINTEGER(NBTOTELLTS);				--| CHAINE DU NOMBRE D'ELEMENTS
      --      STRCAT(ACH, @CHN1, ACH);				--| EXEMPLE : '125 KO, 121657 OCTET(S) POUR 5'
      --      _GETINDSTRING (CHN1, 129, 7);				--| CHAINE ' ELEMENTS'
      --      STRCAT(ACH, @CHN1, ACH);				--| EXEMPLE : '125 KO, 121657 OCTET(S) POUR 5 ELEMENTS'
      --    END;
      --
      --    ACH:= @HWLI^^.CHN_TYPE;				--| POINTE LA CHAINE DE TYPE DU BLOC INFORMATIONS DE LA FENETRE
      --    AU1(ACH)^:= 0;					--| CHAINE DE CONCATENATION VIDE AU DEBUT
      --    IF (REPERTOIRE) THEN BEGIN				--| SI C'EST UN FOLDER
      --      IF (VOLUME) THEN _GETINDSTRING (CHN1, 128, 4)			--| CHAINE 'VOLUME'
      --      ELSE _GETINDSTRING (CHN1, 128, 1);			--| CHAINE 'DOSSIER'
      --      STRCAT(ACH, @CHN1, ACH);				--| EXEMPLE : 'DOSSIER'
      --    END
      --    ELSE BEGIN					--| SI C'EST UN FICHIER
      --      IF (Z32(HWLI^^.FI.FDTYPE) = Z32('APPL')) THEN BEGIN			--| SI C'EST UNE APPLICATION
      --        _GETINDSTRING (CHN1, 128, 3);				--| CHAINE 'APPLICATION'
      --        STRCAT(ACH, @CHN1, ACH);				--| EXEMPLE : 'APPLICATION'
      --
      --        _OPENRESFILE (VOLID, DIRID, @HWLI^^.CHN_NOM, RESFILEID);		--| OUVRIR LE FICHIER RESSOURCE DE L'APPLICATION
      --        _GETRESOURCE (RESTYPE(Z32('SIZE')), 0, SIZEHDL);			--| PRENDRE LA RESSOURCE SIZE
      --        ASRR:= ASIZE_RESRECORD(SIZEHDL^);			--| POINTER SES INFORMATIONS
      --        ACH:= @HWLI^^.CHNTAILLETASSOUHAITE;			--| POINTE LA CHAINE DES TAILLES DU BLOC INFORMATIONS DE LA FENETRE
      --        AU1(ACH)^:= 0;				--| CHAINE DE CONCATENATION VIDE AU DEBUT
      --        CHN1:= CHNOFINTEGER(ASRR^.TAILLETASSOUHAITE DIV 1024);		--| CONVERTIR LA TAILLE DE TAS
      --        STRCAT(ACH, @CHN1, ACH);
      --        ACH:= @HWLI^^.CHNTAILLETASMIN;				--| POINTE LA CHAINE DES TAILLES DU BLOC INFORMATIONS DE LA FENETRE
      --        AU1(ACH)^:= 0;				--| CHAINE DE CONCATENATION VIDE AU DEBUT
      --        CHN1:= CHNOFINTEGER(ASRR^.TAILLETASMIN DIV 1024);			--| CONVERTIR LA TAILLE DE TAS MIN
      --        STRCAT(ACH, @CHN1, ACH);
      --        _CLOSERESFILE (RESFILEID);				--| FERMER LE FICHIER RESSOURCE DE L'APPLICATION
      --      END
      --      ELSE BEGIN					--| FICHIER DE DONNEES
      --        _GETINDSTRING (CHN1, 128, 2);				--| CHAINE 'DOCUMENT '
      --        STRCAT(ACH, @CHN1, ACH);				--| EXEMPLE : 'DOCUMENT '
      --        TROUVE_CREATEUR(PB.FLFNDRINFO.FDCREATOR, VOLID, DIRID, NOMEXE, AB);		--| ALLER CHERCHER LE NOM DU CREATEUR
      --        STRCAT(ACH, ACHN(@NOMEXE), ACH);			--| EXEMPLE : 'DOCUMENT PROGRAMMEUR'
      --      END;
      --    END;
      --  END;
      --
begin
  null;
     --  TROUVEQUELQUECHOSE:= FALSE;
      --  IF (CURELTLIST = NIL) THEN GOTO FIN;
      --  _SETRECT(WRECT,10,50,260,330);
      --
      --  WITH CURELTLIST^^ DO BEGIN				--| CHERCHER S'IL Y A DES ELEMENTS SELECTIONNES DANS LA LISTE COURANTE
      --    SL:= SL1;
      --    WHILE (SL <> NIL) DO BEGIN
      --      EL:= ELTLISTE(@SL^^.ELT0);
      --      FOR NELT:= 0 TO SL^^.NBELTS-1 DO WITH EL^ DO BEGIN			--| PARCOURS SUR LES INDEX D'ELEMENTS DE LA LISTE
      --        IF BTST(FI.FDFLAGS, SELECTBIT) THEN BEGIN			--| SI L'ELEMENT EST SELECTIONNE
      --          IF BTST(FI.FDFLAGS, INFOOPENBIT) THEN BEGIN			--| L'ELEMENT A DEJA UNE FENETRE INFORMATION OUVERTE
      --          END
      --          ELSE BEGIN
      --            TROUVEQUELQUECHOSE:= TRUE;
      --            _OFFSETRECT(WRECT, NELT*5, NELT*5);			--| DECELR UN PEU LE RECTANGLE FUTUR DE LA FENETRE
      --            NW:= NIL; _NEWWINDOW (NW, @WRECT, @FDNAME, 1, NOGROWDOCPROC, POINTER(-1), 1, ENT(NIL));	--| CREER LA FENETRE
      --            HWLI:= HWINDOWLISTINFO(_NEWHANDLE(FINDERTHZ, SIZEOF(WINDOWLISTINFO)));	--| ALLOUER SON ENREGISTREMENT D'INFORMATION FENETRE
      --            WITH HWLI^^ DO BEGIN				--| LE REMPLIR
      --              TYPEOFWINDOWINFO:= FENETREINFORMATION;
      --              FI:= EL^.FI;
      --              INFOORIGINLIST:= CURELTLIST;
      --              INFOORIGINPART:= SL;
      --              INFOORIGININDEX:= NELT;
      --            END;
      --            NW^^.REFCON:= Z32(HWLI);
      --
      --            IF (SL^^.VOLREF <> -1) THEN COLLECTEINFOS (SL, EL, HWLI)		--| SI L'ON A PAS UN MORCEAU CORBEILLE
      --            ELSE BEGIN				--| SI L'ON DEMANDE L'INFORMATION POUR LA CORBEILLE
      --            END;
      --
      --            IF (Z32(FI.FDTYPE) = Z32('APPL')) THEN BEGIN			--| SI L'ON A UN EXECUTABLE
      --              _TEXT_FONT(ORD(GENEVA)); _GET_FONT_INFO(FNTI); HAUTEURLIGNE:= FNTI.LEADING+FNTI.ASCENT+FNTI.DESCENT;--| INFORMATION SUR LA HAUTEUR DE TEXTE SYSTEME
      --              _TEXT_FONT(ORD(SYSTEM_FONT));
      --              V:= 212;
      --              _SETRECT(RTAILLEMEM, 10, V, 60, V+20);
      --              WITH HWLI^^ DO BEGIN
      --                HEAPSIZETEXT:= _TENEW(@RTAILLEMEM, @RTAILLEMEM);
      --                _TESETTEXT (ADR(@CHNTAILLETASSOUHAITE)+1, AU1(@CHNTAILLETASSOUHAITE)^, HEAPSIZETEXT);
      --              END;
      --            END;
      --
      --            BSET(FI.FDFLAGS, INFOOPENBIT);
      --          END;
      --        END;
      --        EL:= ELTLISTE( ADR(EL) + SIZEOF(LISTELT) - SIZEOF(LISTELT.FDNAME) + LENGTH(FDNAME) + 1);
      --      END;
      --      SL:= SL^^.NEXTLP;
      --    END;
      --
      --
      --    IF NOT(TROUVEQUELQUECHOSE) THEN BEGIN			--| S'IL N'Y AVAIT RIEN DANS LA LISTE, DONNER DES INFORMATIONS SUR L'ELEMENT ORIGINE DE LA FENETRE
      --      IF (ORIGINLIST <> NIL) THEN BEGIN
      --        EL:= _GETELTBYINDEX(ORIGININDEX, ORIGINPART);
      --        WITH EL^ DO BEGIN
      --          IF BTST(FI.FDFLAGS, INFOOPENBIT) THEN BEGIN			--| L'ELEMENT A DEJA UNE FENETRE INFORMATION OUVERTE
      --          END
      --          ELSE BEGIN
      --            _OFFSETRECT(WRECT, NELT*5, NELT*5);
      --            NW:= NIL; _NEWWINDOW (NW, @WRECT, @FDNAME, 1, NOGROWDOCPROC, POINTER(-1), 1, ENT(NIL));
      --            HWLI:= HWINDOWLISTINFO(_NEWHANDLE(FINDERTHZ, SIZEOF(WINDOWLISTINFO)));
      --            WITH HWLI^^ DO BEGIN
      --              TYPEOFWINDOWINFO:= FENETREINFORMATION;
      --              FI:= EL^.FI;
      --              INFOORIGINLIST:= ORIGINLIST;
      --              INFOORIGINPART:= ORIGINPART;
      --              INFOORIGININDEX:= ORIGININDEX;
      --            END;
      --            NW^^.REFCON:= Z32(HWLI);
      --            COLLECTEINFOS (ORIGINPART, EL, HWLI);
      --            BSET(FI.FDFLAGS, INFOOPENBIT);
      --          END;
      --        END;
      --      END;
      --    END;
      --    _DISABLEITEM(HM_FILE, ORD(NEWFOLDERITEM));			--| ON NE PEUT CREER DE DOSSIER DANS LA FENETRE INFORMATION
      --  END;
      --FIN:
end;


--|-------------------------------------------------------------------------------------------------
--|	GESTION DES APPLICATIONS
--|-------------------------------------------------------------------------------------------------

--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
procedure INSTALL_EXE is
      --  CONST TAILLEFREF = SIZEOF(RESTYPE) + SIZEOF(Z16);
      --  VAR APPLRESFILEID, BNDLRESID: ENT; HDLVERS, HDLBNDL, HDLICNL: HDL; ANBFREFS: AZ16;
      --    ERR: ERREUR; RT_CREATEUR: RESTYPE; NFREF, DESKTOPICNLID, DESKTOPFILEID: Z16; AICNLID: AZ16;
begin
         null;
      --  WITH APB^ DO _OPENRESFILE (PBVOLID, PBDIRID, PBNAMEPTR, APPLRESFILEID);		--| OUVRIR LE FICHIER RESSOURCE CONTENANT LE BNDL
      --  RT_CREATEUR:= RESTYPE(APB^.FLFNDRINFO.FDCREATOR);			--| RESTYPE POUR LE CREATEUR
      --|	TRANSFERER LA RESSOURCE VERS AVEC CHANGEMENT D'ID (PASSE DE 0 A UN ID UNIQUE QUI EST AUSSI CELUI DU BNDL)
      --  _GETRESOURCE(RT_CREATEUR, 0, HDLVERS);			--| PRENDRE LA VERS SANS MISE EN ORDRE PROCESSEUR (RIEN A MODIFIER)			--| PRENDRE LE VERS PAR ID 0
      --  _DETACHRESOURCE(HDLVERS);				--| DETACHER CETTE POIGNEE
      --
      --  APB^.PBINDEX:= 0;					--| RECHERCHE PAR VOLID POUR LE _PB_GETVOLINFO
      --  ERR:= _PB_GETVOLINFO(APB);				--| LIRE L'INFORMATION DU VOLUME CONTENANT LE DESKTOP
      --  DESKTOPFILEID:= APB^.VOLDESKTOPREFNUM;
      --  _USERESFILE(APB^.VOLDESKTOPREFNUM);				--| SE PLACER SUR LE DESKTOP DU VOLUME
      --  BNDLRESID:= _UNIQUEID(RESTYPE(Z32('BNDL')));			--| PRENDRE UN ID UNIQUE POUR LE BNDL (ET LE VERS) DANS LE DESKTOP
      --  _ADDRESOURCE(HDLVERS, RT_CREATEUR, BNDLRESID, NIL);			--| AJOUTER LA RESSOURCE VERS AVEC LE MEME ID QUE CELUI UNIQUE DU BNDL
      --|	PRENDRE ET TRANSFORMER LE BNDL
      --  _USERESFILE(APPLRESFILEID);				--| SE REMETTRE SUR LE FICHIER RESSOURCE D'APPLICATION
      --  GETBNDL(0, HDLBNDL, TRUE);				--| PRENDRE LE BNDL EN ORDRE PROCESSEUR PAR INDICE 1 (L'ID 0 EST INUTILE)
      --  _DETACHRESOURCE(HDLBNDL);				--| DETACHER CETTE POIGNEE QUE L'ON VA MODIFIER
      --  _HLOCK(HDLBNDL);					--| VERROUILLER LA POIGNEE DETACHEE BNDL (IL NE DOIT PAS BOUGER, ON Y POINTE)
      --  ANBFREFS:= AZ16(HDLBNDL^);				--| ADRESSE DU NOMBRE DE FREFS
      --  AICNLID:= AZ16(ADR(ANBFREFS) + SIZEOF(Z16) + SIZEOF(RESTYPE));		--| ADRESSE DU PREMIER ID D'ICNL
      --  FOR NFREF:= 1 TO ANBFREFS^ DO BEGIN				--| POUR TOUS LES FREFS
      --    _USERESFILE(APPLRESFILEID);				--| SE REMETTRE SUR LE FICHIER RESSOURCE D'APPLICATION
      --    _GETRESOURCE(RESTYPE(Z32('ICNL')), AICNLID^, HDLICNL);			--| PRENDRE L'ICNL
      --    _DETACHRESOURCE(HDLICNL);				--| DETACHER AVANT REAJOUT
      --    _USERESFILE(DESKTOPFILEID);				--| SE PLACER SUR LE DESKTOP DU VOLUME
      --    DESKTOPICNLID:= _UNIQUEID(RESTYPE(Z32('ICNL')));			--| PRENDRE UN ID UNIQUE POUR LE FREF DANS LE DESKTOP
      --    _ADDRESOURCE(HDLICNL, RESTYPE(Z32('ICNL')), DESKTOPICNLID, NIL);		--| AJOUTER LA RESSOURCE ICNL DANS LE DESKTOP
      --    AICNLID^:= DESKTOPICNLID;				--| METTRE L'ID D'ICNL DU DESKTOP DANS LE BNDL BUREAU
      --    AICNLID:= AZ16(ADR(AICNLID) + TAILLEFREF);			--| MONTER LE POINTEUR D'ID
      --  END;
      --  PERMUTERESSOURCEBNDL (HDLBNDL);				--| REMETTRE EN ORDRE FICHIER LE BNDL
      --  _HNOINORDER(HDLBNDL);				--| N'EST PLUS EN ORDRE PROCESSEUR
      --  FAUX( HDLBNDL, ESTVERROUILLE );				--| DEVERROUILLER LA POIGNEE BNDL
      --  _ADDRESOURCE(HDLBNDL, RESTYPE(Z32('BNDL')), BNDLRESID, NIL);		--| AJOUTER LA RESSOURCE BNDL AVEC SON ID IDENTIQUE A CELUI DE LA VERS
      --  _CLOSERESFILE(APPLRESFILEID);				--| FERMER LE FICHIER APPLICATION
      --  _UPDATERESFILE(DESKTOPFILEID);				--| METTRE A JOUR LE DESKTOP
end;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
   
   
   
   
   
begin								--| INITIALISATION DU GESTIONNAIRE DE LISTES BUREAU
   
   --  ADESKREDRAWHOOK:= DESSINERLALISTOFDESKTOP'ACCESS;
   --  FREELOCONDESK.H:= SCREENWIDTH_ - ICON_DISTANCE;
   --  FREELOCONDESK.V:= ICON_DISTANCE;
   --  AHOOKBUREAU:= HOOKBUREAU'ACCESS;							--| METTRE L'ADRESSE DE LA ROUTINE D'ACCES AU BUREAU PAR LE SYSTEME DE FICHIERS
   
  declare
    WPORT		: GRAF_PORT	:= WINDOWS.GET_W_MGR_PORT;						--| PRENDRE LE PORT DU GESTIONNAIRE DES FENETRES
    C		: RECT		:= WPORT.all.all.O.PORT_RECT;						--| RECTANGLE DE CE PORT
    PT		: POINT		:= C.BOT_RIGHT - (80,80);						--| A 80 80 DU COIN BAS DROIT LIEU DE L ICONE CORBEILLE
    CLK		: CALENDAR.TIME	:= CALENDAR.CLOCK;							--| PRENDRE LA DATE/HEURE
    FI		: FINFO		:= (								--| FABRIQUER LE FINFO DE LA CORBEILLE
					ELTYP		=> FOLDER_ELT,				--| LA CORBEILLE EST UN DOSSIER
					ICON_LOCUS	=> PT,					--| DANS LE COIN EN BAS A DROITE AU POINT PRECEDENT
					ICON_ID		=> TOOL_UTILS.TRASH_ICON_ID,			--| IDENTIFICATEUR DE L ICONE CORBEILLE
					VALENCE		=> 0,					--| INITIALEMENT RIEN DEDANS
					FLAGS		=> (others=> FALSE),			--| PAS DE BANNIERE
					AWAY_FROM		=> 0,					--| N A PAS D ORIGINE
					CREATION_DATE	=> CLK,					--| DATE/HEURE ACTUELLE
					MODIF_DATE	=> CLK,
				--	BACKUP_DATE	=> CLK,
					IFOL		=> 1,					--| IDENTIFICATEUR DE DOSSIER A 1
					OPEN_CHAIN	=> 0,
					WIN		=> NO_WINDOW,				--| PAS DE FENETRE OUVERTE A CE POINT
					WIN_PORT_RECT	=> ((0,0),(0,0)),				--| RECTANGLE PORT VIDE
					SCROLL_POS	=> (0,0)					--| PAS DE POSITION DE DEFILEMENT
					);
    NOM_CORB	: FILNAM		:= (9,"Corbeille                      ");				--| NOM DE LA CORBEILLE (DEVRAIT ETRE EXTRAIT DES RESSOURCES)

  begin

    DESKTOP_LIST := FLISTS.NEW_HANDLE( 1 );								--| ALLOUER UNE LISTE POUR LE BUREAU A UN SEUL ELEMENT (LA CORBEILLE)
    DESKTOP_LIST.all.all := (
			PREMIER	=> FELT_IDX'FIRST,
			DERNIER	=> FELT_IDX'FIRST,
			E	=> (								--| ENTETE DE LA LISTE BUREAU
					MODIFIED		=> FALSE,					--| PAS MODIFIEE
					FOLD		=> NO_FOLDER,				--| PAS DE CORRESPONDANT (C'EST LE BUREAU)
					EDIT_NAME		=> null,					--| INUTILE POUR LA LISTE BUREAU
					ORIG_ELT_IDX	=> 1,					--| SANS IMPORTANCE (NEXT LE PARENT EST INEXISTANT (NULL), PAS DE PARENTE)
					DRAW_PORT		=> WPORT,					--| DESSIN AU PORT FENETRES
					BOX		=> ((0,0),(0,0))				--| INUTILE ICI
				),
			NEXT	=> null,								--| CECI EST UTILISE COMME LISTE PARENTE (PLUTOT QUE SUIVANTE AU SENS USUEL)
			T	=> (								--| ELEMENTS DU BUREAU
					FELT_IDX'FIRST => (						--| UN SEUL : LA CORBEILLE
							NAME	=> NOM_CORB,			--| NOM DE LELEMENT
							INFO	=> FI				--| LE FINFO CORRESPONDANT FABRIQUE PLUS HAUT
						        )
				   )
			);

  end;
  CUR_LIST := DESKTOP_LIST;										--| LA LISTE COURANTE EST CELLE DU BUREAU JUSTE CREE

--======================================================================================================================
end	LISTS;
