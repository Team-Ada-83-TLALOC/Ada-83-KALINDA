--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
-----------------------------------------------------------------------------------------------------------------------------------------------------------------
SEPARATE (FINDER_CODE)
--|-------------------------------------------------------------------------------------------------
--|	PACKAGE MOVES
PACKAGE BODY MOVES IS
--|-------------------------------------------------------------------------------------------------
   
procedure			EJECT_THROW_VOLUME	( VOL :FILES.VOLUME; EJECT, UNMOUNT :BOOLEAN )			--| EJECTER (EJECT) OU JETER (EJECT ET UNMOUNT) UN VOLUME :
is												--| 1. FERMER SES FENETRES (ELLES ENREGISTRENT LEUR POSITION) ;
  V		: FILES.VOLUME	:= VOL;								--| 2. FERMER SON FICHIER Desktop ; 3. FILES.EJECT (LE PILOTE
												--| LIBERE LE LECTEUR), PUIS FILES.UNMOUNT ; 4. SON ICONE :
  SAVE_PORT	: GRAF_PORT	:= GET_PORT;							--| GRISEE (EJECTE, ON PEUT LE REINSERER) OU RETIREE (JETE)
begin
  if not EJECTION_PERMISE( VOL ) then									--| LOT 5F : UNE APPLICATION QUI TOURNE EST SUR LE VOLUME
    return;
  end if;
  FERMETURES:											--| LOT 5E : LES FENETRES DU VOLUME SONT CHERCHEES DANS
    loop												--| LES LISTES DU BUREAU (UNE FENETRE DE PROGRAMME N'A PAS
      declare											--| D'INFORMATION BUREAU : EJECTER DEPUIS STANDARD FILE)
        F		: WINDOW		:= FENETRE_DU_VOLUME( VOL );
      begin
        exit FERMETURES when F = NO_WINDOW;
        EXEC_FERMETURE( F, TRUE );									--| UNE FENETRE PAR TOUR : FERMER CHANGE LES LISTES
      end;
    end loop FERMETURES;

  if FILES.IS_OPEN( DESKTOPS( VOL ) ) then
    ICONS.OUBLIE_VOLUME( VOL );									--| SES ICONES DE Desktop (LOT 4C)
    RESOURCES.CLOSE_RES_FILE( DESKTOPS( VOL ) );
  end if;
  if EJECT then
    FILES.EJECT( VOL );
  end if;
  if UNMOUNT then
    FILES.UNMOUNT( V );
  end if;

  SET_PORT( GET_W_MGR_PORT );
  for N in DESKTOP_LIST.all.all.T'RANGE loop								--| L'ELEMENT DU VOLUME, PAR SA REFERENCE
    if VOLUMES_DU_BUREAU( N ) = VOL and then not DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE ) then
      declare
        RGN	: RGN_HDL	:= BOUNDARY( (DESKTOP_LIST, N) );
      begin
        OFFSET_RGN( RGN, DESKTOP_LIST.all.all.T( N ).INFO.ICON_LOCUS );
        INVAL_RGN( RGN );
        DISPOSE_RGN( RGN );
      end;
      if UNMOUNT then
        DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( SELECTED )  := FALSE;						--| L'ELEMENT RESTE, INVISIBLE (LES INDICES NE BOUGENT PAS)
        DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE ) := TRUE;
        VOLUMES_DU_BUREAU( N ) := NO_VOLUME;								--| LE NUMERO POURRA SERVIR A UN AUTRE DISQUE
      else
        DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( IS_OFF_LINE ) := TRUE;
      end if;
												--| TOUS LES ELEMENTS DU VOLUME : LE SIEN ET CEUX POSES SUR LE
												--| BUREAU (GRISES A L'EJECTION, RETIRES AU DEMONTAGE)
    end if;
  end loop;
  SET_PORT( SAVE_PORT );
end	EJECT_THROW_VOLUME;
   
procedure			DEPLACE_ELEMENTS	( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT;			--| HITPOINT : CLIC DANS LE PORT DE DEPART ; OFFSETPT : RELACHE
						  A_L_ORIGINE :BOOLEAN := FALSE )			--| LOT 5H : A_L_ORIGINE, REMETTRE EN PLACE (PUT AWAY)
is												--| DANS LE PORT D'ARRIVEE (LE PORT COURANT)
  LS		: FLIST			:= CUR_LIST;						--| LISTE DE DEPART : CELLE QUE DRAG A PARCOURUE
  LD		: FLIST			:= null;							--| LISTE D'ARRIVEE : BUREAU OU FENETRE DOSSIER
  D		: constant POINT		:= OFFSETPT - HITPOINT;					--| DECALAGE DE DEPOT
  CIBLE		: constant FELT_REF		:= CIBLE_DEPOT;						--| DOSSIER, VOLUME OU CORBEILLE SOUS LE POINT DE DEPOT
  SAVE_PORT	: GRAF_PORT		:= GET_PORT;
  DEPLACES	: BOOLEAN			:= FALSE;							--| QUELQUE CHOSE EST PARTI (POUR LE MENU VIDER LA CORBEILLE)
  DEMANDE		: BOOLEAN			:= FALSE;							--| "REMPLACER ?" N'EST POSE QU'UNE FOIS PAR DEPOT
  REMPLACER	: BOOLEAN			:= FALSE;							--| SA REPONSE
  ANNULE		: BOOLEAN			:= FALSE;							--| ANNULER : LE DEPOT S'ARRETE

  function PORT_DE ( L :FLIST ) return GRAF_PORT is							--| LE BUREAU EST TRACE DANS LE PORT DU GESTIONNAIRE
  begin
    if L = DESKTOP_LIST then return GET_W_MGR_PORT; end if;
    return L.all.all.E.DRAW_PORT;
  end PORT_DE;

  function FENETRE_DE ( L :FLIST ) return WINDOW is							--| LA FENETRE D'UNE LISTE : CELLE DE SON ELEMENT ORIGINE
  begin
    return L.all.all.NEXT.all.all.T( L.all.all.E.ORIG_ELT_IDX ).INFO.WIN;
  end FENETRE_DE;

  procedure INVALIDE ( EL :FELT_REF ) is								--| LA PLACE DE L'ELEMENT SERA RETRACEE A LA MISE A JOUR
    RGN		: RGN_HDL;
  begin
    SET_PORT( PORT_DE( EL.LST ) );
    RGN := BOUNDARY( EL );
    OFFSET_RGN( RGN, EL.LST.all.all.T( EL.IDX ).INFO.ICON_LOCUS );
    INVAL_RGN( RGN );
    DISPOSE_RGN( RGN );
  end INVALIDE;

  procedure RECADRE ( L :FLIST ) is									--| L'ENGLOBANT ET LES BARRES DE LA FENETRE D'UNE LISTE
  begin
    if L /= null and then L /= DESKTOP_LIST then
      CALC_BOX( L );
      ACTIVATE_SCROLLERS( FENETRE_DE( L ) );
    end if;
  end RECADRE;

  procedure ENREGISTRE_LIEU ( EL :FELT_REF ) is								--| REPORTER LE NOUVEAU LIEU DANS LE CATALOGUE (FDLOCATION) :
    FOLD		: constant FOLDER		:= DOSSIER_DE( EL );					--| ":" DANS SA RACINE POUR UN VOLUME, ":NOM" DANS SON DOSSIER
    LIEU		: constant POINT		:= EL.LST.all.all.T( EL.IDX ).INFO.ICON_LOCUS;			--| SINON (LA RACINE POUR UN ELEMENT POSE SUR LE BUREAU)
    NOM		: constant STRING		:= EL.LST.all.all.T( EL.IDX ).NAME.S( 1 .. NATURAL( EL.LST.all.all.T( EL.IDX ).NAME.LEN ) );
    FI		: FINFO;
  begin
    if EL.LST.all.all.T( EL.IDX ).INFO.ICON_ID = TOOL_UTILS.TRASH_ICON_ID then				--| LA CORBEILLE DU BUREAU N'EST PAS UN ELEMENT DU DISQUE
      return;
    end if;
    if EST_VOLUME( EL ) then
      GET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( EL.IDX ) ), FI );
      FI.ICON_LOCUS := LIEU;
      SET_F_INFO( ":", ROOT_FOLDER( VOLUMES_DU_BUREAU( EL.IDX ) ), FI );
    else
      GET_F_INFO( ':' & NOM, FOLD, FI );
      FI.ICON_LOCUS := LIEU;
      SET_F_INFO( ':' & NOM, FOLD, FI );
    end if;
  exception
    when IO_EXCEPTIONS.NAME_ERROR => null;								--| ELEMENT DISPARU DU DISQUE : LE LIEU RESTE EN MEMOIRE
  end ENREGISTRE_LIEU;

  procedure DETRUIT ( NOM :STRING; DANS :FOLDER ) is							--| DETRUIRE UN ELEMENT ET, POUR UN DOSSIER, TOUT SON CONTENU ;
    CI		: constant CATINFO		:= GET_CAT_INFO( ":" & NOM, DANS );				--| POUR UN FICHIER, AUSSI SA PARTIE RESSOURCES "#NOM"
    F		: FOLDER			:= DANS;
  begin
    if CI.ELTTYPE = FOLDER_ELT then
      declare
        CONTENU	: constant FOLDER		:= ACCESS_FOLDER( ":" & NOM, DANS );
      begin
        loop
          declare
            C	: CATINFO;
          begin
            begin
              C := GET_CAT_INFO( ":", CONTENU, 1 );						--| TOUJOURS LE PREMIER : LE PRECEDENT VIENT D'ETRE DETRUIT
            exception
              when IO_EXCEPTIONS.END_ERROR => exit;
            end;
            DETRUIT( C.NAME.S( 1 .. NATURAL( C.NAME.LEN ) ), CONTENU );
          end;
        end loop;
      end;
    else
      begin
        CAT_DELETE( ":#" & NOM, F );
      exception
        when IO_EXCEPTIONS.NAME_ERROR => null;							--| PAS DE PARTIE RESSOURCES
      end;
    end if;
    F := DANS;
    CAT_DELETE( ":" & NOM, F );
  end DETRUIT;

  function CONTIENT ( ID :FOL_ID; F :FOLDER ) return BOOLEAN is						--| LE DOSSIER D'IDENTIFICATEUR ID EST-IL F OU UN DE SES
    X		: FOLDER			:= F;							--| ASCENDANTS ? (REMPLACER UN DOSSIER QUI CONTIENT L'ELEMENT
  begin												--| DEPLACE DETRUIRAIT CET ELEMENT)
    for PROFONDEUR in 1 .. 64 loop									--| BORNE : UN CHEMIN QUI NE REMONTERAIT PAS
      declare
        CI	: constant CATINFO		:= GET_CAT_INFO( ":", X );					--| LE DOSSIER LUI-MEME, DANS SON PARENT
      begin
        if CI.IFOL = ID then
          return TRUE;
        end if;
        if CI.IFOL = 1 then
          return FALSE;
        end if;
        X := ACCESS_FOLDER( "::", X );
      end;
    end loop;
    return TRUE;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR => return TRUE;				--| DANS LE DOUTE, NE PAS REMPLACER
  end CONTIENT;

  procedure RETIRE ( LV :FLIST; NOM :STRING ) is							--| L'ELEMENT REMPLACE QUITTE LA FENETRE OUVERTE SUR LE DOSSIER
  begin
    if LV = null then
      return;
    end if;
    for N in LV.all.all.T'RANGE loop
      if not LV.all.all.T( N ).INFO.FLAGS( INVISIBLE )
         and then LV.all.all.T( N ).NAME.S( 1 .. NATURAL( LV.all.all.T( N ).NAME.LEN ) ) = NOM then
        INVALIDE( (LV, N) );
        LV.all.all.T( N ).INFO.FLAGS( SELECTED )  := FALSE;
        LV.all.all.T( N ).INFO.FLAGS( INVISIBLE ) := TRUE;
      end if;
    end loop;
  end RETIRE;

  function OUVERT_DANS ( LV :FLIST; NOM :STRING ) return BOOLEAN is					--| L'ELEMENT DE CE NOM A UNE FENETRE OUVERTE
  begin
    if LV /= null then
      for N in LV.all.all.T'RANGE loop
        if not LV.all.all.T( N ).INFO.FLAGS( INVISIBLE )
           and then LV.all.all.T( N ).NAME.S( 1 .. NATURAL( LV.all.all.T( N ).NAME.LEN ) ) = NOM then
          return LV.all.all.T( N ).INFO.FLAGS( OPENED );
        end if;
      end loop;
    end if;
    return FALSE;
  end OUVERT_DANS;

  function DEMANDE_REMPLACER return BOOLEAN is							--| COMME LE FINDER : "REMPLACER LES ELEMENTS DE MEME NOM ?"
    ICN		: constant ICON_HDL		:= GET_ICON( TOOL_UTILS.CAUTION_ICON_ID );
    DLG		: DIALOGS.DIALOG;
    ITEM		: DIALOGS.ITEM_NUM;
  begin
    DIALOGS.PARAM_TEXT( "Remplacer les " & E_AIGU & "l" & E_AIGU & "ments de m" & E_CIRC & "me nom par ceux qui sont s" & E_AIGU & "lectionn" & E_AIGU & "s ?" );
    DLG := DIALOGS.GET_NEW_DIALOG( -2 );
    DIALOGS.SET_DIALOG_ICON( DLG, ICN );								--| LOT 6S : L'ICONE EST CELLE DU DIALOGUE, RETRACEE AVEC LUI
    DIALOGS.DRAW_DIALOG( DLG );
    ITEM := DIALOGS.MODAL_DIALOG( DLG );
    DIALOGS.DISPOSE_DIALOG( DLG );
    return DIALOGS."="( ITEM, DIALOGS.OK );
  end DEMANDE_REMPLACER;

  procedure TRANSFERE_UN ( NELT :FELT_IDX; VERS :FOLDER; LV :FLIST; PLACER, AU_BUREAU :BOOLEAN ) is	--| UN ELEMENT DE LS DANS LE DOSSIER VERS : DEPLACE (CAT_MOVE),
    DE		: constant FOLDER		:= DOSSIER_DE( (LS, NELT) );					--| OU COPIE D'UN VOLUME A L'AUTRE (L'ORIGINAL RESTE). LV : LA
    NOM		: constant STRING		:= LS.all.all.T( NELT ).NAME.S( 1 .. NATURAL( LS.all.all.T( NELT ).NAME.LEN ) );
    COPIER	: constant BOOLEAN		:= PARVOL( DE ) /= PARVOL( VERS );				--| LISTE OUVERTE SUR VERS (OU null) ; PLACER : AU POINT DE
    SUR_PLACE	: constant BOOLEAN		:= DE = VERS;						--| DEPOT ; AU_BUREAU : POSE SUR LE BUREAU (RANGE DANS LA RACINE
    FI		: FINFO;										--| DE SON VOLUME, MARQUE ON_DESK, SON DOSSIER D'ORIGINE NOTE)
    NOUVEL	: FELT_REF;
    RESSOURCES_PARTIES		: BOOLEAN			:= FALSE;					--| "#NOM" DEJA DEPLACEE (LOT 5C)
    OUVERT			: BOOLEAN			:= FALSE;					--| LOT 5G : UN DOSSIER OUVERT QUI GARDE SA FENETRE

    function VERS_LA_CORBEILLE return BOOLEAN is								--| LOT 5H : VERS EST LA CORBEILLE DE SON VOLUME
    begin
      return VERS = CORBEILLE_DE( PARVOL( VERS ) );
    exception
      when IO_EXCEPTIONS.NAME_ERROR => return FALSE;
    end VERS_LA_CORBEILLE;

  begin
    if ANNULE
       or else ( SUR_PLACE and then LS /= DESKTOP_LIST and then not AU_BUREAU ) then				--| DEJA DANS CE DOSSIER : RIEN A FAIRE
      return;
    end if;

    if not SUR_PLACE then
      NOM_PRIS:
      declare
        CI	: CATINFO;
      begin
        CI := GET_CAT_INFO( ":" & NOM, VERS );							--| NAME_ERROR : LE NOM EST LIBRE A L'ARRIVEE
        if not DEMANDE then
          DEMANDE   := TRUE;
          REMPLACER := DEMANDE_REMPLACER;
          ANNULE    := not REMPLACER;
        end if;
        if not REMPLACER
           or else OUVERT_DANS( LV, NOM )							--| PAS UN DOSSIER QUI A SA FENETRE,
           or else ( CI.ELTTYPE = FOLDER_ELT and then not COPIER and then CONTIENT( CI.IFOL, DE ) ) then	--| NI UN DOSSIER QUI CONTIENT L'ELEMENT
          return;
        end if;
        DETRUIT( NOM, VERS );
        RETIRE( LV, NOM );
      exception
        when IO_EXCEPTIONS.NAME_ERROR => null;
      end NOM_PRIS;
    end if;

    if COPIER then
      COPIE_FICHIERS.COPIE( NOM, DE, NOM, VERS );
    else
      if not SUR_PLACE then
        if LS.all.all.T( NELT ).INFO.ELTYP = FILE_ELT then						--| LE DEPLACEMENT SUR LE DISQUE D'ABORD : CELUI DE
          begin												--| SA PARTIE RESSOURCES "#NOM" S'IL EN A UNE (LOT 4C),
            CAT_MOVE( ":#" & NOM, DE, VERS );							--| EN PREMIER (LOT 5C) : OUVERTE PAR UNE APPLICATION
            RESSOURCES_PARTIES := TRUE;
          exception											--| QUI TOURNE, ELLE EST REFUSEE (USE_ERROR) ET RIEN
            when IO_EXCEPTIONS.NAME_ERROR => null;						--| N'A BOUGE ; AVANT, LA PARTIE DONNEES PARTAIT SEULE
          end;
        end if;
        begin												--| PUIS LE FICHIER LUI-MEME ; S'IL EST REFUSE, SA
          CAT_MOVE( ":" & NOM, DE, VERS );							--| PARTIE RESSOURCES REVIENT
        exception
          when IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.NAME_ERROR =>
            if RESSOURCES_PARTIES then
              CAT_MOVE( ":#" & NOM, VERS, DE );
            end if;
            raise;
        end;
      end if;
      if LS.all.all.T( NELT ).INFO.FLAGS( OPENED ) then							--| LOT 5G : UN DOSSIER OUVERT SE DEPLACE, COMME DANS LE
        OUVERT := LV /= null and then LV /= TRASH_LIST;							--| FINDER (IL ETAIT REFUSE). RANGE DANS UN DOSSIER QUE LE
        while not OUVERT and then LISTE_OUVERTE( (LS, NELT) ) /= null loop					--| BUREAU MONTRE, IL GARDE SA FENETRE (REATTACHE, PLUS
          declare											--| BAS) ; DANS UN DOSSIER FERME OU DANS LA CORBEILLE,
            F		: WINDOW		:= FENETRE_FEUILLE( LS.all.all.T( NELT ).INFO.WIN );		--| SES FENETRES SE FERMENT, LES FILLES D'ABORD
          begin
            EXEC_FERMETURE( F, TRUE );
          end;
        end loop;
      end if;
      if not OUVERT then
        INVALIDE( (LS, NELT) );									--| PLACE QUITTEE ; L'ELEMENT RESTE DANS LA LISTE DE DEPART,
        LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )  := FALSE;						--| INVISIBLE : LES INDICES DES ELEMENTS (ET LES ORIGINES DES
        LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) := TRUE;						--| FENETRES FILLES) NE BOUGENT PAS
        if LS = DESKTOP_LIST then
          VOLUMES_DU_BUREAU( NELT ) := NO_VOLUME;
        end if;
      end if;
    end if;
    GET_F_INFO( ":" & NOM, VERS, FI );
    FI.FLAGS( SELECTED )      := FALSE;
    FI.FLAGS( MOUSE_IS_OVER ) := FALSE;
    FI.FLAGS( ON_DESK )       := AU_BUREAU;
    if ( AU_BUREAU or else VERS_LA_CORBEILLE )								--| LE DOSSIER D'ORIGINE, POUR LE REMETTRE EN PLACE (LE
       and then LS /= TRASH_LIST									--| "PUT AWAY" DU FINDER) ; LOT 5H : AUSSI A LA CORBEILLE.
       and then not ( LS = DESKTOP_LIST and then LS.all.all.T( NELT ).INFO.FLAGS( ON_DESK ) ) then			--| UN ELEMENT DEJA POSE OU JETE GARDE LE SIEN
      begin
        FI.AWAY_FROM := GET_CAT_INFO( ":", DE ).IFOL;
      exception
        when IO_EXCEPTIONS.NAME_ERROR => FI.AWAY_FROM := 1;
      end;
    end if;
    if PLACER then
      FI.ICON_LOCUS := LS.all.all.T( NELT ).INFO.ICON_LOCUS + D;
    else
      FI.ICON_LOCUS := (0, 0);										--| PLACE LIBRE CHOISIE A L'OUVERTURE DU DOSSIER
    end if;
    if OUVERT then											--| LOT 5G : L'ELEMENT PASSE DANS LV AVEC SA FENETRE (UNE
      REATTACHE( (LS, NELT), LV, NOM, FI, NOUVEL );							--| PLACE LIBRE SI LE LIEU EST (0,0))
      FI.ICON_LOCUS := LV.all.all.T( NOUVEL.IDX ).INFO.ICON_LOCUS;
    elsif LV /= null then										--| LE DOSSIER EST OUVERT (OU LE BUREAU) : L'Y AJOUTER
      ADD( FI, NOM, LV, NOUVEL );
      if LV = DESKTOP_LIST then
        VOLUMES_DU_BUREAU( NOUVEL.IDX ) := PARVOL( VERS );
      end if;
      if not PLACER then
        LV.all.all.T( NOUVEL.IDX ).INFO.ICON_LOCUS :=
          NEW_LOC_IN_LIST( LV, NOUVEL.IDX, ZONE_ICONES( PORT_DE( LV ).all.all.O.PORT_RECT ) );
        FI.ICON_LOCUS := LV.all.all.T( NOUVEL.IDX ).INFO.ICON_LOCUS;
      end if;
      INVALIDE( NOUVEL );
    end if;
    SET_F_INFO( ":" & NOM, VERS, FI );									--| LE LIEU DANS LE DOSSIER D'ARRIVEE
    DEPLACES := TRUE;
  exception
    when IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.NAME_ERROR => null;					--| REFUSE PAR FILES (DOSSIER DANS SA PROPRE DESCENDANCE,
  end TRANSFERE_UN;											--| FICHIER OUVERT) : L'ELEMENT RESTE A SA PLACE

  procedure OUVRE_AVEC ( APPLI :FELT_REF ) is							--| DES DOCUMENTS LACHES SUR UNE APPLICATION : ELLE EST
    NB		: NATURAL		:= 0;							--| LANCEE AVEC EUX, QUEL QUE SOIT LEUR CREATEUR, APRES
  begin												--| L'EVENEMENT ; RIEN NE BOUGE. LES DOSSIERS ET LES
    for NELT in LS.all.all.T'RANGE loop								--| APPLICATIONS TIRES AVEC EUX SONT IGNORES (LOT 4C)
      if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )
         and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )
         and then LS.all.all.T( NELT ).INFO.ELTYP = FILE_ELT
         and then LS.all.all.T( NELT ).INFO.FILETYPE /= "APPL"
         and then NB < DOCUMENTS_A_OUVRIR'LAST then
        NB := NB + 1;
        DOCUMENTS_A_OUVRIR( NB ) := ( DOSSIER_DE( (LS, NELT) ), LS.all.all.T( NELT ).INFO.FILETYPE, LS.all.all.T( NELT ).NAME );
      end if;
    end loop;
    if NB > 0 then
      NB_DOCUMENTS      := NB;
      NOM_A_LANCER      := APPLI.LST.all.all.T( APPLI.IDX ).NAME;
      DOSSIER_A_LANCER  := DOSSIER_DE( APPLI );
      CREATEUR_A_LANCER := APPLI.LST.all.all.T( APPLI.IDX ).INFO.CREATOR;
      LANCEMENT_DEMANDE := TRUE;
    end if;
  end OUVRE_AVEC;

  procedure TRANSFERE ( VERS :FOLDER; LV :FLIST; PLACER, AU_BUREAU :BOOLEAN ) is
  begin												--| VERS LE DOSSIER VERS. PAS DE renames SUR LES ELEMENTS : LES
    for NELT in LS.all.all.T'RANGE loop									--| ALLOCATIONS PEUVENT DEPLACER LES BLOCS DES LISTES
      if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )
         and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )
         and then not EST_VOLUME( (LS, NELT) )
         and then LS.all.all.T( NELT ).INFO.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID then
        TRANSFERE_UN( NELT, VERS, LV, PLACER, AU_BUREAU );
      end if;
    end loop;
  end TRANSFERE;

  function DOSSIER_D_ID ( VOL :VOLUME; ID :FOL_ID ) return FOLDER is						--| LOT 5H : LE DOSSIER D'IDENTIFICATEUR ID SUR VOL, CHERCHE
    RACINE	: constant FOLDER	:= ROOT_FOLDER( VOL );						--| DANS L'ARBRE (FILES N'A PAS D'ACCES PAR IDENTIFICATEUR),
												--| HORS DE LA CORBEILLE ; LA RACINE S'IL N'EXISTE PLUS
    function CHERCHE ( F :FOLDER; PROFONDEUR :NATURAL ) return FOLDER is
      I		: POSITIVE	:= 1;
      CI	: CATINFO;
      R		: FOLDER;
    begin
      loop
        begin
          CI := GET_CAT_INFO( ":", F, I );
        exception
          when IO_EXCEPTIONS.END_ERROR => exit;
        end;
        if CI.ELTTYPE = FOLDER_ELT and then CI.IFOL /= 2 then						--| PAS DANS LA CORBEILLE
          declare
            SOUS	: constant FOLDER	:= ACCESS_FOLDER( ":" & CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) ), F );
          begin
            if CI.IFOL = ID then
              return SOUS;
            end if;
            if PROFONDEUR < 32 then
              R := CHERCHE( SOUS, PROFONDEUR + 1 );
              if R /= NO_FOLDER then
                return R;
              end if;
            end if;
          end;
        end if;
        I := I + 1;
      end loop;
      return NO_FOLDER;
    end CHERCHE;

  begin
    if ID > 2 then											--| 1 : LA RACINE ; 2 : LA CORBEILLE ; 0 : INCONNU
      declare
        R	: constant FOLDER	:= CHERCHE( RACINE, 0 );
      begin
        if R /= NO_FOLDER then
          return R;
        end if;
      end;
    end if;
    return RACINE;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => return RACINE;
  end DOSSIER_D_ID;

