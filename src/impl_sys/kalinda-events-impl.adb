with TEXT_IO; use TEXT_IO;

with UNCHECKED_CONVERSION, CALENDAR;
with KALINDA;
with GLOBALES, MOUSE_DRVR, KEYBOARD_DRVR, ASM_CODE, JETON;

separate( KALINDA.EVENTS )
--======================================================================================================================

		package body			IMPL			is

--======================================================================================================================
  use TYPES;

  function  CLOCK								return CALENDAR.TIME;	--| (0)

					-- ACCESSING EVENTS

  procedure GET_NEXT_EVENT		( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD );			--| (1)
  procedure EVENT_AVAIL		( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD );			--| (2)


					-- READING THE MOUSE

  function  GET_MOUSE							return DRAW.POINT;		--| (3)
  function  BUTTON								return BOOLEAN;		--| (4)
  function  STILL_DOWN							return BOOLEAN;		--| (5)
  function  WAIT_MOUSE_UP							return BOOLEAN;		--| (6)


					-- READING THE KEYBOARD AND KEYPAD

  procedure GET_KEYS		( THE_KEYS :out KEY_MAP );						--| (7)


					-- MISCELLANEOUS ROUTINES

  function  TICK_COUNT							return CALENDAR.TIME;	--| (8)
  function  GET_DBL_TIME							return DURATION;		--| (9)
  function  GET_CARET_TIME							return DURATION;		--| (10)


					-- OS EVENTS

  procedure POST_EVENT		( T :EVENT_TYPE; VAL :LONG; MESSAGE :MEMORY.HDL );			--| (11)
  procedure FLUSH_EVENTS		( FLUSH_MASK, STOP_MASK :EVENT_MASK );					--| (12)
  procedure GET_OS_EVENT		( M :EVENT_MASK; E:out EVENT_RECORD );					--| (13)
  procedure OS_EVENT_AVAIL		( M :EVENT_MASK; E :out EVENT_RECORD );					--| (14)
  procedure SET_EVENT_MASK		( M :EVENT_MASK );							--| (15)
  procedure WAIT_NEXT_EVENT		( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD;			--| (16) LOT 5B
				  SLEEP :DURATION; MOUSE_RGN :DRAW.RGN_HDL := null );


  EVENTS_TOC		: constant DISPATCH.TOC ( 0..16 ) := (						--| TABLE DE SAUT
			-- 0  A  7
			CLOCK'ADDRESS,		GET_NEXT_EVENT'ADDRESS,
			EVENT_AVAIL'ADDRESS,	GET_MOUSE'ADDRESS,
			BUTTON'ADDRESS,		STILL_DOWN'ADDRESS,
			WAIT_MOUSE_UP'ADDRESS,	GET_KEYS'ADDRESS,
			-- 8  A  15
			TICK_COUNT'ADDRESS,		GET_DBL_TIME'ADDRESS,
			GET_CARET_TIME'ADDRESS,	POST_EVENT'ADDRESS,
			FLUSH_EVENTS'ADDRESS,	GET_OS_EVENT'ADDRESS,
			OS_EVENT_AVAIL'ADDRESS,	SET_EVENT_MASK'ADDRESS,
			-- 16
			WAIT_NEXT_EVENT'ADDRESS
			);


  DOUBLE_TIME			: DURATION		:= 0.3;
  CARET_INTERVAL			: DURATION		:= 0.3;
  ATTENTE_AU_REPOS			: DURATION		:= 1.0 / 60.0;				--| ATTENTE MAXIMALE DE GET_NEXT_EVENT SUR FILE VIDE (UN TOP DU MAC PLUS)



  MAX_EVTS			: constant INTEGER		:= 20;					--| ON NE POSTE AU PLUS QUE 20 EVENEMENTS INTERACTIFS (EN CAS DE DEPASSEMENT IL Y A RECYCLAGE)
  type EVT			is range 0..MAX_EVTS;
  subtype EVT_IDX			is EVT range 1..EVT'LAST;
  NO_EVT				: constant EVT		:= 0;

  type EVB_REC			is record								--| EVENT BUFFER RECORD
				  NEXT	: EVT;							--| POUR LE CHAINAGE : EV_NUM SUIVANT OU NO_EVT
				  EV	: EVENT_RECORD;						--| EEVENEMENT PROPREMENT DIT
				end record;

  type EVB_POOL			is array( EVT_IDX'FIRST .. EVT_IDX'LAST ) of EVB_REC;			--| TYPE TABLEAU POUR LA RESERVE DE MESSAGES EVENEMENTS
  EVB				: EVB_POOL;							--| LE STOCK PROPREMENT DIT

  OLDEST				: EVT			:= NO_EVT;				--| FILE DES EVENEMENTS, AUSSI ACCES AU PLUS ANCIEN MESSAGE POSTE (ON AJOUTE LES NOUVEAUX EN FIN DE LISTE)
  RECENT				: EVT			:= NO_EVT;				--| FIN DE FILE DES EVENEMENTS (LA OÙL'ON AJOUTE LES NOUVEAUX)
  FREE_EVT			: EVT			:= EVT_IDX'LAST;				--| INDICE D'UN ELEMENT EVT LIBRE OU NO_EVT

  BOUTON_ENFONCE			: BOOLEAN			:= FALSE;					--| LOT 6M : SUIT LES MOUSE_DOWN ET MOUSE_UP
												--| POSTES, MASQUES OU NON (BUTTON ETAIT
												--| TOUJOURS FAUX : PERSONNE NE LE TENAIT)

  FILE_PORTABLE			: constant EVENT_MASK	:= ( MOUSE_DOWN .. DISK_EVENT => TRUE,		--| LOT 6M : CE QUE POST_EVENT MET DANS LA
                                                                           EN_ARRIERE_PLAN .. OPEN_EVENT => FALSE,	--| FILE ; LES AUTRES GENRES SONT FABRIQUES
                                                                           DYN_EVENT => TRUE,			--| PAR GET_NEXT_EVENT POUR UN PROGRAMME
                                                                           NULL_EVENT => FALSE );
  MASQUE_PAR_DEFAUT			: constant EVENT_MASK	:= ( MOUSE_DOWN .. KEY_DOWN => TRUE,		--| TOUT SAUF KEY_UP, COMME LE MACINTOSH
                                                                           KEY_UP => FALSE,
                                                                           AUTO_KEY .. NULL_EVENT => TRUE );

  task EXCLUSIVITE is										--| VERROU DE LA FILE DES EVENEMENTS ET SIGNAL DE POSTAGE
    entry DEBUT;											--| PRENDRE LE VERROU
    entry FIN;											--| RENDRE LE VERROU
    entry FIN_POSTAGE;										--| RENDRE LE VERROU EN SIGNALANT UN EVENEMENT POSTE
    entry ATTENDRE;											--| ACCEPTEE DES QU'UN EVENEMENT A ETE POSTE (APPEL TEMPORISE)
  end;

  task body EXCLUSIVITE is
    BUSY	: BOOLEAN	:= FALSE;										--| VERROU PRIS
    POSTE	: BOOLEAN	:= FALSE;										--| EVENEMENT POSTE DEPUIS LE DERNIER ATTENDRE ACCEPTE
  begin
    loop
      select
        when not BUSY	=> accept DEBUT		do BUSY := TRUE; end;
      or
        when BUSY		=> accept FIN		do BUSY := FALSE; end;
      or
        when BUSY		=> accept FIN_POSTAGE	do BUSY := FALSE; POSTE := TRUE; end;
      or
        when POSTE		=> accept ATTENDRE		do POSTE := FALSE; end;
      or
        terminate;											--| ARRET DU SYSTEME : PLUS AUCUN APPELANT POSSIBLE
      end select;
    end loop;
  end;
--______________________________________________________________________________________________________________________

	function			CLOCK			return CALENDAR.TIME is

begin
  return CALENDAR.CLOCK;
end	CLOCK;


--|---------------------------------------------------------------------------------------------------------------------

--|		OS_EVENTS			

--|---------------------------------------------------------------------------------------------------------------------


				-----------
          function			ETAT_DES_MODIFICATIONS	return MODIFIERS is				--| LOT 6M : L'ETAT DES TOUCHES DE
												--| MODIFICATION, DONNE PAR LE PILOTE CLAVIER
  M	: MODIFIERS;										--| (ACTIVATION N'EST VRAI QUE DANS UN
begin												--| EVENEMENT D'ACTIVATION)
  M := KEYBOARD_DRVR.KEYBOARD_MODIFIERS;
  M( ACTIVATION ) := FALSE;
  return M;
exception
  when others => return ( others => FALSE );
end	ETAT_DES_MODIFICATIONS;

                                        ----------
          function			MASQUE_DE			( T :NOYAU.TSK ) return EVENT_MASK is		--| LOT 6M : LE MASQUE DU PROGRAMME T (SES
												--| GLOBALES ; CELLES DU SYSTEME POUR NO_TSK)
  A	: constant SYSTEM.ADDRESS	      := NOYAU.GADR( T );
begin
  if SYSTEM."="( A, SYSTEM.NULL_ADDRESS ) then
    return MASQUE_PAR_DEFAUT;
  end if;
  return GLOBALES.GLOBS( A ).all.MASQUE_EVENEMENTS;
end	MASQUE_DE;

                                        -----------
          function			MASQUE_POUR		( T :EVENT_TYPE ) return EVENT_MASK is		--| LOT 6M : LE MASQUE QUI FILTRE UN
begin												--| EVENEMENT POSTE : CELUI DU PROGRAMME AU
  if T in MOUSE_DOWN .. AUTO_KEY then									--| PREMIER PLAN POUR LA SOURIS ET LE
    return MASQUE_DE( GLOBALES.INTERACTIVE_TSK );								--| CLAVIER, CELUI DU BUREAU POUR LES
  elsif T = DISK_EVENT then										--| DISQUES, CELUI DU PROGRAMME QUI POSTE
    return MASQUE_DE( GLOBALES.FINDER_TSK );								--| POUR DYN_EVENT (IL ETAIT COMMUN A TOUS)
  else
    return MASQUE_DE( NOYAU.CUR_TSK );
  end if;
end	MASQUE_POUR;

                                        -----------
	procedure			FREE_OLDEST		is

  TMP	: EVT	:= OLDEST;									--| POINTER LA TETE DE FILE (PLUS ANCIEN)
begin
  OLDEST := EVB( OLDEST ).NEXT;									--| AVANCER LA TETE DE FILE
  EVB( TMP ).NEXT := FREE_EVT; FREE_EVT := TMP;								--| RECHAINER APRES LA FIN DE FILE COMME LIBRE
  if OLDEST = NO_EVT then RECENT := NO_EVT; end if;

end	FREE_OLDEST;
	-----------

				---------------
	procedure			FREE_NOT_OLDEST		( PREC, ELT :in out EVT ) is

  TMP	: EVT	:= ELT;
begin
  EVB( PREC ).NEXT := EVB( ELT ).NEXT;									--| CONTOURNER L'ELEMENT ; PREC RESTE LE PRECEDENT DU SUIVANT
  if RECENT = ELT then RECENT := PREC; end if;								--| L'ELEMENT RETIRE ETAIT LA FIN DE FILE
  ELT := EVB( ELT ).NEXT;										--| AVANCER LE PARCOURS AU SUIVANT
  EVB( TMP ).NEXT := FREE_EVT; FREE_EVT := TMP;								--| CHAINER LE RETIRE COMME PREMIER LIBRE

end	FREE_NOT_OLDEST;
	---------------

				-----------------------
	procedure			RETIRE_OU_DISPO_SYSTEME	( M :EVENT_MASK; ER :out EVENT_RECORD; GET :BOOLEAN ) is

  PREC		: EVT			:= NO_EVT;	
  E		: EVT			:= OLDEST;						--| PRENDRE UN ELEMENT EN DEBUT DE FILE
  NIL_EVENT	: constant EVENT_RECORD	:= (NULL_EVENT, 0, null, CALENDAR.CLOCK, GET_MOUSE, ETAT_DES_MODIFICATIONS);
begin
  EXCLUSIVITE.DEBUT;

  ER := NIL_EVENT;											--| SERA RENDU SI L'ON NE TROUVE RIEN
	 
  if E = NO_EVT then										--| SI LA FILE EST VIDE RETOURNER
    goto FIN;
  end if;

  if EVB( E ).EV.WHAT / M then									--| SI LA TETE DE FILE EST CONCERNEE
    ER := EVB( E ).EV;										--| RENDRE L'EVENEMENT
    if GET then
      FREE_OLDEST; 
    end if;											--| SI L'ON PREND EFFECTIVEMENT, LIBERER LA TETE DE FILE ET TERMINER
    goto FIN;
  end if;
  PREC := E;											--| AVANCER AU SECOND ELEMENT
  E := EVB(E).NEXT;

  while E /= NO_EVT loop										--| TANT QUE L'ON A PAS PASSE LA FIN DE FILE
    if EVB( E ).EV.WHAT / M then									--| SI L'ELEMENT EST CONCERNE
      ER := EVB( E ).EV;										--| RENDRE L'EVENEMENT
      if GET then											--| SI L'ON PREND EFFECTIVEMENT, 
        FREE_NOT_OLDEST( PREC, E );									--|  LIBERER L'ELEMENT EN MILIEU DE FILE
      end if; 
      goto FIN;											--| ET TERMINER
    end if;
    PREC := E;											--| AVANCER AU SUIVANT
    E := EVB( E ).NEXT;
  end loop;

<<FIN>>
  EXCLUSIVITE.FIN;

exception
  when others =>											--| NE JAMAIS GARDER LE VERROU SUR EXCEPTION
    EXCLUSIVITE.FIN;
    raise;

end	RETIRE_OU_DISPO_SYSTEME;
	-----------------------

--______________________________________________________________________________________________________________________
												--| (11)
	procedure			POST_EVENT	( T :EVENT_TYPE; VAL :LONG; MESSAGE :MEMORY.HDL ) is

  MODIFS	      : constant MODIFIERS	      := ETAT_DES_MODIFICATIONS;					--| LOT 6M : L'ETAT DES TOUCHES AU MOMENT OU
  PRIS	      : BOOLEAN		      := FALSE;							--| L'EVENEMENT EST POSTE (IL N'ETAIT JAMAIS
begin												--| TENU : LES EQUIVALENTS CLAVIER DES MENUS
  if T = MOUSE_DOWN then										--| NE MARCHAIENT PAS)
    BOUTON_ENFONCE := TRUE;
  elsif T = MOUSE_UP then
    BOUTON_ENFONCE := FALSE;
  end if;
  GLOBALES.CUR_MODIFIERS := MODIFS;									--| LU PAR DRAG_WINDOW ET TE_KEY
  if not ( T / FILE_PORTABLE ) or else not ( T / MASQUE_POUR( T ) ) then					--| LOT 6M : UN GENRE QUE LA FILE NE PORTE
    return;											--| PAS, OU QUE LE MASQUE DU PROGRAMME QUI
  end if;												--| LE RECEVRA REFUSE, N'EST PAS POSTE
  EXCLUSIVITE.DEBUT;
  PRIS := TRUE;
  declare
    ME	      : EVT		      := FREE_EVT;							--| PRENDRE UN ELEMENT LIBRE
  begin
    if ME /= NO_EVT then
      FREE_EVT := EVB( FREE_EVT ).NEXT;
    else												--| LA FILE EST PLEINE : LE PLUS ANCIEN
      declare											--| MOUSE_MOVE OU AUTO_KEY EST RECYCLE, SINON
        PREC    : EVT		      := NO_EVT;							--| LE PLUS ANCIEN EVENEMENT (LOT 6M : LE
      begin											--| NOUVEAU ETAIT PERDU, UN MOUSE_UP AUSSI)
        ME := OLDEST;
        while ME /= NO_EVT loop
          exit when EVB( ME ).EV.WHAT = MOUSE_MOVE or else EVB( ME ).EV.WHAT = AUTO_KEY;
          PREC := ME;
          ME := EVB( ME ).NEXT;
        end loop;
        if ME = NO_EVT then
          ME := OLDEST;
          PREC := NO_EVT;
        end if;
        if PREC /= NO_EVT then
          EVB( PREC ).NEXT := EVB( ME ).NEXT;
        else
          OLDEST := EVB( ME ).NEXT;
        end if;
        if RECENT = ME then
          RECENT := PREC;
        end if;
      end;
    end if;

    if RECENT /= NO_EVT then										--| CHAINER EN FIN DE FILE
      EVB( RECENT ).NEXT := ME;
    end if;
    RECENT := ME;
    if OLDEST = NO_EVT then
      OLDEST := ME;
    end if;
    EVB( ME ) := ( NEXT => NO_EVT,
                   EV   => ( WHAT    => T,
                             VALUE   => VAL,
                             MESSAGE => MESSAGE,
                             TIME    => CALENDAR.CLOCK,
                             WHERE   => GET_MOUSE,
                             MODIF   => MODIFS ) );
  end;
  EXCLUSIVITE.FIN_POSTAGE;										--| RENDRE LE VERROU ET REVEILLER UN
												--| GET_NEXT_EVENT EN ATTENTE
exception
  when others =>											--| NE JAMAIS GARDER LE VERROU SUR EXCEPTION
    if PRIS then EXCLUSIVITE.FIN; end if;
    raise;
end	POST_EVENT;

--______________________________________________________________________________________________________________________

	procedure			FLUSH_EVENTS		( FLUSH_MASK, STOP_MASK :EVENT_MASK ) is

  E	: EVT;
  PREC	: EVT	:= NO_EVT;
begin
  EXCLUSIVITE.DEBUT;
  E := OLDEST;											--| LECTURE DE LA FILE SOUS VERROU

SUPPRESS_HEADS:
  loop												--| SUPPRESSIONS SUCCESSIVES EVENTUELLES DES PREMIERS PLUS ANCIENS
    if (E = NO_EVT) or else (EVB( E ).EV.WHAT / STOP_MASK) then						--| FIN DE FILE OU MESSAGE QUI STOPPE : TERMINER TOUT
      goto FIN;
    end if;
    exit when not (EVB( E ).EV.WHAT / FLUSH_MASK);							--| SI LE MESSAGE N'EST PAS PURGEABLE SORTIR DE CETTE PREMIERE BOUCLE
    FREE_OLDEST;											--| LIBERER L'ELEMENT DE TETE
    E := OLDEST;											--| ET REPRENDRE SUR LA NOUVELLE TETE
  end loop SUPPRESS_HEADS;

  PREC := E; E := EVB( E ).NEXT;									--| LA TETE E EST CONSERVEE : PARCOURIR LA SUITE
SUPPRESS_INSIDE:
  while (E /= NO_EVT) and then not (EVB( E ).EV.WHAT / STOP_MASK) loop					--| JUSQU'A LA FIN DE FILE OU A UN MESSAGE QUI STOPPE
    if EVB( E ).EV.WHAT / FLUSH_MASK then								--| SI LE MESSAGE EST A PURGER
      FREE_NOT_OLDEST( PREC, E );									--| LE LIBERER : E PASSE AU SUIVANT, PREC NE BOUGE PAS
    else
      PREC := E; E := EVB( E ).NEXT;									--| SINON AVANCER
    end if;
  end loop SUPPRESS_INSIDE;

<<FIN>>
  EXCLUSIVITE.FIN;

exception
  when others =>											--| NE JAMAIS GARDER LE VERROU SUR EXCEPTION
    EXCLUSIVITE.FIN;
    raise;

end	FLUSH_EVENTS;


--|---------------------------------------------------------------------------------------------------------------------

--|				ACCES AUX EVENEMENTS SYSTEMES

--|---------------------------------------------------------------------------------------------------------------------

--______________________________________________________________________________________________________________________

	procedure			GET_OS_EVENT		( M :EVENT_MASK; E:out EVENT_RECORD ) is

begin
  RETIRE_OU_DISPO_SYSTEME( M, E, GET => TRUE );

end	GET_OS_EVENT;

--______________________________________________________________________________________________________________________

	procedure			OS_EVENT_AVAIL		( M :EVENT_MASK; E :out EVENT_RECORD ) is
begin
  RETIRE_OU_DISPO_SYSTEME( M, E, GET => FALSE );

end	OS_EVENT_AVAIL;


--|---------------------------------------------------------------------------------------------------------------------

--|				MASQUE SYSTEME DES EVENEMENTS

--|---------------------------------------------------------------------------------------------------------------------

--______________________________________________________________________________________________________________________

          procedure			SET_EVENT_MASK		( M :EVENT_MASK ) is			--| LOT 6M : LE MASQUE DU PROGRAMME QUI
												--| APPELLE (IL ETAIT COMMUN A TOUS : CELUI
  A	: constant SYSTEM.ADDRESS	      := NOYAU.GADR( NOYAU.CUR_TSK );					--| D'UNE APPLICATION VALAIT POUR LE BUREAU,
begin												--| ET LE BUREAU EFFACAIT CELUI DES AUTRES)
  if SYSTEM."/="( A, SYSTEM.NULL_ADDRESS ) then
    GLOBALES.GLOBS( A ).all.MASQUE_EVENEMENTS := M;
  end if;
end	SET_EVENT_MASK;


--|---------------------------------------------------------------------------------------------------------------------

--|					ACCESSING EVENTS

--|---------------------------------------------------------------------------------------------------------------------

--|---------------------------------------------------------------------------------------------------------------------

	procedure		RETIRE_OU_DISPO_APPLICATION		( M :EVENT_MASK; E :out EVENT_RECORD; GET :BOOLEAN ) is


  function EN_HDL is new UNCHECKED_CONVERSION( WINDOWS.WINDOW, MEMORY.HDL );
  use GLOBALES, NOYAU, WINDOWS;
  PT		: DRAW.POINT		:= GET_MOUSE;						--| FAIRE CELA UNE FOIS
  T		: CALENDAR.TIME		:= TICK_COUNT;
  MODIFS		: constant MODIFIERS	:= ETAT_DES_MODIFICATIONS;					--| LOT 6M : L'ETAT DES TOUCHES (ACTIVATION
  ACTIVE		: MODIFIERS		:= MODIFS;						--| N'EST POSE QUE DANS L'EVENEMENT ; IL
  NIL_EVENT	: constant EVENT_RECORD	:= (NULL_EVENT, 0, null, CALENDAR.CLOCK, PT, MODIFS);		--| RESTAIT DANS LA GLOBALE, ET DANS TOUS
												--| LES EVENEMENTS SUIVANTS)
