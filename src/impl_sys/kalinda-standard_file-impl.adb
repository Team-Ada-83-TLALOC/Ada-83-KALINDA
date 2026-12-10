--	Vincent MORIN	Universite de Bretagne Occidentale	2018-2026 Licence CC BY-SA 4.0
--	1	2	3	4	5	6	7	8	9	10	11	12
--
--	STANDARD FILE (LOT 5D) : LES DIALOGUES D'OUVERTURE ET D'ENREGISTREMENT. D'APRES LE PASCAL DE 2009
--	(StandardFile_Pack3_Corps.p) : DEUX LISTES, LES SOUS-DOSSIERS ET LES FICHIERS, SOUS UN EN-TETE QUI DONNE LE
--	DOSSIER COURANT ET DEROULE LE CHEMIN JUSQU'AU BUREAU. CE QUE LE PASCAL N'AVAIT PAS : LA REMONTEE PAR LE CHEMIN,
--	LE DEFILEMENT DES LISTES, LE NIVEAU BUREAU (VOLUMES ET ELEMENTS POSES), "REMPLACER ?", L'INVITE ET LE NOM
--	PROPOSE, LE FILTRE DES FICHIERS ET LES PROCEDURES DE L'APPLICATION (DLG_HOOK, FILTER_PROC).
--	LOT 5E : LE BOUTON EJECTER (LE BUREAU EJECTE, APRES AVOIR FERME LES FENETRES DU VOLUME) ; LES VOLUMES SONT
--	SUIVIS SUR LES EVENEMENTS NULS (EJECTION, DISQUE INSERE) ; LES MODELES SONT INVISIBLES, MONTRES UNE FOIS PLACES.
--	LOT 5F : LES LISTES SONT RELUES QUAND LE CATALOGUE CHANGE (UN AUTRE PROGRAMME, LE BUREAU) ; LE VOLUME D'UN
--	PROGRAMME QUI TOURNE, QUEL QU'IL SOIT, NE S'EJECTE PAS.
--
--	LE CONTEXTE D'UN DIALOGUE EST UNE VARIABLE LOCALE DE L'APPEL (PILE DE LA TACHE DU PROGRAMME) : SON ADRESSE EST
--	DANS LE REF_CON DE LA FENETRE, OU LA RETROUVENT LE FILTRE, LE TRACE DES ITEMS ET LE SUIVI DES BARRES. PLUSIEURS
--	PROGRAMMES PEUVENT AINSI AVOIR CHACUN LEUR DIALOGUE OUVERT.


with UNCHECKED_CONVERSION, CALENDAR, IO_EXCEPTIONS;
with GLOBALES;

separate( KALINDA.STANDARD_FILE )

--======================================================================================================================

		package body		IMPL

--======================================================================================================================
is

  use WINDOWS, CONTROLS, DIALOGS, EVENTS, FILES;


  procedure  SF_PUT_FILE	( WHERE		:POINT;
				  PROMPT		:STRING;
				  ORIG_NAME	:STRING;
				  DLG_HOOK	:ADDRESS;
				  REPLY		:out SF_REPLY
				);
  procedure  SFP_PUT_FILE	( WHERE		:POINT;
				  PROMPT		:STRING;
				  ORIG_NAME	:STRING;
				  DLG_HOOK	:ADDRESS;
				  REPLY		:out SF_REPLY;
				  DLG_ID		:SHORT;
				  FILTER_PROC	:ADDRESS
				);
  procedure  SF_GET_FILE	( WHERE		:POINT;
				  PROMPT		:STRING;
				  FILE_FILTER	:ADDRESS;
				  NUM_TYPES	:SHORT;
				  TYPE_LIST	:SF_TYPE_LIST;
				  DLG_HOOK	:ADDRESS;
				  REPLY		:out SF_REPLY
				);
  procedure  SFP_GET_FILE	( WHERE		:POINT;
				  PROMPT		:STRING;
				  FILE_FILTER	:ADDRESS;
				  NUM_TYPES	:SHORT;
				  TYPE_LIST	:SF_TYPE_LIST;
				  DLG_HOOK	:ADDRESS;
				  REPLY		:out SF_REPLY;
				  DLG_ID		:SHORT;
				  FILTER_PROC	:ADDRESS
				);


  STANDARD_FILE_TOC :constant DISPATCH.TOC ( 0 .. 3 ) := (						--| TABLE DE SAUT
		--	0	A	3
			SF_PUT_FILE'ADDRESS,	SFP_PUT_FILE'ADDRESS,
			SF_GET_FILE'ADDRESS,	SFP_GET_FILE'ADDRESS
				);


--|---------------------------------------------------------------------------------------------------------------------
--|	LE CONTEXTE D'UN DIALOGUE

  MAX_CHEMIN		: constant		:= 16;							--| PROFONDEUR MONTREE PAR LE MENU DU CHEMIN
  MAX_ELEMENTS		: constant		:= 160;							--| ELEMENTS D'UNE LISTE (LES SUIVANTS NE SONT PAS
  MARGE			: constant SHORT	:= 6;							--| MONTRES)
  LARGEUR_BARRE		: constant SHORT	:= 16;
  BLANCS		: constant OS_TYPE	:= ( others => ' ' );

  type ENTREE		is record								--| UN ELEMENT DE LISTE OU DU CHEMIN : SON NOM, ET
			  NOM		: FILNAM;						--| POUR UN DOSSIER, LE DOSSIER LUI-MEME (NO_FOLDER :
			  LIEU		: FOLDER;						--| LE BUREAU) ; POUR UN FICHIER, LE DOSSIER QUI LE
			  GENRE		: OS_TYPE;						--| CONTIENT ET SON TYPE
			end record;
  type ENTREES		is array ( POSITIVE range <> ) of ENTREE;

  type LISTE		is record								--| UNE LISTE AFFICHEE : SES ELEMENTS, LE PREMIER
			  T		: ENTREES( 1 .. MAX_ELEMENTS );				--| MONTRE (HAUT + 1), L'ELEMENT CHOISI (0 : AUCUN),
			  NB		: NATURAL		:= 0;				--| SA BOITE ET SA BARRE DE DEFILEMENT (EN LIGNES)
			  HAUT		: NATURAL		:= 0;
			  CHOIX		: NATURAL		:= 0;
			  VISIBLES	: NATURAL		:= 1;
			  BOITE		: RECT;
			  BARRE		: CONTROL;
			end record;
  subtype NUM_LISTE is ITEM_NUM range FOLDERS_ITEM .. FILES_ITEM;
  type LES_LISTES	is array ( NUM_LISTE ) of LISTE;

  type FENETRES		is array ( 1 .. 8 ) of WINDOW;
  type VOLUMES		is array ( 1 .. 8 ) of VOLUME;					--| LOT 5E : LES VOLUMES EN LIGNE, POUR VOIR UNE
											--| EJECTION OU UNE INSERTION PENDANT LE DIALOGUE

  type CONTEXTE		is record
			  D		: DIALOG;
			  ENREGISTRER	: BOOLEAN;						--| SF_PUT_FILE
			  NB_TYPES	: SHORT;						--| LE FILTRE DE SF_GET_FILE
			  TYPES_VUS	: SF_TYPE_LIST;
			  FILTRE_FICHIERS	: ADDRESS;
			  FILTRE_APPLI	: ADDRESS;						--| FILTER_PROC DE SFP_
			  COURANT		: FOLDER;						--| LE DOSSIER MONTRE (NO_FOLDER : LE BUREAU)
			  CHEMIN		: ENTREES( 1 .. MAX_CHEMIN );				--| DU DOSSIER COURANT (1) AU BUREAU (NB_CHEMIN)
			  NB_CHEMIN	: NATURAL;
			  BOITE_CHEMIN	: RECT;							--| L'ITEM ; RECT_CHEMIN : L'EN-TETE QUI Y EST TRACE
			  RECT_CHEMIN	: RECT;
			  L		: LES_LISTES;
			  LIGNE, HAMPE	: SHORT;						--| HAUTEUR D'UNE LIGNE, HAMPE DE LA POLICE
			  CLIC_TEMPS	: CALENDAR.TIME;					--| LE CLIC PRECEDENT, POUR LE DOUBLE CLIC
			  CLIC_LIEU	: POINT;
			  CLIC_LISTE	: ITEM_NUM;
			  CLIC_INDICE	: NATURAL;
			  OK_ACTIF	: BOOLEAN;						--| ETAT DES BOUTONS ; OK_OUVRE : LE BOUTON
			  OK_OUVRE	: BOOLEAN;						--| D'ENREGISTREMENT DIT "OUVRIR" (UN DOSSIER EST
			  BUREAU_ACTIF	: BOOLEAN;						--| CHOISI)
			  AUTRES		: FENETRES;						--| FENETRES DU PROGRAMME A RETRACER A LA FIN
			  NB_AUTRES	: NATURAL;
			  EJECT_ACTIF	: BOOLEAN;						--| LOT 5E : LE BOUTON EJECTER ; LES VOLUMES EN LIGNE
			  EN_LIGNE	: VOLUMES;						--| AU DERNIER RELEVE ; LE VOLUME DONT L'EJECTION EST
			  NB_EN_LIGNE	: NATURAL;						--| DEMANDEE AU BUREAU
			  EJECTION	: VOLUME;
			  VERSION_VUE	: NATURAL;						--| LOT 5F : LA VERSION DU CATALOGUE DES LISTES MONTREES
			end record;
  type A_CONTEXTE	is access CONTEXTE;

  function VERS_HDL is new UNCHECKED_CONVERSION ( ADDRESS, MEMORY.HDL );
  function VERS_CONTEXTE	is new UNCHECKED_CONVERSION ( MEMORY.HDL, A_CONTEXTE );
  function VERS_CONTROLE	is new UNCHECKED_CONVERSION ( MEMORY.HDL, CONTROL );
  function VERS_FENETRE	is new UNCHECKED_CONVERSION ( MEMORY.HDL, WINDOW );

  ADR_TRACE		: ADDRESS;								--| LA PROCEDURE DE TRACE DES ITEMS UTILISATEUR : LE
											--| DIALOG MANAGER L'APPELLE PAR H.all


  function CONTEXTE_DE ( W :WINDOW ) return A_CONTEXTE is
  begin
    return VERS_CONTEXTE( GET_W_REF_CON( W ) );
  end CONTEXTE_DE;

  function NOM_DE ( N :FILNAM ) return STRING is
  begin
    return N.S( 1 .. NATURAL( N.LEN ) );
  end NOM_DE;

  function EN_FILNAM ( S :STRING ) return FILNAM is
    N		: FILNAM;
    LG		: NATURAL		:= S'LENGTH;
  begin
    if LG > N.S'LENGTH then LG := N.S'LENGTH; end if;
    N.S := ( others => ' ' );
    N.S( 1 .. LG ) := S( S'FIRST .. S'FIRST + LG - 1 );
    N.LEN := UBYTE( LG );
    return N;
  end EN_FILNAM;

  procedure PRENDS_PORT ( C :A_CONTEXTE ) is							--| LE PORT DU DIALOGUE, SANS DECOUPE (LE DIALOG
    P		: constant GRAF_PORT	:= PORT_OF( C.D.all.all.E.WIN );			--| MANAGER LAISSE CELLE DU DERNIER ITEM TOUCHE)
  begin
    SET_PORT( P );
    CLIP_RECT( P.all.all.O.PORT_RECT );
  end PRENDS_PORT;

  function BOUTON ( C :A_CONTEXTE; I :ITEM_NUM ) return CONTROL is
    TYP		: ITEM_TYPE;
    EN		: BOOLEAN;
    H		: MEMORY.HDL;
    B		: RECT;
  begin
    GET_D_ITEM( C.D, I, TYP, EN, H, B );
    return VERS_CONTROLE( H );
  end BOUTON;


