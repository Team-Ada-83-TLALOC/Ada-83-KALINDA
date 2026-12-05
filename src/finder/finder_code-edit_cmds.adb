--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
-----------------------------------------------------------------------------------------------------------------------------------------------------------------
separate( FINDER_CODE )
--======================================================================================================================

package body EDIT_CMDS is

--======================================================================================================================
   
  use DRAW, MENUS;
   
  SAVE_PORT	: GRAF_PORT;
  SAVE_FONT	: SHORT;
  SAVE_PAT	: PATTERN;
  LONG_TEXTE	: SHORT;
  LARGEUR_EDITION	: constant SHORT	:= 1024;								--| LARGEUR DU RECTANGLE DESTINATION D'UN NOM EN EDITION

--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE POSITIONNE_LE_MENU_EDITION
procedure POSITIONNE_LE_MENU_EDITION is
--  use SCRAP;
  ACTIVE_TE_HDL	: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;
begin
  if ACTIVE_TE_HDL = null then							--| SI PAS DE ACTIVE_TE_HDL
    goto DISABLECCE_PASTE;							--| ON NE PEUT PAS COUPER COPIER EFFACER
  end if;
  declare
    TAILLE	: constant NATURAL	:= NATURAL( TE_GET_SCRAP_LENGTH );					--| LOT 5H : LE PRESSE-PAPIERS EST LE TESCRAP (IL N'Y A
  begin												--| PAS DE SCRAP MANAGER : GET_SCRAP ETAIT EN COMMENTAIRE,
										--| ET TAILLE ETAIT LUE SANS VALEUR : COLLER ACTIF AU HASARD)
    if ( TAILLE > 0 ) then ENABLE_ITEM( M_EDITION, ELT_MENU_EDITION'POS(COLLER) );				--| S'IL Y A QUELQUE CHOSE DANS LE SCRAP, ON PEUT PASTE
    else DISABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS(COLLER) );					--| SINON, RIEN A PASTE
    end if;
  end;

  declare
    TER		: TE_REC	renames ACTIVE_TE_HDL.all.all.E;
    SELECTION_NON_NULLE	: BOOLEAN	:= ( TER.SEL_START /= TER.SEL_END );
    SELECTION_TOTALE	: BOOLEAN						--| TOUT LE TEXTE EST SELECTIONNE
		:= ( TER.SEL_START = 0 )								--| SI LE SEL_START EST AU DEBUT (POSITION 0, NON 1)
		   and ( TER.SEL_END = NATURAL(TER.TE_LENGTH) );				--| ET LE SEL_END A LA FIN !
  begin
    if SELECTION_NON_NULLE then							--| S'IL Y A UNE ZONE SELECTIONNEE
      ENABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS( COUPER ) );					--| ON PEUT COUPER
      ENABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS( COPIER ) );					--| OU COPIER
      ENABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS( EFFACER ) );					--| OU EFFACER
      if (SELECTION_TOTALE) then							--| SI TOUT EST DEJA SELECTIONNE
        DISABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS( TOUT_SELECTIONNER ) );
      else ENABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS( TOUT_SELECTIONNER ) );				--| SINON AUTORISER LA SELECTION TOTALE
      end if;
      return;								--| TERMINER
    else 
      goto DISABLECCE_ENABLE_SA;							--| UN POINT D'INSERTION
    end if;								--| S'IL N'Y A PAS DE ZONE
  end;

<<DISABLECCE_PASTE>>							--| PAS DE TEXTE
  DISABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS( COLLER ) );					--| PAS DE PASTE

<<DISABLECCE_ENABLE_SA>>							--| POINT D'INSERTION
  ENABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS( TOUT_SELECTIONNER ) );					--| TOUTSELECT OUI

<<DISABLECCE>>								--| POINT D'INSERTION OU PAS DE TEXTE ON NE PEUT PAS COPY, CUT, ERASE
  DISABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS( COUPER ) );
  DISABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS( COPIER ) );
  DISABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS( EFFACER ) ); 
end;
--|#################################################################################################
--|	PROCEDURE ACTIVER_EDITION_NOM_ELEMENT
procedure ACTIVER_EDITION_NOM_ELEMENT ( EL :FELT_REF ) is
  ACTIVE_TE_HDL	: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;
  TEXTSTART	: POINT;
  RNOM, RCADRE	: RECT;
  CUR_PORT	: GRAF_PORT	:= GET_PORT;
