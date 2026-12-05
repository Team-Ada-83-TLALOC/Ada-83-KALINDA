--	BONJOUR			APPLICATION DE DEMONSTRATION DU CHARGEMENT (DEMONSTRATEUR 4)
--
--	UN PROGRAMME PRINCIPAL ADA 83 ORDINAIRE, SANS PARAMETRE. IL NE VOIT QUE L'INTERFACE DE KALINDA (src/api) ;
--	SES APPELS PASSENT PAR LES TABLES DU SYSTEME DEJA CHARGE (src/api_bdy ET src/impl_appl/dispatch.ads).
--	UN CLIC DANS LA FENETRE : FIN NORMALE. SA CASE DE FERMETURE : EXIT_TO_SHELL. LA TOUCHE E : EXCEPTION NON TRAITEE.
--	DEPUIS LE LOT 4A, LE PROGRAMME A SA PROPRE ZONE ; LA BIBLIOTHEQUE EST DECHARGEE A SA FIN (LANCEMENT NUMERO 1 A
--	CHAQUE FOIS). LOT 4B : SA TAILLE MEMOIRE VIENT DE SA RESSOURCE DE TAILLE ; OUVERT PAR UN DOCUMENT (CREATEUR
--	BJOR), IL AFFICHE LE NOM ET LA PREMIERE LIGNE DU DOCUMENT RECU (COUNT_APP_FILES, GET_APP_FILES).
--	LOT 4C : SES ICONES (src/appli/bonjour.pbm, bonjour_texte.pbm) SONT POSEES AVEC LUI ; AVEC LE MESSAGE
--	APP_PRINT (Imprimer du Bureau), IL MONTRE DEUX SECONDES CE QU'IL IMPRIMERAIT ET SE TERMINE, SANS
--	ATTENDRE L'UTILISATEUR (IL N'Y A PAS ENCORE DE GESTIONNAIRE D'IMPRESSION).
--	LOT 5B : SA BARRE DES MENUS (FICHIER : QUITTER, COMMANDE-Q). DES DOCUMENTS DONNES PENDANT QU'IL TOURNE ARRIVENT
--	PAR OPEN_EVENT (IL N'Y A QU'UN EXEMPLAIRE D'UNE APPLICATION) : IL LES LIT, OU LES IMPRIME. LA DEMANDE DE FIN
--	DU BUREAU (STOP_EVENT, ETEINDRE) ETAIT VOLONTAIREMENT IGNOREE : LE BUREAU DEVAIT ALORS IMPOSER SA FIN, COMME POUR
--	UNE APPLICATION ECRITE AVANT LE LOT 5B. UNE APPLICATION ORDINAIRE SE TERMINE SUR STOP_EVENT (VOIR HORLOGE).
--	LOT 5D : FICHIER, OUVRIR... (SF_GET_FILE, DOCUMENTS TEXT) ET ENREGISTRER SOUS... (SF_PUT_FILE) : LA LIGNE
--	DU DOCUMENT (OU UNE LIGNE DE SALUTATION) EST ECRITE DANS UN DOCUMENT TEXT DE BONJOUR (CREATEUR BJOR).
--	LOT 5F : A LA DEMANDE DE FIN DU BUREAU, BONJOUR DEMANDE CONFIRMATION, COMME UNE APPLICATION QUI AURAIT UN
--	DOCUMENT A ENREGISTRER : OK, IL SE TERMINE ; ANNULER, IL RESTE ET LE BUREAU RENONCE A ETEINDRE (CANCEL_SHUTDOWN).
--	LA TOUCHE I LUI FAIT IGNORER LA DEMANDE (LE COMPORTEMENT DU LOT 5B) : LE BUREAU DOIT ALORS IMPOSER SA FIN.

with UNCHECKED_CONVERSION, SYSTEM;
with CALENDAR, TYPES, MEMORY, KALINDA, COMPTEUR;
use  TYPES, KALINDA;

	procedure		BONJOUR			is

  use DRAW, WINDOWS, EVENTS, SEGMENT_LOADER;

  function TO_WINDOW		is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );

  CADRE				: constant RECT		:= ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 338 ) );
  W				: WINDOW;
  E				: EVENT_RECORD;
  FINI				: BOOLEAN		:= FALSE;
  NB_DOCS			: NATURAL		:= 0;
  MESSAGE_RECU		: APP_MESSAGE		:= APP_OPEN;
  DOC_NOM			: FILNAM;
  DOC_TEXTE			: STRING( 1 .. 50 )	:= ( others => ' ' );
  DOC_LONGUEUR			: NATURAL		:= 0;
  IGNORE_ARRET			: BOOLEAN		:= FALSE;			--| LOT 5F : TOUCHE I

  procedure LIS			is new FILES.INPUT( CHARACTER );
  procedure ECRIS		is new FILES.OUTPUT( CHARACTER );
  FICHIER			: MENUS.MENU;
  MENU_FICHIER			: constant MENUS.MENU_ID	:= 3;				--| APRES LE MENU DES PROGRAMMES ET LA PLUME


  function IMAGE ( N :NATURAL ) return STRING is
    I				: constant STRING	:= NATURAL'IMAGE( N );
  begin
    return I( 2 .. I'LAST );
  end IMAGE;


  procedure LIGNE ( V :SHORT; S :STRING ) is
  begin
    MOVE_TO( ( H=> 16, V=> V ) );
    DRAW_STRING( S );
  end LIGNE;


  procedure DESSINE is
  begin
    LIGNE(  24, "Bonjour ! Je suis une application charg" & E_AIGU & "e" );
    LIGNE(  42, "depuis l'h" & O_CIRC & "te, lancement num" & E_AIGU & "ro " & IMAGE( COMPTEUR.LANCEMENTS ) & "." );
    LIGNE(  60, "Ma zone : " & IMAGE( NATURAL( MEMORY."/"( MEMORY.FREE_MEM, 1024 ) ) ) & " Ko libres." );
    LIGNE(  90, "Clic dans la fen" & E_CIRC & "tre ou Commande-Q : fin normale." );
    LIGNE( 108, "Case de fermeture : EXIT_TO_SHELL." );
    LIGNE( 126, "Touche E : exception non trait" & E_AIGU & "e." );
    if IGNORE_ARRET then
      LIGNE( 144, "Demande de fin du Bureau : ignor" & E_AIGU & "e (touche I)." );
    else
      LIGNE( 144, "Demande de fin du Bureau : question (touche I)." );
    end if;
    LIGNE( 162, "Commande-O : ouvrir, Commande-S : enregistrer." );
    if NB_DOCS = 0 then
      LIGNE( 192, "Aucun document." );
    else
      LIGNE( 192, "Document : " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
                  & " (" & IMAGE( NB_DOCS ) & " en tout)" );
      LIGNE( 210, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
    end if;
  end DESSINE;


  procedure LIS_FICHIER ( NOM :FILNAM; DOSSIER :FILES.FOLDER ) is			--| LA PREMIERE LIGNE D'UN DOCUMENT (LOT 5D : COMMUNE
    F			: FILES.FILE_TYPE;					--| AUX DOCUMENTS RECUS ET A OUVRIR...)
    C			: CHARACTER;
  begin
    DOC_NOM      := NOM;
    DOC_LONGUEUR := 0;
    FILES.OPEN( F, FILES.IN_FILE, ":" & NOM.S( 1 .. NATURAL( NOM.LEN ) ), "", DOSSIER );
    while DOC_LONGUEUR < DOC_TEXTE'LAST and DOC_LONGUEUR < FILES.SIZE( F ) loop
      LIS( F, C );
      exit when C = ASCII.LF;
      DOC_LONGUEUR := DOC_LONGUEUR + 1;
      DOC_TEXTE( DOC_LONGUEUR ) := C;
    end loop;
    FILES.CLOSE( F );
  end LIS_FICHIER;


  procedure OUVRIR is								--| LOT 5D : LE DIALOGUE STANDARD D'OUVERTURE, LES
    use STANDARD_FILE;							--| DOCUMENTS TEXT SEULEMENT
    REPONSE		: SF_REPLY;
  begin
    SF_GET_FILE( ( H=> 0, V=> 0 ), "", SYSTEM.NULL_ADDRESS, 1, ( others => "TEXT" ), SYSTEM.NULL_ADDRESS, REPONSE );
    if REPONSE.GOOD then
      LIS_FICHIER( REPONSE.F_NAME, REPONSE.F_FOLDER );
      NB_DOCS := 1;
    end if;
  end OUVRIR;


  procedure ENREGISTRER is							--| LOT 5D : LE DIALOGUE STANDARD D'ENREGISTREMENT ;
    use STANDARD_FILE;							--| UN FICHIER REMPLACE EST D'ABORD DETRUIT, PUIS LE
    REPONSE		: SF_REPLY;						--| DOCUMENT EST ECRIT (TYPE TEXT, CREATEUR BJOR)
    SALUT		: constant STRING	:= "Bonjour de Kalinda.";
  begin
    if NB_DOCS = 0 then
      SF_PUT_FILE( ( H=> 0, V=> 0 ), "Enregistrer le texte sous :", "Salutation", SYSTEM.NULL_ADDRESS, REPONSE );
    else
      SF_PUT_FILE( ( H=> 0, V=> 0 ), "Enregistrer le texte sous :",
                   "Copie de " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) ), SYSTEM.NULL_ADDRESS, REPONSE );
    end if;
    if not REPONSE.GOOD then
      return;
    end if;
    if NB_DOCS = 0 then
      DOC_TEXTE( 1 .. SALUT'LENGTH ) := SALUT;
      DOC_LONGUEUR := SALUT'LENGTH;
    end if;
    declare
      NOM		: constant STRING	:= ":" & REPONSE.F_NAME.S( 1 .. NATURAL( REPONSE.F_NAME.LEN ) );
      DOSSIER	: FILES.FOLDER		:= REPONSE.F_FOLDER;
      F		: FILES.FILE_TYPE;
      FI		: FILES.FINFO;
    begin
      if REPONSE.REPLACING then
        FILES.CAT_DELETE( NOM, DOSSIER );
      end if;
      FILES.CREATE( NOM, DOSSIER );
      FILES.OPEN( F, FILES.OUT_FILE, NOM, "", DOSSIER );
      for I in 1 .. DOC_LONGUEUR loop
        ECRIS( F, DOC_TEXTE( I ) );
      end loop;
      ECRIS( F, ASCII.LF );
      FILES.CLOSE( F );
      FILES.GET_F_INFO( NOM, DOSSIER, FI );
      FI.FILETYPE := "TEXT";
      FI.CREATOR  := "BJOR";
      FILES.SET_F_INFO( NOM, DOSSIER, FI );
      FILES.FLUSH_VOL( FILES.PARVOL( DOSSIER ) );
    end;
    DOC_NOM := REPONSE.F_NAME;
    NB_DOCS := 1;
  end ENREGISTRER;


  procedure LIS_DOCUMENTS is							--| LES DOCUMENTS TRANSMIS PAR LE BUREAU : LE
    MESSAGE			: APP_MESSAGE	renames MESSAGE_RECU;			--| PREMIER EST LU (UNE LIGNE), TOUS SONT
    DOC				: APP_FILE;					--| MARQUES TRAITES
  begin
    COUNT_APP_FILES( MESSAGE, NB_DOCS );
    for I in 1 .. NB_DOCS loop
      GET_APP_FILES( I, DOC );
        if I = 1 then
          LIS_FICHIER( DOC.F_NAME, DOC.F_FOLDER );
        end if;
      CLR_APP_FILES( I );
    end loop;
  end LIS_DOCUMENTS;


  procedure COMMANDE ( C :MENUS.COORD ) is						--| FICHIER : OUVRIR..., ENREGISTRER SOUS... (LOT 5D),
    use MENUS;									--| QUITTER (FIN NORMALE)
  begin
    HILITE_MENU( 0 );
    if C.MI = MENU_FICHIER then
      case C.LI is
        when 1 => OUVRIR;
        when 2 => ENREGISTRER;
        when 4 => FINI := TRUE;
        when others => null;
      end case;
      if not FINI then
        SET_PORT( PORT_OF( W ) );
        INVAL_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
      end if;
    end if;
  end COMMANDE;


  procedure EXCEPTION_VOLONTAIRE ( TOUCHE :LONG ) is
    type TABLE			is array ( 1 .. 3 ) of NATURAL;
    T				: TABLE			:= ( others=> 0 );
  begin
    T( INTEGER( TOUCHE mod 256 ) ) := 1;							--| UN INDICE HORS DES BORNES : CONSTRAINT_ERROR
  end EXCEPTION_VOLONTAIRE;


  procedure QUESTION_ARRET is								--| LOT 5F : LE BUREAU DEMANDE LA FIN (ETEINDRE) ; IL
    use DIALOGS;									--| A MIS BONJOUR DEVANT. OK : FIN NORMALE ;
    DLG			: DIALOG;							--| ANNULER : BONJOUR RESTE, ET LE BUREAU RENONCE
    ITEM		: ITEM_NUM;							--| A ETEINDRE
  begin
    PARAM_TEXT( "Bonjour va se terminer : KALINDA s'" & E_AIGU & "teint. OK : quitter. Annuler : ne pas " & E_AIGU & "teindre." );
    DLG := GET_NEW_DIALOG( -2 );
    DRAW_DIALOG( DLG );
    TOOL_UTILS.PLOT_ICON( ( ( H=> 20, V=> 10 ), ( H=> 52, V=> 42 ) ), TOOL_UTILS.GET_ICON( TOOL_UTILS.CAUTION_ICON_ID ) );
    ITEM := MODAL_DIALOG( DLG );
    DISPOSE_DIALOG( DLG );
    if ITEM = OK then
      FINI := TRUE;
    else
      CANCEL_SHUTDOWN;
      SET_PORT( PORT_OF( W ) );
    end if;
  end QUESTION_ARRET;


  procedure IMPRIME is									--| IMPRIMER : MONTRER DEUX SECONDES CE QUI SERAIT
    WI			: WINDOW;							--| IMPRIME ; LA
  begin
    WI := NEW_WINDOW( ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 190 ) ), "Impression" );	--| BOUCLE D'EVENEMENTS LAISSE TOURNER LES AUTRES
    SET_PORT( PORT_OF( WI ) );								--| PROGRAMMES PENDANT L'ATTENTE (LOT 5A ; UN delay
    declare										--| GARDERAIT LE JETON TOOLBOX)
      FIN			: constant CALENDAR.TIME	:= CALENDAR."+"( EVENTS.TICK_COUNT, 2.0 );
    begin
      loop
        GET_NEXT_EVENT( EVERY_EVENT, E );
        if E.WHAT = UPDATE_EVENT and then TO_WINDOW( E.MESSAGE ) = WI then
          BEGIN_UPDATE( WI );
          LIGNE( 24, "Bonjour imprime " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
                     & " (" & IMAGE( NB_DOCS ) & " document(s)) :" );
          LIGNE( 48, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
          END_UPDATE( WI );
        end if;
        exit when CALENDAR.">="( EVENTS.TICK_COUNT, FIN );
      end loop;
    end;
    DISPOSE_WINDOW( WI );
  end IMPRIME;


begin
  COMPTEUR.LANCEMENTS := COMPTEUR.LANCEMENTS + 1;
  LIS_DOCUMENTS;
  if MESSAGE_RECU = APP_PRINT and NB_DOCS > 0 then					--| IMPRIMER, PUIS FINIR
    IMPRIME;
    return;
  end if;
  FICHIER := MENUS.NEW_MENU( MENU_FICHIER, "Fichier" );
  MENUS.APPEND_MENU( FICHIER, "Ouvrir.../O;Enregistrer sous.../S;#;Quitter/Q" );
  MENUS.INSERT_MENU( FICHIER, MENUS.THE_END );
  MENUS.DRAW_MENU_BAR;
  W := NEW_WINDOW( CADRE, "Bonjour", PROC_ID => DOCUMENT_NO_GROW );				--| SANS CASE DE RETAILLE (LOT 5C)
  SET_PORT( PORT_OF( W ) );

  while not FINI loop
    GET_NEXT_EVENT( EVERY_EVENT, E );
    case E.WHAT is
    when UPDATE_EVENT =>
      if TO_WINDOW( E.MESSAGE ) = W then							--| LES MISES A JOUR DES FENETRES DU BUREAU
        BEGIN_UPDATE( W );									--| ATTENDRONT LE RETOUR AU BUREAU
        ERASE_RECT( PORT_OF( W ).all.all.O.PORT_RECT );					--| LOT 5E : EFFACER AVANT DE TRACER (LIMITE A LA
        DESSINE;										--| REGION A METTRE A JOUR) : LE TEXTE CHANGE
        END_UPDATE( W );
      end if;
    when MOUSE_DOWN =>
      declare
        F			: WINDOW;
        LIEU			: WIN_ZONE;
      begin
        FIND_WINDOW( E.WHERE, F, LIEU );
        if LIEU = IN_MENU then								--| SA BARRE (LE MENU DES PROGRAMMES EST TRAITE PAR
          COMMANDE( MENUS.MENU_SELECT( E.WHERE ) );					--| LE SYSTEME)
        elsif F = W then
          if LIEU = IN_CLOSE then
            if TRACK_GO_AWAY( W, E.WHERE ) then						--| LE SEGMENT LOADER FERMERA LA FENETRE
              EXIT_TO_SHELL;
            end if;
          elsif LIEU = IN_CONTENT then
            FINI := TRUE;
          end if;
        end if;
      end;
    when KEY_DOWN =>
      if E.MODIF( ALT ) then								--| LA TOUCHE COMMANDE
        COMMANDE( MENUS.MENU_KEY( CHAR'VAL( E.VALUE mod 256 ) ) );
      elsif E.VALUE mod 256 = CHARACTER'POS( 'e' ) or E.VALUE mod 256 = CHARACTER'POS( 'E' ) then
        EXCEPTION_VOLONTAIRE( E.VALUE );
      elsif E.VALUE mod 256 = CHARACTER'POS( 'i' ) or E.VALUE mod 256 = CHARACTER'POS( 'I' ) then
        IGNORE_ARRET := not IGNORE_ARRET;						--| LOT 5F : REPONDRE OU NON A LA DEMANDE DE FIN
        INVAL_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
      end if;
    when OPEN_EVENT =>									--| DES DOCUMENTS ARRIVENT (LOT 5B)
      LIS_DOCUMENTS;
      if MESSAGE_RECU = APP_PRINT and NB_DOCS > 0 then
        IMPRIME;
      end if;
      SET_PORT( PORT_OF( W ) );
      INVAL_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
    when STOP_EVENT =>									--| LOT 5F : LA DEMANDE DE FIN DU BUREAU
      if not IGNORE_ARRET then
        QUESTION_ARRET;
      end if;
    when others =>
      null;
    end case;
  end loop;

  DISPOSE_WINDOW( W );
end BONJOUR;