--|---------------------------------------------------------------------------------------------------------------------
--|	TRACES

  function LIGNE_DE ( C :A_CONTEXTE; B :RECT; RANG :NATURAL ) return RECT is			--| LE RECTANGLE DE LA LIGNE RANG (0 EN HAUT) DANS
    HAUT		: constant SHORT	:= B.TOP_LEFT.V + 1 + SHORT( RANG ) * C.LIGNE;		--| LA BOITE B
  begin
    return ( TOP_LEFT=> ( H=> B.TOP_LEFT.H + 1, V=> HAUT ),
	     BOT_RIGHT=> ( H=> B.BOT_RIGHT.H - 1, V=> HAUT + C.LIGNE ) );
  end LIGNE_DE;

  procedure OMBRE ( R :RECT ) is								--| CADRE ET OMBRE PORTEE, COMME UN MENU DEROULANT
  begin
    FRAME_RECT( R );
    MOVE_TO( ( H=> R.BOT_RIGHT.H, V=> R.TOP_LEFT.V + 2 ) );
    LINE_TO( ( H=> R.BOT_RIGHT.H, V=> R.BOT_RIGHT.V ) );
    LINE_TO( ( H=> R.TOP_LEFT.H + 2, V=> R.BOT_RIGHT.V ) );
  end OMBRE;

  procedure TRACE_CHEMIN ( C :A_CONTEXTE ) is							--| L'EN-TETE : LE NOM DU DOSSIER COURANT, ENCADRE
    B		: constant RECT		:= C.BOITE_CHEMIN;				--| ET OMBRE, AVEC UN TRIANGLE : IL DEROULE LE CHEMIN
    NOM		: constant STRING	:= NOM_DE( C.CHEMIN( 1 ).NOM );
    R		: RECT;
    X		: SHORT;
  begin
    ERASE_RECT( B );
    R.TOP_LEFT  := B.TOP_LEFT;
    R.BOT_RIGHT := ( H=> B.TOP_LEFT.H + STRING_WIDTH( NOM ) + 3 * MARGE + 8,
		     V=> B.TOP_LEFT.V + C.LIGNE + 2 );
    if R.BOT_RIGHT.H > B.BOT_RIGHT.H - 1 then
      R.BOT_RIGHT.H := B.BOT_RIGHT.H - 1;
    end if;
    OMBRE( R );
    MOVE_TO( ( H=> R.TOP_LEFT.H + MARGE, V=> R.TOP_LEFT.V + 1 + C.HAMPE ) );
    DRAW_STRING( NOM );
    X := R.BOT_RIGHT.H - MARGE - 8;
    for K in 0 .. 3 loop
      MOVE_TO( ( H=> X + SHORT( K ), V=> R.TOP_LEFT.V + C.LIGNE / 2 - 1 + SHORT( K ) ) );
      LINE( 6 - 2 * SHORT( K ), 0 );
    end loop;
    C.RECT_CHEMIN := R;
  end TRACE_CHEMIN;

  procedure TRACE_LISTE ( C :A_CONTEXTE; K :NUM_LISTE ) is					--| LES NOMS VISIBLES, LE CHOISI EN INVERSE ; LES
    LS		: LISTE renames C.L( K );						--| FICHIERS D'UN ENREGISTREMENT SONT GRISES
    B		: constant RECT		:= LS.BOITE;
    R		: RECT			:= B;
    N		: NATURAL;
  begin
    ERASE_RECT( B );
    FRAME_RECT( B );
    for RANG in 0 .. LS.VISIBLES - 1 loop
      N := LS.HAUT + RANG + 1;
      exit when N > LS.NB;
      MOVE_TO( ( H=> B.TOP_LEFT.H + MARGE, V=> B.TOP_LEFT.V + 1 + SHORT( RANG ) * C.LIGNE + C.HAMPE ) );
      DRAW_STRING( NOM_DE( LS.T( N ).NOM ) );
      if N = LS.CHOIX then
        INVERT_RECT( LIGNE_DE( C, B, RANG ) );
      end if;
    end loop;
    if K = FILES_ITEM and C.ENREGISTRER then
      INSET_RECT( R, ( H=> 1, V=> 1 ) );
      PEN_MODE( SRC_BIC );
      PEN_PAT( PAT_GRAY );
      PAINT_RECT( R );
      PEN_NORMAL;
    end if;
  end TRACE_LISTE;

  procedure TRACE_ITEM ( THE_WINDOW :WINDOW; ITEM_NO :ITEM_NUM ) is				--| APPELEE PAR DRAW_DIALOG (MISE A JOUR), DECOUPE
    C		: constant A_CONTEXTE	:= CONTEXTE_DE( THE_WINDOW );			--| SUR L'ITEM DEJA POSEE
  begin
    if ITEM_NO = PATH_ITEM then
      TRACE_CHEMIN( C );
    elsif ITEM_NO in NUM_LISTE then
      TRACE_LISTE( C, ITEM_NO );
    end if;
  end TRACE_ITEM;

  procedure REDESSINE_LISTE ( C :A_CONTEXTE; K :NUM_LISTE ) is					--| TRACE IMMEDIAT, HORS MISE A JOUR
  begin
    PRENDS_PORT( C );
    CLIP_RECT( C.L( K ).BOITE );
    TRACE_LISTE( C, K );
    PRENDS_PORT( C );
  end REDESSINE_LISTE;