begin
  ELT_EN_EDITION      := EL;							--| GARDER TRACE DE L ELEMENT EN EDITION
  EDIT_CMDS.SAVE_FONT := CUR_PORT.all.all.O.TX_FONT;						--| SAUVER LA POLICE DU PORT PARENT DE L'EDITEUR (PORTOF OU WINDOWSPORT)
  EDIT_CMDS.SAVE_PAT  := CUR_PORT.all.all.O.BK_PAT;						--| SAUVER LE PATTERN D'EFFACEMENT DU PORT PARENT
  BACK_PAT ( PAT_WHITE );							--| METTRE LE BLANC POUR L'EDITEUR

  NAME_RECT ( EL, TEXTSTART, RNOM );							--| CALCULER LE RECTANGLE DU NOM
  LONG_TEXTE       := RNOM.BOT_RIGHT.H - RNOM.TOP_LEFT.H;						--| LONGUEUR DE LA CHAINE EN PIXELS
  RNOM.BOT_RIGHT.H := RNOM.BOT_RIGHT.H + 1;								--| UN PIXEL DE PLUS POUR LE TIRET D'INSERTION
  RCADRE           := RNOM;										--| VUE : LE NOM ; DESTINATION : LA MEME, ELARGIE A DROITE POUR
  RNOM.BOT_RIGHT.H := RNOM.TOP_LEFT.H + LARGEUR_EDITION;							--| QUE LE NOM NE SE COUPE JAMAIS EN LIGNES (LA LARGEUR DU NOM
  ACTIVE_TE_HDL    := TE_NEW ( RNOM, RCADRE );								--| COUPAIT LE TEXTE SAISI, QUI PASSAIT HORS DE LA VUE)
  declare
    MARGES	: RECT			:= RCADRE;						--| LE NOM ET LES MARGES DE 3 POINTS DE SA SELECTION (BOUNDARY) :
  begin												--| L'EDITEUR N'EFFACE QUE LE NOM, ET LES MARGES D'UN NOM
    INSET_RECT( MARGES, ( V => 0, H => -3 ) );								--| SELECTIONNE (NOUVEAU DOSSIER) RESTAIENT NOIRES DE PART ET
    ERASE_RECT( MARGES );										--| D'AUTRE DU TEXTE SAISI
  end;
  CUR_LIST.all.all.E.EDIT_NAME := ACTIVE_TE_HDL;						--| LE MENTIONNER COMME EN COURS
  GENRE_D_ACTIVE_TE_HDL        := EDITEUR_NOM_LISTE;						--| CONSERVER LE GENRE D'EDITION

  declare
    use TOOL_UTILS;
    FLE	: FLIST_ELT	renames EL.LST.all.all.T(EL.IDX);					--| ELEMENT DE LISTE CONCERNE
    L	: UBYTE	:= FLE.NAME.LEN;
    NOM	: STRING_HDL	:= NEW_STRING ( FLE.NAME.S(1..NATURAL(L)) );
  begin
    TEXT_EDIT.TE_SET_TEXT ( NOM, ACTIVE_TE_HDL );						--| METTRE LE NOM D ELEMENT EN TEXTE A EDITER
  end;

  TE_UPDATE ( RNOM, ACTIVE_TE_HDL );
  TE_ACTIVATE ( ACTIVE_TE_HDL );
  TE_SET_SELECT ( 0, ACTIVE_TE_HDL.all.all.E.TE_LENGTH, ACTIVE_TE_HDL );					--| SELECTIONNER TOUT LE NOM POUR REMPLACEMENT EVENTUEL
  POSITIONNE_LE_MENU_EDITION;							--| CONFIGURER LE MENU EDITION POUR AUTORISER LES OPERATIONS

  CUR_PORT.all.all.O.BK_PAT  := EDIT_CMDS.SAVE_PAT;						--| REMETTRE LE PATTERN DE FOND DU PORT PARENT DE L'EDITEUR
  CUR_PORT.all.all.O.TX_FONT := EDIT_CMDS.SAVE_FONT;						--| REMETTRE LA POLICE DU PORT PARENT DE L'EDITEUR
end ACTIVER_EDITION_NOM_ELEMENT;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE PREPARE_SUIVI_NAME_EDIT		
procedure PREPARE_SUIVI_NAME_EDIT is
  ACTIVE_TE_HDL	: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;
  EDIT_PORT	: GRAF_PORT	renames ACTIVE_TE_HDL.all.all.E.IN_PORT;				--| ACCEDER AU PORT DU TEXTE EN EDITION
