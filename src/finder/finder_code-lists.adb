--	1	2	3	4	5	6	7	8	9	10	11	12

with CALENDAR, VIDEO_DRVR;
separate( FINDER_CODE )


		package body		LISTS			is


   
  use FONTS, TOOL_UTILS;
  DECALAGE_DEFAUT	: NATURAL		:= 0;								--| RANG DE LA PROCHAINE FENETRE OUVERTE AU RECTANGLE PAR DEFAUT
  DECALAGE_INFO	: NATURAL			:= 0;							--| RANG DE LA PROCHAINE FENETRE INFORMATION (DECALEE)

  TYPE_STR	: constant STRING		:= "Type :";						--| ETIQUETTES DES FENETRES INFORMATION
  TAILLE_STR	: constant STRING		:= "Taille :";
  LIEU_STR	: constant STRING		:= "Lieu :";
  CREE_LE_STR	: constant STRING		:= "Cr" & E_AIGU & E_AIGU & " le :";
  MODIFIE_LE_STR	: constant STRING		:= "Modifi" & E_AIGU & " le :";
  MEMOIRE_STR	: constant STRING		:= "M" & E_AIGU & "moire :";
  CHAMP_MEMOIRE	: constant RECT		:= ( TOP_LEFT  => ( V => 136, H => 86 ),			--| LE CHAMP DE TAILLE MEMOIRE D'UNE APPLICATION, SUR LA
					     BOT_RIGHT => ( V => 149, H => 118 ) );			--| LIGNE DE BASE 146 DE LA RUBRIQUE (LOT 4C)

  procedure TRACK_LIST_OVER_ELT;


  function VOLUME_DE ( LST :FLIST; IDX :FELT_IDX ) return VOLUME is					--| LE VOLUME D'UN ELEMENT : CELUI DU DOSSIER DE SA
  begin												--| LISTE ; POUR LE BUREAU, CELUI QUE NOTE
    if LST = null then										--| (UNE FENETRE INFORMATION DETACHEE DE SA LISTE)
      return NO_VOLUME;
    elsif LST = DESKTOP_LIST then									--| VOLUMES_DU_BUREAU (LOT 4C : LE Desktop OU SONT SES
      return VOLUMES_DU_BUREAU( IDX );								--| ICONES)
    elsif LST.all.all.E.FOLD = NO_FOLDER then
      return NO_VOLUME;
    end if;
    return PARVOL( LST.all.all.E.FOLD );
  end VOLUME_DE;


--|		OPERATIONS SUR LES ELEMENTS




	function			NEW_LOC_IN_LIST		( DL  :FLIST;
							  ELT :FELT_IDX;
							  VIS :RECT )
							return POINT
is
  SEARCH_RECT		: RECT		:= VIS;
  ELTRGN			: RGN_HDL		:= BOUNDARY( (DL,ELT) );
  V,H, V0,H0		: SHORT;
  NV,NH			: SHORT;
  DV,DH			: SHORT;
  NDIRPRIO, NDIRSECOND	: SHORT;
  FOUND			: BOOLEAN		:= FALSE;
      
  procedure EXPLORE_GRID ( FOUND :out BOOLEAN ) is
    RGN_BLOCAGE		: RGN_HDL;
    BLOCK_SECT		: RGN_HDL		:= NEW_RGN;						--| ALLOUER LA REGION POUR LE CALCUL DE L'INTERSECTION ENTRE REGION ELEMENT ET REGION DE BLOCAGE


    procedure	RGN_ELTS_SUR_OUVERTURE	( LB :FLIST; OUVERTURE :RECT; ICONES_SANS_NOM :BOOLEAN;
					  RGNELTS :out RGN_HDL )
    is
      RGN_UNION	: RGN_HDL			:= NEW_RGN;						--| ALLOUER UNE REGION NEUVE POUR L'UNION DES ELEMENTS
      T		: FLISTS.TABLE_ELEMENTS	renames LB.all.all.T;
    begin

		PARCOURSELEMENTS:
      for IDX in T'range loop										--| POUR TOUS LES ELEMENTS DU MORCEAU
        if IDX /= ELT and not T( IDX ).INFO.FLAGS( INVISIBLE ) then						--| SI L'ELEMENT EST VISIBLE ET N'EST PAS CELUI A PLACER
		UNION:
          declare
            RGN_ELT	: RGN_HDL;									--| REGION DE L ELEMENT EN COURS
          begin
            if ICONES_SANS_NOM then									--| CALCULER LA REGION DE L'ICONE SANS LE NOM
              declare
                ICN		: ICON_HDL;
                INUTILE	: SHORT;
              begin
                ICONS.SET_ICON( T(IDX).INFO, VOLUME_DE( LB, IDX ), ICN, INUTILE );				--| PRENDRE L ICONE
                ICONS.BOUNDARY( ICN, RGN_ELT );								--| CALCULER SA FRONTIERE
              end;
            else
              RGN_ELT := LISTS.BOUNDARY( (LB,IDX) );							--| CALCULER LA REGION DE L'ICONE AVEC LE NOM
            end if;
            OFFSET_RGN( RGN_ELT, T( IDX ).INFO.ICON_LOCUS );						--| PLACER LA REGION DE L'ELEMENT DE LA LISTE A SON LIEU
            declare
              R	: RECT := SECT_RECT( RGN_ELT.all.all.E, OUVERTURE );					--| RECTANGLE INTERSECTION ENGLOBANT ELEMENT ET OUVERTURE
            begin
              if not EMPTY_RECT( R ) then								--| SI INTERSECTION
                DRAW.UNION_RGN( RGN_UNION, RGN_ELT, RGN_UNION );						--| L'INTEGRER A LA REGION DE BLOCAGE
              end if;
            end;                     
            DISPOSE_RGN( RGN_ELT );									--| LIBERER LA REGION TEMPORAIRE D ELEMENT UNE FOIS INTEGREE
          end UNION;

        end if;
      end loop PARCOURSELEMENTS;

      RGNELTS := RGN_UNION;										--| REGION DE BLOCAGE
    end RGN_ELTS_SUR_OUVERTURE;
         
  begin
    RGN_ELTS_SUR_OUVERTURE( DL, SEARCH_RECT, FALSE, RGN_BLOCAGE );						--| FABRIQUER UNE REGION D'ENCOMBREMENT AVEC LES ICONES QUI COUPENT LE PORTRECT

		BOUCLE_DIR_SECONDAIRE:								--| PARCOURIR LA GRILLE DE PLACEMENT DANS LE PORTRECT POUR ESSAYER DE TROUVER UNE PLACE

    for IDS in 1..NDIRSECOND loop
      if NDIRPRIO = NH then H := H0; else V := V0; end if;							--| RETOUR SUR UN PREMIER POINT DE LA DIRECTION PRIORITAIRE (ETAIT
												--| NH := H0 : LE NOMBRE DE POINTS DEVENAIT UNE ABSCISSE ET LES
												--| FENETRES SE REMPLISSAIENT EN UNE SEULE COLONNE)

		BOUCLE_DIR_PRIMAIRE:

      for IDP in 1..NDIRPRIO loop
        OFFSET_RGN( ELTRGN, (V=> V, H=> H) );								--| PLACER LA REGION D'ICONE A PLACER SUR LA GRILLE DU PORTRECT
        SECT_RGN  ( ELTRGN, RGN_BLOCAGE, BLOCK_SECT );							--| CALCULER L'INTERSECTION AVEC LA REGION DE BLOCAGE
        if EMPTY_RGN( BLOCK_SECT ) then									--| SI PAS DE RECOUPEMENT ON A TROUVE UNE PLACE
          FOUND := TRUE;										--| PLACE TROUVEE
          return;											--| RETOUR DIRECT
        end if;
        OFFSET_RGN( ELTRGN, (V=> -V, H=> -H) );								--| REPLACER LA REGION D'ICONE AU ZERO
        if NDIRPRIO = NH then H := H + DH; else V := V + DV; end if;						--| PASSER AU POINT DE GRILLE SUIVANT SUR LA DIRECTION PRIORITAIRE
      end loop BOUCLE_DIR_PRIMAIRE;

      if NDIRSECOND = NV then V := V + DV; else H := H + DH; end if;						--| PASSER A LA LIGNE DE GRILLE SUIVANTE SUIVANT LES DIRECTIONS
    end loop BOUCLE_DIR_SECONDAIRE;

  end	EXPLORE_GRID;


begin
  if DL = DESKTOP_LIST then										--| POUR LA LISTE BUREAU LES PARAMETRES DE PLACEMENT SONT DIFFERENTS
    declare
      CPF		: RECT	:= GET_W_MGR_PORT.all.all.O.PORT_RECT;						--| RECT PORT DES FENETRES
      use ICONS;
    begin
      V  := ICON_DISTANCE;										--| POSITION V INIT A UNE DISTANCE INTER ICONES
      H  := CPF.BOT_RIGHT.H - ICON_DISTANCE;								--| POSITION H INIT A UNE DISTANCE DE LA DROITE
      NH := VIDEO_DRVR.SCREEN_WIDTH  / ICON_DISTANCE -1;							--| NOMBRE DE POINTS DE GRILLE DANS LES DEUX DIRECTIONS
      NV := VIDEO_DRVR.SCREEN_HEIGHT / ICON_DISTANCE -1;
      NDIRPRIO   := NV;										--| NB DE POINTS SUR LES DIRECTIONS PRIORITAIRE ET SECONDAIRE SUIVANT LA DIRECTION DE PARCOURS. RECHERCHE EN VERTICAL D ABORD
      NDIRSECOND := NH;										--| PUIS HORIZONTAL ENSUITE
      DV := +ICON_DISTANCE;										--| INCREMENTS DE GRILLE. VERS LE BAS EN VERTICAL
      DH := -ICON_DISTANCE;										--| VERS LA GAUCHE EN HORIZONTAL
      V0 := V;											--| VALEUR DE RETOUR EN DEBUT DE LIGNE SUIVANT LA DIRECTION PRIORITAIRE
      EXPLORE_GRID( FOUND );
    end;

  else
    declare
      DECALH		: SHORT;
    begin
      declare
        VGRID		: constant SHORT		:= 50;
        HGRID	: constant SHORT		:= 80;							--| PAS HORIZONTAL (ETAIT 64 : UN NOM COMME "Sans titre 2" LE
												--| DEPASSAIT, ET LA PLACE SUIVANTE ETAIT SAUTEE)
        DEMILARGEUR		: SHORT	:= (ELTRGN.all.all.E.BOT_RIGHT.H - ELTRGN.all.all.E.TOP_LEFT.H) / 2;		--| DEMI LARGEUR DE L'ELEMENT
      begin
        DECALH := DEMILARGEUR + 3;
        H  := SEARCH_RECT.TOP_LEFT.H + DECALH;								--| COORDONNEES DU PREMIER POINT DE GRILLE
        V  := SEARCH_RECT.TOP_LEFT.V + 3;
        DV := VGRID;
        DH := HGRID;										--| INCREMENTS DE GRILLE
        NV := 1+ (SEARCH_RECT.BOT_RIGHT.V - SEARCH_RECT.TOP_LEFT.V - 3) / VGRID;				--| NOMBRE DE POINTS DE GRILLE DANS LES DEUX DIRECTIONS
        NH := 1+ (SEARCH_RECT.BOT_RIGHT.H - SEARCH_RECT.TOP_LEFT.H - DECALH) / HGRID;
      end;
      NDIRPRIO   := NH;										--| NB DE POINTS SUR LES DIRECTIONS PRIORITAIRE ET SECONDAIRE SUIVANT LA DIRECTION DE PARCOURS
      NDIRSECOND := NV;
      loop
        H0 := H;											--| VALEUR DE RETOUR EN DEBUT DE LIGNE SUIVANT LA DIRECTION PRIORITAIRE
        EXPLORE_GRID( FOUND );
        exit when FOUND;
        OFFSET_RECT( SEARCH_RECT,
                     (V=> SEARCH_RECT.BOT_RIGHT.V - SEARCH_RECT.TOP_LEFT.V, H=> 0) );				--| DECALER LE RECTANGLE DE RECHERCHE D'ESPACE D'UNE HAUTEUR
        H := SEARCH_RECT.TOP_LEFT.H + DECALH;
        V := SEARCH_RECT.TOP_LEFT.V + 3;								--| COORDONNEES DU PREMIER POINT DE GRILLE
      end loop;
    end;
  end if;
      --|	UNE PLACE A ETE DETERMINEE
<<FIN>>
  DISPOSE_RGN( ELTRGN );										--| LIBERER LA REGION DE L'ELEMENT
  return (V=> V, H=> H);										--| RENDRE LE POINT DE GRILLE TROUVE

end	NEW_LOC_IN_LIST;




	procedure			POLICE_DES_NOMS
is												--| LES NOMS SONT EN GENEVA 9 : TOUTE MESURE DE NOM (RECTANGLE,
  use FONTS;											--| ENGLOBANT, FRONTIERE) DOIT SE FAIRE DANS CETTE POLICE, SINON
begin												--| ELLE PRENAIT CELLE DU PORT (CHICAGO 12 PAR EXEMPLE) ET LA
  TEXT_FONT( FONTS.STANDARD_FONT'POS( FONTS.GENEVA ) );							--| SELECTION INVERSEE DEBORDAIT DU NOM TRACE EN GENEVA 9
  TEXT_SIZE( 9 );
end	POLICE_DES_NOMS;




	procedure			NAME_RECT			( OF_ELEMENT :FELT_REF;
							  NAMESTART  :out POINT;
							  R	   :out RECT )
is
  FI		: FONT_INFO;									--| INFORMATIONS SUR LA POLICE POUR LE NOM
begin
  POLICE_DES_NOMS;											--| SE PLACER DANS LA POLICE DES NOMS AVANT DE LES MESURER
  FI := GET_FONT_INFO;
  declare
    FLE		: FLIST_ELT	renames OF_ELEMENT.LST.all.all.T( OF_ELEMENT.IDX );			--| INFO BUREAU POUR LE LIEU ET LE NOM
    L		: UBYTE		:= FLE.NAME.LEN;
    LONGCHN	: SHORT		:= STRING_WIDTH( FLE.NAME.S(1..NATURAL(L)) );				--| LARGEUR DU NOM EN PIXELS
    HDEBCHN	: SHORT 		:= ( COTE_ICONE - LONGCHN + 1 ) / 2;					--| COORDONNEE H DE DEBUT DU NOM
    LINHEI	: SHORT		:= FI.LEADING + FI.ASCENT + FI.DESCENT;
    HG		: POINT		:= FLE.INFO.ICON_LOCUS + (V => COTE_ICONE, H => HDEBCHN);			--| HAUT GAUCHE DU RECTANGLE ENGLOBANT LE NOM
    BD		: POINT		:= HG + (V => LINHEI, H => LONGCHN);					--| BAS DROIT DU MEME RECTANGLE
  begin
    NAMESTART := (V => BD.V-FI.DESCENT, H => HG.H);							--| RETOURNER LES VALEURS DEMANDEES
    R := (HG, BD);
  end;
end	NAME_RECT;




	procedure			FIND_ELEMENT		( HIT_POINT :POINT;
							  IN_LIST	  :FLIST;
							  IN_NAME	  :out BOOLEAN;
							  FOUND	  :out FELT_REF )
is
begin
  FOUND := (null,1);
  for NELT in reverse IN_LIST.all.all.T'range loop							--| DU DERNIER AU PREMIER : LE DERNIER TRACE EST AU-DESSUS (UNE COPIE DECALEE COUVRE LE NOM DE L'ORIGINAL)
    declare
      FI		: constant FINFO	:= IN_LIST.all.all.T(NELT).INFO;			--| COPIE : SET_ICON PEUT CHARGER DES RESSOURCES
      BASECHN	: POINT;
      RNOM	: RECT;
      ICN		: ICON_HDL;									--| L'ICONE MONTREE (LOT 4C : CELLE DU Desktop POUR UN
      INUTILE	: SHORT;									--| FICHIER A LIASSE, QUE SON ICON_ID NE DESIGNE PAS)
            
    begin
      if not FI.FLAGS( INVISIBLE ) then
        ICONS.SET_ICON( FI, VOLUME_DE( IN_LIST, NELT ), ICN, INUTILE );
        if ICONS.IS_IN_ICON( ICN.all.all.O.MSK, FI.ICON_LOCUS, HIT_POINT ) then
          IN_NAME := FALSE; FOUND := (IN_LIST, NELT);
          return;
        else
          NAME_RECT( (IN_LIST, NELT), BASECHN, RNOM );
          if PT_IN_RECT( HIT_POINT, RNOM ) then
            IN_NAME := TRUE; FOUND := (IN_LIST, NELT);
            return;
          end if;
        end if;
      end if;
    end;
  end loop;