--|---------------------------------------------------------------------------------------------------------------------
--|	LE RELEVE D'UN DOSSIER

  procedure AJOUTE ( LS :in out LISTE; NOM :FILNAM; LIEU :FOLDER; GENRE :OS_TYPE ) is
  begin
    if LS.NB < LS.T'LAST then
      LS.NB := LS.NB + 1;
      LS.T( LS.NB ) := ( NOM, LIEU, GENRE );
    end if;
  end AJOUTE;

  function MONTRE_FICHIER ( C :A_CONTEXTE; NOM :FILNAM; FI :FINFO; LIEU :FOLDER ) return BOOLEAN is --| LES TYPES DEMANDES (NUM_TYPES < 0 : TOUS), PUIS
    TROUVE		: BOOLEAN		:= FALSE;					--| LE FILTRE DE L'APPLICATION (VRAI : MONTRER)
  begin
    if C.NB_TYPES >= 0 then
      for K in C.TYPES_VUS'RANGE loop
        exit when K >= INTEGER( C.NB_TYPES );
        if FI.FILETYPE = C.TYPES_VUS( K ) then
	TROUVE := TRUE;
        end if;
      end loop;
      if not TROUVE then
        return FALSE;
      end if;
    end if;
    if C.FILTRE_FICHIERS /= NULL_ADDRESS then
      declare
        function FILTRE ( NAME :FILNAM; INFO :FINFO; DOSSIER :FOLDER ) return BOOLEAN;
        pragma INTERFACE( ADA, FILTRE );
        for FILTRE use at C.FILTRE_FICHIERS;
      begin
        return FILTRE( NOM, FI, LIEU );
      end;
    end if;
    return TRUE;
  end MONTRE_FICHIER;

  procedure EXAMINE ( C :A_CONTEXTE; F :FOLDER; RACINE, BUREAU :BOOLEAN ) is			--| LES ELEMENTS DU DOSSIER F (ORDRE DES NOMS). SONT
    I		: POSITIVE		:= 1;						--| ECARTES : INVISIBLES, CORBEILLE, PARTIES "#NOM" ;
    CI		: CATINFO;								--| DANS UNE RACINE, LES ELEMENTS POSES SUR LE BUREAU,
											--| QUI SONT LES SEULS RETENUS AU NIVEAU BUREAU
    function GARDE ( POSE :BOOLEAN ) return BOOLEAN is
    begin
      return ( BUREAU and POSE ) or ( not BUREAU and not ( RACINE and POSE ) );
    end GARDE;

  begin
    loop
      begin
        CI := GET_CAT_INFO( ":", F, I );
      exception
        when IO_EXCEPTIONS.END_ERROR => exit;
      end;
      declare
        NOM		: constant STRING	:= NOM_DE( CI.NAME );
      begin
        if CI.ELTTYPE = FOLDER_ELT then
	if not CI.FOL_ATTRIBS( INVISIBLE ) and CI.IFOL /= 2 and GARDE( CI.FOL_ATTRIBS( ON_DESK ) ) then
	  begin
	    AJOUTE( C.L( FOLDERS_ITEM ), CI.NAME, ACCESS_FOLDER( ":" & NOM, F ), BLANCS );
	  exception
	    when IO_EXCEPTIONS.NAME_ERROR => null;
	  end;
	end if;
        elsif NOM'LENGTH > 0 and then NOM( NOM'FIRST ) /= '#'
	    and then not CI.FIL_ATTRIBS( INVISIBLE ) and then GARDE( CI.FIL_ATTRIBS( ON_DESK ) ) then
	declare
	  FI		: FINFO;
	begin
	  GET_F_INFO( ":" & NOM, F, FI );
	  if C.ENREGISTRER or else MONTRE_FICHIER( C, CI.NAME, FI, F ) then
	    AJOUTE( C.L( FILES_ITEM ), CI.NAME, F, FI.FILETYPE );
	  end if;
	exception
	  when IO_EXCEPTIONS.NAME_ERROR => null;
	end;
        end if;
      end;
      I := I + 1;
    end loop;
  end EXAMINE;

  procedure RELEVE ( C :A_CONTEXTE ) is								--| LE CHEMIN ET LES DEUX LISTES DU DOSSIER COURANT ;
    V		: VOLUME;								--| AU BUREAU : LES VOLUMES EN LIGNE, PUIS LES
    N		: FILNAM;								--| ELEMENTS POSES SUR LE BUREAU
    RACINE		: BOOLEAN		:= FALSE;
  begin
    for K in NUM_LISTE loop
      C.L( K ).NB	 := 0;
      C.L( K ).HAUT	 := 0;
      C.L( K ).CHOIX := 0;
    end loop;
    C.NB_CHEMIN   := 0;
    C.CLIC_INDICE := 0;
    if C.COURANT = NO_FOLDER then
      V := FIRST_VOLUME;
      while V /= NO_VOLUME loop
        if not GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) then
	NAME_OF_VOL( V, N );
	AJOUTE( C.L( FOLDERS_ITEM ), N, ROOT_FOLDER( V ), BLANCS );
        end if;
        V := NEXT_VOL( V );
      end loop;
      V := FIRST_VOLUME;
      while V /= NO_VOLUME loop
        if not GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) then
	EXAMINE( C, ROOT_FOLDER( V ), TRUE, TRUE );
        end if;
        V := NEXT_VOL( V );
      end loop;
    else
      declare										--| LE CHEMIN : CHAQUE DOSSIER PUIS SON PARENT, JUSQU'A
        X		: FOLDER		:= C.COURANT;				--| LA RACINE OU A UN DOSSIER POSE SUR LE BUREAU
      begin
        while C.NB_CHEMIN < MAX_CHEMIN - 1 loop
	declare
	  CI		: constant CATINFO	:= GET_CAT_INFO( ":", X );
	begin
	  N := CI.NAME;
	  if CI.IFOL = 1 then
	    NAME_OF_VOL( PARVOL( X ), N );
	  end if;
	  if C.NB_CHEMIN = 0 then
	    RACINE := ( CI.IFOL = 1 );
	  end if;
	  C.NB_CHEMIN := C.NB_CHEMIN + 1;
	  C.CHEMIN( C.NB_CHEMIN ) := ( N, X, BLANCS );
	  exit when CI.IFOL = 1 or else CI.FOL_ATTRIBS( ON_DESK );
	end;
	X := ACCESS_FOLDER( "::", X );
        end loop;
      exception
        when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR => null;
      end;
      EXAMINE( C, C.COURANT, RACINE, FALSE );
    end if;
    C.NB_CHEMIN := C.NB_CHEMIN + 1;
    C.CHEMIN( C.NB_CHEMIN ) := ( EN_FILNAM( "Bureau" ), NO_FOLDER, BLANCS );
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR | IO_EXCEPTIONS.USE_ERROR =>	--| VOLUME DEVENU ILLISIBLE : CE QUI A ETE RELEVE
      C.NB_CHEMIN := C.NB_CHEMIN + 1;
      C.CHEMIN( C.NB_CHEMIN ) := ( EN_FILNAM( "Bureau" ), NO_FOLDER, BLANCS );
  end RELEVE;

  procedure REGLE_BARRE ( LS :in out LISTE ) is							--| BORNES ET VALEUR (EN LIGNES) ; INACTIVE SI TOUT
    MAXI		: NATURAL		:= 0;						--| EST VISIBLE
  begin
    if LS.NB > LS.VISIBLES then
      MAXI := LS.NB - LS.VISIBLES;
    end if;
    if LS.HAUT > MAXI then
      LS.HAUT := MAXI;
    end if;
    SET_CTL_MAX( LS.BARRE, SHORT( MAXI ) );
    SET_CTL_VALUE( LS.BARRE, SHORT( LS.HAUT ) );
    if MAXI = 0 then
      HILITE_CONTROL( LS.BARRE, INACTIVE );
    else
      HILITE_CONTROL( LS.BARRE, NOTHING );
    end if;
  end REGLE_BARRE;

  procedure ALLER ( C :A_CONTEXTE; F :FOLDER ) is						--| MONTRER LE DOSSIER F (NO_FOLDER : LE BUREAU) ;
  begin												--| L'EN-TETE ET LES LISTES SE RETRACENT A LA MISE A
    C.COURANT := F;										--| JOUR SUIVANTE
    RELEVE( C );
    PRENDS_PORT( C );
    for K in NUM_LISTE loop
      REGLE_BARRE( C.L( K ) );
      INVAL_RECT( C.L( K ).BOITE );
    end loop;
    INVAL_RECT( C.BOITE_CHEMIN );
  end ALLER;


