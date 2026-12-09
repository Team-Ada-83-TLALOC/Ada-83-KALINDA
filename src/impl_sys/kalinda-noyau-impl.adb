
with UNCHECKED_CONVERSION, DISPATCH, KALINDA, GLOBALES, ASM_CODE;
use  KALINDA;

separate( KALINDA.NOYAU )
--======================================================================================================================

		package body			IMPL				is

--======================================================================================================================

  use CALENDAR, SYSTEM, TYPES, MEMORY;

  SYSTEM_GLOBS		: GLOBALES.PROG_TASK_GLOBS := (

	--| GLOBALES MEMORY
				CUR_ZONE	=> MEMORY.GET_ZONE,						--| POINTEUR DE ZONE DU PROGRAMME
				MEM_SIZE	=> 128 * 1024,						--| TAILLE DE LA MEMOIRE ALLOUEE AU PROGRAMME
				STK_SIZE	=> 32 * 1024,						--| UTILE SI L'ON MODIFIE LA PILE POUR SAVOIR SI ELLE A ETE AGRANDIE
				STK_LIMIT	=> SYSTEM.NULL_ADDRESS,					--| UTILISE POUR ANTICIPER LES DEPASSEMENTS DE PILE

	--| GLOBALES FILES
				CUR_FOLDER	=> FILES.NO_FOLDER,					--| REPERTOIRE COURANT POUR LES OPERATIONS FICHIER DE LA TACHE

	--| GLOBALES DRAW
				THE_PORT	=> null,							--| PORT GRAPHIQUE COURANT DU PROGRAMME
				RAND_SEED => 1,							--| LOT 6D : GRAINE DE RANDOM

	--| GLOBALES TEXT_EDIT
				ACTIVE_TE_HDL	=> null,

	--| GLOBALES RESOURCES
				RES_GLOBS	=> RESOURCES.DEFAULT_RES_GLOBS,

	--| GLOBALES NOYAU
				INFOAPPLITACHE	=> 0,						--| INFORMATION ASSOCIEE À LA TACHE (UTILE POUR LE PASSAGE DE PARAMÈTRES AU DEMARRAGE)
				NEXT_INTERACTABLE	=> NOYAU.NO_TSK,
				VERS_ARRIERE_PLAN	=> FALSE,						--| LOT 5A
				VERS_AVANT_PLAN	=> FALSE,
				ARRET_DEMANDE	=> FALSE,		--| LOT 5B
				FIN_FORCEE	=> FALSE,
				DOCUMENTS_DONNES	=> FALSE,
				BARRE		=> MENUS.NO_MBAR,
				VOL_PROGRAMME	=> FILES.NO_VOLUME,
				EN_DIALOGUE	=> 0,						--| LOT 5F
				DIALOGUES		=> null,						--| LOT 6Q
				MASQUE_EVENEMENTS => KALINDA.EVENTS.EVERY_EVENT				--| LOT 6M : LES GLOBALES DU SYSTEME SONT ELABOREES AVANT EVENTS ; ELLES NE SERVENT QU'AU DEMARRAGE
      				);								--| ENREGISTREMENT DE GLOBALES DU SYSTEME

  THE_GLOBS			: GLOBALES.APROG_TASK_GLOBS	:= GLOBALES.GLOBS( SYSTEM_GLOBS'ADDRESS );	--| ADRESSE DES VARIABLES GLOBALES DE LA TACHE EN COURS


	--| TACHES VERTICAL RETRACE (VERTICAL BLANKING)

  type VBL_TASK;
  type AVBL_TASK			is access VBL_TASK;
  type VBL_TASK			is record
				  NEXT		: AVBL_TASK;
				  PROC_ADDR	: ADDRESS;
				  COUNT		: NATURAL;
				  PHASE		: NATURAL;
				end record;

  procedure VINSTALL		( AVBL :AVBL_TASK );
  procedure VREMOVE			( AVBL :AVBL_TASK );
  function TO_AVBL_TASK		is new UNCHECKED_CONVERSION( SYSTEM.ADDRESS, AVBL_TASK );


					--  INITIALISATION
  
  procedure GO			( NOM :STRING; HEAP_SIZE, STK_SIZE :SBYTES; STK_LIMIT, CODE :ADDRESS );	--| (0)

					--  GESTION DES PROGRAMMES
  
  function  SYSTEM_PROG								return PROG;	--| (1)
  function  NEW_PROG		( NOM :STRING; PROG_ZONE :ZONE; GLOBS :ADDRESS;				--| (2)
				  MEM_SIZE :SBYTES)					return PROG;
  function  FIND_PROG		( SIGNATURE :OS_TYPE )				return PROG;	--| (3)
  procedure DISPOSE_PROG		( THE_PROG :PROG );							--| (4)
       
					--  GESTION DES TACHES
  
  function  NEW_TSK			( PRIORITY :PRIO; DEBUG: BOOLEAN; STK_LIMIT, CODE :ADDRESS;			--| (5)
				  STK_SIZE :SBYTES; TSK_INFO :LONG; P :PROG )		return TSK;
  function  NEW_SUB_TSK		( PRIORITY :PRIO; DEBUG: BOOLEAN; STK_LIMIT, CODE :ADDRESS;			--| (6)
				  STK_SIZE :SBYTES; TSK_INFO :LONG )			return TSK;
  procedure ACTIVATE		( T :TSK );							--| (20) RAJOUTEE
  function  CUR_TSK									return TSK;	--| (7)
  procedure SET_GADR		( T :TSK; A :ADDRESS );						--| (8) 
  function  GADR			( T :TSK )					return ADDRESS;	--| (9)
  function  GET_TSK_INFO		( T :TSK )					return LONG;	--| (21) RAJOUTEE
  procedure END_TSK			( T :in out TSK );							--| (10)
  procedure DISPOSE_TSK		( T :in out TSK );							--| (11)
  function  DECLARE_TSK		( P :PROG; GLOBS :ADDRESS )				return TSK;	--| (22) LOT 4A
  procedure SET_CUR_TSK		( T :TSK );							--| (23) LOT 4A

					--  ALLOCATION ET LIBERATION DES ENTREES DE TACHE
   
  function  NEW_NTRY		( T :TSK )					return NTRY;	--| (12)
  procedure DISPOSE_NTRY		( N :in out NTRY );							--| (13)

					--  COMMUNICATION ENTRE TACHES
   
  procedure IT_CALL			( N :NTRY; M :MESSAGE );						--| (14)
  procedure CALL_RDV		( N :NTRY; M :MESSAGE );						--| (15)
  procedure CALL_RDV_WAIT		( N :NTRY; M :MESSAGE; WAIT :DURATION );				--| (16)
  procedure ACCEPT_RDV		( N :NTRY; M :out MESSAGE; WAITER :out TSK );				--| (17)
  procedure ACCEPT_RDV_WAIT		( N: NTRY; M :out MESSAGE; WAITER :out TSK;				--| (18)
				  WAIT :DURATION );
  procedure END_RDV 		( WAITER :TSK );							--| (19)


  NOYAU_TOC		: constant DISPATCH.TOC ( 0..23 ) := (						--| TABLE DE SAUT
			-- 0  A  7
			GO'ADDRESS,			SYSTEM_PROG'ADDRESS,
			NEW_PROG'ADDRESS,			FIND_PROG'ADDRESS,
			DISPOSE_PROG'ADDRESS,		NEW_TSK'ADDRESS,
			NEW_SUB_TSK'ADDRESS,		CUR_TSK'ADDRESS,
			-- 8  A  15	
			SET_GADR'ADDRESS,			GADR'ADDRESS,
			END_TSK'ADDRESS,			DISPOSE_TSK'ADDRESS,
			NEW_NTRY'ADDRESS,			DISPOSE_NTRY'ADDRESS,
			IT_CALL'ADDRESS,			CALL_RDV'ADDRESS,
			-- 16  A 21
			CALL_RDV_WAIT'ADDRESS,		ACCEPT_RDV'ADDRESS,
			ACCEPT_RDV_WAIT'ADDRESS,		END_RDV'ADDRESS,
			ACTIVATE'ADDRESS,			GET_TSK_INFO'ADDRESS,
			-- 22 A 23
			DECLARE_TSK'ADDRESS,			SET_CUR_TSK'ADDRESS
			);
 
  INITED				: BOOLEAN			:= FALSE;					--| MIS A VRAI SI LE NOYAU EST INITIALISE
  DESK_STK_SIZE			: constant SBYTES		:= 128*1024;				--| 128 KO DE PILE POUR LE BUREAU
  DESK_HEAP_SIZE			: constant SBYTES		:= 512*1024;				--| 512 KO DE TAS POUR LE BUREAU


					--  BLOCS PROGRAMMES

  type PCB_REC			is record								--| PROGRAM CONTROL BLOCK
				  NEXT		: PROG;						--| CHAINAGE AU BLOC PROGRAMME SUIVANT
				  NAME		: TYPES.FILNAM;					--| NOM DU PROGRAMME (NOM DE FICHIER PROGRAMME)
				  SIGNATURE	: OS_TYPE;					--| SIGNATURE DU PROGRAMME
				  FIRST_TSK	: TSK;						--| TACHE INITIALE ET INTERLOCUTRICE POUR LES MESSAGES AU PROGRAMME
				  PROG_ZONE	: MEMORY.ZONE;					--| ZONE MEMOIRE POUR LE TAS ET LA PILE DU PROGRAMME
				end record;

  type PCB_POOL			is array(PROG range 1..PROG'LAST) of PCB_REC;				--| TYPE TABLE DE BLOCS PROGRAMMES
  PCB				: PCB_POOL;							--| TABLE DES BLOCS PROGRAMMES	
  FREE_PCB			: PROG		:= 1;						--| PREMIER PCB LIBRE	

  PROG_LST			: PROG		:= NO_PROG;					--| LA LISTE CHAINEE DES PROGRAMMES


					--  BLOCS TACHES

  type TCB_REC			is record								--| TASK CONTROL BLOC
				  PREV, NEXT	: TSK;						--| POUR LE CHAINAGE DES TACHES EN ATTENTE DANS UNE FILE READY OU LA FILE DELAY OU LA LISTE DES TCB LIBRES
				  STATUS		: TSK_STATE;					--| ETAT D'EXECUTION DE LA TACHE
				  JOB		: PROG;						--| PROGRAMME AUQUEL PARTICIPE LA TACHE
				  PRIORITY,							--| PRIORITE DE LA TACHE
				  SAVED_PRIORITY	: PRIO;						--| ET PRIORITE SAUVEGARDEE LORS D'UN RENDEZ VOUS SUR UNE ENTREE
				  EVENTS		: NTRY;						--| ENTREE PRINCIPALE UTILISEE PAR LE SYSTEME POUR LA CIRCULATION D'EVENEMENTS
				  ENTRIES		: NTRY;						--| LISTE DES AUTRES ENTREES EVENTUELLES DE LA TACHE (PERMET DE LES DESALLOUER A LA TERMINAISON)
				  CALLER		: TSK;						--| TACHE EN COURS DE RENDEZ VOUS AVEC LA PRESENTE TACHE
				  DELAI_ATT	: DURATION;					--| SI EN ATTENTE (WAITING_ON_DELAY) ESPACEMENT AVEC LE WAITER PRECEDENT EN FILE D ATTENTE
				  GLOBS		: SYSTEM.ADDRESS;					--| INFORMATIONS SYSTEMES, VARIABLES GLOBALES
				  TSK_INFO	: LONG;
				  TSK_CHAIN	: TSK;						--| CHAINAGE DE TOUTES LES TACHES UTILE AU GESTIONNAIRE DE TACHES
				  INTERACTABLES	: TSK;						--| CHAINAGE DES TACHES QUI PEUVENT INTERAGIR, UTILE POUR LA COMMUTATION DES PROGRAMMES
				  TSK_STATE	: ASM_CODE.PROC_STATE;				--| ETAT PROCESSEUR DE LA TACHE (UTILE A LA COMMUTATION
				end record;

  type TCB_POOL			is array(TSK range 1..TSK'LAST) of TCB_REC;				--| TYPE TABLE DE TCB
  TCB				: TCB_POOL;							--| TABLE DES TASK CONTROL BLOCS	
  FREE_TSK			: TSK		:= 1;						--| PREMIER TCB LIBRE
  CURRENT_TSK			: TSK		:= NO_TSK;					--| TACHE EN COURS D'EXECUTION
  TSK_LST				: TSK		:= NO_TSK;					--| LISTE DE TOUTES LES TACHES DU SYSTEME
  DLY_LST				: TSK		:= NO_TSK;					--| LISTE DES TACHES EN ATTENTE SUR DELAY
  T_MAJ_DLY_LST			: TIME;								--| TEMPS DE DERNIERE MISE Ã€ JOUR DE LA LISTE DES ATTENTES SUR DELAY

  type RDY_LST			is record								--| TYPE LISTE DE CHAINAGE POUR LES TACHES PRETE
				  FIRST, LAST	: TSK	:= NO_TSK;
				end record;
  type LST_POOL	 		is array(PRIO) of RDY_LST;						--| TYPE POUR LA TABLE DES FILES DE TACHES PRETES PAR PRIORITE DECROISSANTE
  READY_TSKS			: LST_POOL;							--| TABLE DES FILES DE TACHES PRETES PAR PRIORITE DECROISSANTE

 	
	-- BLOCS RENDEZ-VOUS

  type RDV_TYPE			is ( NTRY_CALL, TSK_ACCEPT );						--| GENRE DE RENDEZ-VOUS : ON PEUT APPELER UNE ENTREE (ENVOI D'UN MESSAGE) OU S'Y ADRESSER POUR ACCEPTER UN MESSAGE
  type RVB_REC (TYP: RDV_TYPE := NTRY_CALL) is record							--| RENDEZ VOUS BLOCK ENFILE LORS D'UNE INTERACTION ENTRE TACHES
				  NEXT	: RDV;							--| INTERACTION SUIVANTE
				  case TYP is
				  when NTRY_CALL=>
					M : MESSAGE;						--| ACCES A UN CONTENU MESSAGE QUELCONQUE
				  when TSK_ACCEPT=>
					T : TSK;							--| TACHE EN ATTENTE DERRIERE UN MESSAGE POSTE
				  end case;
				end record;

  type RVB_POOL			is array(RDV range 1..RDV'LAST) of RVB_REC;				--| TYPE TABLE DE BLOCS RENDEZ-VOUS
  RVB				: RVB_POOL;							--| TABLE DES BLOCS D'INTERACTION AVEC LES ENTREES	
  FREE_RDV			: RDV		:= 1;						--| PREMIER BLOC D'INTERACTION LIBRE	


					--  BLOCS ENTREES

  type NTB_REC			is record								--| NTRY CONTROL BLOCK
				  NEXT		: NTRY;						--| ENTREE SUIVANTE (MULTIPLES ENTREES POSSIBLES POUR UNE TACHE)
				  OWNER		: TSK	:= NO_TSK;				--| TACHE PROPRIETAIRE DE L'ENTREE
				  FIRST, LAST	: RDV	:= NO_RDV;
				end record;

  type NTB_POOL			is array(NTRY range 1..NTRY'LAST) of NTB_REC;				--| TYPE TABLE DE BLOCS ENTREES
  NTB				: NTB_POOL;							--| TABLE DES BLOCS ENTREES	
  FREE_NTRY			: NTRY		:= 1;						--| PREMIER BLOC ENTREE LIBRE	


  NB_SWITCHES			: NATURAL		:= 0;						--| NOMBRE DE COMMUTATIONS DE TACHES
  NB_RDV				: RDV		:= RDV'LAST;					--| NOMBRE DE RENDEZ VOUS
  NB_GETS, NB_FREE			: NATURAL		:= 0;						--| NOMBRE D'ALLOCATIONS ET DESALLOCATIONS

					--  GESTION DES VBL_TASK

  VBL_LIST			: AVBL_TASK	:= null;						--| TETE DE LISTE DES TACHES VBL
  VBL_IT_NUMBER			: constant UBYTE	:= 16#20#;					--| L'INTERRUPTION TIMER EST VECTORISEE EN X20

  RDV_EPUISES, LIBERE_NO_RDV, ENTREE_ABSENTE		: exception;

  PROG_SYSTEME			: PROG;


--______________________________________________________________________________________________________________________

	function			ALLOCATION			return NTRY is

  E		: NTRY		:= FREE_NTRY;							--| NTRY A ALLOUER
begin
  if E /= NO_NTRY then										--| SI E INDIQUE QU'IL Y A UNE D'ENTREE LIBRE
    FREE_NTRY := NTB(E).NEXT;										--| METTRE L'ENTREE LIBRE SUR LA SUIVANTE DE LA LIBRE ACTUELLE
    NTB(E) := ( NEXT => NO_NTRY, OWNER => NO_TSK, others=> NO_RDV);						--| INITIALISER LA TETE DE FILE D'ENTREE ALLOUEE
  end if;
  return E;											--| RENDRE L'ENTREE

end ALLOCATION;


--______________________________________________________________________________________________________________________

	function			ALLOCATION			( FOR_PROG :PROG ) return TSK is

  T		: TSK		:= FREE_TSK;							--| TACHE A ALLOUER
begin
  if T /= NO_TSK then										--| S'IL Y A UN BLOC DE CONTROLE DE TACHE LIBRE
    FREE_TSK := TCB( FREE_TSK ).NEXT;									--| METTRE LA TACHE LIBRE SUR LA SUIVANTE DE LA LIBRE
												--| REMPLIR LE BLOC DE CONTROLE DE TACHE
    TCB(T) := (	PREV=> NO_TSK, NEXT	=> NO_TSK,							--| PAS DE CHAINAGE SUR UNE ENTREE (PAS DE CALL NI D'ACCEPT ! )
		STATUS		=> UNKNOWN,							--| A CE POINT PAS D'ETAT CARACTERISE
		JOB		=> FOR_PROG,							--| PROGRAMME PARENT CONNU
		PRIORITY		=> 0,								--| PRIORITE INIT A 0
		SAVED_PRIORITY	=> 0,								--| IDEM
		EVENTS		=> ALLOCATION,							--| ALLOUER L'ENTREE DES EVENEMENTS SYSTEMES
		ENTRIES		=> NO_NTRY,							--| PAS D'ENTREE NON SYSTEME
		CALLER		=> NO_TSK,							--| PAS DE TACHE APPELANT CE BLOC
		DELAI_ATT		=> 0.0,								--| N A DE SENS QUE SI EN ETAT WAITING_ON_DELAY
		GLOBS		=> NULL_ADDRESS,							--| PAS DE VARIABLES GLOBALES
		TSK_INFO		=> -1,								--| RIEN COMME INFO
		TSK_CHAIN		=> TSK_LST,							--| CHAINER LE BLOC DANS LA CHAINE DES BLOCS DE TACHE EXISTANTES
		INTERACTABLES	=> NO_TSK,							--| A CE POINT, NE PAS METTRE DANS LA LISTE DES TACHES AVEC LESQUELLES L'UTILISATEUR INTERAGIT
		TSK_STATE		=> ASM_CODE.NO_PROC_STATE						--| PAS D'ETAT PROCESSEUR MAINTENANT
		);
      
    TSK_LST := T;											--| METTRE EN TETE DE LISTE DES BLOCS DE TACHES EXISTANTES
  end if;
  return T;											--| RETOURNER LA TACHE

end	ALLOCATION;
--|---------------------------------------------------------------------------------------------------------------------

--|					INITIALISATION

--|---------------------------------------------------------------------------------------------------------------------
   
--______________________________________________________________________________________________________________________

	procedure			GO			( NOM :STRING; HEAP_SIZE, STK_SIZE :SBYTES;
							  STK_LIMIT, CODE :ADDRESS ) is

  T		: TSK;
  P		: PROG;
begin
  if INITED then return; end if;									--| NE RIEN FAIRE SI LE NOYAU EST DEJA INITIALISE

  P := NEW_PROG( NOM, GET_ZONE, NULL_ADDRESS, DESK_HEAP_SIZE );						--| ALLOUER UN BLOC DE CONTROLE PROGRAMME POUR LE FINDER	
  T := ALLOCATION( FOR_PROG => P );									--| ALLOUER UN BLOC DE CONTROLE DE TACHE POUR LE BUREAU	
  TCB(T).JOB	:= P;										--| LE PROGRAMME PARENT DE LA TACHE
  TCB(T).STATUS	:= RUNNING;									--| ON MENTIONNE LA TACHE EN ACTIVITE
  TCB(T).PRIORITY	:= APPL_PRIORITY;									--| PRIORITE PAR DEFAUT
  ASM_CODE.INIT_TSK_STATE( STK_SIZE, STK_LIMIT, CODE, TCB(T).TSK_STATE );					--| METTRE LE POINTEUR DE PILE ET L'ADRESSE DU DEBUT DE CODE DANS L'ETAT PROCESSEUR	
  CURRENT_TSK := T;											--| LA TACHE COURANTE EST CELLE CI
  INITED := TRUE;											--| LE NOYAU EST INITIALISE
  declare
    procedure EXE; pragma INTERFACE( ADA, EXE );     for EXE use at CODE;					--| DECLARATION PROTOTYPE POUR L'APPEL DU CODE
  begin
    EXE;												--| APPELER LE CODE
  end;

end	GO;
   
   
--|---------------------------------------------------------------------------------------------------------------------

--|					GESTION DES PROGRAMMES

--|---------------------------------------------------------------------------------------------------------------------

--______________________________________________________________________________________________________________________

	function			SYSTEM_PROG			return PROG is

begin 
  return PROG_SYSTEME;

end SYSTEM_PROG;


--______________________________________________________________________________________________________________________

	function			NEW_PROG				( NOM :STRING; PROG_ZONE :ZONE;
								  GLOBS :ADDRESS;
								  MEM_SIZE :SBYTES ) return PROG is

  P		: PROG		:= FREE_PCB;							--| PRENDE UNE REFERENCE DE PROGRAMME LIBRE
  LEN		: UBYTE		:= UBYTE( NOM'LENGTH );						--| LONGUEUR DU NOM DU PROGRAMME
  Z		: ZONE		:= PROG_ZONE;							--| LA ZONE DU PROGRAMME
begin
  if P /= NO_PROG then										--| S'IL Y A UN BLOC PROGRAMME
    FREE_PCB := PCB( FREE_PCB ).NEXT;									--| SORTIR LE BLOC PROGRAMME DE LA CHAINE
    if PROG_ZONE = NO_ZONE then									--| SI PAS DE ZONE MEMOIRE DONNEE
      NEW_ZONE( MEM_SIZE );										--| LA CREER
      Z := GET_ZONE;										--| AFFECTER A Z CETTE NOUVELLE ZONE
    end if;
    PCB(P) := (											--| REMPLIR LE BLOC DE CONTROLE PROGRAMME
		NEXT		=> PROG_LST,							--| CHAINER EN TETE DE LISTE DES BLOCS PROGRAMMES EN USAGE
		NAME		=> TYPES.COPY ( NOM ),						--| COPIER LE NOM DU PROGRAMME
		SIGNATURE		=> ('!','!','!','!'),						--| SIGNATURE INITIALEMENT "VIDE"
		FIRST_TSK		=> NO_TSK,							--| PAS DE TACHE APPARTENANT AU PROGRAMME
		PROG_ZONE		=> Z								--| ZONE DU PROGRAMME
		);  
    PROG_LST := P;											--| LOT 6K : LE BLOC ENTRE VRAIMENT DANS LA LISTE. IL N'Y ENTRAIT PAS :
  end if;												--| DISPOSE_PROG, QUI L'Y CHERCHE, NE LE RENDAIT JAMAIS, ET LE SIXIEME
												--| LANCEMENT D'UNE SESSION N'AVAIT PLUS DE BLOC PROGRAMME
  return P;											--| RETOURNER LE PROGRAMME

end	NEW_PROG;


--______________________________________________________________________________________________________________________

	function			FIND_PROG				( SIGNATURE :OS_TYPE ) return PROG is

  P		: PROG		:= PROG_LST;							--| REFERENCE DE PARCOURS INITIALISEE TOUT DE SUITE
begin												--| CHERCHER LE PROGRAMME DE SIGNATURE DONNEE DANS LA LISTE DES PROGRAMMES
  while P /= NO_PROG and then SIGNATURE /= PCB( P ).SIGNATURE loop						--| TANT QUE L'ON A PAS LA FIN DE LISTE NI LA BONNE SIGNATURE (LOT 6K : LA FIN D'ABORD, PCB( NO_PROG ) N'EXISTE PAS)
    P := PCB( P ).NEXT;										--| PASSER AU SUIVANT
  end loop;
  return P;											--| RENDRE LE PROGRAMME TROUVE OU NO_PROG

end	FIND_PROG;


--______________________________________________________________________________________________________________________

	procedure			DISPOSE_PROG			( THE_PROG :PROG ) is

begin
  if THE_PROG = NO_PROG then return; end if;								--| RIEN A FAIRE DANS CE CAS
  declare
    P		: PROG		:= PROG_LST;							--| REFERENCE DE PARCOURS INITIALISEE TOUT DE SUITE
    PREC		: PROG		:= NO_PROG;							--| REFERENCE DU BLOC PRECEDENT LE PARCOURS
  begin
    while P /= NO_PROG loop										--| PARCOURS SUR LE LISTE DES TACHES, TANT QUE PAS EN BOUT DE LISTE
      if P = THE_PROG then										--| SI C'EST CELUI CHERCHE
        if PREC = NO_PROG then									--| PAS DE PRECEDENT, ON RETIRE LE PREMIER PROGRAMME
          PROG_LST := PCB( P ).NEXT;									--| LA TETE DE LISTE DEVIENT LE SUIVANT DE L'ELIMINE
        else											--| PRECEDENT EXISTANT, EN MILIEU DE LISTE
          PCB( PREC ).NEXT := PCB( P ).NEXT;								--| CONTOURNER LE PROGRAMME RETIRE	
        end if;
        PCB( P ).NEXT := FREE_PCB; FREE_PCB := P;								--| LIBERER LE PROGRAMME
        return;											--| SORTIR DE LA ROUTINE
      end if;
      PREC := P; P := PCB( P ).NEXT;									--| PAS TROUVE, PASSER AU SUIVANT DE LA LISTE
    end loop;
  end;

end	DISPOSE_PROG;


--|---------------------------------------------------------------------------------------------------------------------

--|					GESTION DES TACHES

--|---------------------------------------------------------------------------------------------------------------------
   
--______________________________________________________________________________________________________________________

	procedure			ADD_READY			( T :TSK ) is				--| PLACE UNE TACHE DANS LA FILE DES TACHES PRETES DE PRIORITE CONVENABLE

begin
  if T = NO_TSK then return; end if;									--| SI ON AJOUTE "NO_TSK" E RIEN FAIRE DANS CE CAS
  declare
    PRIORITY	: PRIO 		:= TCB( T ).PRIORITY;						--| RAMENER LA PRIORITE DE LA TACHE
    T1		: TSK		renames READY_TSKS( PRIORITY ).FIRST;					--| RACCOURCI D'ECRITURE POUR LA PREMIERE TACHE PRETE DE LA PRIORITE CONSIDEREE
    TN		: TSK		renames READY_TSKS( PRIORITY ).LAST;					--| RACCOURCI D'ECRITURE POUR LA DERNIERE TACHE PRETE DE LA PRIORITE CONSIDEREE
  begin
    TCB( T ).NEXT := NO_TSK;										--| PLUS DE SUIVANT	
    if T1 = NO_TSK then
      TCB( T ).PREV := NO_TSK;
      READY_TSKS( PRIORITY ) := (FIRST =>T, LAST =>T);							--| SI LA FILE EST VIDE, METTRE TETE ET FIN SUR L'ELEMENT	
    else
      TCB( TN ).NEXT := T; TCB( T ).PREV := TN; TN := T;							--| SINON, CHAINER T EN FIN DE FILE     
    end if;	
  end;
  TCB( T ).STATUS := READY;										--| INDIQUER QU'ELLE EST PRETE

end	ADD_READY;


--______________________________________________________________________________________________________________________

	function			NEW_TSK			( PRIORITY :PRIO; DEBUG: BOOLEAN;
							  STK_LIMIT, CODE :ADDRESS; STK_SIZE :SBYTES;
							  TSK_INFO :LONG; P :PROG ) return TSK is

  TSK_CREEE	: TSK;
begin
  if P = NO_PROG then return NO_TSK; end if;								--| DEMANDER UNE NOUVELLE TACHE SANS PROGRAMME : PAS DE TACHE
  TSK_CREEE := ALLOCATION( FOR_PROG => P );								--| ALLOUER UN BLOC DE CONTROLE DE TACHE
  TCB( TSK_CREEE ).JOB := P;										--| AFFECTER LE PROGRAMME PARENT
  TCB( TSK_CREEE ).PRIORITY := PRIORITY;								--| AFFECTER LA PRIORITE
  TCB( TSK_CREEE ).TSK_INFO := TSK_INFO;								--| AFFECTER L INFO EXTERNE
  ASM_CODE.INIT_TSK_STATE( STK_SIZE, STK_LIMIT, CODE, TCB( TSK_CREEE ).TSK_STATE );				--| METTRE LE POINTEUR DE PILE ET L'ADRESSE DU DEBUT DE CODE DANS L'ETAT PROCESSEUR	
      
  return TSK_CREEE;

end	NEW_TSK;


--______________________________________________________________________________________________________________________

	function			NEW_SUB_TSK			( PRIORITY :PRIO; DEBUG: BOOLEAN;
								  STK_LIMIT, CODE :ADDRESS;
								  STK_SIZE :SBYTES;
								  TSK_INFO :LONG ) return TSK is
begin
  return NEW_TSK ( PRIORITY, DEBUG, STK_LIMIT, CODE, STK_SIZE, TSK_INFO, TCB(CURRENT_TSK).JOB);

end	NEW_SUB_TSK;


--______________________________________________________________________________________________________________________

	procedure			ACTIVATE			( T :TSK ) is

  TSK_EVINCEE		: TSK;
begin
  if TCB( CURRENT_TSK ).PRIORITY >= TCB( T ).PRIORITY then							--| SI LA TACHE COURANTE EST DE PRIORITE SUPERIEURE OU EGALE	
    TCB( T ).STATUS := READY; ADD_READY( T );								--| METTRE LA NOUVELLE TACHE DANS LA LISTE DES TACHES PRETES	
  else												--| SI LA NOUVELLE TACHE EST DE PLUS FORTE PRIORITE	
    TSK_EVINCEE := CURRENT_TSK;									--| LA TACHE EN COURS D'EXECUTION EST EVINCEE
    ADD_READY( TSK_EVINCEE ); CURRENT_TSK := T;								--| LA TACHE EVINCEE DEVIENT SIMPLEMENT PRETE, LA NOUVELLE TACHE DEVIENT COURANTE
    TCB(T).STATUS := RUNNING;										--| LA TACHE CREEE PREND L'ETAT D'EXECUTION	
    NB_SWITCHES := NB_SWITCHES+1;									--| COMPTER UNE COMMUTATION DE PLUS
    ASM_CODE.SWITCH( TCB( TSK_EVINCEE ).TSK_STATE'ADDRESS, TCB( CURRENT_TSK ).TSK_STATE'ADDRESS );			--| COMMUTER L'EXECUTION VERS LA NOUVELLE TACHE	
  end if;

end	ACTIVATE;


--______________________________________________________________________________________________________________________

	function			CUR_TSK			return TSK is

begin 
  if INITED then return CURRENT_TSK; else return NO_TSK; end if;

end	CUR_TSK;


--______________________________________________________________________________________________________________________

	procedure			SET_GADR			( T :TSK; A :SYSTEM.ADDRESS ) is

begin
  if T /= NO_TSK then										--| SI UNE TACHE EST DONNEE
    TCB( T ).GLOBS := A;										--| IMPOSER L'ADRESSE DE SES GLOBALES
  else												--| SINON
    THE_GLOBS := GLOBALES.GLOBS( A );									--| IMPOSER L'ADRESSE DES GLOBALES SYSTEME (UN PEU DANGEREUX DE GLOBALISER SUR NO_TSK)
  end if;

end SET_GADR;


--______________________________________________________________________________________________________________________

	function			GADR 			( T :TSK ) return SYSTEM.ADDRESS is

begin
  if T /= NO_TSK then										--| SI UNE TACHE EST DONNEE
    return TCB( T ).GLOBS;										--| RENDRE L'ADRESSE DE SES GLOBALES
  else												--| SINON
    return SYSTEM_GLOBS'ADDRESS;									--| RENDRE L'ADRESSE DES GLOBALES SYSTEME
  end if;

end GADR;


--______________________________________________________________________________________________________________________

	function			GET_TSK_INFO 			( T :TSK ) return LONG is

begin
  if T /= NO_TSK then										--| SI UNE TACHE EST DONNEE
    return TCB( T ).TSK_INFO;										--| RENDRE L'INFO EXTERNE
  else												--| SINON
    raise NO_TSK_GIVEN;										--| ERREUR
  end if;

end	GET_TSK_INFO;


--______________________________________________________________________________________________________________________

	function			DECLARE_TSK			( P :PROG; GLOBS :SYSTEM.ADDRESS ) return TSK is --| UNE TACHE ADA (LANCEE PAR LE SEGMENT LOADER) A UN BLOC
												--| DE TACHE POUR CUR_TSK, GADR ET LE PROPRIETAIRE DES
  T		: TSK		:= ALLOCATION( FOR_PROG => P );					--| FENETRES, MAIS NI PILE NI ETAT PROCESSEUR : LE
begin												--| MICRO-NOYAU NE LA COMMUTE PAS
  if P = NO_PROG then										--| LOT 6K : SANS PROGRAMME, PAS DE TACHE (PCB( NO_PROG )
    DISPOSE_TSK( T );										--| LEVAIT CONSTRAINT_ERROR, LE BLOC DE TACHE PRIS)
    return NO_TSK;
  end if;
  if T /= NO_TSK then
    TCB( T ).STATUS	:= RUNNING;
    TCB( T ).PRIORITY	:= APPL_PRIORITY;
    TCB( T ).GLOBS	:= GLOBS;
    if PCB( P ).FIRST_TSK = NO_TSK then
      PCB( P ).FIRST_TSK := T;
    end if;
  end if;
  return T;

end	DECLARE_TSK;


--______________________________________________________________________________________________________________________

	procedure			SET_CUR_TSK			( T :TSK ) is			--| LE JETON TOOLBOX : TANT QU'UN SEUL PROGRAMME A LA FOIS
												--| APPELLE LE TOOLBOX (LE BUREAU ATTEND L'APPLICATION),
begin												--| CUR_TSK EST CELUI QUI DETIENT LE JETON
  if T = NO_TSK then
    raise NO_TSK_GIVEN;
  end if;
  CURRENT_TSK := T;

end	SET_CUR_TSK;


--|---------------------------------------------------------------------------------------------------------------------

procedure SWITCH_READY_CUR_SLEEP ( CURRENTASLEEP :BOOLEAN ) is					--| RETIRE LA PREMIERE TACHE PRETE DE PLUS HAUTE PRIORITE ET ENDORT LA COURANTE SI DEMANDE

  CURPRIO, STOPPRIO		: PRIO;
  OLD_TSK, NEW_TSK		: TSK;
begin
  CURPRIO := TCB(CURRENT_TSK).PRIORITY;							--| PRIORITY COURANTE	
  if CURRENTASLEEP then							--| SI LA TACHE COURANTE DOIT ETRE ENDORMIE
    STOPPRIO := 0;								--| CHERCHER UNE TACHE PRETE JUSQU'A LA PLUS FAIBLE PRIORITE
  else								--| SI LA COURANTE N'EST PAS ENDORMIE
    STOPPRIO := CURPRIO+1;							--| EXAMINER SEULEMENT LES TACHES DE PLUS HAUTE PRIORITE
  end if;	

<<VOIR_SI_PRETE>>
  for NPRIORITY in reverse STOPPRIO..31 loop						--| PARCOURIR TOUS LES NIVEAUX DE PRIORITE DU PLUS AU MOINS PRIORITAIRE EN S'ARRETANT A CELUI CHOISI	
    declare
      T1	: TSK renames READY_TSKS(NPRIORITY).FIRST;					--| RACCOURCI D'ECRITURE POUR LA PREMIERE TACHE PRETE DE LA PRIORITE CONSIDEREE
      TL	: TSK renames READY_TSKS(NPRIORITY).LAST;					--| RACCOURCI D'ECRITURE POUR LA PREMIERE TACHE PRETE DE LA PRIORITE CONSIDEREE
   begin  
      if T1 /= NO_TSK then							--| SI UNE TACHE EST PRETE SUR LE PREMIER NIVEAU PRIORITAIRE
        NEW_TSK := T1;
        T1      := TCB(NEW_TSK).NEXT;
        if T1 = NO_TSK then TL           := NO_TSK;						--| PAS DE SUIVANTE IL Y AVAIT UNE SEULE PRETE A CE NIVEAU DE PRIORITE : METTRE LA QUEUE DE FILE A NO_TSK
        	   else TCB(T1).PREV := NO_TSK;						--| S IL Y A D AUTRES TACHES DANS LA FILE : LE SUIVANT N A PLUS DE PRECEDENT
        end if;
        TCB(NEW_TSK).STATUS := RUNNING;
        OLD_TSK             := CURRENT_TSK;
        CURRENT_TSK         := NEW_TSK;							--| LA TACHE ACTUELLE EST L'ANCIENNE TACHE, LA NOUVELLE TACHE DEVIENT L'ACTUELLE	
        if not CURRENTASLEEP then ADD_READY ( OLD_TSK); end if;					--| REMETTRE EN TACHE PRETE LA TACHE ACTUELLE SI ELLE N'EST PAS MISE EN SOMMEIL	
        ASM_CODE.SWITCH ( TCB(OLD_TSK).TSK_STATE'ADDRESS, TCB(NEW_TSK).TSK_STATE'ADDRESS );				--| COMMUTER A LA NOUVELLE TACHE	
        return;
      end if;
    end;
  end loop;
         								--| PAS DE CANDIDATE PRETE
  if CURRENTASLEEP then							--| SI LA TACHE COURANTE EST MISE EN ATTENTE	
    ASM_CODE.PROC_WAIT;							--| AUCUNE TACHE N'EST PRETE, ON ATTEND UNE INTERRUPTION QUI DOIT RENDRE UNE TACHE PRETE	
    goto VOIR_SI_PRETE;
  end if;
end SWITCH_READY_CUR_SLEEP;

--______________________________________________________________________________________________________________________

procedure END_TSK ( T :in out TSK ) is

  LAT	:TSK	:= T;
  N, TMP	:NTRY;
begin
  if T = NO_TSK then							--| SI L'ON PASSE NO_TSK ON TERMINE LA TACHE COURANTE
    T := CURRENT_TSK;
  end if;	
  N := TCB(T).ENTRIES;							--| POINTER LA LISTE DES ENTREES DE LA TACHE	
  while N /= NO_NTRY loop							--| S'IL Y A UNE ENTREE	
    TMP := NTB(N).NEXT; DISPOSE_NTRY ( N ); N := TMP;						--| POINTER LA SUIVANTE, LIBERER L'ENTREE, PREPARER POUR LA SUIVANTE	
  end loop;
  DISPOSE_TSK ( T );							--| LIBERER LE BLOC DE CONTROLE DE TACHE	
  SWITCH_READY_CUR_SLEEP ( TRUE );							--| ESSAYER DE PRENDRE UNE TACHE PRETE (LE DISPOSE PRECEDENT N'EMPECHE PAS CELA)

end	END_TSK;

--______________________________________________________________________________________________________________________

procedure DISPOSE_TSK ( T :in out TSK ) is
  P	: TSK	:= TSK_LST;						--| POINTE LA TETE DE LISTE DES TACHES EXISTANTES
  PREC	: TSK	:= NO_TSK;						--| PRECEDENTE DANS LA LISTE INIT A "RIEN"
begin
  if T = NO_TSK then return; end if;							--| RIEN A FAIRE DANS CE CAS
  while P /= NO_TSK loop							--| PARCOURS SUR LE LISTE DES TACHES	
    if P = T then								--| SI C'EST CELLE CHERCHEE	
      if PREC = NO_TSK then							--| C'EST LA PREMIERE DE LA LISTE QUI EST RETIREE
        TSK_LST := TCB(TSK_LST).TSK_CHAIN;						--| AVANCER LA LISTE DE TOUTES LES TACHES A LA SUIVANTE	
      else								--| ON RETIRE UNE TACHE AU MILIEU DE LA LISTE
        TCB(PREC).TSK_CHAIN:= TCB(P).TSK_CHAIN;						--| CONTOURNER LA TACHE RETIREE	
      end if;
      TCB(P).TSK_CHAIN := NO_TSK;							--| NETTOYER LE CHAMP TASKCHAIN	
      exit;								--| ALLER RENDRE LE BLOC A LA LISTE DES LIBRES	
    end if;
    PREC := P; P := TCB(P).TSK_CHAIN;							--| PASSER A LA SUIVANTE	
  end loop;
  if TCB(T).EVENTS /= NO_NTRY then									--| RENDRE L'ENTREE DES EVENEMENTS SYSTEME (ALLOUEE PAR
    NTB( TCB(T).EVENTS ).NEXT := FREE_NTRY; FREE_NTRY := TCB(T).EVENTS;					--| ALLOCATION ; DISPOSE_NTRY NE LA RENDAIT PAS : SON
    TCB(T).EVENTS := NO_NTRY;										--| PROPRIETAIRE EST NO_TSK)
  end if;
  TCB(T).NEXT := FREE_TSK; FREE_TSK := T;								--| SIMPLE CHAINAGE DU LE BLOC LIBERE EN TETE DE LA FILE DES BLOCS LIBRES
  T := NO_TSK;

end	DISPOSE_TSK;
   
   
   --|----------------------------------------------------------------------------------------------
   --|	ALLOCATION ET LIBERATION DES ENTREES DE TACHE		
   --|----------------------------------------------------------------------------------------------
   
--______________________________________________________________________________________________________________________

function NEW_NTRY ( T :TSK ) return NTRY is
  E	: NTRY	:= ALLOCATION;									--| ALLOUER UNE ENTREE
begin
  NTB(E) :=	( NEXT	=> TCB(T).ENTRIES,								--| CHAINER EN TETE DES ENTREES DE LA TACHE
	  OWNER	=> T,										--| TACHE PROPRIETAIRE
	  FIRST	=> NO_RDV,									--| LISTE APPELS VIDE
	  LAST	=> NO_RDV
	);
  TCB(T).ENTRIES := E; 										--| METTRE EN TETE DE LA LISTE DES ENTREES
  return E;											--| RETOURNER L'ENTREE
end NEW_NTRY;

--______________________________________________________________________________________________________________________

procedure DISPOSE_NTRY ( N :in out NTRY ) is
  R	: RDV;
begin
  if NTB(N).OWNER /= CURRENT_TSK then return; end if;							--| SEULE LA TACHE PROPRIETAIRE PEUT DETRUIRE SES ENTREES	
  if NTB(N).FIRST /= NO_RDV then									--| IL Y A DES RDV SUR L'ENTREE	
    loop
      R := NTB(N).FIRST;										--| PRENDRE L'INTERACTION EN TETE DE FILE	
      exit when R = NO_RDV; 
      NTB(N).FIRST := RVB(R).NEXT;									--| AVANCER LA TETE DE FILE
      RVB(R).NEXT := FREE_RDV; FREE_RDV := R;								--| LIBERER LE RDV
    end loop;											--| IL N'Y A PLUS D'ENTRYCALL	
  end if;
  NTB(N).NEXT := FREE_NTRY; FREE_NTRY := N;								--| RECHAINER L'ENTREE SUR LA FILE LIBRE
  N := NO_NTRY;
end	DISPOSE_NTRY;
	--------------------------------------------------------------------------------------------------------------
   
   
--|---------------------------------------------------------------------------------------------------------------------

					--  ALLOCATION ET LIBERATION DE MESSAGES

--|---------------------------------------------------------------------------------------------------------------------


					----------
	function				ALLOCATION			return RDV
is
  ETAT		: ASM_CODE.PROCESSOR_STATE;
  R		: RDV;
begin
  if FREE_RDV = NO_RDV then raise RDV_EPUISES; end if;
  ASM_CODE.SEMA( ETAT ); ASM_CODE.SLIT;									--| SAUVE L'ETAT MACHINE, COUPE LES INTERRUPTIONS
  R := FREE_RDV;
  FREE_RDV := RVB( R ).NEXT;										--| METTRE A JOUR LA LIBRE HORS DE TOUTE INTERRUPTION (QUI PEUT DEMANDER UN NOUVEAU MESSAGE)
  RVB( R ).NEXT := NO_RDV;										--| ISOLER
  ASM_CODE.REMA( ETAT );										--| RESTAURER L'ETAT MACHINE (LES INTERRUPTIONS SI ELLES ETAIENT AUTORISEES)
  return R;

end	ALLOCATION;
	--------------------------------------------------------------------------------------------------------------


					-------
	procedure				LIBERER					( R :RDV )
is
begin
  if R = NO_RDV then raise LIBERE_NO_RDV; end if;
  RVB( R ).NEXT := FREE_RDV; FREE_RDV := R;
end	LIBERER;
	--------------------------------------------------------------------------------------------------------------
   
   
--|---------------------------------------------------------------------------------------------------------------------

					--  COMMUNICATION ENTRE TACHES

--|---------------------------------------------------------------------------------------------------------------------
   
												--| RETIRE UN ELEMENT D'UNE ENTREE
					-------
	function				GET_RDV				( N   :NTRY;
									  TYP :RDV_TYPE )
									return RDV is	
  ETAT		: ASM_CODE.PROCESSOR_STATE;
  R		: RDV;
begin	
  if N = NO_NTRY then raise ENTREE_ABSENTE; end if;							--| IL FAUT UNE ENTREE	

  R := NTB(N).FIRST;										--| ON VA RENDRE CE QUI EST EN TETE DE FILE SI CA CONVIENT

  if R = NO_RDV or else RVB(R).TYP /= TYP then return NO_RDV; end if;						--| PAS DE RDV OU BIEN UN TYPE INCORRECT RETOURNER NO_RDV

  ASM_CODE.SEMA( ETAT ); ASM_CODE.SLIT;									--| SAUVE L'ETAT MACHINE, COUPE LES INTERRUPTIONS
  if R = NTB( N ).LAST then										--| IL N'Y A QU'UN SEUL ELEMENT
    NTB( N ).FIRST := NO_RDV;										--| FILE VIDE
    NTB( N ).LAST  := NO_RDV;										--| FILE VIDE
  else
    NTB( N ).FIRST := RVB( R ).NEXT;									--| DEFILER L'ELEMENT	
  end if;
  RVB( R ).NEXT := NO_RDV;										--| ASSURER SON ISOLEMENT
  ASM_CODE.REMA( ETAT );										--| RESTAURER L'ETAT MACHINE (LES INTERRUPTIONS SI ELLES ETAIENT AUTORISEES)
  return R;											--| RETOURNER CE QUI A ETE TROUVE

end GET_RDV;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE QUEUTE_RDV
procedure QUEUTE_RDV ( R :RDV; N :NTRY ) is
begin
  if N /= NO_NTRY then							--| IL FAUT UNE ENTREE	
    declare
      ETAT	: ASM_CODE.PROCESSOR_STATE;
      R_FIN	: RDV renames NTB(N).LAST;
    begin
      ASM_CODE.SEMA( ETAT ); ASM_CODE.SLIT;						--| SAUVE L'ETAT MACHINE, COUPE LES INTERRUPTIONS
      RVB(R).NEXT := NO_RDV;							--| ASSURER LA FIN DE CHAINAGE  
      if R_FIN = NO_RDV then							--| LA FILE EST VIDE
        NTB(N).FIRST := R;							--| DEBUT DE FILE ENTREE SUR R
      else								--| LA FILE EST NON VIDE
        RVB(R_FIN).NEXT := R;							--| CHAINER R EN FIN DE FILE
      end if;
      NTB(N).LAST := R;							--| METTRE LA FIN DE FILE SUR I	
      ASM_CODE.REMA( ETAT );							--| RESTAURER L'ETAT MACHINE (LES INTERRUPTIONS SI ELLES ETAIENT AUTORISEES)
    end;

  else								--| ENTREE ABSENTE : NE DEVRAIT PAS SE PRODUIRE
    raise ENTREE_ABSENTE;
  end if;
end QUEUTE_RDV;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE DELAY_TSK
procedure DELAY_TSK ( T :TSK; D :DURATION ) is						--| MISE EN ATTENTE SUR DELAY POUR LA DUREE D
  MAINTENANT	: TIME	:= CALENDAR.CLOCK;						--| TEMPS PRESENT
begin
  if DLY_LST = NO_TSK then							--| LA LISTE DELAY EST VIDE
    TCB(T).PREV := NO_TSK; TCB(T).NEXT := NO_TSK;						--| ISOLEE SUR LA LISTE
    TCB(T).DELAI_ATT := D;							--| DELAI A OBSERVER
    DLY_LST := T;								--| LA LISTE POINTE SUR CETTE UNIQUE TACHE
  else								--| LA LISTE DELAY CONTIENT AU MOINS UNE EXPECTANTE
LISTE_NON_VIDE:
    declare
      T_PARCOURS	: TSK	:= DLY_LST;						--| TETE DE LISTE
      P_RELATIVE	: DURATION	:= D;						--| PROFONDEUR TEMPORELLE INIT A LA DEMANDEE
    begin
      TCB(DLY_LST).DELAI_ATT := MAINTENANT - T_MAJ_DLY_LST;						--| RECALER L ECHEANCE RELATIVE POUR LA TETE DE LISTE DELAY

TROUVE_POSITION:								--| CHERCHER LA POSITION D INSERTION EN FONCTION DE LA PROFONDEUR TEMPORELLE DEMANDEE
      while D > TCB(T_PARCOURS).DELAI_ATT loop						--| LE DELAI MIS EN FILE EST PLUS PROFOND QUE CELUI DE L ELEMENT COURANT
        P_RELATIVE := P_RELATIVE - TCB(T_PARCOURS).DELAI_ATT;					--| RETIRER LA PROFONDEUR COURANTE DE LA DEMANDE	
        exit when TCB(T_PARCOURS).NEXT = NO_TSK;						--| SI DERNIERE EXPECTANTE SORTIR
        T_PARCOURS := TCB(T_PARCOURS).NEXT;						--| EXPECTANTE SUIVANTE
      end loop TROUVE_POSITION;

INSERER:								--| LA PROFONDEUR A ETE DETERMINEE ON INSERE APRES T_PARCOURS
      declare
        POST_INSEREE	: TSK	:= TCB(T_PARCOURS).NEXT;				--| SUIVANTE EVENTUELLE (DE T_PARCOURS DEVENANT SUIVANTE DE T)
      begin
        TCB(T).DELAI_ATT := P_RELATIVE;							--| RESTE DE PROFONDEUR = ECART MENTIONNE POUR T
        TCB(T).PREV := T_PARCOURS; TCB(T).NEXT := TCB(T_PARCOURS).NEXT; TCB(T_PARCOURS).NEXT := T;				--| INSERTION DE T DANS LA LISTE
        if POST_INSEREE /= NO_TSK then TCB(POST_INSEREE).DELAI_ATT := TCB(POST_INSEREE).DELAI_ATT - P_RELATIVE; end if;			--| RAJUSTER L ECART DE LA SUIVANTE EVENTUELLE QUI EST PLUS PROCHE DE T QU ELLE NE L ETAIT DE T_PARCOURS
      end INSERER;
      
    end LISTE_NON_VIDE;
  end if;
  T_MAJ_DLY_LST := MAINTENANT;							--| GARDER LE TEMPS ABSOLU DE CETTE MISE A JOUR
  TCB(T).STATUS := WAITING_ON_DELAY;							--| NOUVEL ETAT EN ATTENTE DELAY
end DELAY_TSK;

--______________________________________________________________________________________________________________________

procedure IT_CALL ( N :NTRY; M :MESSAGE ) is
  RA	: RDV	:= GET_RDV ( N, TSK_ACCEPT );					--| TENTER DE PRENDRE UN ACCEPT EN ATTENTE
  R	: RDV	:= ALLOCATION;						--| ALLOUER UNE INTERACTION
begin
  RVB(R) := ( TYP => NTRY_CALL, NEXT => NO_RDV, M => M );						--| PREPARER LA DEMANDE D'APPEL D'ENTREE
  QUEUTE_RDV ( R, N );							--| ENFILER LA DEMANDE D'APPEL
  if RA /= NO_RDV then							--| UNE TACHE ATTENDAIT L'APPEL ET A ETE DETACHEE
    declare
      ACCEPTRICE	: TSK	:= RVB( RA ).T;						--| PRENDRE LA TACHE RECEPTRICE (QUI A FAIT UN ACCEPT)	
    begin
      LIBERER ( RA );
      ADD_READY ( ACCEPTRICE );							--| LA DECLARER PRETE
    end;
  end if;	
end IT_CALL;

--______________________________________________________________________________________________________________________

procedure CALL_RDV ( N :NTRY; M :MESSAGE ) is
  RA	: RDV	:= GET_RDV ( N, TSK_ACCEPT );
  R	: RDV	:= ALLOCATION;						--| INTERACTION CORRESPONDANT AU MESSAGE
begin								--| ON ENFILE DEUX BLOCS RDV : UN MESSAGE ET LA TACHE APPELANTE (POUR DISTINGUER DE IT_CALL QUI N'ENFILE QU'UN MESSAGE)
  RVB(R) := ( TYP => NTRY_CALL, NEXT => NO_RDV, M => M );						--| PREPARER L'INTERACTION
  QUEUTE_RDV ( R, N );							--| ENFILER LA DEMANDE DE RENDEZ-VOUS SUR L'ENTREE
  TCB(CURRENT_TSK).STATUS := WAITING_ON_CALL;						--| DECLARER LA TACHE COURANTE EN ATTENTE SUR APPEL D'ENTREE

  R := ALLOCATION;								--| ALLOUER UNE SECONDE INTERACTION POUR ENFILER LA TACHE COURANTE
  RVB(R):= ( TYP => TSK_ACCEPT, NEXT => NO_RDV, T => CURRENT_TSK );					--| INITIALISER CETTE INTERACTION
  QUEUTE_RDV ( R, N );							--| ENFILER L'INTERACTION TACHE EN ATTENTE
  if RA /= NO_RDV then							--| S'IL Y A UNE TACHE RECEPTRICE
    declare
      ACCEPTRICE	: TSK	:= RVB( RA ).T;						--| ESSAYER DE PRENDRE UNE TACHE RECEPTRICE (QUI A FAIT UN ACCEPT);
    begin
      LIBERER ( RA );
      ADD_READY ( ACCEPTRICE );							--| LA DECLARER PRETE
    end;
  end if;
  SWITCH_READY_CUR_SLEEP ( TRUE );							--| ESSAYER DE PRENDRE UNE TACHE PRETE EN ENDORMANT LA PRESENTE	
end CALL_RDV;

--______________________________________________________________________________________________________________________

procedure CALL_RDV_WAIT ( N :NTRY; M :MESSAGE; WAIT :DURATION ) is
  RA	: RDV	:= GET_RDV ( N, TSK_ACCEPT );
  R	: RDV	:= ALLOCATION;						--| INTERACTION CORRESPONDANT AU MESSAGE
begin
  RVB(R) := ( TYP=> NTRY_CALL, NEXT => NO_RDV, M => M );						--| PREPARER L'INTERACTION
  QUEUTE_RDV ( R, N );							--| ENFILER LA DEMANDE DE RENDEZ-VOUS SUR L'ENTREE
  if RA /= NO_RDV then
    declare
      ACCEPTRICE	: TSK	:= RVB( RA ).T;						--| ESSAYER DE PRENDRE UNE TACHE RECEPTRICE (QUI A FAIT UN ACCEPT);
    begin
      LIBERER ( RA );
      ADD_READY ( ACCEPTRICE );							--| LA DECLARER PRETE
    end;
  else
    null; -- DEVRAIT ENDORMIR LA PRESENTE POUR LA DUREE WAIT
  end if;
  SWITCH_READY_CUR_SLEEP ( FALSE );							--| ESSAYER DE PRENDRE UNE TACHE PRETE SANS ENDORMIR LA PRESENTE	
end CALL_RDV_WAIT;

--______________________________________________________________________________________________________________________

procedure ACCEPT_RDV ( N :NTRY; M :out MESSAGE; WAITER :out TSK ) is
  R	: RDV;
  RT	: RDV;
  T	: TSK;
begin
  loop								--| BOUCLE POUR REPETER LE TEST DE REACTIVATION PAR ARRIVEE DE MESSAGE
    R := GET_RDV ( N, NTRY_CALL );							--| ESSAYER DE PRENDRE UN MESSAGE (DEPOSE PAR CALL_RDV OU IT_CALL)
    if R /= NO_RDV then							--| UN MESSAGE A ETE DETACHE
      M := RVB(R).M;							--| LE RENDRE	
      LIBERER ( R );							--| PLUS BESOIN DE R
      RT := GET_RDV ( N, TSK_ACCEPT );							--| TENTER DE RETIRER UNE TACHE EMETTRICE
      if RT /= NO_RDV then							--| SI UNE TACHE EMETTRICE SUIT, C'EST QU'UN CALL_RDV A ETE FAIT (PAS UN IT_CALL QUI NE LAISSE PAS DE TACHE)
        T := RVB( RT ).T;							--| ON INDIQUE L'EMETTRICE QUI ATTEND	
        LIBERER ( RT );							--| PLUS BESOIN DE RT
        WAITER := T;
        TCB(CURRENT_TSK).SAVED_PRIORITY := TCB(CURRENT_TSK).PRIORITY;					--| GARER LA PRIORITE COURANTE POUR LA FIN DE RENDEZ-VOUS
        if TCB(T).PRIORITY > TCB(CURRENT_TSK).PRIORITY then						--| SI LA TACHE APPELANTE EST DE PRIORITE SUPERIEURE
          TCB(CURRENT_TSK).PRIORITY := TCB(T).PRIORITY;						--| LE CODE ACTUELLEMENT EN EXECUTION PASSE A LA PLUS HAUTE DES PRIORITES DE L'APPELANTE ET DE L'APPELEE	
        end if;
        SWITCH_READY_CUR_SLEEP ( FALSE );						--| ESSAYER DE PRENDRE UNE TACHE PRETE SACHANT QUE CELLE CI EST TOUJOURS ACTIVE	
      else WAITER := NO_TSK;							--| PAS DE TACHE EMETTRICE (UN IT_CALL A ETE ACCEPTE)
      end if;
      return;								--| L'ATTENTE EST TERMINEE

    else								--| IL N'Y AVAIT PAS D'APPEL
      TCB(CURRENT_TSK).STATUS := WAITING_ON_ACCEPT;						--| AUCUN MESSAGE N'ATTENDAIT, ACCROCHER LA TACHE COURANTE COMME TACHE RECEPTRICE EN ATTENTE DE RENDEZ VOUS	
      R := ALLOCATION;							--| ALLOUER UNE INTERACTION POUR ENFILER LA TACHE COURANTE
      RVB(R) := ( TYP => TSK_ACCEPT, NEXT => NO_RDV, T => CURRENT_TSK );					--| INITIALISER CETTE INTERACTION
      QUEUTE_RDV ( R, N );							--| ENFILER L'INTERACTION TACHE EN ATTENTE
      SWITCH_READY_CUR_SLEEP ( TRUE );							--| ESSAYER DE PRENDRE UNE TACHE PRETE EN ENDORMANT LA PRESENTE
    end if;
  end loop;
end ACCEPT_RDV;

--______________________________________________________________________________________________________________________

procedure ACCEPT_RDV_WAIT ( N :NTRY; M :out MESSAGE; WAITER :out TSK; WAIT :DURATION ) is
  R	: RDV;
  RT	: RDV;
  T	: TSK;
begin
  loop
    R := GET_RDV ( N, NTRY_CALL);							--| ESSAYER DE PRENDRE UN MESSAGE (DEPOSE PAR IT_CALL OU CALL_RDV)
    if R /= NO_RDV then							--| RENDRE LE MESSAGE QUI A ETE DETACHE
      M := RVB(R).M;							--| LE RENDRE	
      LIBERER ( R );							--| PLUS BESOIN DE R
      RT := GET_RDV ( N, TSK_ACCEPT );							--| TENTER DE RETIRER UNE TACHE EMETTRICE
      if RT /= NO_RDV then							--| SI UNE TACHE EMETTRICE SUIT, C'EST QU'UN CALL_RDV A ETE FAIT (PAS UN IT_CALL QUI NE LAISSE PAS DE TACHE)
        T := RVB( RT ).T;							--| SI UNE TACHE EMETTRICE SUIT, C'EST QU'UN CALL_RDV A ETE FAIT ON GARDE L'EMETTRICE QUI ATTEND	
        LIBERER ( RT );							--| PLUS BESOIN DE RT
        WAITER := T;							--| ON RENDRA CETTE EVENTUELLE TACHE APPELANTE QUI ATTENDAIT
        TCB(CURRENT_TSK).SAVED_PRIORITY := TCB(CURRENT_TSK).PRIORITY;					--| GARER LA PRIORITE COURANTE POUR LA FIN DE RENDEZ-VOUS
        if TCB(T).PRIORITY > TCB(CURRENT_TSK).PRIORITY then						--| SI LA TACHE APPELANTE EST DE PRIORITE SUPERIEURE
          TCB(CURRENT_TSK).PRIORITY := TCB(T).PRIORITY;						--| LE CODE ACTUELLEMENT EN EXECUTION PASSE A LA PLUS HAUTE DES PRIORITES DE L'APPELANTE ET DE L'APPELEE	
        end if;
        SWITCH_READY_CUR_SLEEP ( FALSE );						--| ESSAYER DE PRENDRE UNE TACHE PRETE SANS ENDORMIR LA PRESENTE	
      else WAITER := NO_TSK;							--| PAS DE TACHE EMETTRICE (UN IT_CALL A ETE ACCEPTE)
      end if;

    else								--| PAS D APPELANTE, SE METTRE EN ATTENTE TEMPORISEE
    --|	DEVRAIT METTRE LA TACHE EN FILE DE TEMPORISATION ICI
      null;
   -- RETURN;	--| RETOUR DE TEMPORISATION, PAS DE RENDEZ-VOUS, SORTIR DE L'ACCEPT

    end if;

  end loop;
end ACCEPT_RDV_WAIT;

--______________________________________________________________________________________________________________________

procedure END_RDV ( WAITER :TSK ) is							--| APPELE EN FIN D'ACCEPT POUR DEBLOQUER L'APPELANTE
begin
  if WAITER /= NO_TSK then
    TCB(CURRENT_TSK).PRIORITY := TCB(CURRENT_TSK).SAVED_PRIORITY;					--| RESTAURER LA PRIORITE DE LA TACHE APPELEE QUI MET FIN AU RENDEZ VOUS	
    ADD_READY ( WAITER );							--| RESTITUER L'APPELANTE A LA FILE DES TACHES PRETES	
    SWITCH_READY_CUR_SLEEP ( FALSE );							--| ESSAYER DE PRENDRE UNE TACHE PRETE SACHANT QUE CELLE CI EST TOUJOURS ACTIVE	
  end if;
end END_RDV;


procedure TRAITE_VBL_IT;							--| ROUTINE DE HAUT NIVEAU LANCEE PAR UN POINT D'ENTREE INTERNE EN ASSEMBLEUR (VBL_IT)

-- PAS ADA 83 CECI !!
-- pragma EXPORT ( ADA, TRAITE_VBL_IT, "TRAITE_VBL_IT" );						--| EXPORT DU SYMBOLE POUR PERMETTRE L'APPEL PAR LA COURTE SECTION ASSEMBLEUR
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE TRAITE_VBL_IT
procedure TRAITE_VBL_IT is
  AVBL	: AVBL_TASK	:= VBL_LIST;						--| ACCES PARCOURS INIT A LA LISTE DES TACHES RETRACE
  NXT	: AVBL_TASK;
begin

  while AVBL /= null loop
    NXT := AVBL.all.NEXT;							--| POINTER LA SUITE (SERA UTILE S'IL Y A RETRAIT DE LA COURANTE)
    declare
      procedure VBL_PROC; 	pragma INTERFACE ( ADA, VBL_PROC ); for VBL_PROC use at AVBL.all.PROC_ADDR;
    begin
      AVBL.all.COUNT := AVBL.all.COUNT - 1;						--| UN PASSAGE EN MOINS (FAIRE CELA AVANT L'APPEL DE VBL PROC QUI PEUT AINSI VOIR SI COUNT = 0 ET RELANCER AU BESOIN
      if AVBL.all.COUNT = 0 then							--| SI ECHEANCE ARRIVEE
        VBL_PROC;								--| APPELER LA TACHE VBL
      end if;
      if AVBL.all.COUNT = 0 then							--| SI LA TACHE N'A PAS RELANCE LE COMPTEUR
        VREMOVE ( AVBL );							--| L ELIMINER
      end if;
    end;
    AVBL := NXT;								--| PRENDRE LA SUITE
  end loop;
end TRAITE_VBL_IT;
   

--______________________________________________________________________________________________________________________

procedure VINSTALL ( AVBL :AVBL_TASK ) is
  ETAT		: ASM_CODE.PROCESSOR_STATE;
begin
  if AVBL.all.PROC_ADDR = NULL_ADDRESS then return; end if;							--| AU CAS (IMPROBABLE) OU
  AVBL.all.COUNT := AVBL.all.COUNT + AVBL.all.PHASE;							--| ALTERER LA PREMIERE ECHEANCE POUR DEPHASER
  ASM_CODE.SEMA( ETAT ); ASM_CODE.SLIT;									--| SAUVE L'ETAT MACHINE, COUPE LES INTERRUPTIONS
  AVBL.all.NEXT  := VBL_LIST;										--| CHAINER
  VBL_LIST       := AVBL;
  ASM_CODE.REMA( ETAT );										--| RESTAURER L'ETAT MACHINE (LES INTERRUPTIONS SI ELLES ETAIENT AUTORISEES)
end VINSTALL;

--______________________________________________________________________________________________________________________

procedure VREMOVE ( AVBL :AVBL_TASK ) is								--| RETIRE UNE TACHE VBL (SI PAS TROUVEE ON NE DIT RIEN)
  ETAT		: ASM_CODE.PROCESSOR_STATE;
  PREC		: AVBL_TASK	:= null;								--| PRECEDENTE DE LA COURANTE
  COUR		: AVBL_TASK	:= VBL_LIST;							--| COURANTE PARCOURS
begin
  while COUR /= null loop
    if COUR = AVBL then										--| ON POINTE LE VBL A RETIRER
      ASM_CODE.SEMA( ETAT ); ASM_CODE.SLIT;								--| SAUVE L'ETAT MACHINE, COUPE LES INTERRUPTIONS
      if PREC /= null then										--| IL NEST PAS LE PREMIER
        PREC.all.NEXT := COUR.all.NEXT;									--| FAIRE SAUTER LE CHAINAGE
      else											--| IL EST LE PREMIER
        VBL_LIST := COUR.all.NEXT;									--| JUSTE ALTERER LE DEBUT DE LISTE
      end if;
      ASM_CODE.REMA( ETAT );										--| RESTAURER L'ETAT MACHINE (LES INTERRUPTIONS SI ELLES ETAIENT AUTORISEES)
      return;											--| SORTIR
    else												--| PAS TROUVE
      PREC := COUR;								--| MAJ LE PRECEDENT
      COUR := COUR.all.NEXT;							--| CONTINUER LE PARCOURS
    end if;
  end loop;

end	VREMOVE;


--| ELABORATION DU PACKAGE, INITIALISATION DES LISTES DE BLOCS DE CONTROLE
begin
   
  for P in PROG_IDX'FIRST..PROG_IDX'LAST-1 loop								--| BOUCLE SUR LES BLOCS PROGRAMMES SAUF LE DERNIER
    PCB(P).NEXT := PROG_IDX'SUCC(P);									--| CHAINER AU SUIVANT
  end loop;
  PCB(PROG_IDX'LAST).NEXT := NO_PROG;									--| METTRE LE SUIVANT DU DERNIER A PASDE...
   
  for T in TSK_IDX'FIRST..TSK_IDX'LAST-1 loop
    TCB(T).NEXT := TSK_IDX'SUCC(T);									--| SIMPLE CHAINAGE DES BLOCS TACHES DANS LA RESERVE
  end loop;
  TCB(TSK_IDX'LAST).NEXT := NO_TSK;
   
  for R in RDV_IDX'FIRST..RDV_IDX'LAST-1 loop
    RVB(R).NEXT:= RDV_IDX'SUCC(R);
  end loop;
  RVB(RDV_IDX'LAST).NEXT := NO_RDV;
 
  for NNTRY in NTRY_IDX'FIRST..NTRY_IDX'LAST-1 loop
    NTB(NNTRY).NEXT := NTRY_IDX'SUCC(NNTRY);
  end loop;
  NTB(NTRY_IDX'LAST).NEXT := NO_NTRY;

				--  ATTENTION : D'ABORD LA TOC
  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_NOYAU ) := NOYAU_TOC'ADDRESS;					--| PORTER L'ADRESSE DE TOC NOYAU DANS LA TABLE DES TOCS DU SYSTEME
  end if;

				--  ENSUITE UTILISATION POSSIBLE !

  PROG_SYSTEME := NEW_PROG ( "SYSTEM", MEMORY.SYSTEM_ZONE, NULL_ADDRESS, 0 );					--| ALLOUER UN BLOC DE CONTROLE PROGRAMME POUR LE SYSTEME	

--  ASM_CODE.SET_IT ( VBL_IT_NUMBER, VBL_IT'ADDRESS );							--| METTRE LE VECTEUR D'INTERRUPTION

--======================================================================================================================
end	IMPL;