begin
  EDIT_CMDS.SAVE_PORT := GET_PORT;							--| SAUVER LE PORT COURANT
  SET_PORT ( EDIT_PORT );							--| SE REPLACER DANS LE PORT DU TEXTE EDITE (ON A PU EN SORTIR)
  EDIT_CMDS.SAVE_FONT := EDIT_PORT.all.all.O.TX_FONT;						--| SAUVER LA POLICE
  EDIT_CMDS.SAVE_PAT  := EDIT_PORT.all.all.O.BK_PAT;						--| SAUVER LE MOTIF DE FOND (EFFACEMENT) DU PORT TEXTE
  EDIT_PORT.all.all.O.BK_PAT := PAT_WHITE;						--| ET LE METTRE LE BLANC
end PREPARE_SUIVI_NAME_EDIT;
--|-------------------------------------------------------------------------------------------
--|	PROCEDURE TERMINE_SUIVI_NAME_EDIT		
procedure TERMINE_SUIVI_NAME_EDIT is
  ACTIVE_TE_HDL	: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;
  NEW_LONG_TEXTE	: SHORT;
  DIFF_LARG	: SHORT;
  EDIT_PORT	: GRAF_PORT	:= GET_PORT;
  RNOM	: RECT	:= ACTIVE_TE_HDL.all.all.E.VIEW_RECT;							--| LE NOM VISIBLE : C'EST LUI QU'ON RECENTRE (LA DESTINATION,
												--| ELARGIE, FERAIT DERIVER LE NOM VERS LA DROITE)
