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

with TEXT_IO, UNCHECKED_CONVERSION, UNCHECKED_DEALLOCATION;
with DISPATCH, GLOBALES, CHARGEUR_HOTE;

separate( KALINDA.SEGMENT_LOADER )
--======================================================================================================================

			package body			IMPL			is

--======================================================================================================================

  use TYPES, MEMORY, FILES, NOYAU, WINDOWS;

  function  LAUNCH		( NAME :STRING; FROM_FOLDER :FOLDER )		return LAUNCH_RESULT;	--| (0)
  procedure EXIT_TO_SHELL;										--| (1)

  SEGMENT_LOADER_TOC		: constant DISPATCH.TOC ( 0..1 ) := (					--| TABLE DE SAUT
				  LAUNCH'ADDRESS,		EXIT_TO_SHELL'ADDRESS
				  );

  TAILLE_ZONE			: constant SBYTES	:= 384 * 1024;				--| EN ATTENDANT LA RESSOURCE SIZE DU PROGRAMME

  FIN_DEMANDEE			: exception;							--| LEVEE PAR EXIT_TO_SHELL, ARRETEE PAR LA TACHE
  EN_COURS			: TSK			:= NO_TSK;				--| LA TACHE DU PROGRAMME LANCE

  task type PROGRAMME		is								--| UNE TACHE ADA PAR PROGRAMME LANCE
    entry DEMARRE ( E :CHARGEUR_HOTE.POINTS_D_ENTREE );
    entry FIN ( RESULTAT :out LAUNCH_RESULT );
  end PROGRAMME;

  type PROGRAMME_REF		is access PROGRAMME;

  procedure LIBERE		is new UNCHECKED_DEALLOCATION( GLOBALES.PROG_TASK_GLOBS, GLOBALES.APROG_TASK_GLOBS );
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

  SET_ZONE( ORIG_ZONE );									--| LA ZONE DU PROGRAMME, PRISE DANS LA ZONE
  begin												--| ORIGINE ; ELLE DEVIENT LA ZONE COURANTE
    NEW_ZONE( TAILLE_ZONE );
    Z := GET_ZONE;
  exception
    when others =>
      SET_ZONE( ZONE_APPELANTE );
      CHARGEUR_HOTE.DECHARGE( E );
      return NOT_ENOUGH_MEMORY;
  end;

  G := new GLOBALES.PROG_TASK_GLOBS'(								--| SES GLOBALES
	CUR_ZONE		=> Z,
	MEM_SIZE		=> TAILLE_ZONE,
	STK_SIZE		=> 0,
	STK_LIMIT		=> SYSTEM.NULL_ADDRESS,
	ACTIVE_TE_HDL		=> null,
	CUR_FOLDER		=> FROM_FOLDER,							--| LE DOSSIER DU PROGRAMME EST SON DOSSIER COURANT
	THE_PORT		=> GET_W_MGR_PORT,						--| COMME APRES INIT_WINDOWS
	RES_GLOBS		=> RESOURCES.DEFAULT_RES_GLOBS,
	INFOAPPLITACHE		=> 0,
	NEXT_INTERACTABLE	=> NO_TSK
	);
  P := NEW_PROG( NAME, Z, G.all'ADDRESS, TAILLE_ZONE );					--| SON BLOC PROGRAMME, SA ZONE DONNEE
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
  SET_CUR_TSK( APPELANT );									--| LE JETON REVIENT A L'APPELANT
  GLOBALES.INTERACTIVE_TSK := INTERACTIVE_AVANT;
  EN_COURS := NO_TSK;

  SET_ZONE( ZONE_APPELANTE );									--| TOUT CE QUE LE PROGRAMME A ALLOUE DANS SA
  DISPOSE_TSK( T );										--| ZONE EST RENDU AVEC ELLE
  DISPOSE_PROG( P );
  DISPOS_PTR( EN_ADRESSE( Z ) );
  LIBERE( G );
  CHARGEUR_HOTE.DECHARGE( E );

  TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " TERMINE, " & LAUNCH_RESULT'IMAGE( R )
		    & ", ZONE ORIGINE :" & SBYTES'IMAGE( LIBRE_AVANT ) & " ->" & SBYTES'IMAGE( FREE_MEM( ORIG_ZONE ) )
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


--======================================================================================================================
begin
  DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_SEG_LOAD ) := SEGMENT_LOADER_TOC'ADDRESS;		--| PORTER L'ADRESSE DE LA TOC SEGMENT_LOADER
end	IMPL;											--| DANS LA TABLE DES TOCS DU SYSTEME