begin
  E := NIL_EVENT;											--| SERA RENDU SI L'ON NE TROUVE RIEN

  declare												--| PASSAGE EN ARRIERE PLAN OU EN AVANT PLAN NOTE PAR
    G		: constant GLOBALES.APROG_TASK_GLOBS	:= GLOBALES.GLOBS( GADR( NOYAU.CUR_TSK ) );	--| SET_FRONT_PROGRAM (LOT 5A : LES SUSPEND ET RESUME
  begin												--| DE MULTIFINDER)
    if G.all.VERS_ARRIERE_PLAN and then EN_ARRIERE_PLAN / M then
      E := ( EN_ARRIERE_PLAN, 0, null, T, PT, MODIFS );
      if GET then
        G.all.VERS_ARRIERE_PLAN := FALSE;
      end if;
      return;
    elsif G.all.VERS_AVANT_PLAN and then EN_AVANT_PLAN / M then
      E := ( EN_AVANT_PLAN, 0, null, T, PT, MODIFS );
      if GET then
        G.all.VERS_AVANT_PLAN := FALSE;
      end if;
      return;
										--| LOT 5F : PAS DANS UN DIALOGUE MODAL, OU ELLE SERAIT PERDUE :
										--| ELLE ATTEND QU'IL SE TERMINE
    elsif G.all.ARRET_DEMANDE and then G.all.EN_DIALOGUE = 0 and then STOP_EVENT / M then		--| LOT 5B : LA DEMANDE DE FIN (LE "QUIT" QUE
      E := ( STOP_EVENT, 0, null, T, PT, MODIFS );					--| MULTIFINDER FAISAIT A L'ARRET), ET DES
      if GET then									--| DOCUMENTS DONNES AU PROGRAMME QUI TOURNE
        G.all.ARRET_DEMANDE := FALSE;							--| DEJA (COUNT_APP_FILES LES REND)
      end if;
      return;
    elsif G.all.DOCUMENTS_DONNES and then OPEN_EVENT / M then
      E := ( OPEN_EVENT, 0, null, T, PT, MODIFS );
      if GET then
        G.all.DOCUMENTS_DONNES := FALSE;
      end if;
      return;
    end if;
  end;

  if ACTIVATE_EVENT / M then										--| SI LE MASQUE PERMET LES ACTIVATIONS/DESACTIVATIONS EN COMPTE

--|	DESACTIVATION PRIORITAIRE

    if CUR_TSK_DEACTIVE = NOYAU.CUR_TSK then							--| S'IL Y A UNE DESACTIVATION ELLE EST PRIORITAIRE ; ELLE VA A LA TACHE DE LA FENETRE, INTERACTIVE OU NON (LOT 5A)
      ACTIVE( ACTIVATION ) := FALSE;								--| INDIQUER UNE DESACTIVATION
      E := (
		WHAT	=> ACTIVATE_EVENT,
		VALUE	=> 0,
		MESSAGE	=> EN_HDL( WIN_DEACTIVE ),
		TIME	=> T,
		WHERE	=> PT,
		MODIF	=> ACTIVE
		);
      if GET then											--| PLUS DE FENETRE EN DESACTIVATION NI DE TACHE ASSOCIEE
        CUR_TSK_DEACTIVE := NO_TSK;
        WIN_DEACTIVE     := NO_WINDOW;
      end if;
      return;											--| TERMINER (1 SEUL EVENEMENT A CHAQUE FOIS)

--|	ACTIVATION SECONDAIREMENT PRIORITAIRE

    elsif CUR_TSK_ACTIVATE = NOYAU.CUR_TSK then							--| S'IL Y A UNE ACTIVATION ELLE EST SECONDAIREMENT PRIORITAIRE
      ACTIVE( ACTIVATION ) := TRUE;								--| INDIQUER UNE ACTIVATION
      E := (
		WHAT	=> ACTIVATE_EVENT,
		VALUE	=> 0,
		MESSAGE	=> EN_HDL( WIN_ACTIVATE ),
		TIME	=> T,
		WHERE	=> PT,
		MODIF	=> ACTIVE
		);
      if GET then											--| PLUS DE FENETRE EN ACTIVATION NI DE TACHE ASSOCIEE
        CUR_TSK_ACTIVATE := NO_TSK;
        WIN_ACTIVATE     := NO_WINDOW;
      end if;
      return;											--| TERMINER (1 SEUL EVENEMENT A CHAQUE FOIS)

    end if;

  end if;

  if GET and then (OLDEST = NO_EVT) then								--| S'IL N'Y A RIEN DANS LA FILE DES EVENEMENTS ON VA PEUT ETRE ATTENDRE, MAIS AVANT, REGARDER S'IL N'Y A PAS UNE MISE A JOUR
    if not (UPDATE_EVENT / M) then									--| SI LE MASQUE NE PREND PAS LES MISES A JOUR EN COMPTE, TERMINER
      return;
    end if;
    WINDOWS.CHECK_UPDATE( E );									--| VERIFIER S'IL Y A QUELQUE CHOSE A FAIRE (LA MISE A JOUR)
    if E.WHAT /= NULL_EVENT then									--| S'IL Y A UNE MISE A JOUR, L'INDIQUER ET TERMINER
      return;
    end if;
  end if;

--| EVENEMENTS DE LA FILE SYSTEME

  declare												--| LOT 5A : UN PROGRAMME EN ARRIERE-PLAN NE PREND NI
    M_SPECIFIC	: EVENT_MASK	:= M;								--| LA SOURIS NI LE CLAVIER (LE MASQUE CALCULE N'ETAIT PAS
  begin												--| EMPLOYE) ; LES DISQUES SONT POUR LE BUREAU SEUL. LES
    if NOYAU.CUR_TSK /= INTERACTIVE_TSK then							--| PASSAGES D'UN PLAN A L'AUTRE NE SONT PLUS DES
      M_SPECIFIC := M_SPECIFIC and NON_INTERACTIVES;						--| MESSAGES DE LA FILE : SET_FRONT_PROGRAM LES NOTE
    end if;											--| DANS LES GLOBALES DES TACHES (PLUS HAUT)
    if NOYAU.CUR_TSK /= FINDER_TSK then
      M_SPECIFIC( DISK_EVENT ) := FALSE;
    end if;
    if GET then											--| RETRAIT POUR GET_NEXT_EVENT, EXPLORATION SEULE POUR
      GET_OS_EVENT( M_SPECIFIC, E );							--| EVENT_AVAIL (L'EVENEMENT ETAIT RETIRE DANS LES DEUX
    else											--| CAS)
      OS_EVENT_AVAIL( M_SPECIFIC, E );
    end if;
    if E.WHAT /= NULL_EVENT then
      if GET and then E.WHAT = MOUSE_DOWN then							--| UN CLIC DANS LA FENETRE D'UN AUTRE PROGRAMME, OU (POUR
        declare										--| UN PROGRAMME) DANS LE BUREAU : CELUI-CI PASSE AU
          W		: WINDOWS.WINDOW;							--| PREMIER PLAN, ET LE CLIC EST CONSOMME, COMME DANS
          P		: WINDOWS.WIN_ZONE;							--| MULTIFINDER (FIND_WINDOW NOTE LA CANDIDATE)
        begin
          WINDOWS.FIND_WINDOW( E.WHERE, W, P );
          if P = WINDOWS.IN_SYS_WIN or else ( P = WINDOWS.IN_DESK and NOYAU.CUR_TSK /= FINDER_TSK ) then
            SEGMENT_LOADER.SET_FRONT_PROGRAM( CANDIDATE_INTERACTIVE );
            E := NIL_EVENT;
          end if;
        end;
      end if;
      return;
    end if;
  end;