begin
  declare
    TXT	: STRS.OBJET	renames TE_GET_TEXT ( ACTIVE_TE_HDL ).all.all;					--| LA LONGUEUR LOGIQUE DU TEXTE (LA TAILLE DU BLOC COMPTAIT
  begin												--| LES CARACTERES AU DELA, D'OU UNE LARGEUR FAUSSE)
    NEW_LONG_TEXTE := STRING_WIDTH ( STRING( TXT.T( 1 .. TXT.E ) ) );
  end;
  DIFF_LARG      := NEW_LONG_TEXTE - LONG_TEXTE;
  if ( DIFF_LARG /= 0 ) then 
    LONG_TEXTE := NEW_LONG_TEXTE;
    if ( DIFF_LARG < 0 ) then							--| ON RACCOURCIT (ERASE POUR RECONSTITUER LES EXTREMITES SUR LE BUREAU GRIS NOTAMMENT)
      BACK_PAT   ( SAVE_PAT );							--| RESTITUER TEMPORAIREMENT LE PATTERN D'EFFACEMENT
      ERASE_RECT ( ACTIVE_TE_HDL.all.all.E.VIEW_RECT );						--| ERASE LE RECTANGLE SI L'ON DIMINUE LA LONGUEUR DE LA CHAINE
      BACK_PAT   ( PAT_WHITE );							--| REMETTRE LE PATTERN D'EFFACEMENT A BLANC
    end if;
    
    declare
      DEMILARG	: SHORT	:= NEW_LONG_TEXTE / 2;
      MILIEU	: SHORT	:= (RNOM.BOT_RIGHT.H + RNOM.TOP_LEFT.H) / 2;
    begin
      RNOM.TOP_LEFT.H := MILIEU - DEMILARG; RNOM.BOT_RIGHT.H := RNOM.TOP_LEFT.H + NEW_LONG_TEXTE;
    end;
    
    declare
      RCADRE	: RECT	:= RNOM;
    begin
      FILL_RECT ( RCADRE, PAT_WHITE );							--| EFFACER LE NOM
      RNOM.BOT_RIGHT.H := RNOM.BOT_RIGHT.H + 1;								--| UN PEU D'ESPACE POUR LE TIRET D'INSERTION
      RCADRE := RNOM;										--| VUE : LE NOM RECENTRE
      RNOM.BOT_RIGHT.H := RNOM.TOP_LEFT.H + LARGEUR_EDITION;						--| DESTINATION : ELARGIE, SANS COUPURE EN LIGNES
      ACTIVE_TE_HDL.all.all.E.DEST_RECT := RNOM;
      ACTIVE_TE_HDL.all.all.E.VIEW_RECT := RCADRE;							--| CHANGER LES RECTANGLES DESTINATION ET VUE
      TE_CAL_TEXT ( ACTIVE_TE_HDL );							--| RECALCULER LE POSITIONNEMENT DU TEXTE SUIVANT LES NOUVEAUX RECTANGLES
      TE_UPDATE ( RNOM, ACTIVE_TE_HDL );						--| FAIRE LE RETRACE DU TEXTE
    end;
  end if;
  EDIT_PORT.all.all.O.BK_PAT  := EDIT_CMDS.SAVE_PAT;						--| RESTAURER LE PATTERN D'EFFACEMENT DU PORT PARENT DE L'ACTIVE_TE_HDL
  EDIT_PORT.all.all.O.TX_FONT := EDIT_CMDS.SAVE_FONT;						--| RESTAURER LA POLICE
  SET_PORT ( EDIT_CMDS.SAVE_PORT );							--| RESTAURER LE PORT DANS LEQUEL ON ETAIT EN DEBUT DE SUIVI
end;
--|#################################################################################################
--|	FIN_EDITION_NOM			
procedure FIN_EDITION_NOM is
  ACTIVE_TE_HDL	: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;
  SAVE_PORT	: GRAF_PORT	:= GET_PORT;
begin
  SET_PORT  ( ACTIVE_TE_HDL.all.all.E.IN_PORT );						--| SE REPLACER DANS LE PORT DU TEXTE EDITE (ON A PU EN SORTIR)
--  TEXT_FONT ( EDIT_CMDS.SAVE_FONT );							--| RESTAURER LA POLICE DU PORT DE TEREC
--  BACK_PAT  ( EDIT_CMDS.SAVE_PAT );							--| ET SON PATTERN D'EFFACEMENT
  POSITIONNE_LE_MENU_EDITION;
  ELT_EN_EDITION.LST.all.all.E.EDIT_NAME := null;								--| LA LISTE DE L'ELEMENT EDITE N'A PLUS DE CHAMP EN EDITION
  if not ARROW_ON then SET_CURSOR( ARROW.all.all.O ); ARROW_ON := TRUE; end if;					--| REMETTRE LA FLECHE SI L'ON EST EN CURSEUR D'INSERTION
  declare
    use WINDOWS, FILES, TOOL_UTILS;
    FLE		: FLIST_ELT	renames ELT_EN_EDITION.LST.all.all.T ( ELT_EN_EDITION.IDX );
    FI		: FINFO		renames FLE.INFO;
    ANCIEN_NOM	: FILNAM		:= FLE.NAME;							--| CONSERVER L'ANCIEN NOM POUR LE RENOMMAGE
    NOM_PRIS	: BOOLEAN			:= FALSE;							--| REFUS POUR UN NOM DEJA PRIS : UNE ALERTE LE DIT
    NEW_NAME_HDL	: STRING_HDL	:= TE_GET_TEXT ( ACTIVE_TE_HDL );
    NEW_NAME_OBJ	: STRS.OBJET	renames NEW_NAME_HDL.all.all;
    NEW_NAME	: STRING( 1 .. NEW_NAME_OBJ.E )	:= STRING ( NEW_NAME_OBJ.T( 1 .. NEW_NAME_OBJ.E ) );	--| LONGUEUR LOGIQUE (L'ENTETE), PAS LA TAILLE DU BLOC
    ACCEPTE	: BOOLEAN		:= NEW_NAME'LENGTH in 1 .. 31;					--| LONGUEUR D'UN FILNAM
  begin
    for I in NEW_NAME'RANGE loop
      if NEW_NAME( I ) = ':' then ACCEPTE := FALSE; end if;							--| ':' SEPARE LES PARTIES D'UN CHEMIN
    end loop;
    if ACCEPTE and FI.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID then						--| LA CORBEILLE DU BUREAU N'EST PAS UN ELEMENT DU DISQUE
      declare
        NOM	: constant STRING	:= ANCIEN_NOM.S( 1 .. NATURAL( ANCIEN_NOM.LEN ) );
      begin
        if EST_VOLUME( ELT_EN_EDITION ) then
          FILES.RENAME( ":", NEW_NAME, ROOT_FOLDER( VOLUMES_DU_BUREAU( ELT_EN_EDITION.IDX ) ) );			--| UN VOLUME : ":" DANS SA RACINE
        else
          declare
            D			: constant FOLDER	:= DOSSIER_DE( ELT_EN_EDITION );
            RESSOURCES		: BOOLEAN		:= FALSE;					--| UN FICHIER QUI A UNE PARTIE RESSOURCES "#NOM" : ELLE
          begin												--| PREND LE NOUVEAU NOM AVEC LUI (LOT 4C) ; "#" ET LE
            if FI.ELTYP = FILE_ELT then								--| NOUVEAU NOM DOIVENT TENIR DANS UN FILNAM
              begin
                RESSOURCES := GET_CAT_INFO( ":#" & NOM, D ).ELTTYPE = FILE_ELT;
              exception
                when IO_EXCEPTIONS.NAME_ERROR => null;
              end;
            end if;
            if RESSOURCES and NEW_NAME'LENGTH > 30 then
              raise IO_EXCEPTIONS.NAME_ERROR;
            end if;
            FILES.RENAME( ':' & NOM, NEW_NAME, D );							--| UN ELEMENT PAR ":NOM" DANS SON DOSSIER
            if RESSOURCES then
              FILES.RENAME( ":#" & NOM, '#' & NEW_NAME, D );
            end if;
          end;
        end if;
      exception
        when IO_EXCEPTIONS.USE_ERROR =>									--| NOM DEJA PRIS (dupFNErr) :
          ACCEPTE  := FALSE;										--| L'ANCIEN NOM EST CONSERVE
          NOM_PRIS := TRUE;
        when IO_EXCEPTIONS.NAME_ERROR =>								--| NOM INCORRECT
          ACCEPTE := FALSE;
      end;
    end if;
    if ACCEPTE then
      declare
        DEBUT	: POINT;
        R	: RECT;
      begin
        NAME_RECT  ( ELT_EN_EDITION, DEBUT, R );								--| EFFACER LA ZONE DE L'ANCIEN NOM (ET DE SA SELECTION),
        INSET_RECT ( R, (V => 0, H => -3) );								--| ELARGIE COMME DANS DO_DRAW : LE NOUVEAU PEUT ETRE PLUS COURT
        ERASE_RECT ( R );
      end;
      FLE.NAME := TYPES.COPY( NEW_NAME );								--| REPORTER LE NOM EDITE
    end if;
    ERASE_RECT ( ACTIVE_TE_HDL.all.all.E.VIEW_RECT );							--| ERASE LE RECTANGLE D'EDITION
    DO_DRAW    ( ELT_EN_EDITION );									--| ET RETRACER L'ELEMENT (NOUVEAU OU ANCIEN NOM)
    TE_DISPOSE ( ACTIVE_TE_HDL );									--| SE DEBARASSER DE L'EDITEUR ET DE SON TEXTE
    if GET_PORT /= GET_W_MGR_PORT then									--| SI L'ON EST DANS UN PORT FENETRE (QUI A DES BARRES DE DEFILEMENT)
      CALC_BOX ( ELT_EN_EDITION.LST );									--| RECALCULER L'ENGLOBANT DE LA LISTE DE L'ELEMENT
      declare
        ORIG	: constant FELT_REF	:= ( ELT_EN_EDITION.LST.all.all.NEXT, ELT_EN_EDITION.LST.all.all.E.ORIG_ELT_IDX ); --| ELEMENT ORIGINE DE CETTE LISTE (CUR_LIST A PU CHANGER : CLIC SUR LE BUREAU)
      begin
        ACTIVATE_SCROLLERS ( ORIG.LST.all.all.T( ORIG.IDX ).INFO.WIN );					--| BARRES DE LA FENETRE QUI MONTRE LA LISTE
      end;
    end if;
    SET_PORT ( SAVE_PORT );										--| RESTAURER LE PORT DANS LEQUEL ON ETAIT
    if ACCEPTE and FI.FLAGS ( OPENED ) and FI.ELTYP = FOLDER_ELT then						--| SI L'ELEMENT RENOMME EST UN REPERTOIRE OUVERT
      SET_W_TITLE ( FI.WIN, NEW_NAME );									--| IL FAUT CHANGER LE NOM DE SA FENETRE
    end if;
    if NOM_PRIS then										--| COMME LE FINDER : "CE NOM EST DEJA PRIS..."
      DIALOGS.PARAM_TEXT( "Ce nom est d" & E_AIGU & "j" & A_GRAVE & " pris. Veuillez en choisir un autre." );
      declare
        INUTILE	: DIALOGS.ITEM_ID		:= DIALOGS.STOP_ALERT( -1 );
      begin
        null;
      end;
    end if;
  end;
--  WITH PB DO BEGIN
--    PBASYNC:= FALSE; PBCOMPLETION:= NIL;
--    PBINDEX:= -1;					--| RECHERCHE PAR LE VOLID SEULEMENT POUR LES VOLUMES
--    PBVOLID:= SECTIONENCOURS^^.VOLREF; PBDIRID:= CUR_LIST^^.DIRID; PBNAMEPTR:= @OLDNAMEPOSTFIXE;--| ACCES PAR L'ANCIEN NOM
--    IOMISC:= ADR(@ALE^.FDNAME);				--| NOUVEAU NOM A DONNER
--    IF (PBVOLID <> -1) THEN BEGIN				--| SI L'ON ESSAYE DE RENOMMER AUTRE CHOSE QUE LA CORBEILLE
--      ERR:= _PB_RENAME(@PB);				--| FAIRE LE RENOMMAGE DISQUE
--    END;
end FIN_EDITION_NOM;
--|#################################################################################################
--|	PROCEDURE TRAITE_CMD_CUT
procedure TRAITE_CMD_ANNULER is
begin
  null;
end;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE MAJ_CLIP
procedure MAJ_CLIP is
  use WINDOWS, TOOL_UTILS;
  TAILLE	: constant NATURAL	:= NATURAL( TE_GET_SCRAP_LENGTH );						--| LOT 5H : LE TESCRAP TIENT LIEU DE PRESSE-PAPIERS (TAILLE
begin												--| ETAIT LUE SANS VALEUR : LA FENETRE PRESSE-PAPIERS
  if TAILLE > 0 then										--| RECEVAIT UNE LONGUEUR DE TEXTE QUELCONQUE)
    ENABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS ( COLLER ) );		--| S'IL Y A QUELQUE CHOSE DANS LE TESCRAP
  end if;
  if FEN_CLIP /= NO_WINDOW then				--| SI LE CLIPBOARD EST OUVERT
    declare
      SAVE_PORT	: GRAF_PORT	:= GET_PORT;
      FCPORT	: GRAF_PORT	:= PORT_OF ( FEN_CLIP );
      EDITEUR	: TE_HDL	:= EDIT_OF ( FEN_CLIP );		--| POINTER SON HTEREC
    begin
      SET_PORT ( FCPORT ); 
      if EDITEUR = null then				--| S'IL N'Y A PAS DE TEREC POUR LE CLIPBOARD
        declare
          RECT_VIS	: RECT	:= FCPORT.all.all.O.PORT_RECT;
          RECT_DST	: RECT;
        begin
          RECT_VIS.BOT_RIGHT := RECT_VIS.BOT_RIGHT - (SCROLLER_WIDTH,SCROLLER_WIDTH);	--| RETIRER LES BARRES DE DEFILEMENT
          RECT_DST := RECT_VIS;
          INSET_RECT ( RECT_DST, (4, 4) );			--| RECTANGLE DE DESTINATION EN DEDANS
          EDITEUR := TE_NEW ( RECT_DST,  RECT_VIS );			--| CREER UN TEREC
          SET_EDIT_OF ( FEN_CLIP, EDITEUR );			--| LE MENTIONNER DANS L'INFORMATION DE FENETRE
        end;
      end if;
      declare											--| LOT 5H : LE TEXTE DU TESCRAP, COPIE DANS LA POIGNEE
        SCRAP	: constant STRING_HDL	:= STRS.TO_HDL( TE_SCRAP_HDL );				--| DE L'EDITEUR (COMME L'AURAIT FAIT GET_SCRAP), PUIS
        TEXTE	: constant STRING	:= STRING( SCRAP.all.all.T( 1 .. TAILLE ) );				--| TE_SET_TEXT (LONGUEUR, SELECTION, LIGNES). TE_INSERT
        H_TEXTE	: constant STRING_HDL	:= EDITEUR.all.all.E.H_TEXT;					--| SUR UN EDITEUR NEUF ECHOUE DANS LE RECALCUL DES
      begin											--| LIGNES (A VOIR A LA REVUE DE TEXT_EDIT)
        if STRS.GET_HANDLE_SIZE( H_TEXTE ) < TAILLE then
          STRS.SET_HANDLE_SIZE( H_TEXTE, TAILLE );
        end if;
        H_TEXTE.all.all.T( 1 .. TAILLE ) := STRS.TABLE_ELEMENTS( TEXTE );
        H_TEXTE.all.all.E := TAILLE;
        TE_SET_TEXT( H_TEXTE, EDITEUR );
      end;
      INVAL_RECT ( EDITEUR.all.all.E.VIEW_RECT );			--| METTRE LE RECTANGLE EN MISE A JOUR DANS LE PORT DU CLIPBOARD
      SET_PORT ( SAVE_PORT );				--| RESTAURER LE PORT
    end;
  end if;
