--	1	  2	    3	      4		5	  6	    7	      8		9	  10	    11	      12
--
--	SEGMENT_LOADER		LANCEMENT DES PROGRAMMES (LOT 4A ; INSIDE MACINTOSH II-53, "THE SEGMENT LOADER")
--
--	UN PROGRAMME EST LANCE DEPUIS UN FICHIER DE TYPE APPL. SA PARTIE DONNEES DONNE LE CHEMIN, SUR L'HOTE, DE LA
--	BIBLIOTHEQUE QUI LE CONTIENT (appli_x86_64_X11/libNOM.so) ; NOM EST SON PROGRAMME PRINCIPAL.
--
--	LOT 4B : LA TAILLE DE LA ZONE VIENT DE LA RESSOURCE DE TAILLE (SIZE -1) DE LA PARTIE RESSOURCES DU PROGRAMME,
--	"#NOM", QUI EST OUVERTE PENDANT TOUTE SA VIE COMME SON FICHIER DE RESSOURCES COURANT ; LES DOCUMENTS DONNES PAR
--	SET_APP_FILES AVANT LAUNCH LUI SONT TRANSMIS (COUNT_APP_FILES, GET_APP_FILES, CLR_APP_FILES).
--
--	LOT 5A : PLUSIEURS PROGRAMMES A LA FOIS, COMME AVEC MULTIFINDER. LAUNCH, APPELE PAR LE BUREAU :
--	  - CHARGE LA BIBLIOTHEQUE (CHARGEUR_HOTE), PREND SA ZONE DANS LA ZONE ORIGINE, LUI DONNE UN BLOC PROGRAMME, UN
--	    BLOC DE TACHE ET SES GLOBALES, LE NOTE DANS UNE FICHE ET DANS GLOBALES.PROGRAMMES ;
--	  - DEMARRE SA TACHE ADA, LE MET AU PREMIER PLAN (SET_FRONT_PROGRAM) ET REVIENT AUSSITOT.
--	LA TACHE DU PROGRAMME ATTEND LE JETON TOOLBOX (JETON), OUVRE SA PARTIE RESSOURCES ET EXECUTE LE PROGRAMME ; IL REND
--	LE JETON CHAQUE FOIS QUE GET_NEXT_EVENT N'A RIEN POUR LUI. A SA FIN (NORMALE, PAR EXIT_TO_SHELL OU SUR EXCEPTION),
--	ELLE RETIRE SES FENETRES, FERME SA PARTIE RESSOURCES, PASSE LE PREMIER PLAN AU PROGRAMME SUIVANT S'IL L'AVAIT,
--	MARQUE SA FICHE TERMINEE ET REND LE JETON. LE BUREAU RELEVE ENSUITE LES PROGRAMMES TERMINES (GET_EXITED) : SA
--	ZONE, SES BLOCS ET SES GLOBALES SONT RENDUS ET SA BIBLIOTHEQUE DECHARGEE, DANS LE CONTEXTE DU BUREAU.

with TEXT_IO, IO_EXCEPTIONS, UNCHECKED_CONVERSION, UNCHECKED_DEALLOCATION;
with DISPATCH, GLOBALES, CHARGEUR_HOTE, JETON;

separate( KALINDA.SEGMENT_LOADER )
--======================================================================================================================

			package body			IMPL			is