end	FIND_ELEMENT;




	function			BOX			( OF_ELEMENT :FELT_REF )
							return RECT
is
  FLE		: FLIST_ELT	renames OF_ELEMENT.LST.all.all.T( OF_ELEMENT.IDX );
  FI		: FONT_INFO;									--| CARACTERISTIQUES DE LA POLICE
begin
  POLICE_DES_NOMS;											--| LA POLICE DES NOMS, PUIS SES CARACTERISTIQUES
  FI := GET_FONT_INFO;
  declare
    L		: NATURAL		:= NATURAL( FLE.NAME.LEN );
    LONGCHN	: SHORT		:= STRING_WIDTH ( FLE.NAME.S( 1 .. L ) );
    TOP		: SHORT		:= 0;
    LEFT		: SHORT		:= COTE_ICONE / 2 - (LONGCHN / 2) - 3;
    BOTTOM	: SHORT		:= COTE_ICONE + FI.LEADING + FI.ASCENT + FI.DESCENT;
    RIGHT		: SHORT		:= LEFT + LONGCHN + 6;
  begin
    if LEFT > 0 then LEFT := 0; end if;									--| SI LE NOM NE DEPASSE PAS A GAUCHE DE L'ICONE, METTRE LA GAUCHE A CELLE DU CARRE D'ICONE
    if RIGHT < COTE_ICONE then RIGHT := COTE_ICONE; end if;							--| SI LE NOM NE DEPASSE PAS A DROITE DU CARRE D'ICONE
    return ( (V => TOP, H => LEFT), (V => BOTTOM, H => RIGHT) );
  end;

end	BOX;




	function			BOUNDARY			( OF_ELEMENT :FELT_REF )
							return RGN_HDL
is
  FLE		: FLIST_ELT	renames OF_ELEMENT.LST.all.all.T(OF_ELEMENT.IDX);
  RGNELT		: RGN_HDL		:= NEW_RGN;
  FI		: FONT_INFO;									--| INFORMATIONS SUR LA POLICE POUR LE NOM
begin
  POLICE_DES_NOMS;											--| LA POLICE DES NOMS, PUIS SES CARACTERISTIQUES
  FI := GET_FONT_INFO;
  declare
    RGNICON	: RGN_HDL;
  begin
		CALCRGNICON:									--| CALCULER LA REGION DE L'ICONE
    declare
      IC	: ICON_HDL;
      INUTILE	: SHORT;
      use ICONS;
    begin
      SET_ICON( FLE.INFO, VOLUME_DE( OF_ELEMENT.LST, OF_ELEMENT.IDX ), IC, INUTILE );
      ICONS.BOUNDARY ( IC, RGNICON );

    end		CALCRGNICON;

		CALCRGNELT:
    declare
      L		: NATURAL		:= NATURAL( FLE.NAME.LEN  );
      LONGCHN	: SHORT		:= STRING_WIDTH( FLE.NAME.S(1..L) );					--| LARGEUR DU NOM EN PIXELS
      HDEBCHN	: SHORT		:= ( COTE_ICONE - LONGCHN + 1 ) / 2;					--| COORDONNEE H DE DEBUT DU NOM
      LINEHEIGHT	: SHORT		:= FI.LEADING + FI.ASCENT + FI.DESCENT;
      HG		: POINT		:= (V => COTE_ICONE, H => HDEBCHN -3);					--| HAUT GAUCHE DU RECTANGLE ENGLOBANT LE NOM
      BD		: POINT		:= HG + (V => LINEHEIGHT, H => LONGCHN +6);				--| BAS DROIT DU MEME RECTANGLE
    begin
      RECT_RGN( RGNELT, (HG,BD) );									--| CONSTITUER LE RECTANGLE DU NOM
    end		CALCRGNELT;

    UNION_RGN  ( RGNICON, RGNELT, RGNELT );								--| ASSEMBLER LA REGION DE L'ICONE ET CELLE DU NOM
    DISPOSE_RGN( RGNICON );
  end;
  return RGNELT;											--| LIBERER LA POIGNEE DE L'ICONE DEVENUE INUTILE

end	BOUNDARY;




	procedure			DO_ERASE			( THE_ELEMENT :FELT_REF )
is
  FLE		: FLIST_ELT	renames THE_ELEMENT.LST.all.all.T(THE_ELEMENT.IDX);
  RGNELT		: RGN_HDL		:= BOUNDARY ( THE_ELEMENT );
  FI		: FINFO		renames FLE.INFO;
begin
  OFFSET_RGN ( RGNELT, FI.ICON_LOCUS );									--| LA PLACER AU BON ENDROIT SUR LE PORT GRAPHIQUE
  ERASE_RGN  ( RGNELT );										--| L'EFFACER
  DISPOSE_RGN( RGNELT );										--| ET SE DEBARRASSER DE LA REGION TRAITEE

end	DO_ERASE;




	procedure			DO_INVERT			( THE_ELEMENT :FELT_REF )
is
  FLE		: FLIST_ELT	renames THE_ELEMENT.LST.all.all.T(THE_ELEMENT.IDX);
  RGNELT		: RGN_HDL		:= BOUNDARY ( THE_ELEMENT );
  FI		: FINFO		renames FLE.INFO;
begin
  OFFSET_RGN ( RGNELT, FI.ICON_LOCUS );									--| LA PLACER AU BON ENDROIT SUR LE PORT GRAPHIQUE
  INVERT_RGN ( RGNELT );										--| L'INVERSER
  DISPOSE_RGN( RGNELT );										--| ET SE DEBARRASSER DE LA REGION TRAITEE

end	DO_INVERT;




	procedure			DO_SELECT			( THE_ELEMENT :FELT_REF )
is
  FLE		: FLIST_ELT	renames THE_ELEMENT.LST.all.all.T(THE_ELEMENT.IDX);
  FI		: FINFO		renames FLE.INFO;
begin
  if not FI.FLAGS( SELECTED ) then
    FI.FLAGS( SELECTED ) := TRUE;
    DO_INVERT( THE_ELEMENT );
    MENUS.ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( INFO ) );						--| AU MOINS UN ELEMENT SELECTIONNE PERMET DE DEMANDER DES INFORMATIONS
    if THE_ELEMENT.LST /= DESKTOP_LIST then								--| UN ELEMENT D'UNE FENETRE PEUT ETRE DUPLIQUE (PAS UN VOLUME
      MENUS.ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( DUPLIQUER ) );					--| NI LA CORBEILLE)
    end if;
    if THE_ELEMENT.LST = TRASH_LIST									--| LOT 5H : REMETTRE (PUT AWAY), POUR UN ELEMENT POSE SUR
       or else ( THE_ELEMENT.LST = DESKTOP_LIST and then FI.FLAGS( ON_DESK )					--| LE BUREAU OU JETE A LA CORBEILLE
                 and then FI.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID ) then
      MENUS.ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( REMETTRE ) );
    end if;
  end if;

end	DO_SELECT;




	procedure			DO_DRAW			( THE_ELEMENT :FELT_REF )
is
  FLE		: FLIST_ELT	renames THE_ELEMENT.LST.all.all.T(THE_ELEMENT.IDX);			--| INFO BUREAU POUR LE LIEU ET LE NOM
  ICN		: ICON_HDL;
  ICNID		: SHORT;
  use FONTS;
begin
  POLICE_DES_NOMS;											--| PASSER A LA POLICE DES NOMS (GENEVA 9)

  ICONS.SET_ICON( FLE.INFO, VOLUME_DE( THE_ELEMENT.LST, THE_ELEMENT.IDX ), ICN, ICNID );			--| CHERCHER L'ICONE MENTIONNEE DANS L'FINFO
  if ICNID /= FLE.INFO.ICON_ID then									--| SI L'ID DE L'ICONE TROUVEE DIFFERE C'EST QU'IL N'Y EN AVAIT PAS ET QU'ON L'A DETERMINEE PAR DEFAUT OU TYPE DE FICHIER
    FLE.INFO.ICON_ID:= ICNID;										--| MENTIONNER CET ID CORRECT DANS L'FINFO
    FLE.INFO.FLAGS( MODIFIED ) := TRUE;									--| INDIQUER LA MODIFICATION DE L'ELEMENT
  end if;

  declare
    NAMESTART	: POINT;
    RNOM		: RECT;
    L		: NATURAL		:= NATURAL( FLE.NAME.LEN );
  begin
    NAME_RECT  ( THE_ELEMENT, NAMESTART, RNOM );								--| DETERMINER LE RECTANGLE DU NOM
    INSET_RECT ( RNOM, (V => 0, H => -3) );								--| ELARGIR LEGEREMENT A GAUCHE ET A DROITE
    FILL_RECT  ( RNOM, PAT_WHITE );									--| REMPLIR EN BLANC LE RECTANGLE NOM LEGEREMENT ELARGI
    MOVE_TO    ( NAMESTART );
    DRAW_STRING( FLE.NAME.S( 1 .. L ) );								--| SE PLACER ET TRACER LE NOM
  end;

  if FLE.INFO.FLAGS(OPENED) then
    declare
      RGNICON	: RGN_HDL;
    begin
      ICONS.BOUNDARY( ICN, RGNICON );
      OFFSET_RGN    ( RGNICON, FLE.INFO.ICON_LOCUS );							--| LA PLACER AU BON ENDROIT SUR LE PORT GRAPHIQUE
      FILL_RGN      ( RGNICON, PAT_LTGRAY );								--| LA GRISER
      DISPOSE_RGN   ( RGNICON );									--| ET SE DEBARRASSER DE LA REGION TRAITEE
    end;
  else
    declare
      RICN	: RECT		:= (FLE.INFO.ICON_LOCUS ,
           	  	  	    FLE.INFO.ICON_LOCUS + (COTE_ICONE, COTE_ICONE) );
    begin
      TOOL_UTILS.PLOT_ICON( RICN, ICN );								--| TRACER L'ICONE (EVENTUELLEMENT INVERSEE PREALABLEMENT)
    end;

    if FLE.INFO.FLAGS( IS_OFF_LINE ) then
    declare
      RGNICON	: RGN_HDL;
      PS		: PEN_STATE	:= GET_PEN_STATE;
    begin
      ICONS.BOUNDARY( ICN, RGNICON );
      OFFSET_RGN    ( RGNICON, FLE.INFO.ICON_LOCUS );							--| LA PLACER AU BON ENDROIT SUR LE PORT GRAPHIQUE
      PEN_MODE      ( SRC_OR );
      PEN_PAT       ( PAT_LTGRAY );
      PAINT_RGN     ( RGNICON );									--| LA GRISER
      DISPOSE_RGN   ( RGNICON );									--| ET SE DEBARRASSER DE LA REGION TRAITEE
      SET_PEN_STATE ( PS );
    end;
    end if;

     --|	INVERSER S'IL LE FAUT
    if FLE.INFO.FLAGS( SELECTED ) then									--| SI L'ELEMENT EST SELECTIONNE, INVERSER TOUT L'ELEMENT (LE DESSIN D'ICONE ET LE RECT NOM)
      DO_INVERT( THE_ELEMENT );
    end if;
  end if;

end	DO_DRAW;




	procedure			DESELECT			( THE_ELEMENT :FELT_REF )
is
  FLE	: FLIST_ELT	renames THE_ELEMENT.LST.all.all.T( THE_ELEMENT.IDX );
  FI	: FINFO		renames FLE.INFO;
begin
  if FI.FLAGS( SELECTED ) then
    FI.FLAGS( SELECTED ) := FALSE;
    DO_DRAW ( THE_ELEMENT );
  end if;

end	DESELECT;




	procedure			SHOW_OPENED		( THE_ELEMENT :FELT_REF )
is
  FI	: FINFO		renames THE_ELEMENT.LST.all.all.T( THE_ELEMENT.IDX ).INFO;
begin
  if not FI.FLAGS( OPENED ) then
    FI.FLAGS( OPENED ) := TRUE;
    DO_DRAW ( THE_ELEMENT );
  end if;

end	SHOW_OPENED;




	procedure			SHOW_CLOSED		( THE_ELEMENT :FELT_REF )
is
  FI	: FINFO		renames THE_ELEMENT.LST.all.all.T( THE_ELEMENT.IDX ).INFO;
begin
  if FI.FLAGS( OPENED ) then
    FI.FLAGS( OPENED ) := FALSE;
    DO_DRAW ( THE_ELEMENT );
  end if;

end	SHOW_CLOSED;




	procedure			SET_MODIFIED		( THE_ELEMENT: FELT_REF )
is
  FI	: FINFO		renames THE_ELEMENT.LST.all.all.T( THE_ELEMENT.IDX ).INFO;
begin
  FI.FLAGS( MODIFIED ) := TRUE;

end	SET_MODIFIED;




	procedure			NEW_WIN_INFO		( WTYPE	   :WIN_TYPE;
							  FOR_WINDOW :WINDOW )
is
  INFO	: WIN_INFO	:= WIN_INFO( WINFOS.NEW_HANDLE );
begin
  if WTYPE = CLIP_WIN then
    INFO.all.all.O := (WTYPE => CLIP_WIN, CLIP_TE_HDL => null);
  end if;
  SET_W_REF_CON( FOR_WINDOW, TO_HDL( INFO ) );

end	NEW_WIN_INFO;



function TO_WIN_INFO is new UNCHECKED_CONVERSION( MEMORY.HDL, WIN_INFO );
   


	function			INFO			( OF_WINDOW :WINDOW )
							  return WIN_INFO
is
begin
  return TO_WIN_INFO( GET_W_REF_CON( OF_WINDOW ) );

end	INFO;




	procedure			DISPOSE			( THE_WIN_INFO :in out WIN_INFO )
is
begin
  WINFOS.DISPOS_HANDLE ( WINFOS.HDL( THE_WIN_INFO ) );

end	DISPOSE;




	function			TYPE_OF			( THE_WINDOW :WINDOW )
							return WIN_TYPE
is
begin
  return TO_WIN_INFO( GET_W_REF_CON( THE_WINDOW ) ).all.all.O.WTYPE;

end	TYPE_OF;




	function			LIST_OF			( THE_WINDOW :WINDOW )
							return FLIST
is
begin
  return TO_WIN_INFO( GET_W_REF_CON( THE_WINDOW ) ).all.all.O.LIST_OF_WINDOW;

end	LIST_OF;




	function			CORBEILLE_DE		( VOL :VOLUME )
							return FOLDER				--| LE DOSSIER CORBEILLE D'UN VOLUME : L'ELEMENT DE SA RACINE
is												--| QUI PORTE L'IDENTIFICATEUR 2 (VOIR FILES.FORMAT) ;
  RACINE	: constant FOLDER	:= ROOT_FOLDER( VOL );							--| NAME_ERROR S'IL N'Y EN A PAS
  I		: POSITIVE		:= 1;
begin
  loop
    declare
      CI	: CATINFO	:= GET_CAT_INFO( ":", RACINE, I );
    begin
      if CI.ELTTYPE = FOLDER_ELT and then CI.IFOL = 2 then
        return ACCESS_FOLDER( ":" & CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) ), RACINE );
      end if;
    end;
    I := I + 1;
  end loop;
exception
  when IO_EXCEPTIONS.END_ERROR => raise IO_EXCEPTIONS.NAME_ERROR;
