--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
-----------------------------------------------------------------------------------------------------------------------------------------------------------------
separate( FINDER_CODE )


		package body		SCROLLERS			is


  use DRAW, CONTROLS;

  PAS			: constant SHORT	:= 16;							--| DEFILEMENT PAR LES FLECHES, EN PIXELS


  function  VERTICALE		( BARRE :CONTROL )		return BOOLEAN is				--| SENS D'UNE BARRE, D'APRES SON CADRE
    R			: RECT		:= BOX_OF( BARRE );
  begin
    return R.BOT_RIGHT.V - R.TOP_LEFT.V > R.BOT_RIGHT.H - R.TOP_LEFT.H;
  end VERTICALE;


				------------
	procedure			GLISSE_LISTE			( F :WINDOW; DH, DV :SHORT )
				------------
  is												--| DEFILER LE CONTENU DE F DE DH, DV PIXELS : L'IMAGE GLISSE,
    PORT		: GRAF_PORT	:= PORT_OF( F );							--| L'ORIGINE DU PORT SUIT, LA BANDE DECOUVERTE EST TRACEE ;
    PR			: RECT		:= PORT.all.all.O.PORT_RECT;					--| EN SORTIE, DECOUPE SUR TOUT LE PORT
    ZONE		: RECT		:= ZONE_ICONES( PR );
    DECALAGE		: POINT		:= ( H=> DH, V=> DV );
    MAJ			: RGN_HDL;
    BARRE_H		: CONTROL	:= CONTROL_LIST_OF( F );
    BARRE_V		: CONTROL	:= NEXT_OF( BARRE_H );
    CADRE_H		: RECT		:= BOX_OF( BARRE_H );
    CADRE_V		: RECT		:= BOX_OF( BARRE_V );
    LISTE		: FLIST		:= LIST_OF( F );
  begin
    if DH = 0 and DV = 0 then return; end if;
    MAJ := NEW_RGN;
    SET_PORT   ( PORT );
    CLIP_RECT  ( ZONE );
    SCROLL_RECT( ZONE, -DH, -DV, MAJ );									--| GLISSER L'IMAGE ; MAJ RECOIT LA BANDE DECOUVERTE
    SET_ORIGIN ( PR.TOP_LEFT + DECALAGE );								--| L'ORIGINE SUIT LE DEFILEMENT
    OFFSET_RGN ( MAJ, DECALAGE );									--| LA BANDE EN COORDONNEES NOUVELLES
    SET_CLIP   ( MAJ );
    DO_DRAW    ( LISTE );										--| LA LISTE DE F (C'ETAIT CUR_LIST)

    RECT_RGN   ( MAJ, ( (0,0), (0,0) ) );								--| LES BARRES N'ONT PAS BOUGE A L'ECRAN MAIS LEURS COORDONNEES
    SET_CLIP   ( MAJ );										--| LOCALES ONT CHANGE AVEC L'ORIGINE : LES RENUMEROTER SOUS UNE
    MOVE_CONTROL( BARRE_H, CADRE_H.TOP_LEFT + DECALAGE );							--| DECOUPE VIDE, SANS LES EFFACER NI LES REDESSINER
    MOVE_CONTROL( BARRE_V, CADRE_V.TOP_LEFT + DECALAGE );
    VALID_RECT ( CADRE_H );										--| ET ANNULER L'INVALIDATION QUE HIDE_CONTROL A FAITE
    VALID_RECT ( CADRE_V );										--| AUX ANCIENNES COORDONNEES
    CLIP_RECT  ( PORT.all.all.O.PORT_RECT );								--| DECOUPE SUR TOUT LE PORT POUR LE TRACE DES BARRES QUI SUIT
    DISPOSE_RGN( MAJ );

    declare											--| MEMORISER LA POSITION DE DEFILEMENT DANS L'ELEMENT
      PARENTE		: FLIST		:= LISTE.all.all.NEXT;					--| DE LA LISTE PARENTE
      IDX		: FELT_IDX	:= LISTE.all.all.E.ORIG_ELT_IDX;
    begin
      PARENTE.all.all.T( IDX ).INFO.SCROLL_POS := PORT.all.all.O.PORT_RECT.TOP_LEFT;
    end;

  end	GLISSE_LISTE;
	------------


				------------
	procedure			ACTION_BARRE			( BARRE :CONTROL; ZC :CONTROL_PART )
				------------
  is												--| ACTION DE TRACK_CONTROL SUR LES FLECHES ET LES PAGES :
    F			: WINDOW	:= WINDOW_OF( BARRE );						--| DEFILER D'UN PAS OU D'UNE PAGE, SANS DEPASSER LE CONTENU,
    PORT		: GRAF_PORT	:= PORT_OF( F );							--| ET FAIRE SUIVRE LE CURSEUR
    SAVE_PORT		: GRAF_PORT	:= GET_PORT;
    ZONE		: RECT		:= ZONE_ICONES( PORT.all.all.O.PORT_RECT );
    BX			: RECT		:= LIST_OF( F ).all.all.E.BOX;				--| ENGLOBANT DU CONTENU
    AVANT, APRES	: SHORT;										--| PIXELS DEFILABLES VERS LE HAUT (LA GAUCHE), LE BAS (LA DROITE)
    PAGE		: SHORT;										--| HAUTEUR (LARGEUR) DE LA ZONE VISIBLE
    D			: SHORT;
  begin
    if VERTICALE( BARRE ) then
      AVANT := ZONE.TOP_LEFT.V  - BX.TOP_LEFT.V;
      APRES := BX.BOT_RIGHT.V   - ZONE.BOT_RIGHT.V;
      PAGE  := ZONE.BOT_RIGHT.V - ZONE.TOP_LEFT.V;
    else												--| (LA BARRE HORIZONTALE PRENAIT LES VALEURS VERTICALES)
      AVANT := ZONE.TOP_LEFT.H  - BX.TOP_LEFT.H;
      APRES := BX.BOT_RIGHT.H   - ZONE.BOT_RIGHT.H;
      PAGE  := ZONE.BOT_RIGHT.H - ZONE.TOP_LEFT.H;
    end if;
    case ZC is
      when UP_ARROW	=> D := -PAS;
      when DOWN_ARROW	=> D :=  PAS;
      when PAGE_UP	=> D := -PAGE;
      when PAGE_DOWN	=> D :=  PAGE;
      when others	=> D :=  0;
    end case;
    if D < 0 then											--| BORNER AU CONTENU
      if AVANT <= 0 then D := 0; elsif -D > AVANT then D := -AVANT; end if;
    elsif D > 0 then
      if APRES <= 0 then D := 0; elsif D > APRES then D := APRES; end if;
    end if;
    if D /= 0 then
      if VERTICALE( BARRE ) then
        GLISSE_LISTE( F, 0, D );
      else
        GLISSE_LISTE( F, D, 0 );
      end if;
      SET_CTL_VALUE( BARRE, GET_CTL_VALUE( BARRE ) + D );							--| LE CURSEUR SUIT ; ACTIVATE_SCROLLERS RECALE EN FIN DE SUIVI
    end if;
    SET_PORT( SAVE_PORT );

  end	ACTION_BARRE;
	------------


				---------------------
	function			TEST_ET_ACTION_BARRES		( PT :POINT; F :WINDOW )	return BOOLEAN
				---------------------
  is												--| CLIC EN PT (COORDONNEES LOCALES DE F) : S'IL TOUCHE UNE
    PORT		: GRAF_PORT	:= PORT_OF( F );							--| BARRE, LA SUIVRE ET DEFILER ; VRAI SI LE CLIC EST TRAITE
    SAVE_PORT		: GRAF_PORT	:= GET_PORT;
    BARRE		: CONTROL;
    ZC			: CONTROL_PART;
  begin
    FIND_CONTROL( PT, F, BARRE, ZC );									--| FAIRE LA RECHERCHE D'UN CONTROLE TOUCHE
    if ZC = NOTHING then return FALSE; end if;								--| HORS DES BARRES
    if ZC = INACTIVE then return TRUE; end if;								--| BARRE INACTIVE : CLIC SANS EFFET

    declare
      AVANT		: SHORT		:= GET_CTL_VALUE( BARRE );					--| VALEUR AVANT LE SUIVI, POUR LE TIRAGE DU CURSEUR
      D			: SHORT;
    begin
      SET_PORT ( PORT );
      CLIP_RECT( PORT.all.all.O.PORT_RECT );								--| LES BARRES SONT HORS DE LA DECOUPE PAR DEFAUT
      if TRACK_CONTROL( BARRE, PT, ACTION_BARRE'ADDRESS ) = THUMB then					--| FLECHES ET PAGES : ACTION_BARRE, A CADENCE REGULIERE
        D := GET_CTL_VALUE( BARRE ) - AVANT;								--| CURSEUR TIRE : DEFILER DE L'ECART DE VALEUR (EN PIXELS) ;
        if VERTICALE( BARRE ) then									--| LA VALEUR EST DEJA FIXEE PAR TRACK_CONTROL (ELLE ETAIT
          GLISSE_LISTE( F, 0, D );									--| AJOUTEE UNE SECONDE FOIS)
        else
          GLISSE_LISTE( F, D, 0 );
        end if;
      end if;
      CLIP_RECT( ZONE_ICONES( PORT.all.all.O.PORT_RECT ) );							--| DECOUPE PAR DEFAUT : LA ZONE DES ICONES
      SET_PORT ( SAVE_PORT );
    end;
    ACTIVATE_SCROLLERS( F );										--| RECALER VALEURS ET BORNES DES BARRES SUR LE CONTENU
    return TRUE;

  end	TEST_ET_ACTION_BARRES;
	---------------------


end SCROLLERS;