--======================================================================================================================

  use TYPES, MEMORY, FILES, NOYAU, WINDOWS;

  function  LAUNCH		( NAME :STRING; FROM_FOLDER :FOLDER )		return LAUNCH_RESULT;	--| (0)
  procedure EXIT_TO_SHELL;										--| (1)
  procedure SET_APP_FILES	( MESSAGE :APP_MESSAGE; DOCUMENTS :APP_FILE_LIST );				--| (2)
  procedure COUNT_APP_FILES	( MESSAGE :out APP_MESSAGE; COUNT :out NATURAL );				--| (3)
  procedure GET_APP_FILES	( INDEX :POSITIVE; THE_FILE :out APP_FILE );					--| (4)
  procedure CLR_APP_FILES	( INDEX :POSITIVE );								--| (5)
  function  APP_MEMORY_SIZE	( NAME :STRING; FROM_FOLDER :FOLDER )		return LONG;		--| (6)
  procedure SET_APP_MEMORY_SIZE	( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG );			--| (7)
  procedure SET_FRONT_PROGRAM	( T :TSK );								--| (8)
  procedure GET_EXITED		( NAME :out FILNAM; RESULT :out LAUNCH_RESULT; FOUND :out BOOLEAN );	--| (9)
  procedure CANCEL_SHUTDOWN;										--| (10) LOT 5F

  SEGMENT_LOADER_TOC		: constant DISPATCH.TOC ( 0..10 ) := (					--| TABLE DE SAUT
				  LAUNCH'ADDRESS,		EXIT_TO_SHELL'ADDRESS,
				  SET_APP_FILES'ADDRESS,	COUNT_APP_FILES'ADDRESS,
				  GET_APP_FILES'ADDRESS,	CLR_APP_FILES'ADDRESS,
				  APP_MEMORY_SIZE'ADDRESS,	SET_APP_MEMORY_SIZE'ADDRESS,
				  SET_FRONT_PROGRAM'ADDRESS,	GET_EXITED'ADDRESS,
				  CANCEL_SHUTDOWN'ADDRESS
				  );

  type DOCUMENTS_REF		is access APP_FILE_LIST;
  DOCS_A_DONNER			: DOCUMENTS_REF		:= null;				--| SET_APP_FILES : POUR LE PROCHAIN LAUNCH
  MESSAGE_A_DONNER		: APP_MESSAGE		:= APP_OPEN;

  FIN_DEMANDEE			: exception;							--| LEVEE PAR EXIT_TO_SHELL, ARRETEE PAR LA TACHE

  task type PROGRAMME		is								--| UNE TACHE ADA PAR PROGRAMME LANCE ; SON NUMERO
    entry DEMARRE ( NUMERO :POSITIVE );								--| EST CELUI DE SA FICHE
  end PROGRAMME;

  type PROGRAMME_REF		is access PROGRAMME;

  type CHAINE			is access STRING;						--| LE CHEMIN DE LA BIBLIOTHEQUE SUR L'HOTE (LOT 5B)

  type ETAT_PROGRAMME		is ( LIBRE, EN_COURS, TERMINE );
  type FICHE			is record							--| UN PROGRAMME LANCE (LOT 5A ; LE MEME NUMERO DANS
				  ETAT		: ETAT_PROGRAMME	:= LIBRE;		--| GLOBALES.PROGRAMMES)
				  T		: TSK			:= NO_TSK;
				  P		: PROG;
				  G		: GLOBALES.APROG_TASK_GLOBS;
				  Z		: ZONE;
				  E		: CHARGEUR_HOTE.POINTS_D_ENTREE;
				  NOM		: FILNAM;
				  DOSSIER	: FOLDER;
				  CHEMIN	: CHAINE		:= null;		--| UN SEUL EXEMPLAIRE PAR BIBLIOTHEQUE (LOT 5B)
				  TAILLE	: LONG;
				  LIBRE_AVANT	: SBYTES;					--| ZONE ORIGINE AVANT LE LANCEMENT (TRACE)
				  DOCS		: DOCUMENTS_REF;
				  MESSAGE	: APP_MESSAGE;
				  TACHE		: PROGRAMME_REF;
				  RESULTAT	: LAUNCH_RESULT;
				end record;
  FICHES			: array( 1 .. GLOBALES.NB_PROGRAMMES_MAX ) of FICHE;

  procedure LIBERE		is new UNCHECKED_DEALLOCATION( GLOBALES.PROG_TASK_GLOBS, GLOBALES.APROG_TASK_GLOBS );
  procedure LIBERE_DOCS		is new UNCHECKED_DEALLOCATION( APP_FILE_LIST, DOCUMENTS_REF );
  procedure LIBERE_TACHE	is new UNCHECKED_DEALLOCATION( PROGRAMME, PROGRAMME_REF );
  procedure LIBERE_CHAINE	is new UNCHECKED_DEALLOCATION( STRING, CHAINE );
  package   TAILLES		is new HANDLES( SIZE_RES );						--| LA RESSOURCE DE TAILLE, TYPEE
  procedure LIS			is new INPUT( CHARACTER );
  function  EN_ADRESSE		is new UNCHECKED_CONVERSION( ZONE, SYSTEM.ADDRESS );	--| UNE ZONE EST UN BLOC FIXE DE SA ZONE MERE