--| MISE A JOUR SI RIEN D'AUTRE N'A PRIS LES DEVANTS

  if UPDATE_EVENT / M then										--| SI LE MASQUE PREND LES MISES A JOUR EN COMPTE
    WINDOWS.CHECK_UPDATE( E );									--| REGARDER S'IL Y A UNE MISE A JOUR A FAIRE
  end if;

end	RETIRE_OU_DISPO_APPLICATION;

--______________________________________________________________________________________________________________________

  procedure FIN_IMPOSEE is									--| LOT 5B : LE BUREAU A IMPOSE LA FIN DU PROGRAMME
  begin											--| (ETEINDRE, DEMANDE RESTEE SANS EFFET) : ELLE SE
    if GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) ).all.FIN_FORCEE then				--| FAIT ICI, AVEC LE JETON, COMME PAR EXIT_TO_SHELL
      SEGMENT_LOADER.EXIT_TO_SHELL;
    end if;
  end FIN_IMPOSEE;

--______________________________________________________________________________________________________________________
												--| (1)
	procedure		GET_NEXT_EVENT		( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD ) is

  E	: EVENT_RECORD;										--| UN PARAMETRE OUT N'EST PAS LISIBLE EN ADA 83
begin
  FIN_IMPOSEE;
  RETIRE_OU_DISPO_APPLICATION( MASK, E, TRUE );
  if E.WHAT = NULL_EVENT then									--| RIEN A TRAITER : LE JETON TOOLBOX EST RENDU LE
    declare											--| TEMPS DE L'ATTENTE, LES AUTRES PROGRAMMES TOURNENT,
      T		: constant NOYAU.TSK	:= NOYAU.CUR_TSK;						--| PUIS REPRIS (LOT 5A)
    begin
      JETON.RENDRE;
      select
        EXCLUSIVITE.ATTENDRE;									--| ATTENDRE QU'UN EVENEMENT SOIT POSTE,
      or
        delay ATTENTE_AU_REPOS;								--| AU PLUS UN TOP (TACHES DE FOND DE L'APPLICATION : TE_IDLE ...)
      end select;
      JETON.PRENDRE( T );
    end;
  end if;
  THE_EVENT := E;

end	GET_NEXT_EVENT;

--______________________________________________________________________________________________________________________
												--| (2)
	procedure		EVENT_AVAIL		( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD) is

begin
  RETIRE_OU_DISPO_APPLICATION( MASK, THE_EVENT, FALSE );

end	EVENT_AVAIL;

--______________________________________________________________________________________________________________________
												--| (16)
	procedure		WAIT_NEXT_EVENT		( MASK :EVENT_MASK; THE_EVENT :out EVENT_RECORD;
						  SLEEP :DURATION; MOUSE_RGN :DRAW.RGN_HDL := null ) is

  T	: constant NOYAU.TSK	:= NOYAU.CUR_TSK;						--| LOT 5B. COMME GET_NEXT_EVENT, MAIS L'EVENEMENT
  FIN	: constant CALENDAR.TIME	:= CALENDAR."+"( CALENDAR.CLOCK, SLEEP );		--| NUL N'EST RENDU QU'AU BOUT DE SLEEP : D'ICI LA,
  E	: EVENT_RECORD;										--| LE JETON RESTE AUX AUTRES (UN REGARD PAR TOP).
begin												--| LA SOURIS HORS DE MOUSE_RGN : MOUSE_MOVE
  loop
    FIN_IMPOSEE;
    RETIRE_OU_DISPO_APPLICATION( MASK, E, TRUE );
    exit when E.WHAT /= NULL_EVENT;
    if DRAW.RGNS."/="( MOUSE_RGN, null ) and then MOUSE_MOVE / MASK then
      declare
        P	: constant DRAW.POINT	:= GET_MOUSE;
      begin
        if not DRAW.PT_IN_RGN( P, MOUSE_RGN ) then
          E := ( MOUSE_MOVE, 0, null, CALENDAR.CLOCK, P, ETAT_DES_MODIFICATIONS );
          exit;
        end if;
      end;
    end if;
    exit when CALENDAR.">="( CALENDAR.CLOCK, FIN );
    JETON.RENDRE;
    select
      EXCLUSIVITE.ATTENDRE;
    or
      delay ATTENTE_AU_REPOS;
    end select;
    JETON.PRENDRE( T );
  end loop;
  THE_EVENT := E;

end	WAIT_NEXT_EVENT;


--|---------------------------------------------------------------------------------------------------------------------

--|					READING THE MOUSE

--|---------------------------------------------------------------------------------------------------------------------

--______________________________________________________________________________________________________________________

	function		GET_MOUSE			return DRAW.POINT is

  PT	: DRAW.POINT;
begin
  KALINDA.DEVICES.STATUS_DRIVER( MOUSE_DRVR.MOUSE_PERIPHERAL, PT'ADDRESS );
  return PT;

end	GET_MOUSE;

--______________________________________________________________________________________________________________________

          function		BUTTON			return BOOLEAN is					--| LOT 6M : LE BOUTON, D'APRES LES
begin												--| MOUSE_DOWN ET MOUSE_UP POSTES
  return BOUTON_ENFONCE;
end	BUTTON;

--______________________________________________________________________________________________________________________

          function		STILL_DOWN		return BOOLEAN is					--| LOT 6M : LE BOUTON EST ENFONCE ET AUCUN
												--| MOUSE_DOWN NI MOUSE_UP N'ATTEND (INSIDE
  E	: EVENT_RECORD;										--| MACINTOSH I-259). SEULE L'ABSENCE D'UN
begin												--| MOUSE_UP ETAIT REGARDEE : PERDU, MASQUE OU
  if not BOUTON_ENFONCE then										--| PRIS AILLEURS, LE BOUTON RESTAIT
    return FALSE;											--| "ENFONCE" ET LES BOUCLES DE GLISSEMENT
  end if;												--| NE FINISSAIENT PAS
  OS_EVENT_AVAIL( NONE + MOUSE_DOWN + MOUSE_UP, E );
  return E.WHAT = NULL_EVENT;
end	STILL_DOWN;

--______________________________________________________________________________________________________________________

          function		WAIT_MOUSE_UP		return BOOLEAN is					--| LOT 6M : COMME STILL_DOWN ; SINON LE
												--| MOUSE_UP QUI ATTEND EST RETIRE
  E	: EVENT_RECORD;
begin
  if STILL_DOWN then
    return TRUE;
  end if;
  GET_OS_EVENT( NONE + MOUSE_UP, E );
  return FALSE;
end	WAIT_MOUSE_UP;


--|---------------------------------------------------------------------------------------------------------------------

--|					LECTURE DU CLAVIER

--|---------------------------------------------------------------------------------------------------------------------

--______________________________________________________________________________________________________________________

          procedure		GET_KEYS			( THE_KEYS :out KEY_MAP ) is				--| LOT 6M : LA CARTE TENUE PAR LE PILOTE
												--| CLAVIER (CODES DE TOUCHE X11 ; ELLE
  CARTE	: KEY_MAP			      := ( others => FALSE );						--| ETAIT TOUJOURS VIDE)
begin
  KALINDA.DEVICES.STATUS_DRIVER( KEYBOARD_DRVR.KEYBOARD_PERIPHERAL, CARTE'ADDRESS );
  THE_KEYS := CARTE;
exception
  when others => THE_KEYS := ( others => FALSE );
end	GET_KEYS;


--|---------------------------------------------------------------------------------------------------------------------

--|					DIVERS

--|---------------------------------------------------------------------------------------------------------------------

--______________________________________________________________________________________________________________________

	function		TICK_COUNT		return CALENDAR.TIME is
begin 
  return CALENDAR.CLOCK;
end	TICK_COUNT;

--______________________________________________________________________________________________________________________

	function		GET_DBL_TIME		return DURATION is
begin 
  return DOUBLE_TIME;
end	GET_DBL_TIME;

--______________________________________________________________________________________________________________________

	function		GET_CARET_TIME		return DURATION is
begin 
  return CARET_INTERVAL;
end	GET_CARET_TIME;



begin
  for E in EVB'range loop
    EVB( E ).NEXT := E - 1;										--| CHAINER
  end loop;

  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_EVENTS ) := EVENTS_TOC'ADDRESS;					--| PORTER L'ADRESSE DE TOC EVENTS DANS LA TABLE DES TOCS DU SYSTEME
  end if;

--======================================================================================================================
end IMPL;