end	CORBEILLE_DE;




	function			LISTE_OUVERTE		( EL :FELT_REF )
							return FLIST				--| LA LISTE DE LA FENETRE OUVERTE SUR UN DOSSIER, UN VOLUME
is												--| OU LA CORBEILLE ; null S'IL N'EST PAS OUVERT
  FI		: FINFO		renames EL.LST.all.all.T( EL.IDX ).INFO;
begin
  if FI.ELTYP = FOLDER_ELT and then FI.FLAGS( OPENED ) and then FI.WIN /= NO_WINDOW then
    return LIST_OF( FI.WIN );
  end if;
  return null;
end	LISTE_OUVERTE;




	function			FENETRE_DU_VOLUME	( VOL :VOLUME )
	return WINDOW										--| LOT 5E : UNE FENETRE DE DOSSIER OUVERTE SUR VOL. LE
is												--| PARCOURS SUIT LES LISTES DU BUREAU (ELEMENT OUVERT,
  function DANS ( L :FLIST ) return WINDOW is							--| SA FENETRE, SA LISTE...) ET NON LA LISTE DES
    W		: WINDOW;									--| FENETRES : CELLES DES PROGRAMMES N'ONT PAS
  begin												--| D'INFORMATION BUREAU (TYPE_OF LIRAIT N'IMPORTE QUOI)
    for N in L.all.all.T'RANGE loop
      if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then LISTE_OUVERTE( (L, N) ) /= null then
        W := L.all.all.T( N ).INFO.WIN;
        declare
          LF	: constant FLIST	:= LIST_OF( W );
          FILLE	: constant WINDOW	:= DANS( LF );					--| D'ABORD LES FENETRES FILLES : LA FERMETURE D'UNE
        begin										--| FENETRE NE DOIT PAS LAISSER UNE FILLE OUVERTE
          if FILLE /= NO_WINDOW then
            return FILLE;
          elsif LF.all.all.E.FOLD /= NO_FOLDER and then PARVOL( LF.all.all.E.FOLD ) = VOL then
            return W;
          end if;
        end;
      end if;
    end loop;
    return NO_WINDOW;
  end DANS;
begin
  return DANS( DESKTOP_LIST );
end	FENETRE_DU_VOLUME;




	function			FENETRE_FEUILLE		( W :WINDOW )
	return WINDOW										--| LOT 5G : LA FENETRE FILLE OUVERTE LA PLUS PROFONDE DE W,
is												--| W ELLE-MEME SI ELLE N'EN A PAS (ON NE FERME JAMAIS UN
  LF	: constant FLIST	:= LIST_OF( W );								--| DOSSIER DONT UNE FENETRE FILLE RESTE OUVERTE)
begin
  for N in LF.all.all.T'RANGE loop
    if not LF.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then LISTE_OUVERTE( (LF, N) ) /= null then
      return FENETRE_FEUILLE( LF.all.all.T( N ).INFO.WIN );
    end if;
  end loop;
  return W;
end	FENETRE_FEUILLE;




	procedure			REATTACHE		( EL :FELT_REF; VERS :FLIST; NOM :STRING; FI :FINFO;
							  NOUVEL :out FELT_REF )
is												--| LOT 5G : LE DOSSIER OUVERT EL A ETE DEPLACE (PAR LE BUREAU
  SAVE_PORT	: constant GRAF_PORT	:= GET_PORT;						--| OU PAR UN PROGRAMME) DANS LE DOSSIER QUE MONTRE LA LISTE
  W		: constant WINDOW	:= EL.LST.all.all.T( EL.IDX ).INFO.WIN;					--| VERS. COMME LE FINDER, SA FENETRE RESTE OUVERTE : SON
  LF		: constant FLIST	:= LIST_OF( W );							--| ELEMENT PASSE DANS VERS (OUVERT, AVEC SA FENETRE), CELUI
  ANCIEN	: constant STRING	:= EL.LST.all.all.T( EL.IDX ).NAME.S( 1 .. NATURAL( EL.LST.all.all.T( EL.IDX ).NAME.LEN ) );
  INFO		: FINFO			:= EL.LST.all.all.T( EL.IDX ).INFO;				--| DE DEPART DEVIENT INVISIBLE (LES INDICES NE BOUGENT PAS)
  R		: FELT_REF;									--| ET LA LISTE DE LA FENETRE DESIGNE SA NOUVELLE ORIGINE.
												--| FI : L'INFORMATION DU CATALOGUE A L'ARRIVEE ; SON LIEU
  function PORT_DE ( L :FLIST ) return GRAF_PORT is							--| (0,0) OU NON PLACE : UNE PLACE LIBRE DANS VERS
  begin
    if L = DESKTOP_LIST then return GET_W_MGR_PORT; end if;
    return L.all.all.E.DRAW_PORT;
  end PORT_DE;

  procedure INVALIDE ( ELT :FELT_REF ) is
    RGN	: RGN_HDL;
  begin
    SET_PORT( PORT_DE( ELT.LST ) );
    RGN := BOUNDARY( ELT );
    OFFSET_RGN( RGN, ELT.LST.all.all.T( ELT.IDX ).INFO.ICON_LOCUS );
    INVAL_RGN( RGN );
    DISPOSE_RGN( RGN );
  end INVALIDE;

  procedure RECADRE ( L :FLIST ) is									--| L'ENGLOBANT ET LES BARRES D'UNE FENETRE
  begin
    if L /= DESKTOP_LIST then
      CALC_BOX( L );
      ACTIVATE_SCROLLERS( L.all.all.NEXT.all.all.T( L.all.all.E.ORIG_ELT_IDX ).INFO.WIN );
    end if;
  end RECADRE;

begin
  INVALIDE( EL );											--| LA PLACE QUITTEE
  EL.LST.all.all.T( EL.IDX ).INFO.FLAGS( SELECTED )  := FALSE;
  EL.LST.all.all.T( EL.IDX ).INFO.FLAGS( OPENED )    := FALSE;
  EL.LST.all.all.T( EL.IDX ).INFO.FLAGS( INVISIBLE ) := TRUE;
  EL.LST.all.all.T( EL.IDX ).INFO.WIN                := NO_WINDOW;
  if EL.LST = DESKTOP_LIST then
    VOLUMES_DU_BUREAU( EL.IDX ) := NO_VOLUME;
  end if;

  INFO.ICON_LOCUS		:= FI.ICON_LOCUS;								--| OUVERT, AVEC SA FENETRE, SON RECTANGLE ET SON
  INFO.AWAY_FROM		:= FI.AWAY_FROM;								--| DEFILEMENT ; LE LIEU ET LA POSE SUR LE BUREAU SONT
  INFO.FLAGS( ON_DESK )		:= FI.FLAGS( ON_DESK );						--| CEUX DU CATALOGUE
  INFO.FLAGS( SELECTED )	:= FALSE;
  INFO.FLAGS( MOUSE_IS_OVER )	:= FALSE;
  ADD( INFO, NOM, VERS, R );
  if VERS = DESKTOP_LIST then
    VOLUMES_DU_BUREAU( R.IDX ) := PARVOL( LF.all.all.E.FOLD );
  end if;
  if FI.ICON_LOCUS = (0, 0) or FI.ICON_LOCUS = (-32768, -32768) then
    VERS.all.all.T( R.IDX ).INFO.ICON_LOCUS :=
      NEW_LOC_IN_LIST( VERS, R.IDX, ZONE_ICONES( PORT_DE( VERS ).all.all.O.PORT_RECT ) );
    VERS.all.all.E.MODIFIED := TRUE;									--| LIEU NOTE AU CATALOGUE A LA FERMETURE
  end if;
  INVALIDE( R );											--| LA PLACE OCCUPEE

  LF.all.all.NEXT		:= VERS;									--| LA FENETRE A UNE NOUVELLE ORIGINE
  LF.all.all.E.ORIG_ELT_IDX	:= R.IDX;
  if NOM /= ANCIEN then										--| RENOMME AUSSI (PAR UN PROGRAMME) : LE TITRE
    SET_W_TITLE( W, NOM );
  end if;

  RECADRE( EL.LST );
  RECADRE( VERS );
  SET_PORT( SAVE_PORT );
  NOUVEL := R;
end	REATTACHE;




	function			LISTE_DU_DOSSIER	( FOLD :FOLDER; SAUF :WINDOW := NO_WINDOW )
	return FLIST										--| LOT 5G (DANS RELIT_FENETRES), PUBLIQUE AU LOT 5H : LA
is												--| LISTE DE LA FENETRE OUVERTE SUR FOLD, HORS DE LA
  function DANS ( L :FLIST ) return FLIST is								--| FENETRE SAUF ET DE SES FILLES ; null SI LE BUREAU NE
    R		: FLIST;										--| MONTRE PAS CE DOSSIER
  begin
    for N in L.all.all.T'RANGE loop
      if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then LISTE_OUVERTE( (L, N) ) /= null
         and then L.all.all.T( N ).INFO.WIN /= SAUF then
        if LIST_OF( L.all.all.T( N ).INFO.WIN ).all.all.E.FOLD = FOLD then
          return LIST_OF( L.all.all.T( N ).INFO.WIN );
        end if;
        R := DANS( LIST_OF( L.all.all.T( N ).INFO.WIN ) );
        if R /= null then
          return R;
        end if;
      end if;
    end loop;
    return null;
  end DANS;
begin
  return DANS( DESKTOP_LIST );
end	LISTE_DU_DOSSIER;




	procedure			RELIT_FENETRES							--| LOT 5E : UN PROGRAMME A CHANGE LE CATALOGUE
is												--| (GLOBALES.VERSION_CATALOGUE) : CHAQUE FENETRE DE
  SAVE_PORT	: constant GRAF_PORT	:= GET_PORT;						--| DOSSIER OUVERTE EST COMPAREE A SON DOSSIER. UN
  procedure RELIT ( L :FLIST; W :WINDOW ) is							--| ELEMENT DISPARU DEVIENT INVISIBLE (LES INDICES NE
    FOLD	: constant FOLDER	:= L.all.all.E.FOLD;					--| BOUGENT PAS, COMME APRES UN DEPLACEMENT) ; UN
    CHANGE	: BOOLEAN		:= FALSE;						--| NOUVEAU EST AJOUTE, PLACE S'IL N'A PAS DE LIEU ;
    I		: POSITIVE		:= 1;							--| UN TYPE OU UN CREATEUR CHANGE EST REPRIS (ICONE)
    CI		: CATINFO;

    function MONTRE ( C :CATINFO ) return BOOLEAN is						--| COMME REMPLIT_LISTE : NI INVISIBLE, NI POSE SUR
      F		: FINFOFLAGS;								--| LE BUREAU, NI PARTIE RESSOURCES "#NOM"
    begin
      if C.ELTTYPE = FOLDER_ELT then F := C.FOL_ATTRIBS; else F := C.FIL_ATTRIBS; end if;
      return not F( INVISIBLE ) and not F( ON_DESK )
             and not ( C.NAME.LEN > 0 and then C.NAME.S( 1 ) = '#' );
    end MONTRE;

    procedure INVALIDE ( N :FELT_IDX ) is							--| LA PLACE DE L'ELEMENT SERA RETRACEE
      RGN	: RGN_HDL;
    begin
      SET_PORT( L.all.all.E.DRAW_PORT );
      RGN := BOUNDARY( (L, N) );
      OFFSET_RGN( RGN, L.all.all.T( N ).INFO.ICON_LOCUS );
      INVAL_RGN( RGN );
      DISPOSE_RGN( RGN );
    end INVALIDE;

    procedure SUIT_NOM ( N :FELT_IDX ) is								--| LOT 5F : UN DOSSIER OUVERT RENOMME PAR UN PROGRAMME
      LF	: constant FLIST	:= LISTE_OUVERTE( (L, N) );							--| (FENETRE_PERDUE A DEJA FERME CEUX QUI ONT QUITTE CE
      INFO	: CATINFO;									--| DOSSIER) : SON NOM, LE TITRE DE SA FENETRE
    begin
      if LF = null or else LF.all.all.E.FOLD = NO_FOLDER then
        return;
      end if;
      INFO := GET_CAT_INFO( ":", LF.all.all.E.FOLD );
      if INFO.NAME.S( 1 .. NATURAL( INFO.NAME.LEN ) )
         /= L.all.all.T( N ).NAME.S( 1 .. NATURAL( L.all.all.T( N ).NAME.LEN ) ) then
        INVALIDE( N );										--| L'ANCIEN NOM, PUIS LE NOUVEAU
        L.all.all.T( N ).NAME := INFO.NAME;
        INVALIDE( N );
        SET_W_TITLE( L.all.all.T( N ).INFO.WIN, INFO.NAME.S( 1 .. NATURAL( INFO.NAME.LEN ) ) );
        CHANGE := TRUE;
      end if;
    exception
      when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => null;
    end SUIT_NOM;

  begin
    for N in L.all.all.T'RANGE loop								--| 1. LES ELEMENTS MONTRES : DISPARUS OU CHANGES
      if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then not L.all.all.T( N ).INFO.FLAGS( OPENED ) then
        declare
          NOM	: constant STRING	:= L.all.all.T( N ).NAME.S( 1 .. NATURAL( L.all.all.T( N ).NAME.LEN ) );
          FI	: FINFO;
        begin
          GET_F_INFO( ":" & NOM, FOLD, FI );
          if FI.ELTYP = FILE_ELT and then L.all.all.T( N ).INFO.ELTYP = FILE_ELT		--| FINFO EST A VARIANTE : TYPE ET CREATEUR, POUR UN
             and then ( FI.FILETYPE /= L.all.all.T( N ).INFO.FILETYPE			--| FICHIER SEULEMENT
                        or FI.CREATOR /= L.all.all.T( N ).INFO.CREATOR ) then
            L.all.all.T( N ).INFO.FILETYPE := FI.FILETYPE;
            L.all.all.T( N ).INFO.CREATOR  := FI.CREATOR;
            INVALIDE( N );
            CHANGE := TRUE;
          end if;
        exception
          when IO_EXCEPTIONS.NAME_ERROR =>
            INVALIDE( N );
            L.all.all.T( N ).INFO.FLAGS( SELECTED )  := FALSE;
            L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) := TRUE;
            CHANGE := TRUE;
        end;
      elsif not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) then						--| LOT 5F : UN DOSSIER OUVERT : SON NOM
        SUIT_NOM( N );
      end if;
    end loop;

    loop											--| 2. LES ELEMENTS DU DOSSIER ABSENTS DE LA LISTE
      begin
        CI := GET_CAT_INFO( ":", FOLD, I );
      exception
        when IO_EXCEPTIONS.END_ERROR => exit;
      end;
      if MONTRE( CI ) then
        declare
          NOM	: constant STRING	:= CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
          TROUVE	: BOOLEAN		:= FALSE;
          FI	: FINFO;
          NOUVEL	: FELT_REF;
        begin
          for N in L.all.all.T'RANGE loop
            if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE )
               and then L.all.all.T( N ).NAME.S( 1 .. NATURAL( L.all.all.T( N ).NAME.LEN ) ) = NOM then
              TROUVE := TRUE;
              exit;
            end if;
          end loop;
          if not TROUVE then
            if CI.ELTTYPE = FILE_ELT then							--| UNE APPLICATION A LIASSE : DANS LE Desktop (LOT 4C)
              ICONS.ENREGISTRE_LIASSE( NOM, FOLD );
            end if;
            GET_F_INFO( ":" & NOM, FOLD, FI );
            FI.FLAGS( SELECTED )      := FALSE;
            FI.FLAGS( MOUSE_IS_OVER ) := FALSE;
            ADD( FI, NOM, L, NOUVEL );
            if FI.ICON_LOCUS = (0, 0) or FI.ICON_LOCUS = (-32768, -32768) then		--| PAS DE LIEU : UNE PLACE LIBRE, NOTEE AU CATALOGUE
              L.all.all.T( NOUVEL.IDX ).INFO.ICON_LOCUS :=					--| A LA FERMETURE (MODIFIED)
                NEW_LOC_IN_LIST( L, NOUVEL.IDX, ZONE_ICONES( L.all.all.E.DRAW_PORT.all.all.O.PORT_RECT ) );
              L.all.all.E.MODIFIED := TRUE;
            end if;
            INVALIDE( NOUVEL.IDX );
            CHANGE := TRUE;
          end if;
        end;
      end if;
      I := I + 1;
    end loop;

    if CHANGE then										--| L'ENGLOBANT ET LES BARRES
      CALC_BOX( L );
      ACTIVATE_SCROLLERS( W );
    end if;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => null;				--| DOSSIER DISPARU OU VOLUME ILLISIBLE : LA FENETRE
  end RELIT;											--| RESTE TELLE QUELLE

  procedure PARCOURS ( L :FLIST ) is
  begin
    for N in L.all.all.T'RANGE loop
      if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then LISTE_OUVERTE( (L, N) ) /= null then
        declare
          W	: constant WINDOW	:= L.all.all.T( N ).INFO.WIN;
          LF	: constant FLIST	:= LIST_OF( W );
        begin
          if LF.all.all.E.FOLD /= NO_FOLDER and then not GET_VOL_INFO( PARVOL( LF.all.all.E.FOLD ) ).FLAGS( IS_OFFLINE ) then
            RELIT( LF, W );
          end if;
          PARCOURS( LF );
        end;
      end if;
    end loop;
  end PARCOURS;

  function FENETRE_PERDUE return WINDOW is								--| LOT 5F : LA FENETRE D'UN DOSSIER DETRUIT PAR UN
							--| PROGRAMME, OU DEPLACE HORS DU DOSSIER OU LE BUREAU
							--| LE MONTRE (LOT 5G : ELLE-MEME, ET NON PLUS SA
							--| FENETRE FILLE LA PLUS PROFONDE ; VOIR FERMETURES)
    function PERDU ( L, LF :FLIST ) return BOOLEAN is							--| LE DOSSIER DE LF N'EXISTE PLUS, OU N'EST PLUS DANS
      F	: constant FOLDER	:= LF.all.all.E.FOLD;							--| CELUI DE L (SAUF AU NIVEAU DU BUREAU : VOLUMES ET
    begin												--| ELEMENTS POSES)
      if F = NO_FOLDER or else GET_VOL_INFO( PARVOL( F ) ).FLAGS( IS_OFFLINE ) then
        return FALSE;
      end if;
      declare
        CI	: constant CATINFO	:= GET_CAT_INFO( ":", F );
      begin
        null;
      end;
      return L /= DESKTOP_LIST and then L.all.all.E.FOLD /= NO_FOLDER
             and then ACCESS_FOLDER( "::", F ) /= L.all.all.E.FOLD;
    exception
      when IO_EXCEPTIONS.NAME_ERROR => return TRUE;
      when IO_EXCEPTIONS.USE_ERROR  => return FALSE;
    end PERDU;

    function DANS ( L :FLIST ) return WINDOW is
      W, R	: WINDOW;
    begin
      for N in L.all.all.T'RANGE loop
        if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then LISTE_OUVERTE( (L, N) ) /= null then
          W := L.all.all.T( N ).INFO.WIN;
          if PERDU( L, LIST_OF( W ) ) then
            return W;
          end if;
          R := DANS( LIST_OF( W ) );
          if R /= NO_WINDOW then
            return R;
          end if;
        end if;
      end loop;
      return NO_WINDOW;
    end DANS;
  begin
    return DANS( DESKTOP_LIST );
  end FENETRE_PERDUE;

  function RATTACHEE ( W :WINDOW ) return BOOLEAN is							--| LOT 5G : LA FENETRE PERDUE W EST CELLE D'UN DOSSIER
    LF		: constant FLIST	:= LIST_OF( W );							--| DEPLACE PAR UN PROGRAMME DANS UN DOSSIER QUE LE
    EL		: constant FELT_REF	:= ( LF.all.all.NEXT, LF.all.all.E.ORIG_ELT_IDX );			--| BUREAU MONTRE : COMME LE FINDER, ELLE RESTE OUVERTE
    PARENT	: FOLDER;										--| ET SON ELEMENT PASSE DANS LA LISTE DE CE DOSSIER.
    VERS	: FLIST;											--| FAUX : DOSSIER DETRUIT, OU RANGE DANS UN DOSSIER
    CI		: CATINFO;									--| QUI N'EST PAS MONTRE (LA FENETRE SE FERME ALORS)
    FI		: FINFO;
    NOUVEL	: FELT_REF;
  begin
    PARENT := ACCESS_FOLDER( "::", LF.all.all.E.FOLD );
    VERS   := LISTE_DU_DOSSIER( PARENT, W );
    if VERS = null then
      return FALSE;
    end if;
    CI := GET_CAT_INFO( ":", LF.all.all.E.FOLD );
    declare
      NOM	: constant STRING	:= CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
    begin
      GET_F_INFO( ":" & NOM, PARENT, FI );
      if FI.FLAGS( INVISIBLE ) or FI.FLAGS( ON_DESK ) then							--| PAS MONTRE DANS CETTE FENETRE
        return FALSE;
      end if;
      REATTACHE( EL, VERS, NOM, FI, NOUVEL );
    end;
    return TRUE;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => return FALSE;
  end RATTACHEE;

