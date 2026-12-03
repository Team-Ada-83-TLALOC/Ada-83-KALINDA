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
  FERMETURES:
  loop												--| UNE FENETRE PAR TOUR : FERMER CHANGE LA LISTE DES FENETRES
    declare
      F		: WINDOW	:= FRONT_WINDOW;
    begin
      while F /= NO_WINDOW
            and then not ( TYPE_OF( F ) = FOLDER_WIN
                           and then LIST_OF( F ).all.all.E.FOLD /= NO_FOLDER
                           and then PARVOL( LIST_OF( F ).all.all.E.FOLD ) = VOL ) loop
        F := NEXT_OF( F );
      end loop;
      exit FERMETURES when F = NO_WINDOW;
      EXEC_FERMETURE( F, TRUE );
    end;
  end loop FERMETURES;

  if FILES.IS_OPEN( DESKTOPS( VOL ) ) then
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
      exit;
    end if;
  end loop;
  SET_PORT( SAVE_PORT );
end	EJECT_THROW_VOLUME;
   
procedure			DEPLACE_ELEMENTS	( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT )		--| HITPOINT : CLIC DANS LE PORT DE DEPART ; OFFSETPT : RELACHE
is												--| DANS LE PORT D'ARRIVEE (LE PORT COURANT)
  LS		: FLIST		:= CUR_LIST;							--| LISTE DE DEPART : CELLE QUE DRAG A PARCOURUE
  LD		: FLIST		:= null;								--| LISTE D'ARRIVEE : BUREAU OU FENETRE DOSSIER
  D		: constant POINT	:= OFFSETPT - HITPOINT;						--| DECALAGE DE DEPOT
  CIBLE	: constant FELT_REF	:= CIBLE_DEPOT;								--| DOSSIER, VOLUME OU CORBEILLE SOUS LE POINT DE DEPOT
  SAVE_PORT	: GRAF_PORT	:= GET_PORT;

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

  procedure ENREGISTRE_LIEU ( EL :FELT_REF ) is								--| REPORTER LE NOUVEAU LIEU DANS LE CATALOGUE (FDLOCATION),
    FOLD	: constant FOLDER	:= EL.LST.all.all.E.FOLD;							--| COMME LA FERMETURE DE FENETRE : "NOM:" POUR UN VOLUME DU
    LIEU	: constant POINT	:= EL.LST.all.all.T( EL.IDX ).INFO.ICON_LOCUS;					--| BUREAU, ":NOM" DANS LE DOSSIER DE LA LISTE SINON
    NOM		: constant STRING	:= EL.LST.all.all.T( EL.IDX ).NAME.S( 1 .. NATURAL( EL.LST.all.all.T( EL.IDX ).NAME.LEN ) );
    FI		: FINFO;
  begin
    if EL.LST.all.all.T( EL.IDX ).INFO.ICON_ID = TOOL_UTILS.TRASH_ICON_ID then					--| LA CORBEILLE DU BUREAU N'EST PAS UN ELEMENT DU DISQUE
      return;
    end if;
    if FOLD = NO_FOLDER then										--| UN VOLUME : ":" DANS SA RACINE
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

  procedure TRANSFERE ( VERS :FOLDER; LV :FLIST; PLACER :BOOLEAN ) is						--| PASSER LES ELEMENTS SELECTIONNES DE LS DANS LE DOSSIER VERS
    DEPLACES	: BOOLEAN	:= FALSE;									--| (CAT_MOVE). LV : LA LISTE OUVERTE SUR VERS, OU null. PLACER :
    COPIER	: BOOLEAN;									--| D'UN VOLUME A UN AUTRE : COPIE (COPIE_FICHIERS), L'ORIGINAL RESTE
  begin												--| GARDER LA DISPOSITION AU POINT DE DEPOT, SINON PLACE LIBRE
    if LS = DESKTOP_LIST or else LS.all.all.E.FOLD = VERS then						--| LES VOLUMES DU BUREAU NE SE DEPLACENT PAS (COPIE OU EJECTION,
      return;											--| PLUS TARD) ; DEJA DANS CE DOSSIER : RIEN A FAIRE
    end if;
    COPIER := PARVOL( LS.all.all.E.FOLD ) /= PARVOL( VERS );
    for NELT in LS.all.all.T'RANGE loop									--| PAS DE renames SUR LES ELEMENTS : LES ALLOCATIONS PEUVENT
      if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )							--| DEPLACER LES BLOCS DES LISTES. UN DOSSIER OUVERT (FENETRE
         and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )						--| AFFICHEE) N'EST PAS DEPLACE
         and then ( COPIER or else not LS.all.all.T( NELT ).INFO.FLAGS( OPENED ) ) then				--| (UN DOSSIER OUVERT PEUT ETRE COPIE)
        declare
          NOM		: constant STRING	:= LS.all.all.T( NELT ).NAME.S( 1 .. NATURAL( LS.all.all.T( NELT ).NAME.LEN ) );
          FI		: FINFO;
          NOUVEL	: FELT_REF;
        begin
          if COPIER then
            COPIE_FICHIERS.COPIE( NOM, LS.all.all.E.FOLD, NOM, VERS );					--| MEME NOM ; USE_ERROR S'IL EST PRIS A L'ARRIVEE
          else
            CAT_MOVE( ":" & NOM, LS.all.all.E.FOLD, VERS );							--| LE DEPLACEMENT SUR LE DISQUE D'ABORD
            INVALIDE( (LS, NELT) );									--| PLACE QUITTEE ; L'ELEMENT RESTE DANS LA LISTE DE DEPART,
            LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )  := FALSE;						--| INVISIBLE : LES INDICES DES ELEMENTS (ET LES ORIGINES DES
            LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) := TRUE;						--| FENETRES FILLES) NE BOUGENT PAS
          end if;
          GET_F_INFO( ":" & NOM, VERS, FI );
          FI.FLAGS( SELECTED )      := FALSE;
          FI.FLAGS( MOUSE_IS_OVER ) := FALSE;
          if PLACER then
            FI.ICON_LOCUS := LS.all.all.T( NELT ).INFO.ICON_LOCUS + D;
          else
            FI.ICON_LOCUS := (0, 0);									--| PLACE LIBRE CHOISIE A L'OUVERTURE DU DOSSIER
          end if;
          if LV /= null then										--| LE DOSSIER EST OUVERT : L'AJOUTER A SA FENETRE
            ADD( FI, NOM, LV, NOUVEL );
            if not PLACER then
              LV.all.all.T( NOUVEL.IDX ).INFO.ICON_LOCUS :=
                NEW_LOC_IN_LIST( LV, NOUVEL.IDX, ZONE_ICONES( PORT_DE( LV ).all.all.O.PORT_RECT ) );
              FI.ICON_LOCUS := LV.all.all.T( NOUVEL.IDX ).INFO.ICON_LOCUS;
            end if;
            INVALIDE( NOUVEL );
          end if;
          SET_F_INFO( ":" & NOM, VERS, FI );								--| LE LIEU DANS LE DOSSIER D'ARRIVEE
          DEPLACES := TRUE;
        exception
          when IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.NAME_ERROR => null;					--| REFUSE PAR FILES (NOM DEJA PRIS, DOSSIER DANS SA PROPRE
        end;											--| DESCENDANCE, FICHIER OUVERT) : L'ELEMENT RESTE A SA PLACE
      end if;
    end loop;
    RECADRE( LS );
    RECADRE( LV );
    if DEPLACES and then VERS = CORBEILLE_DE( PARVOL( VERS ) ) then						--| IL Y A DE QUOI VIDER LA CORBEILLE
      ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( VIDE_CORBEILLE ) );
    end if;
  exception
    when IO_EXCEPTIONS.NAME_ERROR => null;								--| VOLUME SANS CORBEILLE
  end TRANSFERE;