end;
--|#################################################################################################
--|	PROCEDURE TRAITE_CMD_COUPER
procedure TRAITE_CMD_COUPER is
  ACTIVE_TE_HDL	: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;
begin
  if ACTIVE_TE_HDL = null then return; end if;
  if (GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE) then PREPARE_SUIVI_NAME_EDIT; end if;
  TE_CUT ( ACTIVE_TE_HDL );				--| FAIRE LA COUPURE
  if (GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE) then TERMINE_SUIVI_NAME_EDIT; end if;	--| RETRACE LE TEXTE MODIFIE ET SON CADRE SOUS L'ICONE
  TE_TO_SCRAP;					--| TRANSFERER LE TESCRAP AU DESKSCRAP
  MAJ_CLIP;
end;
--|#################################################################################################
--|	PROCEDURE TRAITE_CMD_COPIER
procedure TRAITE_CMD_COPIER is
  ACTIVE_TE_HDL	: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;
begin
  if (ACTIVE_TE_HDL = null) then return; end if;			--| NE RIEN FAIRE S'IL N'Y A PAS DE TEXTE EN COURS D'EDITION
  TE_COPY ( ACTIVE_TE_HDL );				--| FAIRE LA COPIE
  TE_TO_SCRAP;					--| TRANSFERER LE TESCRAP AU DESKSCRAP
  MAJ_CLIP;