begin
  if LS = null then
    return;
  end if;

  if A_L_ORIGINE then										--| LOT 5H : REMETTRE EN PLACE (PUT AWAY). CHAQUE ELEMENT
    for NELT in LS.all.all.T'RANGE loop									--| SELECTIONNE, POSE SUR LE BUREAU OU JETE A LA CORBEILLE,
      if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )							--| RETOURNE DANS SON DOSSIER D'ORIGINE (AWAY_FROM), OU A
         and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )						--| LA RACINE S'IL N'EXISTE PLUS ; DANS LA FENETRE DE CE
         and then ( LS = TRASH_LIST									--| DOSSIER SI ELLE EST OUVERTE. COMME UN DEPOT : NOM PRIS
                    or else ( LS = DESKTOP_LIST and then LS.all.all.T( NELT ).INFO.FLAGS( ON_DESK )			--| (REMPLACER ?), DOSSIER OUVERT, PARTIE RESSOURCES
                              and then not EST_VOLUME( (LS, NELT) )
                              and then LS.all.all.T( NELT ).INFO.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID ) ) then
        begin
          declare
            DE		: constant FOLDER	:= DOSSIER_DE( (LS, NELT) );
            VERS	: constant FOLDER	:= DOSSIER_D_ID( PARVOL( DE ), LS.all.all.T( NELT ).INFO.AWAY_FROM );
            LV		: constant FLIST	:= LISTE_DU_DOSSIER( VERS );
          begin
            TRANSFERE_UN( NELT, VERS, LV, FALSE, FALSE );
            RECADRE( LV );
          end;
        exception
          when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => null;					--| SON VOLUME OU SON DOSSIER EST ILLISIBLE
        end;
      end if;
    end loop;

  elsif CIBLE.LST /= null then										--| DEPOT SUR UN DOSSIER, UN VOLUME OU LA CORBEILLE (FERMES OU
    declare												--| OUVERTS, DANS UNE FENETRE OU SUR LE BUREAU)
      NOM		: constant STRING		:= CIBLE.LST.all.all.T( CIBLE.IDX ).NAME.S( 1 .. NATURAL( CIBLE.LST.all.all.T( CIBLE.IDX ).NAME.LEN ) );
      LV		: constant FLIST		:= LISTE_OUVERTE( CIBLE );
    begin
      if CIBLE.LST.all.all.T( CIBLE.IDX ).INFO.ELTYP = FILE_ELT then					--| UNE APPLICATION (TRACK_LIST_OVER_ELT)
        OUVRE_AVEC( CIBLE );
      elsif CIBLE.LST = DESKTOP_LIST and then CIBLE.LST.all.all.T( CIBLE.IDX ).INFO.ICON_ID = TOOL_UTILS.TRASH_ICON_ID then
        for NELT in LS.all.all.T'RANGE loop								--| LA CORBEILLE : CHAQUE ELEMENT VA DANS CELLE DE SON VOLUME ;
          if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )						--| UN VOLUME DU BUREAU EST EJECTE ET DEMONTE (SON ICONE
             and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )					--| DISPARAIT)
             and then LS.all.all.T( NELT ).INFO.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID then
            if EST_VOLUME( (LS, NELT) ) then
              EJECT_THROW_VOLUME( VOLUMES_DU_BUREAU( NELT ), EJECT => TRUE, UNMOUNT => TRUE );
            else
              begin
                TRANSFERE_UN( NELT, CORBEILLE_DE( PARVOL( DOSSIER_DE( (LS, NELT) ) ) ), LV, FALSE, FALSE );
              exception
                when IO_EXCEPTIONS.NAME_ERROR => null;						--| VOLUME SANS CORBEILLE
              end;
            end if;
          end if;
        end loop;
      elsif EST_VOLUME( CIBLE ) then
        TRANSFERE( ROOT_FOLDER( VOLUMES_DU_BUREAU( CIBLE.IDX ) ), LV, FALSE, FALSE );		--| SUR UN VOLUME : DANS SA RACINE
      else
        TRANSFERE( ACCESS_FOLDER( ":" & NOM, DOSSIER_DE( CIBLE ) ), LV, FALSE, FALSE );		--| SUR UN DOSSIER (D'UNE FENETRE OU POSE SUR LE BUREAU)
      end if;
      RECADRE( LV );
    exception
      when IO_EXCEPTIONS.NAME_ERROR => null;								--| DOSSIER INTROUVABLE
    end;

  else
    if WFINALE = NO_WINDOW then
      LD := DESKTOP_LIST;
    elsif TYPE_OF( WFINALE ) = FOLDER_WIN then
      LD := LIST_OF( WFINALE );
    end if;

    if LD = LS then											--| DANS LA MEME LISTE : LES ICONES CHANGENT DE PLACE
      for NELT in LS.all.all.T'RANGE loop
        if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED ) and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) then
          INVALIDE( (LS, NELT) );									--| PLACE QUITTEE
          LS.all.all.T( NELT ).INFO.ICON_LOCUS := LS.all.all.T( NELT ).INFO.ICON_LOCUS + D;
          INVALIDE( (LS, NELT) );									--| PLACE OCCUPEE
          ENREGISTRE_LIEU( (LS, NELT) );
        end if;
      end loop;

    elsif LD = DESKTOP_LIST then									--| POSER SUR LE BUREAU LES ELEMENTS D'UNE FENETRE : ILS SONT
      TRANSFERE( ROOT_FOLDER( PARVOL( LS.all.all.E.FOLD ) ), DESKTOP_LIST, TRUE, TRUE );		--| RANGES DANS LA RACINE DE LEUR VOLUME, MARQUES ON_DESK

    elsif LD /= null then										--| DANS LA FENETRE D'UN AUTRE DOSSIER (OU DE LA CORBEILLE) :
      TRANSFERE( LD.all.all.E.FOLD, LD, TRUE, FALSE );							--| LES ELEMENTS Y SONT POSES AU POINT DE DEPOT
    end if;
  end if;

  RECADRE( LS );
  RECADRE( LD );
  if DEPLACES then
    declare
      V		: VOLUME			:= FIRST_VOLUME;
    begin
      while V /= NO_VOLUME loop										--| IL Y A PEUT-ETRE DE QUOI VIDER LA CORBEILLE
        begin
          declare
            C	: constant CATINFO		:= GET_CAT_INFO( ":", CORBEILLE_DE( V ), 1 );			--| END_ERROR : CORBEILLE VIDE
          begin
            ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( VIDE_CORBEILLE ) );
          end;
        exception
          when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR => null;
        end;
        V := NEXT_VOL( V );
      end loop;
    end;
  end if;
  SET_PORT( SAVE_PORT );