--______________________________________________________________________________________________________________________

  function FICHE_DE ( T :TSK ) return NATURAL is							--| LA FICHE D'UN PROGRAMME EN COURS (0 SI T N'EN EST
  begin													--| PAS UN : LE BUREAU, PAR EXEMPLE)
    for N in FICHES'RANGE loop
      if FICHES( N ).ETAT = EN_COURS and then FICHES( N ).T = T then
        return N;
      end if;
    end loop;
    return 0;
  end FICHE_DE;


  procedure RETIRE_DE_LA_CHAINE ( T :TSK ) is								--| T QUITTE LA CHAINE DES PROGRAMMES EN ARRIERE-PLAN
    PREC			: TSK			:= NO_TSK;				--| (INTERACTABLES, DU PLUS RECEMMENT QUITTE AU PLUS
    L				: TSK			:= GLOBALES.INTERACTABLES;		--| ANCIEN)
  begin
    while L /= NO_TSK loop
      if L = T then
        if PREC = NO_TSK then
          GLOBALES.INTERACTABLES := GLOBALES.GLOBS( GADR( L ) ).all.NEXT_INTERACTABLE;
        else
          GLOBALES.GLOBS( GADR( PREC ) ).all.NEXT_INTERACTABLE := GLOBALES.GLOBS( GADR( L ) ).all.NEXT_INTERACTABLE;
        end if;
        GLOBALES.GLOBS( GADR( L ) ).all.NEXT_INTERACTABLE := NO_TSK;
        return;
      end if;
      PREC := L;
      L := GLOBALES.GLOBS( GADR( L ) ).all.NEXT_INTERACTABLE;
    end loop;
  end RETIRE_DE_LA_CHAINE;


  procedure QUITTE ( N :POSITIVE; R :LAUNCH_RESULT ) is						--| FIN DU PROGRAMME DE LA FICHE N, DANS SA TACHE ET
    T				: constant TSK		:= FICHES( N ).T;			--| AVEC LE JETON : IL SORT DES PROGRAMMES CONNUS ;
  begin													--| S'IL ETAIT AU PREMIER PLAN, LE PLUS RECEMMENT
    FICHES( N ).RESULTAT := R;										--| QUITTE (OU LE BUREAU) Y PASSE
    FICHES( N ).ETAT     := TERMINE;
    GLOBALES.PROGRAMMES( N ).T := NO_TSK;
    if GLOBALES.INTERACTIVE_TSK = T then
      if GLOBALES.INTERACTABLES /= NO_TSK then
        SET_FRONT_PROGRAM( GLOBALES.INTERACTABLES );
      else
        SET_FRONT_PROGRAM( GLOBALES.FINDER_TSK );
      end if;
    else
      RETIRE_DE_LA_CHAINE( T );
      GLOBALES.VERSION_PROGRAMMES := GLOBALES.VERSION_PROGRAMMES + 1;
      MENUS.DRAW_MENU_BAR;
    end if;
  end QUITTE;


--______________________________________________________________________________________________________________________

  task body PROGRAMME is
    N				: POSITIVE;
    R				: LAUNCH_RESULT		:= NORMAL_EXIT;
    RF_PROG			: FILE_TYPE;							--| SA PARTIE RESSOURCES, OUVERTE POUR LUI
    RES_OUVERTE			: BOOLEAN		:= FALSE;
  begin
    accept DEMARRE ( NUMERO :POSITIVE ) do
      N := NUMERO;
    end DEMARRE;
    JETON.PRENDRE( FICHES( N ).T );									--| LE BUREAU LE REND A SON PROCHAIN GET_NEXT_EVENT

    begin												--| SA PARTIE RESSOURCES DEVIENT SON FICHIER DE
      RESOURCES.OPEN_RES_FILE( RF_PROG,									--| RESSOURCES COURANT (DANS SES GLOBALES ; SA CARTE
                               FICHES( N ).NOM.S( 1 .. NATURAL( FICHES( N ).NOM.LEN ) ),		--| EST DANS SA ZONE)
                               FICHES( N ).DOSSIER );
      RES_OUVERTE := TRUE;
    exception
      when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;
    end;

    declare
      procedure INIT;						pragma INTERFACE( ADA, INIT );
								for INIT use at FICHES( N ).E.INIT;
      procedure PRINCIPAL;					pragma INTERFACE( ADA, PRINCIPAL );
								for PRINCIPAL use at FICHES( N ).E.PRINCIPAL;
      procedure FINAL;						pragma INTERFACE( ADA, FINAL );
								for FINAL use at FICHES( N ).E.FINAL;
    begin
      begin
        INIT;										--| ELABORATION
        PRINCIPAL;									--| LE PROGRAMME
      exception
        when FIN_DEMANDEE     => null;							--| EXIT_TO_SHELL
        when CONSTRAINT_ERROR => R := CONSTRAINT_ERROR_RAISED;
        when PROGRAM_ERROR    => R := PROGRAM_ERROR_RAISED;
        when STORAGE_ERROR    => R := STORAGE_ERROR_RAISED;
        when TASKING_ERROR    => R := TASKING_ERROR_RAISED;
        when others           => R := OTHER_EXCEPTION_RAISED;
      end;
      begin
        FINAL;										--| FINALISATION ; CHEZ GNAT, LE RUNTIME COMMUN
      exception										--| N'EST QUE DECOMPTE, PAS FINALISE
        when others => null;
      end;
    end;

    begin												--| SES FENETRES RESTEES OUVERTES : FRONT_WINDOW NE
      for K in 1 .. 64 loop										--| REND QUE CELLES DE LA TACHE COURANTE ; SA PARTIE
        exit when FRONT_WINDOW = NO_WINDOW;								--| RESSOURCES, SAUF S'IL L'A FERMEE LUI-MEME
        declare
          W			: WINDOW		:= FRONT_WINDOW;
        begin
          DISPOSE_WINDOW( W );
        end;
      end loop;
      if RES_OUVERTE and then IS_OPEN( RF_PROG ) then
        RESOURCES.CLOSE_RES_FILE( RF_PROG );
      end if;
    exception
      when others => null;
    end;

    begin
      QUITTE( N, R );
    exception
      when others => null;
    end;
    JETON.RENDRE;											--| LE BUREAU LE RELEVERA (GET_EXITED)
  end PROGRAMME;