--|---------------------------------------------------------------------------------------------------------------------
--|	LES ACTIONS DE LA SOURIS

  procedure ACTION_BARRE ( BARRE :CONTROL; ZC :CONTROL_PART ) is				--| ACTION DE TRACK_CONTROL : UNE LIGNE PAR FLECHE,
    C		: constant A_CONTEXTE	:= CONTEXTE_DE( WINDOW_OF( BARRE ) );		--| UNE PAGE (MOINS UNE LIGNE) PAR CLIC DANS LA BARRE
    K		: NUM_LISTE		:= FOLDERS_ITEM;
    PAS		: INTEGER		:= 0;
    NOUVEAU		: INTEGER;
  begin
    if BARRE = C.L( FILES_ITEM ).BARRE then
      K := FILES_ITEM;
    end if;
    case ZC is
      when UP_ARROW => PAS := -1;
      when DOWN_ARROW	=> PAS := 1;
      when PAGE_UP	=> PAS := 1 - C.L( K ).VISIBLES;
      when PAGE_DOWN	=> PAS := C.L( K ).VISIBLES - 1;
      when others	=> null;
    end case;
    NOUVEAU := C.L( K ).HAUT + PAS;
    if NOUVEAU > INTEGER( GET_CTL_MAX( BARRE ) ) then
      NOUVEAU := INTEGER( GET_CTL_MAX( BARRE ) );
    end if;
    if NOUVEAU < 0 then
      NOUVEAU := 0;
    end if;
    if NOUVEAU /= C.L( K ).HAUT then
      C.L( K ).HAUT := NOUVEAU;
      SET_CTL_VALUE( BARRE, SHORT( NOUVEAU ) );
      REDESSINE_LISTE( C, K );
    end if;
  end ACTION_BARRE;

  procedure SUIT_BARRE ( C :A_CONTEXTE; K :NUM_LISTE; P :POINT ) is				--| LE CURSEUR TIRE DONNE DIRECTEMENT LA PREMIERE
  begin												--| LIGNE MONTREE
    if TRACK_CONTROL( C.L( K ).BARRE, P, ACTION_BARRE'ADDRESS ) = THUMB then
      C.L( K ).HAUT := NATURAL( GET_CTL_VALUE( C.L( K ).BARRE ) );
      REDESSINE_LISTE( C, K );
    end if;
  end SUIT_BARRE;

  function CLIC_LISTE ( C :A_CONTEXTE; K :NUM_LISTE; P :POINT; EVT :EVENT_RECORD ) return BOOLEAN is	--| CHOISIR LA LIGNE TOUCHEE (SOUS LA DERNIERE :
    LS		: LISTE renames C.L( K );						--| AUCUNE) ; UN SEUL CHOIX DANS LES DEUX LISTES.
    RANG		: constant INTEGER	:= INTEGER( ( P.V - LS.BOITE.TOP_LEFT.V - 1 ) / C.LIGNE );	--| VRAI POUR UN DOUBLE CLIC (MEME LIGNE, MOINS DE 4
    N		: NATURAL		:= 0;						--| POINTS ET DU DELAI DE DOUBLE CLIC)
    AUTRE		: NUM_LISTE		:= FOLDERS_ITEM;
    DOUBLE		: BOOLEAN;
  begin
    if K = FOLDERS_ITEM then
      AUTRE := FILES_ITEM;
    end if;
    if RANG >= 0 and RANG < LS.VISIBLES and LS.HAUT + RANG + 1 <= LS.NB then
      N := LS.HAUT + RANG + 1;
    end if;
    DOUBLE := N /= 0 and then C.CLIC_LISTE = K and then C.CLIC_INDICE = N
	    and then CALENDAR."-"( EVT.TIME, C.CLIC_TEMPS ) <= GET_DBL_TIME
	    and then abs( EVT.WHERE.H - C.CLIC_LIEU.H ) < 4 and then abs( EVT.WHERE.V - C.CLIC_LIEU.V ) < 4;
    C.CLIC_TEMPS  := EVT.TIME;
    C.CLIC_LIEU   := EVT.WHERE;
    C.CLIC_LISTE  := K;
    C.CLIC_INDICE := N;
    if C.L( AUTRE ).CHOIX /= 0 then
      C.L( AUTRE ).CHOIX := 0;
      REDESSINE_LISTE( C, AUTRE );
    end if;
    if LS.CHOIX /= N then
      LS.CHOIX := N;
      REDESSINE_LISTE( C, K );
    end if;
    if DOUBLE then
      C.CLIC_INDICE := 0;
    end if;
    return DOUBLE;
  end CLIC_LISTE;

  procedure MENU_CHEMIN ( C :A_CONTEXTE ) is							--| L'EN-TETE DEROULE LE CHEMIN (LE DOSSIER COURANT
    P		: constant GRAF_PORT	:= PORT_OF( C.D.all.all.E.WIN );			--| EN HAUT, LE BUREAU EN BAS), SUIVI TANT QUE LE
    R		: RECT;									--| BOUTON EST ENFONCE ; RELACHE SUR UN AUTRE DOSSIER :
    INTERIEUR		: RECT;									--| Y ALLER. LE MENU EST TRACE DANS LE DIALOGUE, QUI
    LARGEUR		: SHORT			:= C.RECT_CHEMIN.BOT_RIGHT.H - C.RECT_CHEMIN.TOP_LEFT.H;	--| EST RETRACE ENSUITE
    MONTRES		: NATURAL		:= C.NB_CHEMIN;
    CHOIX, VU		: NATURAL		:= 0;
    M		: POINT;
  begin
    PRENDS_PORT( C );
    for K in 1 .. C.NB_CHEMIN loop
      if STRING_WIDTH( NOM_DE( C.CHEMIN( K ).NOM ) ) + 3 * MARGE + 8 > LARGEUR then
        LARGEUR := STRING_WIDTH( NOM_DE( C.CHEMIN( K ).NOM ) ) + 3 * MARGE + 8;
      end if;
    end loop;
    while MONTRES > 1
	and then C.RECT_CHEMIN.TOP_LEFT.V + SHORT( MONTRES ) * C.LIGNE + 4 > P.all.all.O.PORT_RECT.BOT_RIGHT.V loop
      MONTRES := MONTRES - 1;
    end loop;
    R.TOP_LEFT  := C.RECT_CHEMIN.TOP_LEFT;
    R.BOT_RIGHT := ( H=> R.TOP_LEFT.H + LARGEUR, V=> R.TOP_LEFT.V + SHORT( MONTRES ) * C.LIGNE + 2 );
    INTERIEUR := R;
    INSET_RECT( INTERIEUR, ( H=> 1, V=> 1 ) );
    ERASE_RECT( ( TOP_LEFT=> R.TOP_LEFT, BOT_RIGHT=> ( H=> R.BOT_RIGHT.H + 1, V=> R.BOT_RIGHT.V + 1 ) ) );
    OMBRE( R );
    for K in 1 .. MONTRES loop
      MOVE_TO( ( H=> R.TOP_LEFT.H + MARGE, V=> R.TOP_LEFT.V + 1 + SHORT( K - 1 ) * C.LIGNE + C.HAMPE ) );
      DRAW_STRING( NOM_DE( C.CHEMIN( K ).NOM ) );
    end loop;
    loop
      M  := GLOBAL_TO_LOCAL( GET_MOUSE );
      VU := 0;
      if PT_IN_RECT( M, INTERIEUR ) then
        VU := NATURAL( ( M.V - INTERIEUR.TOP_LEFT.V ) / C.LIGNE ) + 1;
        if VU > MONTRES then
	VU := 0;
        end if;
      end if;
      if VU /= CHOIX then
        if CHOIX /= 0 then
	INVERT_RECT( LIGNE_DE( C, R, CHOIX - 1 ) );
        end if;
        if VU /= 0 then
	INVERT_RECT( LIGNE_DE( C, R, VU - 1 ) );
        end if;
        CHOIX := VU;
      end if;
      exit when not STILL_DOWN;
      delay 0.02;
    end loop;
    ERASE_RECT( ( TOP_LEFT=> R.TOP_LEFT, BOT_RIGHT=> ( H=> R.BOT_RIGHT.H + 1, V=> R.BOT_RIGHT.V + 1 ) ) );	--| EFFACER LE MENU ET SON OMBRE
    INVAL_RECT( P.all.all.O.PORT_RECT );
    if CHOIX > 1 then
      ALLER( C, C.CHEMIN( CHOIX ).LIEU );
    end if;
  end MENU_CHEMIN;

  procedure CLIC ( C :A_CONTEXTE; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN ) is	--| LES CLICS QUE LE DIALOG MANAGER NE TRAITE PAS :
    P		: POINT;								--| EN-TETE, BARRES, LISTES. LES BOUTONS ET LE NOM
    CTL		: CONTROL;								--| LUI RESTENT
    ZC		: CONTROL_PART;
  begin
    ITEM_HIT := PATH_ITEM;
    GOT	   := FALSE;
    PRENDS_PORT( C );
    P := GLOBAL_TO_LOCAL( EVT.WHERE );
    if PT_IN_RECT( P, C.RECT_CHEMIN ) then
      MENU_CHEMIN( C );
      GOT := TRUE;
      return;
    end if;
    FIND_CONTROL( P, C.D.all.all.E.WIN, CTL, ZC );
    if ZC /= NOTHING then
      for K in NUM_LISTE loop
        if CTL = C.L( K ).BARRE then
	if ZC /= INACTIVE then
	  SUIT_BARRE( C, K, P );
	end if;
	ITEM_HIT := K;
	GOT      := TRUE;
	return;
        end if;
      end loop;
    end if;
    for K in NUM_LISTE loop
      if PT_IN_RECT( P, C.L( K ).BOITE ) then
        ITEM_HIT := K;
        GOT      := TRUE;
        if K = FOLDERS_ITEM or not C.ENREGISTRER then
	if CLIC_LISTE( C, K, P, EVT ) then
	  if K = FOLDERS_ITEM then
	    ALLER( C, C.L( K ).T( C.L( K ).CHOIX ).LIEU );
	  else
	    ITEM_HIT := OPEN_ITEM;
	  end if;
	end if;
        end if;
        return;
      end if;
    end loop;
  end CLIC;

  procedure CLIGNE_OK ( C :A_CONTEXTE ) is
  begin
    HILITE_CONTROL( BOUTON( C, OPEN_ITEM ), BUTTON_OR_BOX );
    delay 0.1;
    HILITE_CONTROL( BOUTON( C, OPEN_ITEM ), NOTHING );
  end CLIGNE_OK;

  procedure TOUCHE ( C :A_CONTEXTE; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN ) is --| RETOUR OU ENTREE : LE BOUTON PAR DEFAUT S'IL EST
    CAR		: constant CHARACTER	:= CHARACTER'VAL( EVT.VALUE mod 256 );		--| ACTIF. LE NOM (ENREGISTRER) : PAS DE ":", 31
    TEH		: TEXT_EDIT.TE_HDL	:= C.D.all.all.E.TEXT_H;			--| CARACTERES AU PLUS ; LA FRAPPE OTE LE CHOIX D'UN
  begin												--| DOSSIER
    ITEM_HIT := PATH_ITEM;
    GOT	   := TRUE;
    if CAR = ASCII.CR or CAR = ASCII.ETX then
      if C.OK_ACTIF then
        PRENDS_PORT( C );
        CLIGNE_OK( C );
        ITEM_HIT := OPEN_ITEM;
      end if;
      return;
    end if;
    if not C.ENREGISTRER or EVT.MODIF( ALT ) or CAR = ':' then
      return;
    end if;
    ITEM_HIT := NAME_ITEM;
    declare
      TER		: TEXT_EDIT.TE_REC renames C.D.all.all.E.TEXT_H.all.all.E;
    begin
      if CHARACTER'POS( CAR ) >= 32 and CAR /= ASCII.DEL
         and NATURAL( TER.TE_LENGTH ) - ( NATURAL( TER.SEL_END ) - NATURAL( TER.SEL_START ) ) >= 31 then
        return;
      end if;
    end;
    PRENDS_PORT( C );										--| COMME DIALOG_SELECT, MAIS AUSSI POUR LA
    TEXT_EDIT.TE_KEY( CHAR( CAR ), TEH );							--| REPETITION (AUTO_KEY)
    if C.L( FOLDERS_ITEM ).CHOIX /= 0 then
      C.L( FOLDERS_ITEM ).CHOIX := 0;
      REDESSINE_LISTE( C, FOLDERS_ITEM );
    end if;
  end TOUCHE;

  procedure AUTRE_FENETRE ( C :A_CONTEXTE; W :WINDOW ) is					--| LA MISE A JOUR D'UNE AUTRE FENETRE DU PROGRAMME
  begin												--| EST VIDEE (SINON ELLE REVIENDRAIT SANS CESSE) ET
    if W /= NO_WINDOW then									--| LA FENETRE SERA RETRACEE A LA FIN DU DIALOGUE
      BEGIN_UPDATE( W );
      END_UPDATE( W );
      for K in 1 .. C.NB_AUTRES loop
        if C.AUTRES( K ) = W then
	return;
        end if;
      end loop;
      if C.NB_AUTRES < C.AUTRES'LAST then
        C.NB_AUTRES := C.NB_AUTRES + 1;
        C.AUTRES( C.NB_AUTRES ) := W;
      end if;
    end if;
  end AUTRE_FENETRE;

  procedure RELEVE_VOLUMES ( C :A_CONTEXTE; VUS :out VOLUMES; NB :out NATURAL ) is		--| LOT 5E : LES VOLUMES EN LIGNE, DANS L'ORDRE DE FILES
    V		: VOLUME		:= FIRST_VOLUME;
    N		: NATURAL		:= 0;
  begin
    VUS := ( others => NO_VOLUME );
    while V /= NO_VOLUME loop
      if not GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) and N < VUS'LAST then
        N := N + 1;
        VUS( N ) := V;
      end if;
      V := NEXT_VOL( V );
    end loop;
    NB := N;
  end RELEVE_VOLUMES;

  procedure RELIS ( C :A_CONTEXTE ) is								--| LOT 5F : LE CATALOGUE A CHANGE PENDANT LE DIALOGUE :
    HAUTS		: array ( NUM_LISTE ) of NATURAL;						--| LE DOSSIER MONTRE EST RELU, LE DEFILEMENT ET LE
    CHOISIS	: array ( NUM_LISTE ) of FILNAM;						--| CHOIX (PAR SON NOM) SONT GARDES. LE DOSSIER MONTRE
    AVEC_CHOIX	: array ( NUM_LISTE ) of BOOLEAN;						--| A DISPARU (DETRUIT, DEPLACE...) : LE BUREAU
  begin
    if C.COURANT /= NO_FOLDER then
      declare
        CI	: constant CATINFO	:= GET_CAT_INFO( ":", C.COURANT );
      begin
        null;
      end;
    end if;
    for K in NUM_LISTE loop
      HAUTS( K )	  := C.L( K ).HAUT;
      AVEC_CHOIX( K ) := C.L( K ).CHOIX /= 0;
      if AVEC_CHOIX( K ) then
        CHOISIS( K ) := C.L( K ).T( C.L( K ).CHOIX ).NOM;
      end if;
    end loop;
    RELEVE( C );
    for K in NUM_LISTE loop
      C.L( K ).HAUT := HAUTS( K );
      if AVEC_CHOIX( K ) then
        for I in 1 .. C.L( K ).NB loop
	if NOM_DE( C.L( K ).T( I ).NOM ) = NOM_DE( CHOISIS( K ) ) then
	  C.L( K ).CHOIX := I;
	  exit;
	end if;
        end loop;
      end if;
    end loop;
    PRENDS_PORT( C );
    for K in NUM_LISTE loop									--| REGLE_BARRE BORNE LE DEFILEMENT A LA NOUVELLE LISTE
      REGLE_BARRE( C.L( K ) );
      INVAL_RECT( C.L( K ).BOITE );
    end loop;
    INVAL_RECT( C.BOITE_CHEMIN );
  exception
    when others => ALLER( C, NO_FOLDER );
  end RELIS;

  procedure SUIT_VOLUMES ( C :A_CONTEXTE; GOT :out BOOLEAN ) is				--| LOT 5E : SUR UN EVENEMENT NUL. UN VOLUME EJECTE
    VUS		: VOLUMES;									--| (PAR LE BUREAU, A LA DEMANDE DU BOUTON EJECTER)
    NB		: NATURAL;									--| OU MONTE (DISQUE INSERE, LE BUREAU LE MONTE) :
  begin												--| RELIRE ; LE DOSSIER MONTRE A DISPARU AVEC SON
    GOT := FALSE;										--| VOLUME : REVENIR AU BUREAU. LOT 5F : LE CATALOGUE
    RELEVE_VOLUMES( C, VUS, NB );								--| A CHANGE (VERSION_CATALOGUE_TOUS) : RELIRE (RELIS)
    if NB /= C.NB_EN_LIGNE or else VUS /= C.EN_LIGNE then
      C.EN_LIGNE	:= VUS;
      C.NB_EN_LIGNE := NB;
      C.EJECTION	:= NO_VOLUME;
      if C.COURANT = NO_FOLDER or else GET_VOL_INFO( PARVOL( C.COURANT ) ).FLAGS( IS_OFFLINE ) then
        ALLER( C, NO_FOLDER );
      end if;
      GOT := TRUE;										--| LA BOUCLE DU DIALOGUE MET LES BOUTONS A JOUR
    end if;
    if GLOBALES.VERSION_CATALOGUE_TOUS /= C.VERSION_VUE then
      C.VERSION_VUE := GLOBALES.VERSION_CATALOGUE_TOUS;
      RELIS( C );
      GOT := TRUE;
    end if;
  end SUIT_VOLUMES;

  function PROGRAMME_SUR ( V :VOLUME ) return BOOLEAN is						--| LOT 5F : UN PROGRAMME QUI TOURNE (CELUI DU DIALOGUE
  begin											--| OU UN AUTRE) A SON FICHIER SUR V : SA PARTIE
    for I in GLOBALES.PROGRAMMES'RANGE loop							--| RESSOURCES Y EST OUVERTE, LE VOLUME NE S'EJECTE PAS
      if NOYAU."/="( GLOBALES.PROGRAMMES( I ).T, NOYAU.NO_TSK )
         and then GLOBALES.GLOBS( NOYAU.GADR( GLOBALES.PROGRAMMES( I ).T ) ).all.VOL_PROGRAMME = V then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end PROGRAMME_SUR;

  function VOLUME_A_EJECTER ( C :A_CONTEXTE ) return VOLUME is					--| LOT 5E : AU BUREAU, LE VOLUME CHOISI DANS LA LISTE
    V		: VOLUME		:= NO_VOLUME;						--| DES DOSSIERS ; AILLEURS, CELUI DU DOSSIER MONTRE.
  begin												--| JAMAIS LE VOLUME DE DEMARRAGE NI CELUI D'UN PROGRAMME
    if C.COURANT = NO_FOLDER then								--| NI UN VOLUME DONT L'EJECTION EST EN COURS
      if C.L( FOLDERS_ITEM ).CHOIX /= 0 then
        V := PARVOL( C.L( FOLDERS_ITEM ).T( C.L( FOLDERS_ITEM ).CHOIX ).LIEU );
      end if;
    else
      V := PARVOL( C.COURANT );
    end if;
    if ( V = GLOBALES.VOLUME_DE_DEMARRAGE or V = C.EJECTION )
       or else PROGRAMME_SUR( V ) or else GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) then
      return NO_VOLUME;
    end if;
    return V;
  exception
    when others => return NO_VOLUME;
  end VOLUME_A_EJECTER;

  procedure FILTRE ( D :DIALOG; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN ) is	--| LE FILTRE DE MODAL_DIALOG : CELUI DE
    C		: constant A_CONTEXTE	:= CONTEXTE_DE( D.all.all.E.WIN );			--| L'APPLICATION (SFP_) D'ABORD. UN EVENEMENT TRAITE
  begin												--| REND UN ITEM : LA BOUCLE DU DIALOGUE MET ALORS LES
    ITEM_HIT := PATH_ITEM;									--| BOUTONS A JOUR
    GOT	   := FALSE;
    if C.FILTRE_APPLI /= NULL_ADDRESS then
      declare
        procedure FILTRE_APPLI ( D :DIALOG; EVT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN );
        pragma INTERFACE( ADA, FILTRE_APPLI );
        for FILTRE_APPLI use at C.FILTRE_APPLI;
        I		: ITEM_ID;
        G		: BOOLEAN;
      begin
        FILTRE_APPLI( D, EVT, I, G );
        if G then
	if I /= NO_ITEM_ID then
	  ITEM_HIT := I;
	end if;
	GOT := TRUE;
	return;
        end if;
      end;
    end if;
    case EVT.WHAT is
      when MOUSE_DOWN		=> CLIC( C, EVT, ITEM_HIT, GOT );
      when KEY_DOWN | AUTO_KEY	=> TOUCHE( C, EVT, ITEM_HIT, GOT );
      when UPDATE_EVENT	=>
        if VERS_FENETRE( EVT.MESSAGE ) /= D.all.all.E.WIN then
	AUTRE_FENETRE( C, VERS_FENETRE( EVT.MESSAGE ) );
	GOT := TRUE;
        end if;
      when NULL_EVENT		=> SUIT_VOLUMES( C, GOT );				--| LOT 5E : MODAL_DIALOG PASSE LES EVENEMENTS NULS
      when others		=> null;
    end case;
  end FILTRE;