end	DEPLACE_ELEMENTS;


procedure			SUIT_CORBEILLE								--| LOT 5H : APRES CE QUI A PU REMPLIR OU VIDER UNE
is												--| CORBEILLE (DEPOT, VIDER, MONTAGE, EJECTION, PROGRAMME) :
  PLEINE	: BOOLEAN		:= FALSE;									--| PLEINE SI CELLE D'UN VOLUME EN LIGNE N'EST PAS VIDE.
  V		: VOLUME		:= FIRST_VOLUME;							--| QUAND CELA CHANGE, L'ICONE DU BUREAU EST RETRACEE
  SAVE_PORT	: constant GRAF_PORT	:= GET_PORT;						--| (SET_ICON) ET VIDER LA CORBEILLE SUIT
  procedure INVALIDE_CORBEILLE is
    RGN		: RGN_HDL;
  begin
    for N in DESKTOP_LIST.all.all.T'RANGE loop
      if DESKTOP_LIST.all.all.T( N ).INFO.ICON_ID = TOOL_UTILS.TRASH_ICON_ID
         and then not DESKTOP_LIST.all.all.T( N ).INFO.FLAGS( INVISIBLE ) then
        RGN := BOUNDARY( (DESKTOP_LIST, N) );
        OFFSET_RGN( RGN, DESKTOP_LIST.all.all.T( N ).INFO.ICON_LOCUS );
        INVAL_RGN( RGN );
        DISPOSE_RGN( RGN );
      end if;
    end loop;
  end INVALIDE_CORBEILLE;