--______________________________________________________________________________________________________________________

  function CHEMIN_HOTE ( NOM :STRING; DOSSIER :FOLDER ) return STRING is		--| LA PARTIE DONNEES DU FICHIER APPL
    F				: FILE_TYPE;
  begin
    OPEN( F, IN_FILE, ":" & NOM, "", DOSSIER );
    declare
      S				: STRING( 1 .. SIZE( F ) );
      L				: NATURAL		:= 0;
    begin
      for I in S'RANGE loop
        LIS( F, S( I ) );
        exit when S( I ) = ASCII.LF or S( I ) = ASCII.NUL;
        L := I;
      end loop;
      CLOSE( F );
      return S( 1 .. L );
    end;
  end CHEMIN_HOTE;


--______________________________________________________________________________________________________________________

  function PRINCIPAL_DE ( CHEMIN :STRING ) return STRING is				--| .../libNOM.so -> nom
    D				: NATURAL		:= CHEMIN'FIRST;
    F				: NATURAL		:= CHEMIN'LAST;
  begin
    for I in CHEMIN'RANGE loop
      if CHEMIN( I ) = '/' then D := I + 1; end if;
    end loop;
    if F - D + 1 > 3 and then CHEMIN( F - 2 .. F ) = ".so" then F := F - 3; end if;
    if F - D + 1 > 3 and then CHEMIN( D .. D + 2 ) = "lib" then D := D + 3; end if;
    declare
      N				: STRING( 1 .. F - D + 1 )	:= CHEMIN( D .. F );
    begin
      for I in N'RANGE loop
        if N( I ) in 'A' .. 'Z' then
          N( I ) := CHARACTER'VAL( CHARACTER'POS( N( I ) ) + 32 );
        end if;
      end loop;
      return N;
    end;
  end PRINCIPAL_DE;


--______________________________________________________________________________________________________________________

  procedure LIS_TAILLE ( NAME :STRING; FROM_FOLDER :FOLDER; PREFEREE, MINIMALE :out LONG ) is	--| LA RESSOURCE DE TAILLE DE LA PARTIE RESSOURCES
    RF				: FILE_TYPE;							--| DU PROGRAMME ; DEFAULT_APP_MEMORY SANS ELLE
    H				: MEMORY.HDL;
    P, M			: LONG			:= DEFAULT_APP_MEMORY;
  begin
    begin
      RESOURCES.OPEN_RES_FILE( RF, NAME, FROM_FOLDER );
    exception
      when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR =>	--| PAS DE PARTIE RESSOURCES
        PREFEREE := P; MINIMALE := M;
        return;
    end;
    H := RESOURCES.GET_RESOURCE( SIZE_RES_TYPE, SIZE_RES_ID );
    if H /= null and then RESOURCES.HOME_RES_FILE( H ) = RF then				--| LA SIENNE (LA RECHERCHE CONTINUE SINON DANS
      declare											--| LES AUTRES FICHIERS OUVERTS)
        S			: constant SIZE_RES	:= TAILLES.TO_HDL( H ).all.all.O;
      begin
        if S.PREFERRED_SIZE > 0 then
          P := S.PREFERRED_SIZE;
        end if;
        if S.MINIMUM_SIZE > 0 and S.MINIMUM_SIZE <= P then
          M := S.MINIMUM_SIZE;
        else
          M := P;
        end if;
      end;
    end if;
    RESOURCES.CLOSE_RES_FILE( RF );
    PREFEREE := P; MINIMALE := M;
  end LIS_TAILLE;



--______________________________________________________________________________________________________________________
										--| (0)
	function		LAUNCH			( NAME :STRING; FROM_FOLDER :FOLDER ) return LAUNCH_RESULT is

  ZONE_APPELANTE		: constant ZONE		:= GET_ZONE;
  LIBRE_AVANT			: constant SBYTES	:= FREE_MEM( ORIG_ZONE );
  N				: NATURAL		:= 0;
  E				: CHARGEUR_HOTE.POINTS_D_ENTREE;
  Z				: ZONE;
  G				: GLOBALES.APROG_TASK_GLOBS;
  P				: PROG;
  T				: TSK;
  PREFEREE, MINIMALE, TAILLE	: LONG;
  NOM				: FILNAM;
  BARRE				: MENUS.MBAR;
  CH				: CHAINE;

  procedure LIBERE_DEMANDE is									--| LANCEMENT REFUSE : LES DOCUMENTS ET LE CHEMIN
  begin
    LIBERE_DOCS( DOCS_A_DONNER );
    LIBERE_CHAINE( CH );
  end LIBERE_DEMANDE;