begin
  FERMETURES:											--| LOT 5F : D'ABORD FERMER LES FENETRES PERDUES, UNE
    loop												--| PAR TOUR (FERMER CHANGE LES LISTES) ; LEUR ELEMENT
      declare											--| DEVIENT ENSUITE INVISIBLE DANS SA LISTE (RELIT).
        F	: WINDOW	:= FENETRE_PERDUE;									--| LOT 5G : UNE FENETRE QUI SE RATTACHE AU DOSSIER QUI
      begin											--| CONTIENT MAINTENANT LE SIEN RESTE OUVERTE ; SINON SES
        exit FERMETURES when F = NO_WINDOW;								--| FILLES SE FERMENT D'ABORD, PUIS ELLE
        if not RATTACHEE( F ) then
          F := FENETRE_FEUILLE( F );
          EXEC_FERMETURE( F, TRUE );
        end if;
      end;
    end loop FERMETURES;
  PARCOURS( DESKTOP_LIST );
  SET_PORT( SAVE_PORT );
end	RELIT_FENETRES;




	procedure			SET_EDIT_OF		( THE_WINDOW :WINDOW;
							  EDITEUR	   :TE_HDL )
is
  INFO	: WIN_INFO_REC	renames  TO_WIN_INFO( GET_W_REF_CON( THE_WINDOW ) ).all.all.O;
begin
  if INFO.WTYPE = CLIP_WIN then
    INFO.CLIP_TE_HDL := EDITEUR;
  elsif INFO.WTYPE = INFO_WIN then
    INFO.HEAP_SIZE_TEXT := EDITEUR;
  end if;
end	SET_EDIT_OF;




	function			EDIT_OF			( THE_WINDOW :WINDOW )
							return TE_HDL
is
  INFO	: WIN_INFO_REC	renames  TO_WIN_INFO( GET_W_REF_CON( THE_WINDOW ) ).all.all.O;
begin
  if INFO.WTYPE = CLIP_WIN then
    return INFO.CLIP_TE_HDL;
  elsif INFO.WTYPE = INFO_WIN then
    return INFO.HEAP_SIZE_TEXT;
  else
    return null;
  end if;
end	EDIT_OF;




	function			ZONE_ICONES			( PR :RECT )				return RECT
is												--| LE PORT_RECT PR SANS LES BARRES DE DEFILEMENT,
begin												--| QUI EMPIETENT DE SCROLLER_WIDTH - 1 SUR SA DROITE ET SON BAS
  return ( PR.TOP_LEFT, PR.BOT_RIGHT - ( H=> SCROLLER_WIDTH - 1, V=> SCROLLER_WIDTH - 1 ) );
end ZONE_ICONES;


	function			CADRE_BARRE			( PR :RECT; VERTICALE :BOOLEAN )	return RECT
is												--| EMPLACEMENT STANDARD D'UNE BARRE (INSIDE MACINTOSH) : SES
begin												--| TRAITS EXTERIEURS SE CONFONDENT AVEC LE CADRE DE LA FENETRE
  if VERTICALE then
    return ( ( H=> PR.BOT_RIGHT.H - SCROLLER_WIDTH + 1,	V=> PR.TOP_LEFT.V - 1 ),
	     ( H=> PR.BOT_RIGHT.H + 1,			V=> PR.BOT_RIGHT.V - SCROLLER_WIDTH + 2 ) );
  else
    return ( ( H=> PR.TOP_LEFT.H - 1,			V=> PR.BOT_RIGHT.V - SCROLLER_WIDTH + 1 ),
	     ( H=> PR.BOT_RIGHT.H - SCROLLER_WIDTH + 2,	V=> PR.BOT_RIGHT.V + 1 ) );
  end if;
end CADRE_BARRE;


	procedure			ACTIVATE_SCROLLERS		( FOR_WINDOW :WINDOW )
is
  use CONTROLS;
  HBARREHORIZ		: CONTROL		:= CONTROL_LIST_OF( FOR_WINDOW );
  HBARREVERTIC		: CONTROL		:= NEXT_OF( HBARREHORIZ );
  PORT			: GRAF_PORT		:= PORT_OF( FOR_WINDOW );
  SAVE_PORT		: GRAF_PORT		:= GET_PORT;
  SAVE_CLIP		: RGN_HDL		:= NEW_RGN;
  HCTLVAL, HCTLMAX	: SHORT;
  VCTLVAL, VCTLMAX	: SHORT;

  procedure REGLE ( BARRE :CONTROL; VAL, MAX :SHORT ) is							--| ACTIVE AVEC SON CURSEUR S'IL Y A A DEFILER, INACTIVE SINON
  begin
    if MAX <= 0 then
      HILITE_CONTROL( BARRE, INACTIVE );								--| PAS BESOIN DE CURSEUR SI PAS DE DEROULEMENT
      SET_CTL_MAX   ( BARRE, 0 );									--| VALEUR RAMENEE A 0 (SANS TRACE : BARRE INACTIVE)
    else
      SET_CTL_MAX   ( BARRE, MAX );
      SET_CTL_VALUE ( BARRE, VAL );
      HILITE_CONTROL( BARRE, NOTHING );									--| PAS D'EXERGUE MAIS ACTIVE
    end if;
    SHOW_CONTROL( BARRE );
  end REGLE;

begin
  SET_PORT ( PORT );
  GET_CLIP ( SAVE_CLIP );										--| LES BARRES SONT HORS DE LA DECOUPE HABITUELLE (ZONE DES
  CLIP_RECT( PORT.all.all.O.PORT_RECT );								--| ICONES) : ELLES ETAIENT TRACEES SANS EFFET
  CALCCTLVALS:
  declare
    Z			: RECT		:= ZONE_ICONES( PORT.all.all.O.PORT_RECT );			--| PARTIE VISIBLE DU CONTENU
    BX			: RECT		:= LIST_OF ( FOR_WINDOW ).all.all.E.BOX;			--| ENGLOBANT DES ELEMENTS FENETRE
    DEROULHAUT		: SHORT		:= Z.TOP_LEFT.V - BX.TOP_LEFT.V;
    DEROULGAUCHE	: SHORT		:= Z.TOP_LEFT.H - BX.TOP_LEFT.H;
    DEROULBAS		: SHORT		:= BX.BOT_RIGHT.V - Z.BOT_RIGHT.V;
    DEROULDROITE	: SHORT		:= BX.BOT_RIGHT.H - Z.BOT_RIGHT.H;
  begin
    if DEROULHAUT < 0 then DEROULHAUT:= 0; end if;
    if DEROULGAUCHE < 0 then DEROULGAUCHE:= 0; end if;
    if DEROULBAS < 0 then DEROULBAS:= 0; end if;
    if DEROULDROITE < 0 then DEROULDROITE:= 0; end if;
    HCTLVAL := DEROULGAUCHE; HCTLMAX := DEROULGAUCHE + DEROULDROITE;
    VCTLVAL := DEROULHAUT; VCTLMAX := DEROULHAUT + DEROULBAS;
  end CALCCTLVALS;

  REGLE( HBARREHORIZ,  HCTLVAL, HCTLMAX );
  REGLE( HBARREVERTIC, VCTLVAL, VCTLMAX );
  SET_CLIP   ( SAVE_CLIP );
  DISPOSE_RGN( SAVE_CLIP );
  SET_PORT   ( SAVE_PORT );

end ACTIVATE_SCROLLERS;




	function			FILE_OSTYPE			( INFO :WIN_INFO )
								return OS_TYPE
is
  WIR	: WIN_INFO_REC	renames INFO.all.all.O;
begin
  if WIR.FI.ELTYP = FILE_ELT then
    return WIR.FI.FILETYPE;
  else
    return ('?','?','?','?');
  end if;

end	FILE_OSTYPE;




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
   


	function			NEW_DESK_LIST			( OF_FOLDER :FOLDER )
								return FLIST
is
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
  DL.all.all.NEXT := null;										--| A INTERPRETER COMME LISTE PARENTE
  return DL;

end	NEW_DESK_LIST;




	procedure			DISPOSE				( THE_LIST :in out FLIST )