begin
  while V /= NO_VOLUME and not PLEINE loop
    if not GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) then
      begin
        declare
          C	: constant CATINFO	:= GET_CAT_INFO( ":", CORBEILLE_DE( V ), 1 );				--| END_ERROR : CORBEILLE VIDE
        begin
          PLEINE := TRUE;
        end;
      exception
        when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR | IO_EXCEPTIONS.USE_ERROR => null;
      end;
    end if;
    V := NEXT_VOL( V );
  end loop;
  if PLEINE = CORBEILLE_PLEINE then
    return;
  end if;
  SET_PORT( GET_W_MGR_PORT );
  INVALIDE_CORBEILLE;										--| L'ANCIENNE ICONE, PUIS LA NOUVELLE (LEURS MASQUES
  CORBEILLE_PLEINE := PLEINE;										--| DIFFERENT)
  INVALIDE_CORBEILLE;
  if PLEINE then
    ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( VIDE_CORBEILLE ) );
  else
    DISABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( VIDE_CORBEILLE ) );
  end if;
  SET_PORT( SAVE_PORT );
end	SUIT_CORBEILLE;


procedure			DUPLIQUE_ELEMENTS								--| DUPLIQUER (MENU FICHIER) : CHAQUE ELEMENT SELECTIONNE D'UNE
is												--| FENETRE EST COPIE DANS SON DOSSIER SOUS LE NOM "Copie de
  LS		: FLIST		:= CUR_LIST;							--| NOM" ("Copie 2 de NOM" ... SI LE NOM EST PRIS), DECALE DE
  SAVE_PORT	: GRAF_PORT	:= GET_PORT;							--| 16 POINTS ; LES COPIES DEVIENNENT LA SELECTION, COMME DANS
  DECALAGE	: constant POINT	:= (V=> 16, H=> 16);						--| LE FINDER

  function NOM_DE_COPIE ( NOM :STRING; RANG :POSITIVE ) return STRING is					--| "Copie de NOM", "Copie 2 de NOM" ..., COUPE A 31 CARACTERES
    function TETE return STRING is
    begin
      if RANG = 1 then return "Copie de "; end if;
      return "Copie" & POSITIVE'IMAGE( RANG ) & " de ";
    end TETE;
  begin
    declare
      C		: constant STRING	:= TETE & NOM;
    begin
      if C'LENGTH > 31 then
        return C( C'FIRST .. C'FIRST + 30 );
      end if;
      return C;
    end;
  end NOM_DE_COPIE;

