--        1         2         3         4         5         6         7         8         9         10        11        12
--
--	SEGMENT_LOADER		LANCEMENT DES PROGRAMMES (LOT 4A ; INSIDE MACINTOSH II-53, "THE SEGMENT LOADER")
--
--	UN PROGRAMME EST LANCE DEPUIS UN FICHIER DE TYPE APPL. SA PARTIE DONNEES DONNE LE CHEMIN, SUR L'HOTE, DE LA
--	BIBLIOTHEQUE QUI LE CONTIENT (appli_x86_64_X11/libNOM.so) ; NOM EST SON PROGRAMME PRINCIPAL. LAUNCH :
--	  - LE CHARGE PAR CHARGEUR_HOTE, QUI ECRIT DANS LA BIBLIOTHEQUE L'ADRESSE DES TABLES DU SYSTEME ;
--	  - LUI DONNE UNE ZONE (PRISE DANS LA ZONE ORIGINE), UN BLOC PROGRAMME ET UN BLOC DE TACHE DU NOYAU, ET SES
--	    GLOBALES (PORT, DOSSIER COURANT, RESSOURCES...) ;
--	  - LUI PASSE LE JETON TOOLBOX (CUR_TSK) ET LE FLUX INTERACTIF, PUIS L'EXECUTE DANS UNE TACHE ADA ;
--	  - A SA FIN (NORMALE, PAR EXIT_TO_SHELL OU SUR EXCEPTION) : RETIRE SES FENETRES, REND LE JETON A L'APPELANT,
--	    RAMENE LA ZONE COURANTE, LIBERE ZONE, BLOCS ET GLOBALES, FINALISE ET DECHARGE LA BIBLIOTHEQUE.
--	L'APPELANT (LE BUREAU) ATTEND : UN SEUL PROGRAMME A LA FOIS APPELLE LE TOOLBOX.
--
--	LOT 4B : LA TAILLE DE LA ZONE VIENT DE LA RESSOURCE DE TAILLE (SIZE -1) DE LA PARTIE RESSOURCES DU PROGRAMME,
--	"#NOM", QUI EST OUVERTE PENDANT TOUTE SA VIE COMME SON FICHIER DE RESSOURCES COURANT ; LES DOCUMENTS DONNES PAR
--	SET_APP_FILES AVANT LAUNCH LUI SONT TRANSMIS (COUNT_APP_FILES, GET_APP_FILES, CLR_APP_FILES).

with TEXT_IO, IO_EXCEPTIONS, UNCHECKED_CONVERSION, UNCHECKED_DEALLOCATION;
with DISPATCH, GLOBALES, CHARGEUR_HOTE;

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

  SEGMENT_LOADER_TOC		: constant DISPATCH.TOC ( 0..7 ) := (					--| TABLE DE SAUT
				  LAUNCH'ADDRESS,		EXIT_TO_SHELL'ADDRESS,
				  SET_APP_FILES'ADDRESS,	COUNT_APP_FILES'ADDRESS,
				  GET_APP_FILES'ADDRESS,	CLR_APP_FILES'ADDRESS,
				  APP_MEMORY_SIZE'ADDRESS,	SET_APP_MEMORY_SIZE'ADDRESS
				  );

  type DOCUMENTS_REF		is access APP_FILE_LIST;
  DOCS				: DOCUMENTS_REF		:= null;				--| LES DOCUMENTS DU PROGRAMME (SET_APP_FILES)
  MESSAGE_DOCS			: APP_MESSAGE		:= APP_OPEN;

  FIN_DEMANDEE			: exception;							--| LEVEE PAR EXIT_TO_SHELL, ARRETEE PAR LA TACHE
  EN_COURS			: TSK			:= NO_TSK;				--| LA TACHE DU PROGRAMME LANCE

  task type PROGRAMME		is								--| UNE TACHE ADA PAR PROGRAMME LANCE
    entry DEMARRE ( E :CHARGEUR_HOTE.POINTS_D_ENTREE );
    entry FIN ( RESULTAT :out LAUNCH_RESULT );
  end PROGRAMME;

  type PROGRAMME_REF		is access PROGRAMME;

  procedure LIBERE		is new UNCHECKED_DEALLOCATION( GLOBALES.PROG_TASK_GLOBS, GLOBALES.APROG_TASK_GLOBS );
  procedure LIBERE_DOCS		is new UNCHECKED_DEALLOCATION( APP_FILE_LIST, DOCUMENTS_REF );
  package   TAILLES		is new HANDLES( SIZE_RES );						--| LA RESSOURCE DE TAILLE, TYPEE
  procedure LIS			is new INPUT( CHARACTER );
  function  EN_ADRESSE		is new UNCHECKED_CONVERSION( ZONE, SYSTEM.ADDRESS );	--| UNE ZONE EST UN BLOC FIXE DE SA ZONE MERE