end;
--|#################################################################################################
--|	PROCEDURE TRAITE_CMD_COLLER
procedure TRAITE_CMD_COLLER is
  ACTIVE_TE_HDL	: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;
begin
  if (ACTIVE_TE_HDL = null) then return; end if;
  if (GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE) then PREPARE_SUIVI_NAME_EDIT; end if;
  TE_PASTE ( ACTIVE_TE_HDL );				--| FAIRE LA COUPURE
  if (GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE) then TERMINE_SUIVI_NAME_EDIT; end if;	--| RETRACE LE TEXTE MODIFIE ET SON CADRE SOS L'ICONE
end;
--|#################################################################################################
--|	PROCEDURE TRAITE_CMD_EFFACER
procedure TRAITE_CMD_EFFACER is
  ACTIVE_TE_HDL	: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;
begin null;
  if (ACTIVE_TE_HDL = null) then return; end if;
  if (GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE) then PREPARE_SUIVI_NAME_EDIT; end if;
  TE_DELETE ( ACTIVE_TE_HDL );				--| DETRUIRE LE TEXTE
  if (GENRE_D_ACTIVE_TE_HDL = EDITEUR_NOM_LISTE) then TERMINE_SUIVI_NAME_EDIT; end if;	--| RETRACE LE TEXTE MODIFIE ET SON CADRE SOS L'ICONE