begin
  if LS = null or else LS = DESKTOP_LIST then								--| LES VOLUMES ET LA CORBEILLE NE SE DUPLIQUENT PAS
    return;
  end if;
  SET_PORT( LS.all.all.E.DRAW_PORT );
  for NELT in LS.all.all.T'RANGE loop									--| BORNES PRISES AVANT LES AJOUTS : LES COPIES NE SONT PAS
    if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )							--| ELLES-MEMES DUPLIQUEES
       and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) then
      declare
        NOM		: constant STRING	:= LS.all.all.T( NELT ).NAME.S( 1 .. NATURAL( LS.all.all.T( NELT ).NAME.LEN ) );
        FOLD	: constant FOLDER	:= LS.all.all.E.FOLD;
        FI		: FINFO;
        NOUVEL	: FELT_REF;
      begin
        for RANG in 1 .. 9 loop									--| PREMIER NOM LIBRE
          declare
            COPIE	: constant STRING	:= NOM_DE_COPIE( NOM, RANG );
          begin
            COPIE_FICHIERS.COPIE( NOM, FOLD, COPIE, FOLD );
            GET_F_INFO( ":" & COPIE, FOLD, FI );
            FI.ICON_LOCUS := LS.all.all.T( NELT ).INFO.ICON_LOCUS + DECALAGE;	--| LA OU L'ORIGINAL EST MONTRE (LE CATALOGUE
								--| A (0,0) POUR UNE ICONE NON PLACEE) (LOT 5C)
            SET_F_INFO( ":" & COPIE, FOLD, FI );
            DESELECT( (LS, NELT) );									--| L'ORIGINAL N'EST PLUS SELECTIONNE...
            ADD( FI, COPIE, LS, NOUVEL );
            DO_DRAW  ( NOUVEL );									--| ...LA COPIE L'EST
            DO_SELECT( NOUVEL );
            exit;
          exception
            when IO_EXCEPTIONS.USE_ERROR => null;								--| NOM DEJA PRIS : RANG SUIVANT
          end;
        end loop;
      exception
        when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR => null;					--| COPIE IMPOSSIBLE (VOLUME PLEIN ...) : ELEMENT SUIVANT
      end;
    end if;
  end loop;
  CALC_BOX( LS );
  ACTIVATE_SCROLLERS( LS.all.all.NEXT.all.all.T( LS.all.all.E.ORIG_ELT_IDX ).INFO.WIN );
  SET_PORT( SAVE_PORT );