begin
  CH := new STRING'( CHEMIN_HOTE( NAME, FROM_FOLDER ) );					--| LE FICHIER APPL ILLISIBLE PROPAGE NAME_ERROR,
  for I in FICHES'RANGE loop									--| USE_ERROR OU END_ERROR
    if FICHES( I ).ETAT = EN_COURS and then FICHES( I ).CHEMIN.all = CH.all then			--| LOT 5B : UN SEUL EXEMPLAIRE PAR BIBLIOTHEQUE ; LE
      TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " : "						--| PROGRAMME QUI LA TIENT PASSE DEVANT ET RECOIT
                        & FICHES( I ).NOM.S( 1 .. NATURAL( FICHES( I ).NOM.LEN ) )			--| LES DOCUMENTS (OPEN_EVENT)
                        & " DEJA LANCE, PASSE DEVANT" );
      LIBERE_CHAINE( CH );
      if DOCS_A_DONNER /= null then
        LIBERE_DOCS( FICHES( I ).DOCS );
        FICHES( I ).DOCS    := DOCS_A_DONNER;
        FICHES( I ).MESSAGE := MESSAGE_A_DONNER;
        FICHES( I ).G.all.DOCUMENTS_DONNES := TRUE;
        DOCS_A_DONNER := null;
      end if;
      MESSAGE_A_DONNER := APP_OPEN;
      SET_FRONT_PROGRAM( FICHES( I ).T );
      return NORMAL_EXIT;
    end if;
  end loop;
  for I in FICHES'RANGE loop
    if FICHES( I ).ETAT = LIBRE then
      N := I;
      exit;
    end if;
  end loop;
  if N = 0 or NAME'LENGTH > NOM.S'LENGTH then								--| PLUS DE FICHE LIBRE
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " REFUSE, TROP DE PROGRAMMES" );
    LIBERE_DEMANDE;
    return NOT_ENOUGH_MEMORY;
  end if;

  begin
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " (" & CH.all & ")" );
    E := CHARGEUR_HOTE.CHARGE( CH.all, PRINCIPAL_DE( CH.all ), DISPATCH.ADRS_TOC'ADDRESS );
  exception
    when CHARGEUR_HOTE.CHARGEMENT_IMPOSSIBLE =>
      LIBERE_DEMANDE;
      return LOAD_FAILED;
  end;

  LIS_TAILLE( NAME, FROM_FOLDER, PREFEREE, MINIMALE );						--| LA TAILLE DE SA ZONE
  SET_ZONE( ORIG_ZONE );									--| LA ZONE DU PROGRAMME, PRISE DANS LA ZONE
  begin												--| ORIGINE : LA SOUHAITEE, SINON LA MINIMALE ;
    TAILLE := PREFEREE;										--| NEW_ZONE LA REND COURANTE, LA ZONE DE
    NEW_ZONE( SBYTES( TAILLE ) );								--| L'APPELANT EST RAMENEE AUSSITOT
  exception
    when others =>
      begin
        TAILLE := MINIMALE;
        NEW_ZONE( SBYTES( TAILLE ) );
      exception
        when others =>
          SET_ZONE( ZONE_APPELANTE );
          CHARGEUR_HOTE.DECHARGE( E );
          LIBERE_DEMANDE;
          return NOT_ENOUGH_MEMORY;
      end;
  end;
  Z := GET_ZONE;
  BARRE := MENUS.GET_NEW_M_BAR( 0 );							--| SA BARRE DES MENUS MINIMALE, DANS SA ZONE (LOT 5B)
  SET_ZONE( ZONE_APPELANTE );

  G := new GLOBALES.PROG_TASK_GLOBS'(								--| SES GLOBALES ; JETON.PRENDRE LUI DONNERA SA ZONE
	CUR_ZONE		=> Z,
	MEM_SIZE		=> SBYTES( TAILLE ),
	STK_SIZE		=> 0,
	STK_LIMIT		=> SYSTEM.NULL_ADDRESS,
	ACTIVE_TE_HDL		=> null,
	CUR_FOLDER		=> FROM_FOLDER,							--| LE DOSSIER DU PROGRAMME EST SON DOSSIER COURANT
	THE_PORT		=> GET_W_MGR_PORT,						--| COMME APRES INIT_WINDOWS
	RAND_SEED 	=> 1,							--| LOT 6D : GRAINE DE RANDOM
	RES_GLOBS		=> RESOURCES.DEFAULT_RES_GLOBS,
	INFOAPPLITACHE		=> 0,
	NEXT_INTERACTABLE	=> NO_TSK,
	VERS_ARRIERE_PLAN	=> FALSE,
	VERS_AVANT_PLAN		=> FALSE,
	ARRET_DEMANDE		=> FALSE,
	FIN_FORCEE		=> FALSE,
	DOCUMENTS_DONNES	=> FALSE,
	BARRE			=> BARRE,
	VOL_PROGRAMME	=> FILES.PARVOL( FROM_FOLDER ),
	EN_DIALOGUE	=> 0
	);
  P := NEW_PROG( NAME, Z, G.all'ADDRESS, SBYTES( TAILLE ) );					--| SON BLOC PROGRAMME, SA ZONE DONNEE
  T := DECLARE_TSK( P, G.all'ADDRESS );							--| SON BLOC DE TACHE
  if P = NO_PROG or T = NO_TSK then								--| TABLES DU NOYAU PLEINES
    DISPOSE_TSK( T ); DISPOSE_PROG( P );
    DISPOS_PTR( EN_ADRESSE( Z ) );
    LIBERE( G );
    CHARGEUR_HOTE.DECHARGE( E );
    LIBERE_DEMANDE;
    return NOT_ENOUGH_MEMORY;
  end if;

  NOM.LEN := UBYTE( NAME'LENGTH );
  NOM.S( 1 .. NAME'LENGTH ) := NAME;
  FICHES( N ) := ( ETAT		=> EN_COURS,
		   T		=> T,
		   P		=> P,
		   G		=> G,
		   Z		=> Z,
		   E		=> E,
		   NOM		=> NOM,
		   DOSSIER	=> FROM_FOLDER,
		   CHEMIN	=> CH,
		   TAILLE	=> TAILLE,
		   LIBRE_AVANT	=> LIBRE_AVANT,
		   DOCS		=> DOCS_A_DONNER,							--| SES DOCUMENTS LUI APPARTIENNENT DESORMAIS
		   MESSAGE	=> MESSAGE_A_DONNER,
		   TACHE	=> null,
		   RESULTAT	=> NORMAL_EXIT );
  DOCS_A_DONNER    := null;
  MESSAGE_A_DONNER := APP_OPEN;
  GLOBALES.PROGRAMMES( N ) := ( T => T, NOM => NOM );

  FICHES( N ).TACHE := new PROGRAMME;
  FICHES( N ).TACHE.DEMARRE( N );								--| ELLE ATTEND LE JETON
  SET_FRONT_PROGRAM( T );									--| LE NOUVEAU PROGRAMME PASSE DEVANT, LE BUREAU
  TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " LANCE, ZONE DE" & LONG'IMAGE( TAILLE / 1024 ) & " KO" );	--| DERRIERE
  return NORMAL_EXIT;

end	LAUNCH;


--______________________________________________________________________________________________________________________
										--| (1)
	procedure		EXIT_TO_SHELL		is

begin
  if FICHE_DE( CUR_TSK ) /= 0 then									--| SANS EFFET HORS D'UN PROGRAMME LANCE
    raise FIN_DEMANDEE;										--| ARRETEE PAR LA TACHE DU PROGRAMME, APRES
  end if;											--| SES PROPRES TRAITE-EXCEPTIONS EVENTUELS

end	EXIT_TO_SHELL;


--______________________________________________________________________________________________________________________
										--| (2)
	procedure		SET_APP_FILES		( MESSAGE :APP_MESSAGE; DOCUMENTS :APP_FILE_LIST ) is

begin												--| LE BUREAU, AVANT LAUNCH ; LA LISTE EST
  LIBERE_DOCS( DOCS_A_DONNER );									--| RECOPIEE, INDICEE A PARTIR DE 1
  MESSAGE_A_DONNER := MESSAGE;
  if DOCUMENTS'LENGTH > 0 then
    DOCS_A_DONNER := new APP_FILE_LIST( 1 .. DOCUMENTS'LENGTH );
    DOCS_A_DONNER.all := DOCUMENTS;
  end if;

end	SET_APP_FILES;


--______________________________________________________________________________________________________________________
										--| (3)
	procedure		COUNT_APP_FILES		( MESSAGE :out APP_MESSAGE; COUNT :out NATURAL ) is

  N				: constant NATURAL	:= FICHE_DE( CUR_TSK );			--| LES DOCUMENTS DU PROGRAMME APPELANT (LOT 5A :
begin												--| CHACUN LES SIENS)
  MESSAGE := APP_OPEN;
  COUNT   := 0;
  if N /= 0 then
    MESSAGE := FICHES( N ).MESSAGE;
    if FICHES( N ).DOCS /= null then
      COUNT := FICHES( N ).DOCS'LENGTH;
    end if;
  end if;

end	COUNT_APP_FILES;


--______________________________________________________________________________________________________________________
										--| (4)
	procedure		GET_APP_FILES		( INDEX :POSITIVE; THE_FILE :out APP_FILE ) is

  N				: constant NATURAL	:= FICHE_DE( CUR_TSK );
begin
  if N = 0 or else FICHES( N ).DOCS = null or else INDEX > FICHES( N ).DOCS'LAST then
    raise CONSTRAINT_ERROR;
  end if;
  THE_FILE := FICHES( N ).DOCS( INDEX );

end	GET_APP_FILES;


--______________________________________________________________________________________________________________________
										--| (5)
	procedure		CLR_APP_FILES		( INDEX :POSITIVE ) is

  N				: constant NATURAL	:= FICHE_DE( CUR_TSK );			--| INSIDE MACINTOSH : LE TYPE DU DOCUMENT
begin												--| TRAITE EST MIS A ZERO
  if N /= 0 and then FICHES( N ).DOCS /= null and then INDEX <= FICHES( N ).DOCS'LAST then
    FICHES( N ).DOCS( INDEX ).F_TYPE := ( others => ASCII.NUL );
  end if;

end	CLR_APP_FILES;


--______________________________________________________________________________________________________________________
										--| (6)
	function		APP_MEMORY_SIZE		( NAME :STRING; FROM_FOLDER :FOLDER ) return LONG is

  P, M				: LONG;
begin
  LIS_TAILLE( NAME, FROM_FOLDER, P, M );
  return P;

end	APP_MEMORY_SIZE;


--______________________________________________________________________________________________________________________
										--| (7)
	procedure		SET_APP_MEMORY_SIZE	( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG ) is	--| LA TAILLE SOUHAITEE, ECRITE DANS LA RESSOURCE DE
												--| TAILLE (CREEE, AVEC LA PARTIE RESSOURCES, S'IL LE
  RF				: FILE_TYPE;							--| FAUT) ; LA TAILLE MINIMALE NE LA DEPASSE PAS
  H				: MEMORY.HDL;							--| (LOT 4C : LIRE LES INFORMATIONS DU BUREAU)
begin
  begin
    RESOURCES.OPEN_RES_FILE( RF, NAME, FROM_FOLDER );
  exception
    when IO_EXCEPTIONS.NAME_ERROR =>
      RESOURCES.CREATE_RES_FILE( NAME, FROM_FOLDER );
      RESOURCES.OPEN_RES_FILE( RF, NAME, FROM_FOLDER );
  end;
  H := RESOURCES.GET_RESOURCE( SIZE_RES_TYPE, SIZE_RES_ID );
  if H /= null and then RESOURCES.HOME_RES_FILE( H ) = RF then					--| LA SIENNE : MODIFIEE EN PLACE
    declare
      T				: constant TAILLES.HDL	:= TAILLES.TO_HDL( H );
    begin
      T.all.all.O.PREFERRED_SIZE := SIZE;
      if T.all.all.O.MINIMUM_SIZE <= 0 or T.all.all.O.MINIMUM_SIZE > SIZE then
        T.all.all.O.MINIMUM_SIZE := SIZE;
      end if;
    end;
    RESOURCES.CHANGED_RESOURCE( H );
  else												--| PAS ENCORE DE RESSOURCE DE TAILLE
    declare
      T				: constant TAILLES.HDL	:= TAILLES.NEW_HANDLE;
    begin
      T.all.all.O := ( FLAGS => 0, PREFERRED_SIZE => SIZE, MINIMUM_SIZE => SIZE );
      RESOURCES.ADD_RESOURCE( TAILLES.TO_HDL( T ), SIZE_RES_TYPE, SIZE_RES_ID, "" );
    end;
  end if;
  RESOURCES.CLOSE_RES_FILE( RF );								--| ECRIT LA CARTE ET LA RESSOURCE

end	SET_APP_MEMORY_SIZE;



--______________________________________________________________________________________________________________________
										--| (8)
	procedure		SET_FRONT_PROGRAM	( T :TSK ) is

  ANCIEN			: constant TSK		:= GLOBALES.INTERACTIVE_TSK;		--| LOT 5A. L'ANCIEN PREMIER PLAN PASSE EN TETE DE LA
begin												--| CHAINE DES PROGRAMMES EN ARRIERE-PLAN (S'IL VIT
  if T = NO_TSK or else T = ANCIEN										--| ENCORE) ; CHACUN RECEVRA SON EVENEMENT DE PASSAGE
     or else ( T /= GLOBALES.FINDER_TSK and then FICHE_DE( T ) = 0 ) then				--| (EN_ARRIERE_PLAN, EN_AVANT_PLAN). LES FENETRES DE
    return;											--| T PASSENT DEVANT, LE MENU DES PROGRAMMES EST REFAIT
  end if;
  RETIRE_DE_LA_CHAINE( T );
  RETIRE_DE_LA_CHAINE( ANCIEN );								--| (JAMAIS DEUX FOIS DANS LA CHAINE)
  if ANCIEN /= NO_TSK and then ( ANCIEN = GLOBALES.FINDER_TSK or else FICHE_DE( ANCIEN ) /= 0 ) then
    GLOBALES.GLOBS( GADR( ANCIEN ) ).all.NEXT_INTERACTABLE := GLOBALES.INTERACTABLES;
    GLOBALES.INTERACTABLES := ANCIEN;
    GLOBALES.GLOBS( GADR( ANCIEN ) ).all.VERS_ARRIERE_PLAN := TRUE;
    GLOBALES.GLOBS( GADR( ANCIEN ) ).all.VERS_AVANT_PLAN   := FALSE;
  end if;
  GLOBALES.INTERACTIVE_TSK := T;
  GLOBALES.GLOBS( GADR( T ) ).all.VERS_AVANT_PLAN   := TRUE;
  GLOBALES.GLOBS( GADR( T ) ).all.VERS_ARRIERE_PLAN := FALSE;
  WINDOWS.INTERACTIVE_TSK_WINS_IN_FRONT;
  GLOBALES.VERSION_PROGRAMMES := GLOBALES.VERSION_PROGRAMMES + 1;
  MENUS.DRAW_MENU_BAR;

end	SET_FRONT_PROGRAM;


--______________________________________________________________________________________________________________________
										--| (9)
	procedure		GET_EXITED		( NAME :out FILNAM; RESULT :out LAUNCH_RESULT; FOUND :out BOOLEAN ) is

begin												--| LOT 5A. APPELE PAR LE BUREAU APRES CHAQUE
  FOUND := FALSE;										--| EVENEMENT : UN PROGRAMME TERMINE DONT LA TACHE
  for N in FICHES'RANGE loop									--| EST FINIE EST LIBERE ICI, DANS LE CONTEXTE DU
    if FICHES( N ).ETAT = TERMINE and then FICHES( N ).TACHE.all'TERMINATED then			--| BUREAU, QUI DETIENT LE JETON
      declare
        F			: FICHE			renames FICHES( N );
      begin
        DISPOSE_TSK( F.T );
        DISPOSE_PROG( F.P );
        DISPOS_PTR( EN_ADRESSE( F.Z ) );							--| TOUT CE QUE LE PROGRAMME A ALLOUE DANS SA
        LIBERE( F.G );									--| ZONE EST RENDU AVEC ELLE
        LIBERE_DOCS( F.DOCS );
        LIBERE_TACHE( F.TACHE );
        LIBERE_CHAINE( F.CHEMIN );
        CHARGEUR_HOTE.DECHARGE( F.E );
        TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & F.NOM.S( 1 .. NATURAL( F.NOM.LEN ) ) & " TERMINE, "
                          & LAUNCH_RESULT'IMAGE( F.RESULTAT ) & ", ZONE DE" & LONG'IMAGE( F.TAILLE / 1024 )
                          & " KO, ZONE ORIGINE :" & SBYTES'IMAGE( F.LIBRE_AVANT ) & " ->"
                          & SBYTES'IMAGE( FREE_MEM( ORIG_ZONE ) ) & " OCTETS LIBRES" );
        NAME   := F.NOM;
        RESULT := F.RESULTAT;
        FOUND  := TRUE;
        F.ETAT := LIBRE;
        F.T    := NO_TSK;
      end;
      return;
    end if;
  end loop;

end	GET_EXITED;


--______________________________________________________________________________________________________________________
										--| (10)
	procedure		CANCEL_SHUTDOWN		is						--| LOT 5F. LE PROGRAMME A RECU STOP_EVENT (ETEINDRE) ET
												--| REFUSE DE SE TERMINER : L'UTILISATEUR A ANNULE SA
begin												--| QUESTION ("ENREGISTRER ?"...). LE BUREAU RENONCE A
  GLOBALES.ARRET_REFUSE := TRUE;									--| ETEINDRE ; HORS D'UN ETEINDRE, L'APPEL EST SANS EFFET
end	CANCEL_SHUTDOWN;


--======================================================================================================================
begin
  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_SEG_LOAD ) := SEGMENT_LOADER_TOC'ADDRESS;		--| PORTER L'ADRESSE DE LA TOC SEGMENT_LOADER
end	IMPL;											--| DANS LA TABLE DES TOCS DU SYSTEME