end;
--|#################################################################################################
--|	PROCEDURE TRAITE_CMD_TOUT_SELECTIONNER
procedure TRAITE_CMD_TOUT_SELECTIONNER is
  ACTIVE_TE_HDL	: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;
begin
  if ACTIVE_TE_HDL /= null then				--| IL Y A UN TEXTE EN EDITION
    declare
      TAILLE_TEXTE	: NATURAL	:= ACTIVE_TE_HDL.all.all.E.TE_LENGTH;
    begin
      TE_SET_SELECT( 0, TAILLE_TEXTE, ACTIVE_TE_HDL );							--| SELECTIONNER TOUT LE TEXTE (DEPUIS LA POSITION 0)
      POSITIONNE_LE_MENU_EDITION;				--| AUTORISER LES ITEMS DU MENU D'EDITION EN CONSEQUENCE
    end;
  else
    declare LC : FLIST:= CUR_LIST; 
    begin SELECT_ALL ( LC ); end;
    ENABLE_ITEM ( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );		--| SELECTIONNER TOUS LES ELEMENTS DE LA LISTE COURANTE, ET AUTORISER L'OUVERTURE
    ENABLE_ITEM ( M_FICHIER, ELT_MENU_FICHIER'POS( INFO ) );						--| ET D'EN LIRE LES INFORMATIONS
  end if;
end TRAITE_CMD_TOUT_SELECTIONNER;
--|#################################################################################################
--|	PROCEDURE SUIVI_ELEMENT_NAME_EDIT
procedure SUIVI_ELEMENT_NAME_EDIT ( CAR :CHAR ) is
  ACTIVE_TE_HDL	: TE_HDL	renames FINDER_GLOBS.ACTIVE_TE_HDL;
begin
  if CAR = ASCII.CR then
    FIN_EDITION_NOM; 
    return;
  end if;
  if CAR < ' ' and CAR /= ASCII.BS and not ( CAR in ASCII.FS .. ASCII.US ) then					--| UN NOM NE PREND NI TABULATION NI ECHAPPEMENT NI AUTRE
    return;											--| CARACTERE DE COMMANDE : SEULS L'EFFACEMENT ET LES FLECHES
  end if;												--| SONT TRAITES (SUPPR, 127, N'EST PAS DANS CETTE PLAGE)
  PREPARE_SUIVI_NAME_EDIT;
  TE_KEY ( CAR, ACTIVE_TE_HDL );
  TERMINE_SUIVI_NAME_EDIT;
end;


--______________________________________________________________________________________________________________________

	procedure			TRAITE_CMD_MONTRE_PRESSE_PAPIER			is

  use FONTS, WINDOWS;
begin



  if FEN_CLIP = NO_WINDOW then				--| SI LE CLIP N'EST PAS OUVERT
    DISABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS ( MONTRE_PRESSE_PAPIER ) );		--| LE CLIP N'EST PLUS A OUVRIR
    DISABLE_ITEM ( M_FICHIER, ELT_MENU_FICHIER'POS ( OUVRIR ) );		--| RIEN A OUVRIR, ON A DEJA UNE FENETRE
    ENABLE_ITEM ( M_FICHIER, ELT_MENU_FICHIER'POS ( FERMER ) );		--| ON POURRA FERMER QUELQUE CHOSE
    DISABLE_ITEM ( M_FICHIER, ELT_MENU_FICHIER'POS ( NOUVEAU_DOSSIER ) );		--| ON NE PEUT CREER DE DOSSIER
    DISABLE_ITEM ( M_EDITION, ELT_MENU_EDITION'POS ( TOUT_SELECTIONNER ) );		--| PAS DE TOUT_SELECTIONNER AVEC LE PRESSE PAPIER
    declare
      RECTFEN_CLIP	: RECT	:= GET_W_MGR_PORT.all.all.O.PORT_RECT;
    begin
      RECTFEN_CLIP.BOT_RIGHT := RECTFEN_CLIP.BOT_RIGHT - (V=> 20, H=> 200);
      RECTFEN_CLIP.TOP_LEFT := (V=> RECTFEN_CLIP.BOT_RIGHT.V-150 , H=> RECTFEN_CLIP.TOP_LEFT.H+80);
      FEN_CLIP := NEW_WINDOW ( RECTFEN_CLIP, "Presse-papiers", PROC_ID=> DOCUMENT );				--| LOT 5H : SON TITRE (C'ETAIT CELUI DE LA CORBEILLE)
    end;
            
    declare
      RECTDECOUPE	: RECT	:= PORT_OF ( FEN_CLIP ).all.all.O.PORT_RECT;
    begin
      RECTDECOUPE.BOT_RIGHT:= RECTDECOUPE.BOT_RIGHT - (SCROLLER_WIDTH,SCROLLER_WIDTH);
      CLIP_RECT( RECTDECOUPE );
    end;
    TEXT_FONT ( STANDARD_FONT'POS( GENEVA ) );								--| AFFICHAGE DU TEXTE EN GENEVA DANS LE CLIPBOARD
    TEXT_SIZE ( 9 );										--| AFFICHAGE DU TEXTE EN GENEVA DANS LE CLIPBOARD
        
    LISTS.NEW_WIN_INFO ( CLIP_WIN, FEN_CLIP );								--| ALLOUER ET ATTACHER UNE INFORMATION DE FENETRE PRESSE-PAPIER A LA FENETRE
    declare LC	: FLIST	:= CUR_LIST;
    begin
      DESELECT_ALL ( LC );
      CUR_LIST := null;
    end;
    MAJ_CLIP;
  end if;

end	TRAITE_CMD_MONTRE_PRESSE_PAPIER;
--|#################################################################################################
   
--======================================================================================================================
end EDIT_CMDS;