end	DUPLIQUE_ELEMENTS;
  
procedure		UPDATE_VOL_LIST		( DL :FLIST )
is												--| A LA FERMETURE D'UNE FENETRE : LES LIEUX ET LES ICONES DES
  FOLD		: FOLDER;										--| ELEMENTS MODIFIES (PLACES A L'OUVERTURE, ICONE DETERMINEE AU
begin												--| TRACE) SONT REPORTES DANS LE CATALOGUE ; LES INDICATEURS
  if DL = null or else DL = DESKTOP_LIST then								--| PASSAGERS (SELECTION, SURVOL, FENETRE INFORMATION) NE SONT
    return;											--| PAS ECRITS
  end if;
  FOLD := DL.all.all.E.FOLD;
  if FOLD = NO_FOLDER then
    return;
  end if;
  for NELT in DL.all.all.T'range loop
    if not DL.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )
       and then ( DL.all.all.E.MODIFIED or DL.all.all.T( NELT ).INFO.FLAGS( MODIFIED ) ) then
      declare
        NOM	: constant STRING		:= DL.all.all.T( NELT ).NAME.S( 1 .. NATURAL( DL.all.all.T( NELT ).NAME.LEN ) );
        FI	: FINFO;
      begin
        GET_F_INFO( ":" & NOM, FOLD, FI );
        FI.ICON_LOCUS := DL.all.all.T( NELT ).INFO.ICON_LOCUS;
        FI.ICON_ID    := DL.all.all.T( NELT ).INFO.ICON_ID;
        SET_F_INFO( ":" & NOM, FOLD, FI );
      exception
        when IO_EXCEPTIONS.NAME_ERROR => null;								--| ELEMENT DISPARU DU DISQUE
      end;
      DL.all.all.T( NELT ).INFO.FLAGS( MODIFIED ) := FALSE;
    end if;
  end loop;
  DL.all.all.E.MODIFIED := FALSE;