--______________________________________________________________________________________________________________________

  task body PROGRAMME is
    ENTREES			: CHARGEUR_HOTE.POINTS_D_ENTREE;
    R				: LAUNCH_RESULT		:= NORMAL_EXIT;
  begin
    accept DEMARRE ( E :CHARGEUR_HOTE.POINTS_D_ENTREE ) do
      ENTREES := E;
    end DEMARRE;
    declare
      procedure INIT;						pragma INTERFACE( ADA, INIT );
								for INIT use at ENTREES.INIT;
      procedure PRINCIPAL;					pragma INTERFACE( ADA, PRINCIPAL );
								for PRINCIPAL use at ENTREES.PRINCIPAL;
      procedure FINAL;						pragma INTERFACE( ADA, FINAL );
								for FINAL use at ENTREES.FINAL;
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
    accept FIN ( RESULTAT :out LAUNCH_RESULT ) do
      RESULTAT := R;
    end FIN;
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

  APPELANT			: constant TSK		:= CUR_TSK;
  INTERACTIVE_AVANT		: constant TSK		:= GLOBALES.INTERACTIVE_TSK;
  ZONE_APPELANTE		: constant ZONE		:= GET_ZONE;
  LIBRE_AVANT			: constant SBYTES	:= FREE_MEM( ORIG_ZONE );
  E				: CHARGEUR_HOTE.POINTS_D_ENTREE;
  Z				: ZONE;
  G				: GLOBALES.APROG_TASK_GLOBS;
  P				: PROG;
  T				: TSK;
  TACHE				: PROGRAMME_REF;
  R				: LAUNCH_RESULT;
  PREFEREE, MINIMALE, TAILLE	: LONG;
  RF_PROG			: FILE_TYPE;							--| SA PARTIE RESSOURCES, OUVERTE POUR LUI
  RES_OUVERTE			: BOOLEAN		:= FALSE;