--|---------------------------------------------------------------------------------------------------------------------
--|	BOUTONS ET VALIDATION

  procedure MAJ_BOUTONS ( C :A_CONTEXTE ) is							--| OUVRIR : UN DOSSIER OU UN FICHIER CHOISI.
    OUVRE		: constant BOOLEAN	:= C.L( FOLDERS_ITEM ).CHOIX /= 0;		--| ENREGISTRER : UN DOSSIER CHOISI (LE BOUTON DIT
    BUREAU		: constant BOOLEAN	:= C.COURANT /= NO_FOLDER;			--| ALORS "OUVRIR"), OU UN NOM DANS UN DOSSIER.
    ACTIF		: BOOLEAN;								--| BUREAU : SAUF AU BUREAU
    EJECTABLE		: constant BOOLEAN	:= VOLUME_A_EJECTER( C ) /= NO_VOLUME;		--| EJECTER : UN VOLUME QUE L'ON PEUT EJECTER (LOT 5E)
  begin
    if C.ENREGISTRER then
      ACTIF := OUVRE or ( C.COURANT /= NO_FOLDER and C.D.all.all.E.TEXT_H.all.all.E.TE_LENGTH > 0 );
    else
      ACTIF := OUVRE or C.L( FILES_ITEM ).CHOIX /= 0;
    end if;
    PRENDS_PORT( C );
    if C.ENREGISTRER and ( OUVRE /= C.OK_OUVRE ) then
      if OUVRE then
        SET_C_TITLE( BOUTON( C, OPEN_ITEM ), "Ouvrir" );
      else
        SET_C_TITLE( BOUTON( C, OPEN_ITEM ), "Enregistrer" );
      end if;
      C.OK_OUVRE := OUVRE;
    end if;
    if ACTIF /= C.OK_ACTIF then
      if ACTIF then
        HILITE_CONTROL( BOUTON( C, OPEN_ITEM ), NOTHING );
      else
        HILITE_CONTROL( BOUTON( C, OPEN_ITEM ), INACTIVE );
      end if;
      C.OK_ACTIF := ACTIF;
    end if;
    if BUREAU /= C.BUREAU_ACTIF then
      if BUREAU then
        HILITE_CONTROL( BOUTON( C, DESKTOP_ITEM ), NOTHING );
      else
        HILITE_CONTROL( BOUTON( C, DESKTOP_ITEM ), INACTIVE );
      end if;
      C.BUREAU_ACTIF := BUREAU;
    end if;
    if EJECTABLE /= C.EJECT_ACTIF then
      if EJECTABLE then
        HILITE_CONTROL( BOUTON( C, EJECT_ITEM ), NOTHING );
      else
        HILITE_CONTROL( BOUTON( C, EJECT_ITEM ), INACTIVE );
      end if;
      C.EJECT_ACTIF := EJECTABLE;
    end if;
  end MAJ_BOUTONS;

  procedure AVERTIT ( TEXTE :STRING ) is
    INUTILE		: ITEM_ID;
  begin
    PARAM_TEXT( TEXTE );
    INUTILE := CAUTION_ALERT( -1 );
  end AVERTIT;

  function REMPLACER ( NOM :STRING ) return BOOLEAN is						--| COMME LE BUREAU (DEMANDE_REMPLACER) : LE
    DLG		: DIALOG;								--| DIALOGUE -2, OK ET ANNULER, ICONE ATTENTION
    ITEM		: ITEM_NUM;
  begin
    PARAM_TEXT( "Un fichier """ & NOM & """ existe d" & E_AIGU & "j" & A_GRAVE & " dans ce dossier. Le remplacer ?" );
    DLG := GET_NEW_DIALOG( -2 );
    SET_DIALOG_ICON( DLG, TOOL_UTILS.GET_ICON( TOOL_UTILS.CAUTION_ICON_ID ) );					--| LOT 6S : L'ICONE EST CELLE DU DIALOGUE, RETRACEE AVEC LUI
    DRAW_DIALOG( DLG );
    ITEM := MODAL_DIALOG( DLG );
    DISPOSE_DIALOG( DLG );
    return ITEM = OK;
  end REMPLACER;

  procedure NOM_ACCEPTE ( C :A_CONTEXTE; R :in out SF_REPLY; BON :out BOOLEAN ) is			--| LE NOM TAPE : NI "#" EN TETE (PARTIE RESSOURCES),
    TXT		: TOOL_UTILS.STRS.OBJET renames TEXT_EDIT.TE_GET_TEXT( C.D.all.all.E.TEXT_H ).all.all;	--| NI ":" ; UN DOSSIER DE CE NOM EST REFUSE, UN
    NOM		: constant STRING	:= STRING( TXT.T( 1 .. TXT.E ) );		--| FICHIER EST REMPLACE SI L'UTILISATEUR LE VEUT
    CI		: CATINFO;
  begin
    BON := FALSE;
    if NOM'LENGTH = 0 then
      return;
    end if;
    if NOM( NOM'FIRST ) = '#' then
      AVERTIT( "Un nom ne peut pas commencer par #." );
      return;
    end if;
    for K in NOM'RANGE loop
      if NOM( K ) = ':' then
        AVERTIT( "Un nom ne peut pas contenir de deux-points." );
        return;
      end if;
    end loop;
    R.REPLACING := FALSE;
    R.F_TYPE    := BLANCS;
    begin
      CI := GET_CAT_INFO( ":" & NOM, C.COURANT );
      if CI.ELTTYPE = FOLDER_ELT then
        AVERTIT( """" & NOM & """ est un dossier : choisissez un autre nom." );
        return;
      end if;
      if not REMPLACER( NOM ) then
        return;
      end if;
      declare
        FI		: FINFO;
      begin
        GET_F_INFO( ":" & NOM, C.COURANT, FI );
        R.F_TYPE := FI.FILETYPE;
      end;
      R.REPLACING := TRUE;
    exception
      when IO_EXCEPTIONS.NAME_ERROR => null;							--| LE NOM EST LIBRE
    end;
    R.F_FOLDER := C.COURANT;
    R.F_NAME   := EN_FILNAM( NOM );
    BON := TRUE;
  end NOM_ACCEPTE;


--|---------------------------------------------------------------------------------------------------------------------
--|	LE DIALOGUE

  procedure DIALOGUE ( ENREGISTRER :BOOLEAN; WHERE :POINT; PROMPT, ORIG_NAME :STRING;
		       FILE_FILTER :ADDRESS; NUM_TYPES :SHORT; TYPE_LIST :SF_TYPE_LIST;
		       DLG_HOOK :ADDRESS; DLG_ID :SHORT; FILTER_PROC :ADDRESS; REPLY :out SF_REPLY ) is
    CTX		: CONTEXTE;
    C		: constant A_CONTEXTE	:= VERS_CONTEXTE( VERS_HDL( CTX'ADDRESS ) );
    G		: constant GLOBALES.APROG_TASK_GLOBS := GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) );
    SAUVE		: constant GRAF_PORT	:= GET_PORT;
    ID		: SHORT			:= DLG_ID;
    R		: SF_REPLY		:= ( GOOD => FALSE, REPLACING => FALSE, F_FOLDER => NO_FOLDER,
						     F_TYPE => BLANCS, F_NAME => EN_FILNAM( "" ) );
    W		: WINDOW;
    F		: FOLDER;
    ITEM		: ITEM_NUM;
  begin
    if ID = 0 then
      if ENREGISTRER then ID := -5; else ID := -4; end if;
    end if;
    C.D		 := GET_NEW_DIALOG( ID );						--| LES ITEMS UTILISATEUR SE TRACERONT A LA MISE A JOUR
    if ENREGISTRER then										--| LOT 6Q : L'INVITE EST ECRITE DANS LE TEXTE FIXE QUI
      for I in 1 .. ITEM_ID( C.D.all.all.T'LENGTH ) loop							--| VAUT "^0" (PARAM_TEXT VAUT MAINTENANT AU TRACE : UNE
        declare											--| ALERTE OUVERTE PAR-DESSUS LE DIALOGUE, QUI CHANGE LE
          TYP	: ITEM_TYPE;									--| PARAMETRE, AURAIT CHANGE L'INVITE)
          EN	: BOOLEAN;
          H	: MEMORY.HDL;
          B	: RECT;
          S	: STR255;
        begin
          GET_D_ITEM( C.D, I, TYP, EN, H, B );
          if TYP = STATIC_TEXT then
            GET_I_TEXT( H, S );
            if S.LEN = 2 and then S.S( 1 .. 2 ) = "^0" then SET_I_TEXT( H, PROMPT ); end if;
          end if;
        end;
      end loop;
    end if;
    C.ENREGISTRER	  := ENREGISTRER;
    C.NB_TYPES	  := NUM_TYPES;
    C.TYPES_VUS	  := TYPE_LIST;
    C.FILTRE_FICHIERS := FILE_FILTER;
    C.FILTRE_APPLI	  := FILTER_PROC;
    C.CLIC_LISTE	  := PATH_ITEM;
    C.CLIC_INDICE	  := 0;
    C.CLIC_TEMPS	  := CALENDAR.CLOCK;
    C.CLIC_LIEU	  := ( H=> 0, V=> 0 );
    C.NB_AUTRES	  := 0;
    C.OK_ACTIF	  := TRUE;
    C.OK_OUVRE	  := FALSE;
    C.BUREAU_ACTIF	  := TRUE;
    C.EJECT_ACTIF	  := TRUE;								--| LOT 5E
    C.EJECTION	  := NO_VOLUME;
    C.VERSION_VUE	  := GLOBALES.VERSION_CATALOGUE_TOUS;						--| LOT 5F
    RELEVE_VOLUMES( C, C.EN_LIGNE, C.NB_EN_LIGNE );
    W := C.D.all.all.E.WIN;
    SET_W_REF_CON( W, VERS_HDL( CTX'ADDRESS ) );
    PRENDS_PORT( C );
    declare
      FI		: constant FONT_INFO	:= GET_FONT_INFO;
    begin
      C.HAMPE := FI.ASCENT;
      C.LIGNE := FI.ASCENT + FI.DESCENT + FI.LEADING;
      if C.LIGNE < 12 then
        C.LIGNE := 12;
      end if;
    end;

    for I in PATH_ITEM .. FILES_ITEM loop							--| L'EN-TETE ET LES LISTES : TRACES PAR TRACE_ITEM ;
      declare										--| UNE BARRE DE DEFILEMENT A DROITE DE CHAQUE LISTE
        TYP		: ITEM_TYPE;
        EN		: BOOLEAN;
        H		: MEMORY.HDL;
        B		: RECT;
      begin
        GET_D_ITEM( C.D, I, TYP, EN, H, B );
        SET_D_ITEM( C.D, I, USER_ITEM, FALSE, VERS_HDL( ADR_TRACE'ADDRESS ), B );
        if I = PATH_ITEM then
	C.BOITE_CHEMIN := B;
	C.RECT_CHEMIN  := B;
        else
	C.L( I ).BOITE    := B;
	C.L( I ).VISIBLES := NATURAL( ( B.BOT_RIGHT.V - B.TOP_LEFT.V - 2 ) / C.LIGNE );
	C.L( I ).BARRE    := NEW_CONTROL( W, ( TOP_LEFT  => ( H=> B.BOT_RIGHT.H - 1, V=> B.TOP_LEFT.V ),
							BOT_RIGHT => ( H=> B.BOT_RIGHT.H - 1 + LARGEUR_BARRE,
								       V=> B.BOT_RIGHT.V ) ),
						  "", SCROLL_BAR, TRUE, 0, 0, 0 );
        end if;
      end;
    end loop;

    F := G.all.CUR_FOLDER;								--| LE DOSSIER COURANT DU PROGRAMME, S'IL EST TOUJOURS
    begin										--| LISIBLE ; SINON LE BUREAU
      if F /= NO_FOLDER then
        if GET_VOL_INFO( PARVOL( F ) ).FLAGS( IS_OFFLINE ) then
	F := NO_FOLDER;
        else
	declare
	  CI		: constant CATINFO	:= GET_CAT_INFO( ":", F );
	begin
	  null;
	end;
        end if;
      end if;
    exception
      when others => F := NO_FOLDER;
    end;
    ALLER( C, F );

    if WHERE.H /= 0 or WHERE.V /= 0 then
      MOVE_WINDOW( W, WHERE, TRUE );
    end if;
    if ENREGISTRER then									--| LE NOM PROPOSE, SELECTIONNE
      declare
        TYP		: ITEM_TYPE;
        EN		: BOOLEAN;
        H		: MEMORY.HDL;
        B		: RECT;
        NOM		: constant FILNAM	:= EN_FILNAM( ORIG_NAME );
      begin
        GET_D_ITEM( C.D, NAME_ITEM, TYP, EN, H, B );
        SET_I_TEXT( H, NOM_DE( NOM ) );
        SEL_I_TEXT( C.D, NAME_ITEM, 0, NATURAL( NOM.LEN ) );
      end;
    end if;
    if not VISIBLE( W ) then							--| UN MODELE PROPRE (SFP_) PEUT ETRE INVISIBLE
      SHOW_WINDOW( W );
    end if;
    MAJ_BOUTONS( C );

    loop
      ITEM := MODAL_DIALOG( C.D, FILTRE'ADDRESS );
      if DLG_HOOK /= NULL_ADDRESS then
        declare
	function HOOK ( ITEM :ITEM_NUM; THE_DIALOG :DIALOG ) return ITEM_NUM;
	pragma INTERFACE( ADA, HOOK );
	for HOOK use at DLG_HOOK;
        begin
	ITEM := HOOK( ITEM, C.D );
        end;
      end if;
      exit when ITEM = CANCEL_ITEM;
      if ITEM = OPEN_ITEM and C.OK_ACTIF then
        if C.L( FOLDERS_ITEM ).CHOIX /= 0 then						--| UN DOSSIER CHOISI : Y ENTRER
	ALLER( C, C.L( FOLDERS_ITEM ).T( C.L( FOLDERS_ITEM ).CHOIX ).LIEU );
        elsif ENREGISTRER then
	declare
	  BON		: BOOLEAN;
	begin
	  NOM_ACCEPTE( C, R, BON );
	  if BON then
	    R.GOOD := TRUE;
	    exit;
	  end if;
	end;
        else
	R := ( GOOD      => TRUE,
	       REPLACING => FALSE,
	       F_FOLDER  => C.L( FILES_ITEM ).T( C.L( FILES_ITEM ).CHOIX ).LIEU,
	       F_TYPE    => C.L( FILES_ITEM ).T( C.L( FILES_ITEM ).CHOIX ).GENRE,
	       F_NAME    => C.L( FILES_ITEM ).T( C.L( FILES_ITEM ).CHOIX ).NOM );
	exit;
        end if;
      elsif ITEM = DESKTOP_ITEM then
        ALLER( C, NO_FOLDER );
      elsif ITEM = EJECT_ITEM and then VOLUME_A_EJECTER( C ) /= NO_VOLUME then			--| LOT 5E : LE BUREAU EJECTE (IL FERME D'ABORD LES
        C.EJECTION := VOLUME_A_EJECTER( C );						--| FENETRES ET LE Desktop DU VOLUME) QUAND LE
        GLOBALES.EJECTION_DEMANDEE := C.EJECTION;					--| DIALOGUE ATTEND UN EVENEMENT ; SUIT_VOLUMES VOIT
        ALLER( C, NO_FOLDER );								--| ENSUITE LE VOLUME PARTIR
      end if;
      MAJ_BOUTONS( C );
    end loop;

    DISPOSE_DIALOG( C.D );									--| FENETRE, BARRES ET EDITEUR
    for K in 1 .. C.NB_AUTRES loop
      SET_PORT( PORT_OF( C.AUTRES( K ) ) );
      INVAL_RECT( PORT_OF( C.AUTRES( K ) ).all.all.O.PORT_RECT );
    end loop;
    SET_PORT( SAUVE );
    if R.GOOD then										--| LE DOSSIER DE LA REPONSE DEVIENT LE DOSSIER
      G.all.CUR_FOLDER := R.F_FOLDER;							--| COURANT DU PROGRAMME
    end if;
    REPLY := R;
  end DIALOGUE;


  -----------
  procedure  SF_PUT_FILE	( WHERE		:POINT;
				  PROMPT		:STRING;
				  ORIG_NAME	:STRING;
				  DLG_HOOK	:ADDRESS;
				  REPLY		:out SF_REPLY )
  -----------
is
begin
  DIALOGUE( TRUE, WHERE, PROMPT, ORIG_NAME, NULL_ADDRESS, -1, ( others => BLANCS ),
	    DLG_HOOK, 0, NULL_ADDRESS, REPLY );
end  SF_PUT_FILE;
  -----------


  ------------
  procedure  SFP_PUT_FILE	( WHERE		:POINT;
				  PROMPT		:STRING;
				  ORIG_NAME	:STRING;
				  DLG_HOOK	:ADDRESS;
				  REPLY		:out SF_REPLY;
				  DLG_ID		:SHORT;
				  FILTER_PROC	:ADDRESS )
  ------------
is
begin
  DIALOGUE( TRUE, WHERE, PROMPT, ORIG_NAME, NULL_ADDRESS, -1, ( others => BLANCS ),
	    DLG_HOOK, DLG_ID, FILTER_PROC, REPLY );
end  SFP_PUT_FILE;
  ------------


  -----------
  procedure  SF_GET_FILE	( WHERE		:POINT;
				  PROMPT		:STRING;
				  FILE_FILTER	:ADDRESS;
				  NUM_TYPES	:SHORT;
				  TYPE_LIST	:SF_TYPE_LIST;
				  DLG_HOOK	:ADDRESS;
				  REPLY		:out SF_REPLY )
  -----------
is
begin
  DIALOGUE( FALSE, WHERE, PROMPT, "", FILE_FILTER, NUM_TYPES, TYPE_LIST,
	    DLG_HOOK, 0, NULL_ADDRESS, REPLY );
end  SF_GET_FILE;
  -----------


  ------------
  procedure  SFP_GET_FILE	( WHERE		:POINT;
				  PROMPT		:STRING;
				  FILE_FILTER	:ADDRESS;
				  NUM_TYPES	:SHORT;
				  TYPE_LIST	:SF_TYPE_LIST;
				  DLG_HOOK	:ADDRESS;
				  REPLY		:out SF_REPLY;
				  DLG_ID		:SHORT;
				  FILTER_PROC	:ADDRESS )
  ------------
is
begin
  DIALOGUE( FALSE, WHERE, PROMPT, "", FILE_FILTER, NUM_TYPES, TYPE_LIST,
	    DLG_HOOK, DLG_ID, FILTER_PROC, REPLY );
end  SFP_GET_FILE;
  ------------


begin
 ADR_TRACE := TRACE_ITEM'ADDRESS;
 if DISPATCH.INSTALLER_LES_IMPL then
  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_STANDARD_FILE ) := STANDARD_FILE_TOC'ADDRESS;
 end if;
--======================================================================================================================
end  IMPL;