is
begin
  if THE_LIST /= DESKTOP_LIST then									--| POUR LES LISTES AUTRES QUE LA LISTE DU FOND DE BUREAU

		UPDATEFORORIGIN:									--| REPERER UNE EVENTUELLE LISTE QUI FAIT REFERENCE A CELLE DETRUITE POUR MODIFIER SES ORIGINES
    declare
      F_PARCOURS		: WINDOW		:= FRONT_WINDOW;						--| PREMIERE FENETRE DU BUREAU
    begin
      while F_PARCOURS /= NO_WINDOW loop								--| PARCOURIR TOUTES LES FENETRES
        if TYPE_OF( F_PARCOURS ) = FOLDER_WIN then							--| SI C'EST UNE FENETRE FOLDER
          declare
            LOF		: FLIST		:= LIST_OF( F_PARCOURS );
            ORIGLIST	: FLIST		:= LOF.all.all.NEXT;					--| LE CHAMP NEXT CONTIENT LA LISTE ORIGINE
          begin
            if ORIGLIST = THE_LIST then									--| SI LA LISTE ORIGINE EST CELLE QUE L'ON DETRUIT
              LOF.all.all.E.ORIG_ELT_IDX:= ORIGLIST.all.all.E.ORIG_ELT_IDX;					--| REMONTER AU GRAND PARENT (UTILE POUR LES ALLUMAGES D'ICONES)
              LOF.all.all.NEXT:= ORIGLIST.all.all.NEXT;							--| REMONTER AU GRAND PARENT (UTILE POUR LES ALLUMAGES D'ICONES)
              exit;											--| TERMINER LA BOUCLE IL N'Y A QU'UNE LISTE FILLE
            end if;
          end;
        end if;
        F_PARCOURS := NEXT_OF( F_PARCOURS );								--| PASSER A LA FENETRE SUIVANTE
      end loop;
    end		UPDATEFORORIGIN;

		DETACHE_INFOS:									--| LES FENETRES INFORMATION DES ELEMENTS DE LA LISTE N'Y
    declare											--| RENVOIENT PLUS (ELLES RESTENT OUVERTES)
      F_PARCOURS	: WINDOW			:= FRONT_WINDOW;
    begin
      while F_PARCOURS /= NO_WINDOW loop
        if TYPE_OF( F_PARCOURS ) = INFO_WIN then
          if INFO( F_PARCOURS ).all.all.O.ORIGIN_LIST = THE_LIST then
            ENREGISTRE_MEMOIRE( F_PARCOURS );						--| LA TAILLE TAPEE, TANT QUE L'ELEMENT EST CONNU (LOT 4C)
            INFO( F_PARCOURS ).all.all.O.ORIGIN_LIST := null;
          end if;
        end if;
        F_PARCOURS := NEXT_OF( F_PARCOURS );
      end loop;
    end		DETACHE_INFOS;

    if CUR_LIST = THE_LIST then CUR_LIST := null; end if;							--| PLUS AUCUNE REFERENCE A LA LISTE
    if CUR_ORIG_LIST = THE_LIST then CUR_ORIG_LIST := null; end if;
    if DROP_LIST = THE_LIST then DROP_LIST := null; end if;
    if DROPELT.LST = THE_LIST then DROPELT.LST := null; end if;
    FLISTS.DISPOS_HANDLE( THE_LIST );									--| LIBERER LA LISTE (LES MORCEAUX DU PASCAL N'EXISTENT PLUS)
  end if;
end	DISPOSE;


   
   
--|	OPERATIONS SUR LES LISTES



	procedure			DO_DRAW				( THE_LIST :FLIST )
is
  SAVE_PORT	: GRAF_PORT		:= GET_PORT;
  TDL		: FLISTS.TABLE_ELEMENTS	renames THE_LIST.all.all.T;					--| TABLE DE LISTE
begin
  for NELT in TDL'range loop										--| POUR TOUS LES ELEMENTS DE LA TABLE DE LISTE
    declare
      FLE		: FLIST_ELT		renames TDL( NELT );
    begin
      if not FLE.INFO.FLAGS( INVISIBLE)  then								--| SI L'ELEMENT EST VISIBLE
        DO_DRAW ( (THE_LIST, NELT) );									--| TRACER
      end if;
      if FLE.INFO.FLAGS(MODIFIED) then
        THE_LIST.all.all.E.MODIFIED := TRUE;
      end if;
    end;
  end loop;
  SET_PORT( SAVE_PORT );

end	DO_DRAW;




	procedure			INVAL				( THE_LIST :FLIST )
is
  SAVE_PORT	: GRAF_PORT		:= GET_PORT;						--| SAUVER LE PORT COURANT
  TDL		: FLISTS.TABLE_ELEMENTS	renames THE_LIST.all.all.T;					--| TABLE DE LISTE
begin
  SET_PORT( THE_LIST.all.all.E.DRAW_PORT );								--| PASSER AU PORT FENETRE DE LA LISTE
  if THE_LIST = DESKTOP_LIST then		    							--| SI LISTE BUREAU (SOUS LES FENETRES)
    CLIP_RECT ( GET_W_MGR_PORT.all.all.O.PORT_RECT );							--| INIT LE CLIP AU PORTRECT FOND DE BUREAU
    CLIP_ABOVE( NO_WINDOW );										--| RECONSTITUER LA DECOUPE AUTOUR DES FENETRES EVENTUELLES (FREQUEMMENT MODIFIE)
  end if;
  for NELT in TDL'range loop										--| POUR TOUT ELEMENT
    declare
      ELTRGN	: RGN_HDL		:= BOUNDARY( (THE_LIST,NELT) );					--| DEMANDER SA FRONTIERE
      FI		: FINFO		renames TDL( NELT ).INFO;						--| RENOMMAGE COMMODE
    begin
      OFFSET_RGN ( ELTRGN, FI.ICON_LOCUS );								--| PLACER LA REGION DE L'ELEMENT SUR SON LIEU
      INVAL_RGN  ( ELTRGN );										--| METTRE EN REGION A REPEINDRE
      DISPOSE_RGN( ELTRGN );										--| LIBERER LA REGION FRONTIERE TEMPORAIRE
    end;
  end loop;
  SET_PORT( SAVE_PORT );										--| REMETTRE LE PORT

end	INVAL;




	procedure			OFF_LINE				( THE_LIST :FLIST )
is
  TDL		: FLISTS.TABLE_ELEMENTS	renames THE_LIST.all.all.T;					--| TABLE DE LISTE
begin
  for NELT in TDL'range loop
    TDL( NELT ).INFO.FLAGS( IS_OFF_LINE ) := TRUE;							--| MARQUER OFFLINE TOUS LES ELEMENTS DE LA LISTE
  end loop;

end	OFF_LINE;




	procedure			ON_LINE				( THE_LIST :FLIST )
is
  TDL		: FLISTS.TABLE_ELEMENTS	renames THE_LIST.all.all.T;					--| TABLE DE LISTE
begin
  for NELT in TDL'range loop
    TDL( NELT ).INFO.FLAGS( IS_OFF_LINE ) := FALSE;							--| MARQUER ONLINE TOUS LES ELEMENTS DE LA LISTE
  end loop;

end	ON_LINE;



				--------
	procedure			CALC_BOX				( OF_LIST :FLIST )
  is				--------
    ENGLOBANT	: RECT			:= ( (0,0), (0,0) );
    TDL		: FLISTS.TABLE_ELEMENTS	renames OF_LIST.all.all.T;
  begin
    for NELT in TDL'range loop
      declare
        FI		: FINFO		renames TDL( NELT ).INFO;
      begin
        if not FI.FLAGS( INVISIBLE ) then
	declare
	  RECTELT		: RECT	:= BOX( ( OF_LIST, NELT ) );
	begin
	  DRAW.OFFSET_RECT( RECTELT, FI.ICON_LOCUS );
	  ENGLOBANT := DRAW.UNION_RECT( ENGLOBANT, RECTELT );
	end;
      end if;
    end;
  end loop;
  OF_LIST.all.all.E.BOX := ENGLOBANT;

end	CALC_BOX;
	--------


				-------------
	procedure			OPEN_ELEMENTS			( IN_LIST :FLIST )
				-------------
  is
	SAVE_PORT		: GRAF_PORT	:= GET_PORT;
	ETAT_LISTE	: constant HDL_ATTRS	:= H_GET_STATE( FLISTS.TO_HDL( IN_LIST ) );		--| ETAT DE LA POIGNEE DE LA LISTE A L'ENTREE


			--------------
    procedure		REMPLIT_LISTE		( DIR_FOLDER	:FOLDER;				--| CONSTRUIT LA LISTE DES ELEMENTS MONTRES DU DOSSIER DIR_FOLDER,
						  PARENT_LIST	:FLIST;				--| OUVERT DEPUIS L'ELEMENT DIR_IDX DE PARENT_LIST (PARTIE
						  DIR_IDX		:FELT_IDX;			--| COMMUNE A BUILD_DIR_LIST ET A BUILD_TRASH_LIST)
						  BUILT_LIST	:in out FLIST )
			--------------
    is
      NB_TOTAL	: NATURAL		:= 0;								--| NOMBRE D'ELEMENTS DU DOSSIER
      NB_MONTRES	: NATURAL		:= 0;								--| NOMBRE D'ELEMENTS A MONTRER DANS LA FENETRE

      function MONTRE ( CI :CATINFO ) return BOOLEAN is							--| ELEMENT NI INVISIBLE NI POSE SUR LE BUREAU (CORBEILLE ...)
        F	: FINFOFLAGS;
      begin
        if CI.ELTTYPE = FOLDER_ELT then F := CI.FOL_ATTRIBS; else F := CI.FIL_ATTRIBS; end if;
        return not F( INVISIBLE ) and not F( ON_DESK )							--| NI LA PARTIE RESSOURCES "#NOM" D'UN FICHIER, QUI FAIT
               and not ( CI.NAME.LEN > 0 and then CI.NAME.S( 1 ) = '#' );					--| PARTIE DU FICHIER (COMME DANS TREEINFO)
      end MONTRE;

    begin
COMPTE:
      loop											--| LA VALENCE N'EST PAS TENUE A JOUR PAR FILES : ON COMPTE
        declare
          CI	: CATINFO;
        begin
          CI := GET_CAT_INFO( ":", DIR_FOLDER, NB_TOTAL + 1 );
          NB_TOTAL := NB_TOTAL + 1;
          if MONTRE( CI ) then NB_MONTRES := NB_MONTRES + 1; end if;
        exception
          when IO_EXCEPTIONS.END_ERROR => exit COMPTE;							--| PLUS D'ELEMENT
        end;
      end loop COMPTE;

      BUILT_LIST := FLISTS.NEW_HANDLE( NB_MONTRES );
      BUILT_LIST.all.all.E := (	MODIFIED	=> FALSE,							--| ENTETE DE LA LISTE CONSTRUITE
				FOLD		=> DIR_FOLDER,					--| LE DOSSIER DONT LES ELEMENTS SONT LISTES
				EDIT_NAME	=> null,
				ORIG_ELT_IDX	=> DIR_IDX,					--| L'ELEMENT OUVERT DANS LA LISTE PARENTE
				DRAW_PORT	=> null,							--| DONNE PAR CREE_FENETRE
				BOX		=> ((0,0),(0,0))
				);
      BUILT_LIST.all.all.NEXT := PARENT_LIST;								--| NEXT POINTE LA LISTE PARENTE (VOIR FLISTS)
      declare
        J	: NATURAL		:= 0;									--| RANG DANS LA LISTE CONSTRUITE
      begin
        for N in 1 .. NB_TOTAL loop
          declare
            CI	: CATINFO		:= GET_CAT_INFO( ":", DIR_FOLDER, N );
            FI	: FINFO;
          begin
            if MONTRE( CI ) then
              if CI.ELTTYPE = FILE_ELT then							--| UNE APPLICATION A LIASSE PAS ENCORE ENREGISTREE :
                ICONS.ENREGISTRE_LIASSE( CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) ), DIR_FOLDER );	--| DANS LE Desktop DU VOLUME (LOT 4C)
              end if;
              GET_F_INFO( ":" & CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) ), DIR_FOLDER, FI );			--| INFORMATION BUREAU DE L'ELEMENT
              J := J + 1;
              BUILT_LIST.all.all.T( FELT_IDX( J ) ) := ( INFO => FI, NAME => CI.NAME );
            end if;
          end;
        end loop;
      end;

    end	REMPLIT_LISTE;
	--------------


			--------------
    procedure		BUILD_DIR_LIST		( PARENT_LIST	:FLIST;				--| CONSTRUIT LA LISTE DES ELEMENTS D'UN DOSSIER OU D'UN VOLUME
						  DIR_IDX		:FELT_IDX;
						  BUILT_LIST	:in out FLIST )
			--------------
    is
      DIR_NAME	:constant STRING	:= PARENT_LIST.all.all.T( DIR_IDX ).NAME.S(				--| NOM DE L'ELEMENT OUVERT
						1 .. NATURAL( PARENT_LIST.all.all.T( DIR_IDX ).NAME.LEN ) );
      PARENT_FOLD	: constant FOLDER		:= DOSSIER_DE( (PARENT_LIST, DIR_IDX) );			--| DOSSIER QUI CONTIENT L'ELEMENT OUVERT (NO_FOLDER : UN VOLUME)
      DIR_FOLDER	: FOLDER;										--| LE DOSSIER OUVERT
    begin
      if PARENT_FOLD = NO_FOLDER then									--| ELEMENT DU BUREAU : UN VOLUME, DESIGNE PAR SON NOM
        DIR_FOLDER := ROOT_FOLDER( VOLUMES_DU_BUREAU( DIR_IDX ) );
      else
        DIR_FOLDER := ACCESS_FOLDER( ":" & DIR_NAME, PARENT_FOLD );						--| DOSSIER DESIGNE PAR SON NOM DANS LE DOSSIER PARENT
      end if;
      REMPLIT_LISTE( DIR_FOLDER, PARENT_LIST, DIR_IDX, BUILT_LIST );
    end	BUILD_DIR_LIST;
	--------------


			----------------
    procedure		BUILD_TRASH_LIST		( WRECT :RECT )
    is			----------------								--| LA FENETRE CORBEILLE MONTRE LE DOSSIER CORBEILLE DU PREMIER
      T		: FOLDER		:= NO_FOLDER;							--| VOLUME MONTE QUI EN A UN. LA LISTE EST RECONSTRUITE A CHAQUE
      V		: VOLUME		:= FIRST_VOLUME;							--| OUVERTURE (ELLE ETAIT TOUJOURS VIDE)
    begin
      while V /= NO_VOLUME and T = NO_FOLDER loop
        begin
          T := CORBEILLE_DE( V );
        exception
          when IO_EXCEPTIONS.NAME_ERROR => V := NEXT_VOL( V );						--| VOLUME SANS CORBEILLE
        end;
      end loop;
      if T /= NO_FOLDER then
        REMPLIT_LISTE( T, DESKTOP_LIST, FELT_IDX'FIRST, TRASH_LIST );						--| LA CORBEILLE EST LE PREMIER ELEMENT DU BUREAU
      else
        TRASH_LIST := FLISTS.NEW_HANDLE( 0 );
        TRASH_LIST.all.all.E := (	MODIFIED	=> FALSE,							--| ENTETE : COMME POUR BUILD_DIR_LIST
					FOLD		=> NO_FOLDER,
					EDIT_NAME	=> null,
					ORIG_ELT_IDX	=> FELT_IDX'FIRST,
					DRAW_PORT	=> null,
					BOX		=> ((0,0),(0,0))
					);
        TRASH_LIST.all.all.NEXT := DESKTOP_LIST;								--| LISTE PARENTE : POUR MONTRER LA CORBEILLE FERMEE A LA FERMETURE
      end if;

    end	BUILD_TRASH_LIST;
	----------------


			-----------------
    procedure		PLACELESNONPLACES		( FL :FLIST; WRECT :in out RECT )
			-----------------
    is												--| PLUS DE renames DU BLOC DE LA LISTE : NEW_LOC_IN_LIST
      OUVERTURE	: RECT;										--| ALLOUE DES REGIONS, LE BLOC PEUT BOUGER, ET LA PLACE
    begin												--| ETAIT ECRITE A L'ANCIENNE ADRESSE (PLUSIEURS ELEMENTS
      if FL = DESKTOP_LIST then									--| NON PLACES RESTAIENT EN (0, 0)). L'OUVERTURE EST
        OUVERTURE := GET_W_MGR_PORT.all.all.O.PORT_RECT;							--| CALCULEE UNE FOIS (ELLE RETRECISSAIT A CHAQUE ELEMENT)
      else
        OUVERTURE := WRECT;
        OUVERTURE.BOT_RIGHT.H := OUVERTURE.BOT_RIGHT.H - SCROLLER_WIDTH + 1;
        OUVERTURE.BOT_RIGHT.V := OUVERTURE.BOT_RIGHT.V - SCROLLER_WIDTH + 1;
      end if;
      for NELT in FL.all.all.T'range loop
        if FL.all.all.T( NELT ).INFO.ICON_LOCUS = (-32768, -32768)						--| MARQUE "NON PLACE" DU FINDER
        or FL.all.all.T( NELT ).INFO.ICON_LOCUS = (0, 0) then						--| POSITION INITIALE DONNEE PAR FILES (FORMAT, CREATE)
          declare
            LIEU	: constant POINT	:= NEW_LOC_IN_LIST( FL, NELT, OUVERTURE );
          begin
            FL.all.all.T( NELT ).INFO.ICON_LOCUS := LIEU;
            FL.all.all.E.MODIFIED := TRUE;
          end;
        end if;
      end loop;
      WRECT := OUVERTURE;

    end	PLACELESNONPLACES;
	-----------------
 

			-----------
    procedure		CREE_BARRES		( LBDEFENETRE :FLIST; HW :WINDOW )
			-----------
    is
      HW_GRAF_REC		: GRAF_REC	renames PORT_OF( HW ).all.all.O;
      HW_PORT_RECT		: RECT		:= PORT_OF( HW ).all.all.O.PORT_RECT;
    begin
      declare											--| BARRES A L'EMPLACEMENT STANDARD, CACHEES JUSQU'A LA MISE A JOUR
        BARRE_VERTICALE	: CONTROL	:= NEW_CONTROL( HW, CADRE_BARRE( HW_PORT_RECT, TRUE ),  "", SCROLL_BAR, VISIBLE=> FALSE );
        BARRE_HORIZONTALE	: CONTROL	:= NEW_CONTROL( HW, CADRE_BARRE( HW_PORT_RECT, FALSE ), "", SCROLL_BAR, VISIBLE=> FALSE ); --| CREEE EN DERNIER : TETE DE LA LISTE DES CONTROLES
      begin null; end;

    end	CREE_BARRES;
	----------


			------------
    procedure		CREE_FENETRE		( HLISTORIGINE :FLIST;
						  WRECT	     :RECT;
						  POUR_EL	     :in out FLIST_ELT;
						  LEDIRID	     :FELT_IDX;
						  LBDEFENETRE  :FLIST )
			------------
    is
      WIN_NAME	:constant STRING	:= POUR_EL.NAME.S( 1 .. INTEGER( POUR_EL.NAME.LEN ) );
      NW		: WINDOW		:= NEW_WINDOW( WRECT, WIN_NAME );					--| CREER LA FENETRE POUR LE FOLDER (UN UPDATEEVENT EST GENERE POUR TRACER LE CONTENU)
      WI		: WIN_INFO	:= WIN_INFO( WINFOS.NEW_HANDLE );
      FLHDR	: FLIST_HDR	renames LBDEFENETRE.all.all.E;
    begin
      SET_W_REF_CON( NW, TO_HDL( WI ) );
      WI.all.all.O       := ( FOLDER_WIN, LBDEFENETRE );							--| LA FENETRE MONTRE LA LISTE CONSTRUITE (ET NON LA LISTE PARENTE)
      FLHDR.DRAW_PORT    := PORT_OF( NW );								--| LA FENETRE DONNE SON PORT POUR LE TRACE
      FLHDR.EDIT_NAME    := null;
      FLHDR.ORIG_ELT_IDX := LEDIRID;
      LISTS.CUR_LIST     := LBDEFENETRE;								--| LA LISTE COURANTE EST CELLE DE LA FENETRE OUVERTE
      SET_ORIGIN( POUR_EL.INFO.SCROLL_POS );								--| PLACER LE PORTRECT EN FONCTION DE LA POSITION DE DEROULEMENT POUR LE TRACE
												--| (LA MISE A JOUR, GLOBALE, N'EST PLUS A REPOSER APRES SET_ORIGIN)
      CREE_BARRES( LBDEFENETRE, NW );									--| CREER LES BARRES DE DEFILEMENT
      POUR_EL.INFO.WIN := NW;										--| INDIQUER LA FENETRE OUVERTE DE L'ELEMENT EL

    end	CREE_FENETRE;
	------------


			-----------------  
    procedure		TRAITE_UN_MORCEAU		( DL :FLIST )
    is			-----------------
  -- USE  ICONS;
    begin
TRAITE_LES_ELEMENTS:
      for NELT in DL.all.all.T'range loop
TRAITE_UN_ELEMENT:
        declare
	DII	: FINFO	renames DL.all.all.T( NELT ).INFO;
        begin
	if DII.FLAGS( SELECTED ) then

	  if DII.ELTYP = FILE_ELT then

				--------------
				TRAITE_FICHIER: 
            declare
              ICI		: constant FOLDER	:= DOSSIER_DE( ( LST=> DL, IDX=> NELT ) );			--| LE DOSSIER DE L'ELEMENT
              CE_FICHIER	: constant SEGMENT_LOADER.APP_FILE	:= ( ICI, DII.FILETYPE, DL.all.all.T( NELT ).NAME );
              TROUVE	: BOOLEAN;
              NOM_APPLI	: FILNAM;
              DOSSIER_APPLI	: FOLDER;
            begin
              if DII.FILETYPE /= "APPL" then								--| UN DOCUMENT : LANCER SON CREATEUR, QUI LE RECEVRA
                if LANCEMENT_DEMANDE then								--| UNE APPLICATION EST DEJA DEMANDEE (SELECTION
                  if DII.CREATOR = CREATEUR_A_LANCER and NB_DOCUMENTS < DOCUMENTS_A_OUVRIR'LAST then		--| MULTIPLE) : LE DOCUMENT S'AJOUTE AUX SIENS S'IL
                    NB_DOCUMENTS := NB_DOCUMENTS + 1;							--| A LE MEME CREATEUR
                    DOCUMENTS_A_OUVRIR( NB_DOCUMENTS ) := CE_FICHIER;
                  end if;
                else
                  TROUVE_CREATEUR( DII.CREATOR, ICI, TROUVE, NOM_APPLI, DOSSIER_APPLI );
                  if TROUVE then
                    LANCEMENT_DEMANDE := TRUE;								--| LE BUREAU LA LANCERA (LANCE_APPLICATION) UNE
                    NOM_A_LANCER      := NOM_APPLI;							--| FOIS L'EVENEMENT TRAITE
                    DOSSIER_A_LANCER  := DOSSIER_APPLI;
                    CREATEUR_A_LANCER := DII.CREATOR;
                    NB_DOCUMENTS      := 1;
                    DOCUMENTS_A_OUVRIR( 1 ) := CE_FICHIER;
                  elsif not DOCUMENT_ORPHELIN then							--| ALERTE APRES L'EVENEMENT (SIGNALE_ORPHELIN)
                    DOCUMENT_ORPHELIN := TRUE;
                    NOM_ORPHELIN      := DL.all.all.T( NELT ).NAME;
                  end if;
                end if;
              elsif not DII.FLAGS ( OPENED ) then								--| UNE APPLICATION : LA LANCER SEULE
                LANCEMENT_DEMANDE := TRUE;
                NOM_A_LANCER      := DL.all.all.T( NELT ).NAME;
                DOSSIER_A_LANCER  := ICI;
                NB_DOCUMENTS      := 0;
              end if;
            end	TRAITE_FICHIER;
		--------------

--		CAS DE SELECTION D UN DOSSIER, D UN VOLUME OU DE LA CORBEILLE

	else											--| FOLDER, VOLUME OU CORBEILLE
            if not DII.FLAGS( OPENED ) then

				-------------
				TRAITE_FOLDER:
              declare
                WRECT	: RECT;
                WPORTRECT	: RECT;
	      LB		: FLIST;
	      FENETRE_PAR_DEFAUT	: constant RECT	:= ( TOP_LEFT=> (H=> 60, V=> 80), BOT_RIGHT=> (H=> 460, V=> 330) ); --| SI LE CATALOGUE N'EN DONNE PAS
              begin
                if DII.ICON_ID = TOOL_UTILS.TRASH_ICON_ID then						--| LE CAS DE LA CORBEILLE EST SPECIAL CAR ELLE CONTIENT AUTANT DE MORCEAUX QUE DE VOLUMES MONTES
	        WRECT.TOP_LEFT := (V=>420, H=>420); WRECT.BOT_RIGHT := (V=>650, H=>840);			--| ASSEZ HAUTE POUR UNE RANGEE D'ICONES (60 POINTS N'Y SUFFISAIENT PAS)
	        WPORTRECT := WRECT;

	        BUILD_TRASH_LIST( WRECT );

	        OFFSET_RECT( WPORTRECT, DII.SCROLL_POS - WRECT.TOP_LEFT );					--| PLACER LE RECTANGLE SUR LE PLAN DE COORDONNEES DE LA LISTE				--| RECTANGLE DE LA FENETRE DU FOLDER
	        PLACELESNONPLACES( TRASH_LIST, WPORTRECT );						--| EN COORDONNEES DE LA LISTE (WRECT EST GLOBAL : PLACES HORS VUE)
                  LB := TRASH_LIST;
 
               else
                  BUILD_DIR_LIST( DL, NELT, LB );
                  WRECT := DII.WIN_PORT_RECT;
                  if WRECT.BOT_RIGHT.H - WRECT.TOP_LEFT.H < 100
                  or WRECT.BOT_RIGHT.V - WRECT.TOP_LEFT.V < 60 then						--| RECTANGLE ABSENT OU DEGENERE AU CATALOGUE
                    WRECT := FENETRE_PAR_DEFAUT;
                    declare
                      D	: constant SHORT	:= SHORT( 20 * ( DECALAGE_DEFAUT mod 8 ) );			--| EN ESCALIER, COMME LE FINDER
                    begin
                      OFFSET_RECT( WRECT, ( H=> D, V=> D ) );
                    end;
                    DECALAGE_DEFAUT := DECALAGE_DEFAUT + 1;
                  end if;
                  WPORTRECT := WRECT;
                  OFFSET_RECT( WPORTRECT, DII.SCROLL_POS - WRECT.TOP_LEFT );					--| COORDONNEES DE LA LISTE, COMME POUR LA CORBEILLE
                  PLACELESNONPLACES( LB, WPORTRECT );							--| PLACER LES ICONES QUI N'ONT PAS DE POSITION
                end if;
                CALC_BOX    ( LB );									--| ENGLOBANT DES ICONES DE LA LISTE CONSTRUITE (IL N'ETAIT
												--| CALCULE QU'APRES UNE CREATION : BARRES INACTIVES A L'OUVERTURE)
                SHOW_OPENED ( (DL,NELT) );								--| INDIQUER L'OUVERTURE (AVANT DE CREER LA FENETRE CE QUI CHANGE DE PORT)
	      CREE_FENETRE( DL, WRECT, DL.all.all.T( NELT ), NELT, LB );					--| CREER LA FENETRE ; NELT EST L'ELEMENT ORIGINE DANS DL
                MENUS.DISABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );				--| UNE FENETRE EST OUVERTE, PLUS RIEN A OUVRIR
                MENUS.ENABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( RANGE_WINDOW ) );			--| UNE FENETRE FOLDER PEUT ETRE RANGEE
                if LB.all.all.T'LENGTH /= 0 then								--| SI LA LISTE DE LA FENETRE N'EST PAS VIDE
                  MENUS.ENABLE_ITEM( M_EDITION, ELT_MENU_EDITION'POS( TOUT_SELECTIONNER ) );			--| SELECTALL POSSIBLE
                else MENUS.DISABLE_ITEM( M_EDITION, ELT_MENU_EDITION'POS( TOUT_SELECTIONNER ) );			--| S'IL N'Y A RIEN, PAS DE SELECTALL
                end if;

              end	TRAITE_FOLDER;
		-------------

            else SELECT_WINDOW( DII.WIN );								--| L'ELEMENT EST DEJA OUVERT : SA FENETRE DEVANT, ALLUMEE ET ACTIVEE (LOT 6N)
              LISTS.CUR_LIST := LIST_OF( DII.WIN );							--| SA LISTE DEVIENT LA LISTE COURANTE (COMME DANS CREE_FENETRE)
            end if;
          end if;
        end if;

      end	TRAITE_UN_ELEMENT;
	-----------------

    end loop TRAITE_LES_ELEMENTS;

  end	TRAITE_UN_MORCEAU;
	-----------------

begin
  SET_PORT( IN_LIST.all.all.E.DRAW_PORT );
  HLOCK( FLISTS.TO_HDL( IN_LIST ) );									--| LA LISTE NE DOIT PAS BOUGER : SES ELEMENTS SONT PASSES PAR REFERENCE
  TRAITE_UN_MORCEAU( IN_LIST );
  H_SET_STATE( FLISTS.TO_HDL( IN_LIST ), ETAT_LISTE );							--| RETABLIR L'ETAT DE LA POIGNEE
  SET_PORT( SAVE_PORT );

exception
  when others =>
    H_SET_STATE( FLISTS.TO_HDL( IN_LIST ), ETAT_LISTE );
    SET_PORT( SAVE_PORT );
    raise;

end	OPEN_ELEMENTS;
	-------------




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
    if not IN_LIST.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) then						--| UN ELEMENT RETIRE DE LA LISTE (DEPLACE AILLEURS) RESTE
      DO_SELECT ( (IN_LIST, NELT) );									--| INVISIBLE ET N'EST PAS SELECTIONNE
    end if;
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
      TO.all.all.T( INSERT ).NAME := TYPES.COPY( NAME );							--| ECRIRE LE NOM (TYPES.COPY : COPY SEUL DESIGNE LE PAQUETAGE FINDER_CODE.COPY)
      ELT.IDX := INSERT;
    end;
  else
    ELT.IDX := 1;
  end if;
end;




	procedure			MET_EN_EVIDENCE		( EL :FELT_REF; ALLUME :BOOLEAN )
is												--| ALLUMER OU ETEINDRE UNE CIBLE DE DEPOT PENDANT UN TIRAGE :
  SAVE_PORT	: GRAF_PORT	:= GET_PORT;							--| L'INVERSER DANS LE PORT DE SA LISTE, SOUS LA DECOUPE DE LA
  SAVE_CLIP	: RGN_HDL	:= NEW_RGN;								--| PARTIE VISIBLE : LE BUREAU HORS DES FENETRES, OU LA ZONE DES
  P		: GRAF_PORT	:= GET_W_MGR_PORT;							--| ICONES D'UNE FENETRE (LE PORT DU GESTIONNAIRE EST DECOUPE
begin												--| SUR TOUT L'ECRAN PENDANT LE TIRAGE)
  if EL.LST /= DESKTOP_LIST then P := EL.LST.all.all.E.DRAW_PORT; end if;
  SET_PORT( P );
  GET_CLIP( SAVE_CLIP );
  if EL.LST = DESKTOP_LIST then
    CLIP_RECT( P.all.all.O.PORT_RECT );
    CLIP_ABOVE( NO_WINDOW );
  else
    CLIP_RECT( ZONE_ICONES( P.all.all.O.PORT_RECT ) );
  end if;
  EL.LST.all.all.T( EL.IDX ).INFO.FLAGS( MOUSE_IS_OVER ) := ALLUME;
  DO_INVERT( EL );
  SET_CLIP( SAVE_CLIP );
  DISPOSE_RGN( SAVE_CLIP );
  SET_PORT( SAVE_PORT );
end	MET_EN_EVIDENCE;


	procedure			DRAG			( THELIST :FLIST;
							  START :POINT;
							  LIMIT, EXTINCT :RECT;
							  AXIS :WINDOWS.CONSTRAINT;
							  LISTRGN :in out RGN_HDL;
							  OFFSETVECT :out POINT;
							  DRAGOK :out BOOLEAN )
is
begin
  DRAGOK := FALSE;											--| VALEUR RENDUE SI LE DEPLACEMENT N'EST PAS A PRENDRE EN COMPTE
  DROPELT := (null, 1);										--| PAS ENCORE DE CIBLE DE DEPOT
  if THELIST = null then
    return;
  end if;

		TOLERANCE:
  loop
    if not EVENTS.STILL_DOWN then									--| SI LE BOUTON N'EST PLUS ENFONCE
      return;											--| TERMINER
    end if;

    declare
      D		: POINT		:= GLOBAL_TO_LOCAL( EVENTS.GET_MOUSE ) - START;				--| ECART DE DEPLACEMENT
    begin
      if (D.H < 0) then D.H:= -D.H; end if;
      if (D.V < 0) then D.V:= -D.V; end if;								--| ECARTS AU POINT DE DEPART MIS EN VALUR ABSOLUE
      exit TOLERANCE when (D.H > 4) or (D.V > 4);								--| SORTIR SI L'ECART EST SUFFISANT
    end;

  end loop	TOLERANCE;
      
  SET_EMPTY_RGN( LISTRGN );										--| VIDER LA REGION FOURNIE PAR L'APPELANT (EN PRENDRE UNE SECONDE LA PERDAIT)

		FAIRE_RGN_SELEC:

 for NELT in 1 .. FLISTS.GET_HANDLE_SIZE( THELIST ) loop							--| PARCOURS SUR LES INDEX D'ELEMENTS DE LA LISTE
    declare
      NE		: FELT_IDX	:= FELT_IDX(NELT);
      EL		: FLIST_ELT 	renames THELIST.all.all.T( NE );
    begin
      if EL.INFO.FLAGS( SELECTED ) then									--| SI L'ELEMENT EST SELECTIONNE
        declare ELTRGN 	: RGN_HDL 	:= BOUNDARY( (THELIST, NE) );					--| CALCULER LA REGION NON SITUEE DE L'ELEMENT
        begin
          OFFSET_RGN ( ELTRGN, EL.INFO.ICON_LOCUS );							--| PLACER LA REGION DE L'ELEMENT AU LIEU ICONE
          UNION_RGN  ( LISTRGN, ELTRGN, LISTRGN );							--| COMPLETER LA REGION DES SELECTIONS
          DISPOSE_RGN( ELTRGN );									--| LIBERER LA REGION DE L'ELEMENT AJOUTE
        end;
      end if;
    end;
  end loop	FAIRE_RGN_SELEC;

      
  declare
    START_PT	: POINT		:= LOCAL_TO_GLOBAL( START );						--| POINT DE DEPART EN GLOBAL COMME LA REGION (START EST LOCAL)
    WP		: GRAF_PORT	:= GET_W_MGR_PORT;							--| PORT DU GESTIONNAIRE FENETRE (LE GLOBAL)
    WP_PR		: RECT		:= WP.all.all.O.PORT_RECT;
    CP		: GRAF_PORT	:= GET_PORT;							--| PORT COURANT
    LIMITRECT	: RECT		:= WP_PR;
    OV		: POINT;										--| DECALAGE OBTENU (UN PARAMETRE out NE SE RELIT PAS EN ADA 83)
  begin
    if CP /= WP then										--| POUR LES PORTS FENETRES
      OFFSET_RGN( LISTRGN, -CP.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );						--| METTRE MAINTENANT LA LISTRGN EN COORDONNEES GLOBALES (CELLES DU WINDOWMANAGER), ELLE Y RESTERA
    end if;
    SET_PORT( WP ); CLIP_RECT( WP_PR );									--| PASSER AU PORT DU GESTIONNAIRE FENETRES
    LIMITRECT.TOP_LEFT := LIMITRECT.TOP_LEFT + ( START_PT - LISTRGN.all.all.E.TOP_LEFT );
    LIMITRECT.BOT_RIGHT := LIMITRECT.BOT_RIGHT + ( START_PT - LISTRGN.all.all.E.BOT_RIGHT );
    OV := DRAG_GRAY_RGN( LISTRGN, START_PT, LIMITRECT, WP_PR, NO_CONSTRAINT, TRACK_LIST_OVER_ELT'ADDRESS );
    if DROPELT.LST /= null then									--| ETEINDRE LA CIBLE, QUI RESTE MEMORISEE POUR LE DEPOT
      MET_EN_EVIDENCE( DROPELT, FALSE );
    end if;
    OFFSETVECT := OV;
    DRAGOK := ( OV /= (V => -32768, H => -32768) )							--| RELACHE HORS DU CADRE : ABANDON (DragGrayRgn REND $80008000),
              and ( OV /= (V => 0, H => 0) );								--| OU RELACHE AU POINT DE DEPART : RIEN A DEPLACER
    SET_PORT ( CP );
  end;

end	DRAG;




	function			CIBLE_DEPOT
							return FELT_REF				--| L'ELEMENT SUR LEQUEL LE DERNIER TIRAGE A ETE LACHE
is
begin
  return DROPELT;
end	CIBLE_DEPOT;


   
   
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
procedure TRACK_LIST_OVER_ELT is									--| ACTION DE DRAG_GRAY_RGN PENDANT UN TIRAGE : LE DOSSIER, LE
  MOUSEPT	: POINT		:= EVENTS.GET_MOUSE;							--| VOLUME OU LA CORBEILLE SOUS LA SOURIS DEVIENT LA CIBLE DU
  OU		: WIN_ZONE;									--| DEPOT ET EST INVERSE ; L'ANCIENNE CIBLE EST ETEINTE. UN
  F		: WINDOW;										--| ELEMENT TIRE (SELECTIONNE), INVISIBLE OU HORS LIGNE N'EST
  LISTE	: FLIST		:= null;									--| PAS UNE CIBLE (TRADUCTION DE LA VERSION PASCAL, QUI ETAIT
  EL		: FELT_REF	:= (null, 1);							--| EN COMMENTAIRE)
  DANS_NOM	: BOOLEAN;
  SAVE_PORT	: GRAF_PORT	:= GET_PORT;
begin
  FIND_WINDOW( MOUSEPT, F, OU );									--| LA LISTE SOUS LA SOURIS : LE BUREAU OU UNE FENETRE DOSSIER
  if OU = IN_DESK then
    LISTE := DESKTOP_LIST;
  elsif OU = IN_CONTENT and then TYPE_OF( F ) = FOLDER_WIN then
    LISTE := LIST_OF( F );
  end if;
  if LISTE /= null then
    if LISTE = DESKTOP_LIST then
      SET_PORT( GET_W_MGR_PORT );
    else
      SET_PORT( LISTE.all.all.E.DRAW_PORT );
    end if;
    FIND_ELEMENT( GLOBAL_TO_LOCAL( MOUSEPT ), LISTE, DANS_NOM, EL );						--| L'ELEMENT SOUS LA SOURIS, EN COORDONNEES DE SA LISTE
    SET_PORT( SAVE_PORT );
    if EL.LST /= null then
      declare
        FI	: FINFO		renames EL.LST.all.all.T( EL.IDX ).INFO;
      begin
        if ( FI.ELTYP /= FOLDER_ELT and then not ( FI.ELTYP = FILE_ELT and then FI.FILETYPE = "APPL" ) )	--| UNE APPLICATION EST AUSSI UNE CIBLE : ELLE OUVRIRA
           or else FI.FLAGS( SELECTED )									--| LES DOCUMENTS LACHES SUR ELLE (LOT 4C)
           or else FI.FLAGS( INVISIBLE ) or else FI.FLAGS( IS_OFF_LINE ) then
          EL := (null, 1);
        end if;
      end;
    end if;
  end if;
  if EL /= DROPELT then										--| LA CIBLE CHANGE
    if DROPELT.LST /= null then
      MET_EN_EVIDENCE( DROPELT, FALSE );
    end if;
    DROPELT := EL;
    if DROPELT.LST /= null then
      MET_EN_EVIDENCE( DROPELT, TRUE );
    end if;
  end if;
end TRACK_LIST_OVER_ELT;


   --|		FENETRES INFORMATIONS



	function			CADRE			( S :STRING; LONGUEUR :NATURAL )
								return STRING
is												--| S COMPLETEE DE BLANCS (OU TRONQUEE) A LONGUEUR CARACTERES :
  R		: STRING( 1 .. LONGUEUR )	:= ( others => ' ' );					--| LES CHAINES DU WIN_INFO SONT DE TAILLE FIXE
begin
  if S'LENGTH >= LONGUEUR then
    R := S( S'FIRST .. S'FIRST + LONGUEUR - 1 );
  else
    R( 1 .. S'LENGTH ) := S;
  end if;
  return R;

end	CADRE;




	function			SANS_BLANCS		( S :STRING )
								return STRING
is												--| S SANS SES BLANCS DE FIN
  DERNIER		: NATURAL			:= S'LAST;
begin
  while DERNIER >= S'FIRST and then S( DERNIER ) = ' ' loop
    DERNIER := DERNIER - 1;
  end loop;
  return S( S'FIRST .. DERNIER );

end	SANS_BLANCS;




	function			IMAGE_DE		( N :LONG )
								return STRING
is												--| LE NOMBRE EN CHIFFRES, SANS LE BLANC DE TETE DE 'IMAGE
  I		: constant STRING		:= LONG'IMAGE( N );
begin
  if I( I'FIRST ) = ' ' then
    return I( I'FIRST + 1 .. I'LAST );
  end if;
  return I;

end	IMAGE_DE;




	function			DATE_TEXTE		( T :CALENDAR.TIME )
								return STRING
is												--| "JJ/MM/AAAA HH:MM"
  AN		: CALENDAR.YEAR_NUMBER;
  MOIS		: CALENDAR.MONTH_NUMBER;
  JOUR		: CALENDAR.DAY_NUMBER;
  SECONDES	: CALENDAR.DAY_DURATION;
  MINUTES		: NATURAL;

  function D2 ( N :NATURAL ) return STRING is								--| DEUX CHIFFRES
    I		: constant STRING		:= NATURAL'IMAGE( 100 + N );
  begin
    return I( I'LAST - 1 .. I'LAST );
  end D2;

begin
  CALENDAR.SPLIT( T, AN, MOIS, JOUR, SECONDES );
  MINUTES := NATURAL( SECONDES ) / 60;
  if MINUTES > 1439 then MINUTES := 1439; end if;								--| 86399,6 S S'ARRONDIT A 86400
  return D2( JOUR ) & '/' & D2( MOIS ) & '/' & IMAGE_DE( LONG( AN ) )
         & ' ' & D2( MINUTES / 60 ) & ':' & D2( MINUTES mod 60 );
exception
  when others => return "?";										--| DATE JAMAIS ECRITE

end	DATE_TEXTE;




	procedure			DRAW_INFO_CONTENT		( FOR_WINDOW :WINDOW )
is												--| L'ICONE ET LE NOM, PUIS LES RUBRIQUES : ETIQUETTE CADREE A
  WI		: constant WIN_INFO		:= INFO( FOR_WINDOW );					--| DROITE SUR UNE COLONNE, VALEUR EN GENEVA 9
  FI		: constant FINFO		:= WI.all.all.O.FI;						--| COPIES : LE TRACE PEUT DEPLACER LE BLOC DU WIN_INFO
  NOM		: constant STRING		:= SANS_BLANCS( WI.all.all.O.CHN_NOM );
  GENRE		: constant STRING		:= SANS_BLANCS( WI.all.all.O.CHN_TYPE );
  TAILLES		: constant STRING		:= SANS_BLANCS( WI.all.all.O.CHN_TAILLES );
  LIEU		: constant STRING		:= SANS_BLANCS( WI.all.all.O.CHN_LIEU );
  CREE		: constant STRING		:= DATE_TEXTE( WI.all.all.O.DATE_CREAT );
  MODIFIE		: constant STRING		:= DATE_TEXTE( WI.all.all.O.DATEMODIF );
  EDITEUR		: constant TE_HDL		:= WI.all.all.O.HEAP_SIZE_TEXT;				--| TAILLE MEMOIRE D'UNE APPLICATION (null SINON)
  MEMOIRE	: constant STRING		:= SANS_BLANCS( WI.all.all.O.CHN_TAILLE_TAS_SOUHAITE );			--| TAILLE DE ZONE D'UNE APPLICATION (LOT 4B)
  IC		: ICON_HDL;
  INUTILE		: SHORT;
  COLONNE		: constant SHORT		:= 80;							--| BORD DROIT DES ETIQUETTES
  V		: SHORT			:= 64;							--| LIGNE DE BASE DE LA RUBRIQUE COURANTE

  procedure RUBRIQUE ( ETIQUETTE, VALEUR :STRING ) is
  begin
    MOVE_TO( ( H => COLONNE - STRING_WIDTH( ETIQUETTE ), V => V ) );
    DRAW_STRING( ETIQUETTE );
    MOVE_TO( ( H => COLONNE + 6, V => V ) );
    DRAW_STRING( VALEUR );
    V := V + 14;
  end RUBRIQUE;

begin
  ICONS.SET_ICON( FI, VOLUME_DE( WI.all.all.O.ORIGIN_LIST, WI.all.all.O.INFO_ORIGIN_INDEX ), IC, INUTILE );
  PLOT_ICON( ( ( 10, 10 ), ( 10 + COTE_ICONE, 10 + COTE_ICONE ) ), IC );					--| L'ICONE EN HAUT A GAUCHE
  TEXT_FONT( STANDARD_FONT'POS( SYSTEM_FONT ) ); TEXT_SIZE( 12 );						--| LE NOM A SA DROITE, EN POLICE SYSTEME
  MOVE_TO( ( H => 52, V => 32 ) ); DRAW_STRING( NOM );

  POLICE_DES_NOMS;											--| LES RUBRIQUES EN GENEVA 9
  RUBRIQUE( TYPE_STR, GENRE );
  RUBRIQUE( TAILLE_STR, TAILLES );
  RUBRIQUE( LIEU_STR, LIEU );
  V := V + 6;
  RUBRIQUE( CREE_LE_STR, CREE );
  RUBRIQUE( MODIFIE_LE_STR, MODIFIE );

  if MEMOIRE /= "" then										--| APPLICATION : SA TAILLE MEMOIRE
    V := V + 6;
    if EDITEUR /= null then									--| LE CHAMP MODIFIABLE (LOT 4C) : L'ETIQUETTE, UN CADRE,
      MOVE_TO( ( H => COLONNE - STRING_WIDTH( MEMOIRE_STR ), V => V ) );				--| PUIS "Ko" ; LE TEXTE EST TRACE PAR TE_UPDATE
      DRAW_STRING( MEMOIRE_STR );
      declare
        CADRE_CHAMP	: RECT			:= CHAMP_MEMOIRE;
      begin
        INSET_RECT( CADRE_CHAMP, ( V => -2, H => -3 ) );
        FRAME_RECT( CADRE_CHAMP );
      end;
      MOVE_TO( ( H => CHAMP_MEMOIRE.BOT_RIGHT.H + 6, V => V ) );
      DRAW_STRING( "Ko" );
    else
      RUBRIQUE( MEMOIRE_STR, MEMOIRE );
    end if;
  end if;

end	DRAW_INFO_CONTENT;




	procedure			INFO_FERMEE		( FOR_WINDOW :WINDOW )
is												--| LA FENETRE INFORMATION SE FERME : SON ELEMENT POURRA EN
  WIR		: WIN_INFO_REC		renames INFO( FOR_WINDOW ).all.all.O;				--| RECEVOIR UNE AUTRE (DISPOSE MET ORIGIN_LIST A null QUAND
begin												--| LA LISTE D'ORIGINE EST DETRUITE ENTRE TEMPS)
  if WIR.ORIGIN_LIST /= null
     and then WIR.INFO_ORIGIN_INDEX in WIR.ORIGIN_LIST.all.all.T'range then
    WIR.ORIGIN_LIST.all.all.T( WIR.INFO_ORIGIN_INDEX ).INFO.FLAGS( INFO_OPEN ) := FALSE;
  end if;

end	INFO_FERMEE;




	procedure			ENREGISTRE_MEMOIRE	( FOR_WINDOW :WINDOW )
is												--| A LA FERMETURE DES INFORMATIONS D'UNE APPLICATION
  WI		: constant WIN_INFO		:= INFO( FOR_WINDOW );					--| (LOT 4C) : LA TAILLE TAPEE, EN KO, SI ELLE A
  EDITEUR	: constant TE_HDL		:= WI.all.all.O.HEAP_SIZE_TEXT;				--| CHANGE, VA DANS SA RESSOURCE DE TAILLE. UN TEXTE
  KO		: LONG			:= 0;							--| VIDE, NON NUMERIQUE OU SOUS 16 KO EST IGNORE
begin
  if EDITEUR = null or else WI.all.all.O.ORIGIN_LIST = null then
    return;
  end if;
  declare
    H		: constant STRING_HDL	:= TEXT_EDIT.TE_GET_TEXT( EDITEUR );
  begin
    if H.all.all.E = 0 or H.all.all.E > 5 then
      return;
    end if;
    for I in 1 .. H.all.all.E loop
      if H.all.all.T( I ) not in '0' .. '9' then
        return;
      end if;
      KO := KO * 10 + LONG( CHARACTER'POS( H.all.all.T( I ) ) - CHARACTER'POS( '0' ) );
    end loop;
  end;
  if KO < 16 then
    return;
  end if;
  declare
    EL		: constant FELT_REF		:= ( WI.all.all.O.ORIGIN_LIST, WI.all.all.O.INFO_ORIGIN_INDEX );
    NOM		: constant STRING		:= EL.LST.all.all.T( EL.IDX ).NAME.S( 1 .. NATURAL( EL.LST.all.all.T( EL.IDX ).NAME.LEN ) );
    D		: constant FOLDER		:= DOSSIER_DE( EL );
  begin
    if KO * 1024 /= SEGMENT_LOADER.APP_MEMORY_SIZE( NOM, D ) then
      begin
        SEGMENT_LOADER.SET_APP_MEMORY_SIZE( NOM, D, KO * 1024 );
      exception
        when IO_EXCEPTIONS.USE_ERROR =>									--| LOT 6K : REFUSEE. SI L'APPLICATION TOURNE (ELLE EST
          for I in GLOBALES.PROGRAMMES'RANGE loop								--| AU MENU DES PROGRAMMES), C'EST POUR CELA : LE BUREAU
            if NOYAU."/="( GLOBALES.PROGRAMMES( I ).T, NOYAU.NO_TSK )						--| LE DIRA APRES L'EVENEMENT (SIGNALE_TAILLE_REFUSEE).
               and then GLOBALES.PROGRAMMES( I ).NOM.S( 1 .. NATURAL( GLOBALES.PROGRAMMES( I ).NOM.LEN ) ) = NOM then	--| SINON (VOLUME PLEIN...) ELLE RESTE IGNOREE, COMME AVANT
              TAILLE_REFUSEE := TRUE;
              NOM_REFUSE     := EL.LST.all.all.T( EL.IDX ).NAME;
            end if;
          end loop;
      end;
    end if;
  end;
exception
  when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;			--| APPLICATION DISPARUE OU ILLISIBLE
end	ENREGISTRE_MEMOIRE;




	procedure			TREEINFO			( FORFOLDER :FOLDER;
							  NBFOL, NBFIL, TOTALPHYSIZE,
							  TOTALLOGSIZE :in out LONG )
is												--| CUMULE LE CONTENU D'UN DOSSIER, SOUS-DOSSIERS COMPRIS : SONT
  I		: POSITIVE		:= 1;							--| COMPTES LES ELEMENTS QUE MONTRE LE FINDER (NI INVISIBLES NI
  CI		: CATINFO;									--| PARTIES RESSOURCES "#NOM") ; LES TAILLES COMPRENNENT TOUT
begin
  loop
    begin
      CI := GET_CAT_INFO( ":", FORFOLDER, I );
    exception
      when IO_EXCEPTIONS.END_ERROR => exit;
    end;
    declare
      NOM		: constant STRING		:= CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
    begin
      if CI.ELTTYPE = FOLDER_ELT then
        if CI.IFOL /= 2 then										--| LA CORBEILLE D'UN VOLUME A SA PROPRE FENETRE INFORMATION
          if not CI.FOL_ATTRIBS( INVISIBLE ) then
            NBFOL := NBFOL + 1;
          end if;
          TREEINFO( ACCESS_FOLDER( ":" & NOM, FORFOLDER ), NBFOL, NBFIL, TOTALPHYSIZE, TOTALLOGSIZE );
        end if;
      else
        if not CI.FIL_ATTRIBS( INVISIBLE ) and then ( NOM'LENGTH = 0 or else NOM( NOM'FIRST ) /= '#' ) then
          NBFIL := NBFIL + 1;
        end if;
        TOTALPHYSIZE := TOTALPHYSIZE + CI.DAT_PHYLEN + CI.RES_PHYLEN;
        TOTALLOGSIZE := TOTALLOGSIZE + CI.DAT_LOGLEN + CI.RES_LOGLEN;
      end if;
    end;
    I := I + 1;
  end loop;

end	TREEINFO;




	function			LIEU_DE			( FOLD :FOLDER )
								return STRING
is												--| LE VOLUME, PUIS LE DOSSIER S'IL N'EST PAS LA RACINE
  V		: constant VOLUME		:= PARVOL( FOLD );
  NV		: FILNAM;
begin
  NAME_OF_VOL( V, NV );
  declare
    VOL		: constant STRING		:= NV.S( 1 .. NATURAL( NV.LEN ) );
  begin
    if FOLD = ROOT_FOLDER( V ) then
      return VOL;
    end if;
    declare
      CI		: constant CATINFO		:= GET_CAT_INFO( ":", FOLD );					--| LE DOSSIER LUI-MEME
    begin
      return VOL & ", " & CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
    end;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR => return VOL;
  end;

end	LIEU_DE;




	procedure			DO_LIRE_INFOS
is												--| LIRE LES INFORMATIONS (GET INFO) : UNE FENETRE INFORMATION
  L		: constant FLIST		:= CUR_LIST;						--| PAR ELEMENT SELECTIONNE DE LA LISTE COURANTE QUI N'EN A PAS
  TROUVE		: BOOLEAN			:= FALSE;							--| DEJA UNE ; SANS SELECTION, POUR L'ELEMENT ORIGINE DE LA
  OUVERTES	: NATURAL			:= 0;							--| FENETRE

  procedure OUVRE_INFO ( EL :FELT_REF ) is
    FLE		: constant FLIST_ELT	:= EL.LST.all.all.T( EL.IDX );				--| COPIE : LES ALLOCATIONS PEUVENT DEPLACER LA LISTE
    NOM		: constant STRING		:= FLE.NAME.S( 1 .. NATURAL( FLE.NAME.LEN ) );
    FOLD		: constant FOLDER		:= DOSSIER_DE( EL );					--| NO_FOLDER POUR UN VOLUME DU BUREAU
    NB_DOS, NB_FIC	: LONG			:= 0;
    PHY, LOG	: LONG			:= 0;							--| TAILLES PHYSIQUE ET LOGIQUE, EN OCTETS
    CONTENANT	: BOOLEAN			:= TRUE;							--| VOLUME, DOSSIER OU CORBEILLE : LA TAILLE EST CELLE DU CONTENU
    CHN_GENRE	: STRING( 1 .. 64 )		:= ( others => ' ' );
    CHN_LIEU	: STRING( 1 .. 64 )		:= CADRE( "Bureau", 64 );
    CHN_MEMOIRE	: STRING( 1 .. 32 )		:= ( others => ' ' );					--| TAILLE DE ZONE D'UNE APPLICATION
  begin
    if EL.LST = DESKTOP_LIST and then FLE.INFO.ICON_ID = TRASH_ICON_ID then					--| LA CORBEILLE DU BUREAU : CELLES DE TOUS LES VOLUMES
      CHN_GENRE := CADRE( "Corbeille", 64 );
      declare
        V		: VOLUME			:= FIRST_VOLUME;
      begin
        while V /= NO_VOLUME loop
          begin
            TREEINFO( CORBEILLE_DE( V ), NB_DOS, NB_FIC, PHY, LOG );
          exception
            when IO_EXCEPTIONS.NAME_ERROR => null;							--| VOLUME SANS CORBEILLE
          end;
          V := NEXT_VOL( V );
        end loop;
      end;

    elsif FOLD = NO_FOLDER then									--| UN VOLUME DU BUREAU, DESIGNE PAR SON NOM
      declare
        V		: constant VOLUME		:= VOLUMES_DU_BUREAU( EL.IDX );				--| LE VOLUME DE L'ELEMENT DU BUREAU
        VI	: constant VOL_INFO		:= GET_VOL_INFO( V );
        LIBRE	: constant LONG		:= LONG( VI.NBOFFREEALB ) * LONG( VI.LOB_IN_ALB ) * LONG( STD_BLK_SIZE ) / 1024;
      begin
        CHN_GENRE := CADRE( "Volume, " & IMAGE_DE( LIBRE ) & " Ko libres", 64 );
        TREEINFO( ROOT_FOLDER( V ), NB_DOS, NB_FIC, PHY, LOG );
      end;

    else												--| UN ELEMENT DU DOSSIER DE LA LISTE
      declare
        CI	: constant CATINFO		:= GET_CAT_INFO( ":" & NOM, FOLD );
      begin
        if CI.ELTTYPE = FOLDER_ELT then
          if CI.IFOL = 2 then
            CHN_GENRE := CADRE( "Corbeille", 64 );
          else
            CHN_GENRE := CADRE( "Dossier", 64 );
          end if;
          TREEINFO( ACCESS_FOLDER( ":" & NOM, FOLD ), NB_DOS, NB_FIC, PHY, LOG );
        else
          CONTENANT := FALSE;
          PHY := CI.DAT_PHYLEN + CI.RES_PHYLEN;
          LOG := CI.DAT_LOGLEN + CI.RES_LOGLEN;
          begin											--| ET SA PARTIE RESSOURCES "#NOM" S'IL EN A UNE
            declare
              R	: constant CATINFO		:= GET_CAT_INFO( ":#" & NOM, FOLD );
            begin
              if R.ELTTYPE = FILE_ELT then
                PHY := PHY + R.DAT_PHYLEN + R.RES_PHYLEN;
                LOG := LOG + R.DAT_LOGLEN + R.RES_LOGLEN;
              end if;
            end;
          exception
            when IO_EXCEPTIONS.NAME_ERROR => null;
          end;
          if FLE.INFO.ELTYP = FILE_ELT and then FLE.INFO.FILETYPE = "APPL" then
            CHN_GENRE := CADRE( "Application", 64 );
            CHN_MEMOIRE := CADRE( IMAGE_DE( SEGMENT_LOADER.APP_MEMORY_SIZE( NOM, FOLD ) / 1024 ) & " Ko", 32 );	--| SA RESSOURCE DE TAILLE
          elsif FLE.INFO.ELTYP = FILE_ELT and then FLE.INFO.CREATOR( 1 ) > ' ' then				--| LE NOM DE SON APPLICATION, SINON SON CREATEUR
            declare
              TROUVE	: BOOLEAN;
              NOM_APPLI	: FILNAM;
              DOSSIER_APPLI	: FOLDER;
            begin
              TROUVE_CREATEUR( FLE.INFO.CREATOR, FOLD, TROUVE, NOM_APPLI, DOSSIER_APPLI );
              if TROUVE then
                CHN_GENRE := CADRE( "Document " & NOM_APPLI.S( 1 .. NATURAL( NOM_APPLI.LEN ) ), 64 );
              else
                CHN_GENRE := CADRE( "Document " & STRING( FLE.INFO.CREATOR ), 64 );
              end if;
            end;
          else
            CHN_GENRE := CADRE( "Document", 64 );
          end if;
        end if;
      end;
      if EL.LST /= DESKTOP_LIST then									--| UN ELEMENT POSE SUR LE BUREAU : "Bureau"
        CHN_LIEU := CADRE( LIEU_DE( FOLD ), 64 );
      end if;
    end if;

    declare
      KO		: constant STRING		:= IMAGE_DE( ( PHY + 1023 ) / 1024 ) & " Ko, " & IMAGE_DE( LOG ) & " octets"; --| EXEMPLE : "3 Ko, 2048 octets pour 2 elements"
      NB		: constant LONG		:= NB_DOS + NB_FIC;						--| (LES TAILLES DE L'ORIGINAL EN MULTIPLES VENAIENT DE STR# 129)
      D		: constant SHORT		:= SHORT( 20 * ( DECALAGE_INFO mod 8 ) );
      M		: constant SHORT		:= SHORT( 20 * BOOLEAN'POS( CHN_MEMOIRE( 1 ) /= ' ' ) );		--| UNE LIGNE DE PLUS POUR LA MEMOIRE D'UNE APPLICATION
      NW		: WINDOW			:= NEW_WINDOW( ( ( H => 40 + D, V => 60 + D ), ( H => 330 + D, V => 200 + D + M ) ),
						       NOM, PROC_ID => DOCUMENT_NO_GROW );

      function TAILLES return STRING is
      begin
        if not CONTENANT then
          return KO;
        elsif NB <= 1 then										--| 0 ET 1 AU SINGULIER
          return KO & " pour " & IMAGE_DE( NB ) & " " & E_AIGU & "l" & E_AIGU & "ment";
        end if;
        return KO & " pour " & IMAGE_DE( NB ) & " " & E_AIGU & "l" & E_AIGU & "ments";
      end TAILLES;

    begin
      DECALAGE_INFO := DECALAGE_INFO + 1;
      NEW_WIN_INFO( INFO_WIN, NW );
      INFO( NW ).all.all.O := (
	WTYPE				=> INFO_WIN,
	FI				=> FLE.INFO,
	HEAP_SIZE_TEXT			=> null,							--| LA TAILLE MEMOIRE VIENDRA AVEC LE LANCEMENT (RESSOURCE SIZE)
	ORIGIN_LIST			=> EL.LST,
	INFO_ORIGIN_INDEX		=> EL.IDX,
	CHN_NOM				=> CADRE( NOM, 32 ),
	CHN_TYPE			=> CHN_GENRE,
	CHN_TAILLES			=> CADRE( TAILLES, 64 ),
	CHN_LIEU			=> CHN_LIEU,
	CHN_TAILLE_TAS_SOUHAITE		=> CHN_MEMOIRE,
	CHN_TAILLE_TAS_MIN		=> ( others => ' ' ),
	DATE_CREAT			=> FLE.INFO.CREATION_DATE,
	DATEMODIF			=> FLE.INFO.MODIF_DATE
	);
      if CHN_MEMOIRE( 1 ) /= ' ' then								--| UNE APPLICATION : SA TAILLE MEMOIRE EST UN CHAMP
        declare										--| MODIFIABLE (LOT 4C), ENREGISTRE A LA FERMETURE
          SAVE_PORT	: constant GRAF_PORT	:= GET_PORT;					--| (ENREGISTRE_MEMOIRE)
          N		: NATURAL		:= 0;
          T		: TE_HDL;
        begin
          while N < CHN_MEMOIRE'LAST and then CHN_MEMOIRE( N + 1 ) in '0' .. '9' loop			--| LES CHIFFRES DE "256 Ko"
            N := N + 1;
          end loop;
          SET_PORT( PORT_OF( NW ) );
          POLICE_DES_NOMS;									--| LE TEXTE DU CHAMP EN GENEVA 9, COMME LES RUBRIQUES
          T := TEXT_EDIT.TE_NEW( CHAMP_MEMOIRE, CHAMP_MEMOIRE );
          TEXT_EDIT.TE_SET_TEXT( NEW_STRING( CHN_MEMOIRE( 1 .. N ) ), T );
          SET_EDIT_OF( NW, T );
          SET_PORT( SAVE_PORT );
        end;
      end if;
    end;
    EL.LST.all.all.T( EL.IDX ).INFO.FLAGS( INFO_OPEN ) := TRUE;
    OUVERTES := OUVERTES + 1;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;			--| ELEMENT DISPARU DU DISQUE : PAS DE FENETRE
  end OUVRE_INFO;

begin
  if L = null then
    return;
  end if;
  for NELT in L.all.all.T'range loop
    if L.all.all.T( NELT ).INFO.FLAGS( SELECTED ) and then not L.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) then
      TROUVE := TRUE;
      if not L.all.all.T( NELT ).INFO.FLAGS( INFO_OPEN ) then
        OUVRE_INFO( ( L, NELT ) );
      end if;
    end if;
  end loop;

  if not TROUVE and then L /= DESKTOP_LIST and then L.all.all.NEXT /= null then					--| RIEN DE SELECTIONNE DANS UNE FENETRE : L'ELEMENT DONT ELLE
    declare											--| EST LA VUE
      O		: constant FELT_REF		:= ( L.all.all.NEXT, L.all.all.E.ORIG_ELT_IDX );
    begin
      if not O.LST.all.all.T( O.IDX ).INFO.FLAGS( INFO_OPEN ) then
        OUVRE_INFO( O );
      end if;
    end;
  end if;

  if OUVERTES > 0 then
    MENUS.DISABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( NOUVEAU_DOSSIER ) );					--| PAS DE NOUVEAU DOSSIER DANS UNE FENETRE INFORMATION
  end if;

end	DO_LIRE_INFOS;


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
   
   
   
   
   
begin												--| INITIALISATION DU GESTIONNAIRE DE LISTES BUREAU
   
   --  ADESKREDRAWHOOK:= DESSINERLALISTOFDESKTOP'ACCESS;
   --  FREELOCONDESK.H:= SCREENWIDTH_ - ICON_DISTANCE;
   --  FREELOCONDESK.V:= ICON_DISTANCE;
   --  AHOOKBUREAU:= HOOKBUREAU'ACCESS;									--| METTRE L'ADRESSE DE LA ROUTINE D'ACCES AU BUREAU PAR LE SYSTEME DE FICHIERS
   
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


end				LISTS;