begin
  if EN_COURS /= NO_TSK then									--| UN SEUL PROGRAMME A LA FOIS (LE BUREAU
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " REFUSE, UN PROGRAMME EST DEJA LANCE" );		--| ATTEND) : PAS DE LANCEMENT DEPUIS UN
    return LOAD_FAILED;										--| PROGRAMME LANCE
  end if;

  declare											--| LE FICHIER APPL ILLISIBLE PROPAGE
    CHEMIN			: constant STRING	:= CHEMIN_HOTE( NAME, FROM_FOLDER );		--| NAME_ERROR, USE_ERROR OU END_ERROR
  begin
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " (" & CHEMIN & ")" );
    E := CHARGEUR_HOTE.CHARGE( CHEMIN, PRINCIPAL_DE( CHEMIN ), DISPATCH.ADRS_TOC'ADDRESS );
  exception
    when CHARGEUR_HOTE.CHARGEMENT_IMPOSSIBLE =>
      return LOAD_FAILED;
  end;

  LIS_TAILLE( NAME, FROM_FOLDER, PREFEREE, MINIMALE );						--| LA TAILLE DE SA ZONE
  SET_ZONE( ORIG_ZONE );									--| LA ZONE DU PROGRAMME, PRISE DANS LA ZONE
  begin												--| ORIGINE ; ELLE DEVIENT LA ZONE COURANTE.
    TAILLE := PREFEREE;										--| LA TAILLE SOUHAITEE, SINON LA TAILLE
    NEW_ZONE( SBYTES( TAILLE ) );								--| MINIMALE
  exception
    when others =>
      begin
        TAILLE := MINIMALE;
        NEW_ZONE( SBYTES( TAILLE ) );
      exception
        when others =>
          SET_ZONE( ZONE_APPELANTE );
          CHARGEUR_HOTE.DECHARGE( E );
          return NOT_ENOUGH_MEMORY;
      end;
  end;
  Z := GET_ZONE;

  G := new GLOBALES.PROG_TASK_GLOBS'(								--| SES GLOBALES
	CUR_ZONE		=> Z,
	MEM_SIZE		=> SBYTES( TAILLE ),
	STK_SIZE		=> 0,
	STK_LIMIT		=> SYSTEM.NULL_ADDRESS,
	ACTIVE_TE_HDL		=> null,
	CUR_FOLDER		=> FROM_FOLDER,							--| LE DOSSIER DU PROGRAMME EST SON DOSSIER COURANT
	THE_PORT		=> GET_W_MGR_PORT,						--| COMME APRES INIT_WINDOWS
	RES_GLOBS		=> RESOURCES.DEFAULT_RES_GLOBS,
	INFOAPPLITACHE		=> 0,
	NEXT_INTERACTABLE	=> NO_TSK
	);
  P := NEW_PROG( NAME, Z, G.all'ADDRESS, SBYTES( TAILLE ) );					--| SON BLOC PROGRAMME, SA ZONE DONNEE
  T := DECLARE_TSK( P, G.all'ADDRESS );							--| SON BLOC DE TACHE
  if P = NO_PROG or T = NO_TSK then								--| TABLES DU NOYAU PLEINES
    DISPOSE_TSK( T ); DISPOSE_PROG( P );
    SET_ZONE( ZONE_APPELANTE );
    DISPOS_PTR( EN_ADRESSE( Z ) );
    LIBERE( G );
    CHARGEUR_HOTE.DECHARGE( E );
    return NOT_ENOUGH_MEMORY;
  end if;

  EN_COURS := T;
  GLOBALES.INTERACTIVE_TSK := T;								--| LE FLUX INTERACTIF ET LE JETON TOOLBOX
  SET_CUR_TSK( T );										--| PASSENT AU PROGRAMME ; L'APPELANT ATTEND
  begin												--| SA PARTIE RESSOURCES DEVIENT SON FICHIER
    RESOURCES.OPEN_RES_FILE( RF_PROG, NAME, FROM_FOLDER );					--| DE RESSOURCES COURANT (DANS SES GLOBALES ;
    RES_OUVERTE := TRUE;									--| SA CARTE EST DANS SA ZONE)
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;
  end;
  begin
    TACHE := new PROGRAMME;
    TACHE.DEMARRE( E );
    TACHE.FIN( R );
    while not TACHE'TERMINATED loop
      delay 0.01;
    end loop;
    for K in 1 .. 64 loop									--| SES FENETRES RESTEES OUVERTES : FRONT_WINDOW
      exit when FRONT_WINDOW = NO_WINDOW;							--| NE REND QUE CELLES DE LA TACHE COURANTE
      declare
        W			: WINDOW		:= FRONT_WINDOW;
      begin
        DISPOSE_WINDOW( W );
      end;
    end loop;
  exception
    when others =>
      R := OTHER_EXCEPTION_RAISED;
  end;
  if RES_OUVERTE and then IS_OPEN( RF_PROG ) then						--| SAUF SI LE PROGRAMME L'A FERMEE LUI-MEME
    begin
      RESOURCES.CLOSE_RES_FILE( RF_PROG );
    exception
      when others => null;
    end;
  end if;
  SET_CUR_TSK( APPELANT );									--| LE JETON REVIENT A L'APPELANT
  GLOBALES.INTERACTIVE_TSK := INTERACTIVE_AVANT;
  EN_COURS := NO_TSK;

  SET_ZONE( ZONE_APPELANTE );									--| TOUT CE QUE LE PROGRAMME A ALLOUE DANS SA
  DISPOSE_TSK( T );										--| ZONE EST RENDU AVEC ELLE
  DISPOSE_PROG( P );
  DISPOS_PTR( EN_ADRESSE( Z ) );
  LIBERE( G );
  LIBERE_DOCS( DOCS );
  CHARGEUR_HOTE.DECHARGE( E );

  TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " TERMINE, " & LAUNCH_RESULT'IMAGE( R )
		    & ", ZONE DE" & LONG'IMAGE( TAILLE / 1024 ) & " KO, ZONE ORIGINE :" & SBYTES'IMAGE( LIBRE_AVANT ) & " ->" & SBYTES'IMAGE( FREE_MEM( ORIG_ZONE ) )
		    & " OCTETS LIBRES" );
  return R;

end	LAUNCH;


--______________________________________________________________________________________________________________________
										--| (1)
	procedure		EXIT_TO_SHELL		is

begin
  if EN_COURS /= NO_TSK and then CUR_TSK = EN_COURS then					--| SANS EFFET HORS D'UN PROGRAMME LANCE
    raise FIN_DEMANDEE;										--| ARRETEE PAR LA TACHE DU PROGRAMME, APRES
  end if;											--| SES PROPRES TRAITE-EXCEPTIONS EVENTUELS

end	EXIT_TO_SHELL;


--______________________________________________________________________________________________________________________
										--| (2)
	procedure		SET_APP_FILES		( MESSAGE :APP_MESSAGE; DOCUMENTS :APP_FILE_LIST ) is

begin												--| LE BUREAU, AVANT LAUNCH ; LA LISTE EST
  LIBERE_DOCS( DOCS );										--| RECOPIEE, INDICEE A PARTIR DE 1
  MESSAGE_DOCS := MESSAGE;
  if DOCUMENTS'LENGTH > 0 then
    DOCS := new APP_FILE_LIST( 1 .. DOCUMENTS'LENGTH );
    DOCS.all := DOCUMENTS;
  end if;

end	SET_APP_FILES;


--______________________________________________________________________________________________________________________
										--| (3)
	procedure		COUNT_APP_FILES		( MESSAGE :out APP_MESSAGE; COUNT :out NATURAL ) is

begin
  MESSAGE := MESSAGE_DOCS;
  if DOCS = null then
    COUNT := 0;
  else
    COUNT := DOCS'LENGTH;
  end if;

end	COUNT_APP_FILES;


--______________________________________________________________________________________________________________________
										--| (4)
	procedure		GET_APP_FILES		( INDEX :POSITIVE; THE_FILE :out APP_FILE ) is

begin
  if DOCS = null or else INDEX > DOCS'LAST then
    raise CONSTRAINT_ERROR;
  end if;
  THE_FILE := DOCS( INDEX );

end	GET_APP_FILES;


--______________________________________________________________________________________________________________________
										--| (5)
	procedure		CLR_APP_FILES		( INDEX :POSITIVE ) is

begin												--| INSIDE MACINTOSH : LE TYPE DU DOCUMENT
  if DOCS /= null and then INDEX <= DOCS'LAST then						--| TRAITE EST MIS A ZERO
    DOCS( INDEX ).F_TYPE := ( others => ASCII.NUL );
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


--======================================================================================================================
begin
  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_SEG_LOAD ) := SEGMENT_LOADER_TOC'ADDRESS;		--| PORTER L'ADRESSE DE LA TOC SEGMENT_LOADER
end	IMPL;											--| DANS LA TABLE DES TOCS DU SYSTEME