end	UPDATE_VOL_LIST;


procedure		RANGE_FENETRE		( F :WINDOW )
is												--| RANGER (CLEAN UP) : LES ICONES VISIBLES DE LA FENETRE, DANS
  L		: constant FLIST		:= LIST_OF( F );						--| L'ORDRE DE LA LISTE, SUR LA GRILLE DE NEW_LOC_IN_LIST, A
  PORT		: constant GRAF_PORT	:= PORT_OF( F );						--| PARTIR DU COIN HAUT GAUCHE DU CONTENU (PAS DE LA VUE
  VUE		: constant RECT		:= ZONE_ICONES( PORT.all.all.O.PORT_RECT );			--| DEFILEE) ; LES LIEUX SONT ENREGISTRES DANS LE CATALOGUE
  GRILLE		: RECT			:= VUE;
  SAVE_PORT	: constant GRAF_PORT	:= GET_PORT;
begin
  OFFSET_RECT( GRILLE, - VUE.TOP_LEFT );
  SET_PORT( PORT );
  for NELT in L.all.all.T'range loop
    if not L.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) then
      L.all.all.T( NELT ).INFO.ICON_LOCUS := ( H => -10_000, V => -10_000 );					--| HORS DE LA GRILLE : LES PLACES SE PRENNENT DANS L'ORDRE
    end if;
  end loop;
  for NELT in L.all.all.T'range loop
    if not L.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) then
      declare
        LIEU	: constant POINT		:= NEW_LOC_IN_LIST( L, NELT, GRILLE );
        NOM	: constant STRING		:= L.all.all.T( NELT ).NAME.S( 1 .. NATURAL( L.all.all.T( NELT ).NAME.LEN ) );
        FI	: FINFO;
      begin
        L.all.all.T( NELT ).INFO.ICON_LOCUS := LIEU;
        GET_F_INFO( ":" & NOM, L.all.all.E.FOLD, FI );
        FI.ICON_LOCUS := LIEU;
        SET_F_INFO( ":" & NOM, L.all.all.E.FOLD, FI );
      exception
        when IO_EXCEPTIONS.NAME_ERROR => null;								--| ELEMENT DISPARU DU DISQUE : LE LIEU RESTE EN MEMOIRE
      end;
    end if;
  end loop;
  INVAL_RECT( VUE );										--| TOUT LE CONTENU VU SERA RETRACE
  CALC_BOX( L );
  ACTIVATE_SCROLLERS( F );
  SET_PORT( SAVE_PORT );
end	RANGE_FENETRE;

--|-------------------------------------------------------------------------------------------------
END MOVES;