begin
  if LS = null then
    return;
  end if;

  if CIBLE.LST /= null then										--| DEPOT SUR UN DOSSIER, UN VOLUME OU LA CORBEILLE (FERMES OU
    declare											--| OUVERTS)
      NOM		: constant STRING	:= CIBLE.LST.all.all.T( CIBLE.IDX ).NAME.S( 1 .. NATURAL( CIBLE.LST.all.all.T( CIBLE.IDX ).NAME.LEN ) );
      LV		: constant FLIST	:= LISTE_OUVERTE( CIBLE );
    begin
      if CIBLE.LST = DESKTOP_LIST then
        if CIBLE.LST.all.all.T( CIBLE.IDX ).INFO.ICON_ID = TOOL_UTILS.TRASH_ICON_ID then
          if LS /= DESKTOP_LIST then									--| CHAQUE ELEMENT VA DANS LA CORBEILLE DE SON VOLUME
            TRANSFERE( CORBEILLE_DE( PARVOL( LS.all.all.E.FOLD ) ), LV, FALSE );
          else											--| DES VOLUMES DU BUREAU JETES A LA CORBEILLE : EJECTES ET
            for NELT in LS.all.all.T'RANGE loop								--| DEMONTES (LEUR ICONE DISPARAIT)
              if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )
                 and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )
                 and then LS.all.all.T( NELT ).INFO.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID then
                EJECT_THROW_VOLUME( VOLUMES_DU_BUREAU( NELT ), EJECT => TRUE, UNMOUNT => TRUE );
              end if;
            end loop;
          end if;
        else
          TRANSFERE( ROOT_FOLDER( VOLUMES_DU_BUREAU( CIBLE.IDX ) ), LV, FALSE );				--| SUR UN VOLUME : DANS SA RACINE
        end if;
      else
        TRANSFERE( ACCESS_FOLDER( ":" & NOM, CIBLE.LST.all.all.E.FOLD ), LV, FALSE );
      end if;
    exception
      when IO_EXCEPTIONS.NAME_ERROR => null;								--| CORBEILLE OU DOSSIER INTROUVABLE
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
      RECADRE( LS );

    elsif LD /= null and then LD /= DESKTOP_LIST then							--| DANS LA FENETRE D'UN AUTRE DOSSIER (OU DE LA CORBEILLE) :
      TRANSFERE( LD.all.all.E.FOLD, LD, TRUE );								--| LES ELEMENTS Y SONT POSES AU POINT DE DEPOT
    end if;											--| (POSER SUR LE BUREAU UN ELEMENT D'UNE FENETRE : PLUS TARD)
  end if;
  SET_PORT( SAVE_PORT );
end	DEPLACE_ELEMENTS;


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
            FI.ICON_LOCUS := FI.ICON_LOCUS + DECALAGE;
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
