--        BANC_EVENEMENTS               BANC DE EVENTS (LOT 6M), SANS BUREAU (PROGRAMME PRINCIPAL : ESSAI_EVENEMENTS)
--
--        LANCE PAR scripts/essai_evenements.sh, UNE GRAINE PAR EXECUTION. L'ENTREE STANDARD DONNE "I FA" (LE PILOTE DES
--        DISQUETTES POSTE ALORS UN DISK_EVENT, ATTENDU ET RETIRE AVANT LA PREMIERE SCENE) ; LE FICHIER
--        ESSAI_EVENEMENTS.PARAM DU REPERTOIRE COURANT DONNE LA GRAINE ET LE NOMBRE D'OPERATIONS DE LA SCENE AU HASARD.
--
--        LE BANC TIENT LA PLACE DU BUREAU (COMME BANC_CHARGEUR) : IL EST LA TACHE DU BUREAU ET LE PROGRAMME AU PREMIER PLAN,
--        SON MASQUE EST DONC CELUI QUI FILTRE TOUT CE QUI EST POSTE. IL POSTE LUI-MEME LES EVENEMENTS (POST_EVENT, COMME LE
--        FONT LES PILOTES), SAUF A LA DERNIERE SCENE : IL ECRIT ALORS "ACTION N", ET LE SCRIPT FAIT L'ACTION N AU CLAVIER OU A
--        LA SOURIS DE L'ECRAN XVFB (xdotool), QUE LE PILOTE X11 TRADUIT EN EVENEMENTS.
--
--        LES REGLES ATTENDUES SONT CELLES DU LOT 6M (INSIDE MACINTOSH I-241, "THE EVENT MANAGER", ET II-65, "THE OPERATING
--        SYSTEM EVENT MANAGER") :
--          - LA FILE TIENT 20 EVENEMENTS ; PLEINE, ELLE PERD D'ABORD LE PLUS ANCIEN MOUSE_MOVE OU AUTO_KEY, SINON LE PLUS
--            ANCIEN EVENEMENT : LE NOUVEAU ENTRE TOUJOURS ;
--          - POST_EVENT NE POSTE QUE LA SOURIS, LE CLAVIER, DISK_EVENT ET DYN_EVENT, ET SEULEMENT CE QUE LE MASQUE DU
--            PROGRAMME PERMET ;
--          - CHAQUE EVENEMENT PORTE L'ETAT DES TOUCHES DE MODIFICATION AU MOMENT OU IL EST POSTE ; ACTIVATION N'EST VRAI QUE
--            DANS UN EVENEMENT D'ACTIVATION ;
--          - BUTTON SUIT LES MOUSE_DOWN ET MOUSE_UP POSTES, MASQUE OU NON ; STILL_DOWN : LE BOUTON EST ENFONCE ET AUCUN
--            MOUSE_DOWN NI MOUSE_UP N'ATTEND ; WAIT_MOUSE_UP : DE MEME, ET SINON RETIRE LE MOUSE_UP QUI ATTEND ;
--          - GET_KEYS REND LA CARTE DES TOUCHES TENUES (CODES DE TOUCHE X11) ;
--          - MENUS.MENU_KEY TROUVE UN EQUIVALENT CLAVIER SANS LA CASSE, ET REND LA LIGNE DANS SON MENU (DERNIERE SCENE).
--
--        SORTIE : "SCENE N TITRE", DES LIGNES "  ECHEC ..." (LES DIX PREMIERES PAR SCENE), "  N ECHEC(S)" PAR SCENE EN
--        ECHEC, LES LIGNES "ACTION N" POUR LE SCRIPT, PUIS "BILAN N ECHEC(S)".

with TEXT_IO, SYSTEM, UNCHECKED_CONVERSION, CALENDAR;
with ASM_CODE, TYPES, MEMORY, KALINDA, GLOBALES;
use  TYPES, KALINDA;

          package body	BANC_EVENEMENTS	is

  use MEMORY, NOYAU, EVENTS;

  MOI			  : TSK;
  MES_GLOBALES		  : GLOBALES.PROG_TASK_GLOBS;							--| LES VALEURS PAR DEFAUT DU TYPE (LE BANC SE
												--| CONSTRUIT AINSI AVANT ET APRES LE LOT)
  ECHECS, ECHECS_SCENE	  : NATURAL		  := 0;
  GRAINE, NB_OPS		  : INTEGER		  := 1;
  GERME			  : LONG			  := 1;

  function  EN_FENETRE	  is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOWS.WINDOW );
  function  EN_POIGNEE	  is new UNCHECKED_CONVERSION( WINDOWS.WINDOW, MEMORY.HDL );

  RESERVES		  : constant EVENT_MASK	  := NONE + EN_ARRIERE_PLAN + EN_AVANT_PLAN + UPDATE_EVENT
                                                                 + ACTIVATE_EVENT + START_EVENT + STOP_EVENT + OPEN_EVENT
                                                                 + NULL_EVENT;
  SOURIS			  : constant EVENT_MASK	  := NONE + MOUSE_DOWN + MOUSE_UP;

  type GENRES		  is array ( 0 .. 7 ) of EVENT_TYPE;
  POSTABLES		  : constant GENRES		  := ( MOUSE_DOWN, MOUSE_UP, MOUSE_MOVE, KEY_DOWN, KEY_UP,
                                                                   AUTO_KEY, DISK_EVENT, DYN_EVENT );

--______________________________________________________________________________________________________________________

  procedure DIT ( S :STRING ) is
  begin
    TEXT_IO.PUT_LINE( S );
    TEXT_IO.FLUSH;
  end DIT;

  procedure ECHEC ( S :STRING ) is
  begin
    ECHECS := ECHECS + 1;
    ECHECS_SCENE := ECHECS_SCENE + 1;
    if ECHECS_SCENE <= 10 then
      DIT( "  ECHEC " & S );
    end if;
  end ECHEC;

  procedure VERIFIE ( B :BOOLEAN; S :STRING ) is
  begin
    if not B then ECHEC( S ); end if;
  end VERIFIE;

  function  IMG ( N :LONG ) return STRING is
    S			  : constant STRING		  := LONG'IMAGE( N );
  begin
    if N >= 0 then return S( S'FIRST + 1 .. S'LAST ); end if;
    return S;
  end IMG;

  function  HASARD ( N :POSITIVE ) return NATURAL is							--| 0 .. N - 1 (LEHMER, METHODE DE SCHRAGE)
  begin
    GERME := 16807 * ( GERME mod 127773 ) - 2836 * ( GERME / 127773 );
    if GERME <= 0 then GERME := GERME + 2147483647; end if;
    return NATURAL( GERME mod LONG( N ) );
  end HASARD;

  procedure SCENE ( N :POSITIVE; TITRE :STRING ) is
  begin
    if ECHECS_SCENE > 0 then DIT( "  " & IMG( LONG( ECHECS_SCENE ) ) & " ECHEC(S)" ); end if;
    ECHECS_SCENE := 0;
    DIT( "SCENE" & POSITIVE'IMAGE( N ) & " " & TITRE );
  end SCENE;

  function  QUOI ( E :EVENT_RECORD ) return STRING is							--| "KEY_DOWN 12"
  begin
    return EVENT_TYPE'IMAGE( E.WHAT ) & " " & IMG( E.VALUE );
  end QUOI;

  procedure VIDE is											--| LA FILE VIDEE, LE BOUTON RELACHE
  begin
    SET_EVENT_MASK( EVERY_EVENT );
    POST_EVENT( MOUSE_UP, 0, null );
    FLUSH_EVENTS( EVERY_EVENT, NONE );
  end VIDE;

  procedure ATTENDU ( M :EVENT_MASK; T :EVENT_TYPE; V :LONG; OU :STRING ) is					--| GET_OS_EVENT( M ) DOIT RENDRE (T, V)
    E			  : EVENT_RECORD;
  begin
    GET_OS_EVENT( M, E );
    if E.WHAT /= T or else ( T /= NULL_EVENT and then E.VALUE /= V ) then
      ECHEC( OU & " : " & QUOI( E ) & " AU LIEU DE " & EVENT_TYPE'IMAGE( T ) & " " & IMG( V ) );
    end if;
  end ATTENDU;

  procedure SERT ( E :EVENT_RECORD ) is									--| UNE MISE A JOUR EST SERVIE (SANS QUOI ELLE
  begin												--| REVIENT SANS FIN)
    if E.WHAT = UPDATE_EVENT then
      WINDOWS.BEGIN_UPDATE( EN_FENETRE( E.MESSAGE ) );
      WINDOWS.END_UPDATE( EN_FENETRE( E.MESSAGE ) );
    end if;
  end SERT;

--______________________________________________________________________________________________________________________

  procedure LA_FILE is
    E			  : EVENT_RECORD;
  begin
    SCENE( 1, "LA FILE : ORDRE, RETRAIT AU MILIEU, EXPLORATION, FLUSH_EVENTS ET SON MASQUE D'ARRET" );
    VIDE;
    POST_EVENT( KEY_DOWN, 1, null );   POST_EVENT( MOUSE_DOWN, 2, null ); POST_EVENT( KEY_UP, 3, null );
    POST_EVENT( MOUSE_UP, 4, null );   POST_EVENT( DYN_EVENT, 5, null );  POST_EVENT( DISK_EVENT, 6, null );
    OS_EVENT_AVAIL( EVERY_EVENT, E );
    VERIFIE( E.WHAT = KEY_DOWN and E.VALUE = 1, "OS_EVENT_AVAIL( EVERY_EVENT ) : " & QUOI( E ) & " AU LIEU DE KEY_DOWN 1" );
    VERIFIE( not E.MODIF( ACTIVATION ) and not E.MODIF( ALT ) and not E.MODIF( MAJUSCULE ),
             "UN EVENEMENT POSTE SANS TOUCHE TENUE PORTE DES MODIFICATIONS" );
    OS_EVENT_AVAIL( NONE + MOUSE_UP, E );
    VERIFIE( E.WHAT = MOUSE_UP and E.VALUE = 4, "OS_EVENT_AVAIL( MOUSE_UP ) : " & QUOI( E ) );
    ATTENDU( SOURIS, MOUSE_DOWN, 2, "GET_OS_EVENT( SOURIS ) 1" );
    ATTENDU( SOURIS, MOUSE_UP, 4, "GET_OS_EVENT( SOURIS ) 2 (RETRAIT AU MILIEU, APRES UN OS_EVENT_AVAIL)" );
    ATTENDU( NONE + AUTO_KEY, NULL_EVENT, 0, "GET_OS_EVENT( AUTO_KEY ) SUR UNE FILE QUI N'EN A PAS" );
    FLUSH_EVENTS( NONE + KEY_DOWN + KEY_UP + DISK_EVENT, NONE + DYN_EVENT );
    ATTENDU( EVERY_EVENT, DYN_EVENT, 5, "APRES FLUSH_EVENTS ARRETE PAR DYN_EVENT, 1" );
    ATTENDU( EVERY_EVENT, DISK_EVENT, 6, "APRES FLUSH_EVENTS ARRETE PAR DYN_EVENT, 2 (APRES L'ARRET, RIEN N'EST PURGE)" );
    ATTENDU( EVERY_EVENT, NULL_EVENT, 0, "APRES FLUSH_EVENTS, 3" );
  end LA_FILE;

--______________________________________________________________________________________________________________________

  procedure DEBORDEMENT is
    E			  : EVENT_RECORD;
    procedure SUITE ( CAS :STRING; DE, A :LONG ) is							--| LA FILE DOIT PORTER LES KEY_DOWN DE..A
    begin
      for V in DE .. A loop
        GET_OS_EVENT( EVERY_EVENT, E );
        if E.WHAT /= KEY_DOWN or else E.VALUE /= V then
          ECHEC( CAS & " : " & QUOI( E ) & " AU LIEU DE KEY_DOWN " & IMG( V ) );
          VIDE;
          return;
        end if;
      end loop;
      GET_OS_EVENT( EVERY_EVENT, E );
      VERIFIE( E.WHAT = NULL_EVENT, CAS & " : EN TROP " & QUOI( E ) );
    end SUITE;
  begin
    SCENE( 2, "LA FILE PLEINE : LE PLUS ANCIEN MOUSE_MOVE OU AUTO_KEY, SINON LE PLUS ANCIEN, EST PERDU" );
    VIDE;
    for V in LONG range 1 .. 25 loop POST_EVENT( KEY_DOWN, V, null ); end loop;
    SUITE( "25 FRAPPES", 6, 25 );
    VIDE;
    for V in LONG range 1 .. 10 loop POST_EVENT( KEY_DOWN, V, null ); end loop;
    POST_EVENT( MOUSE_MOVE, 100, null );
    for V in LONG range 11 .. 20 loop POST_EVENT( KEY_DOWN, V, null ); end loop;
    SUITE( "UN MOUSE_MOVE AU MILIEU", 1, 20 );
    VIDE;
    POST_EVENT( AUTO_KEY, 200, null );
    for V in LONG range 1 .. 21 loop POST_EVENT( KEY_DOWN, V, null ); end loop;
    SUITE( "UN AUTO_KEY EN TETE PUIS 21 FRAPPES", 2, 21 );
  end DEBORDEMENT;

--______________________________________________________________________________________________________________________

  procedure LE_BOUTON is
    E			  : EVENT_RECORD;
  begin
    SCENE( 3, "LE BOUTON : BUTTON, STILL_DOWN, WAIT_MOUSE_UP (EVENEMENTS POSTES PAR LE BANC)" );
    VIDE;
    VERIFIE( not BUTTON, "RIEN DE POSTE : BUTTON VRAI" );
    VERIFIE( not STILL_DOWN, "RIEN DE POSTE, BOUTON RELACHE : STILL_DOWN VRAI (UNE BOUCLE DE GLISSEMENT NE FINIRAIT PAS)" );
    VERIFIE( not WAIT_MOUSE_UP, "RIEN DE POSTE, BOUTON RELACHE : WAIT_MOUSE_UP VRAI" );

    POST_EVENT( MOUSE_DOWN, 1, null );
    VERIFIE( BUTTON, "APRES UN MOUSE_DOWN : BUTTON FAUX" );
    VERIFIE( not STILL_DOWN, "LE MOUSE_DOWN ATTEND ENCORE : STILL_DOWN VRAI" );
    ATTENDU( EVERY_EVENT, MOUSE_DOWN, 1, "LE CLIC" );
    VERIFIE( STILL_DOWN, "LE CLIC PRIS, BOUTON TENU : STILL_DOWN FAUX" );
    VERIFIE( WAIT_MOUSE_UP, "LE CLIC PRIS, BOUTON TENU : WAIT_MOUSE_UP FAUX" );
    POST_EVENT( MOUSE_UP, 2, null );
    VERIFIE( not BUTTON, "APRES LE MOUSE_UP : BUTTON VRAI" );
    VERIFIE( not STILL_DOWN, "APRES LE MOUSE_UP : STILL_DOWN VRAI" );
    VERIFIE( not WAIT_MOUSE_UP, "APRES LE MOUSE_UP : WAIT_MOUSE_UP VRAI" );
    OS_EVENT_AVAIL( EVERY_EVENT, E );
    VERIFIE( E.WHAT = NULL_EVENT, "WAIT_MOUSE_UP N'A PAS RETIRE LE MOUSE_UP : " & QUOI( E ) );

    POST_EVENT( MOUSE_DOWN, 3, null ); POST_EVENT( MOUSE_UP, 4, null ); POST_EVENT( MOUSE_DOWN, 5, null );
    ATTENDU( EVERY_EVENT, MOUSE_DOWN, 3, "DOUBLE CLIC, LE PREMIER" );
    VERIFIE( BUTTON, "DOUBLE CLIC, BOUTON DE NOUVEAU ENFONCE : BUTTON FAUX" );
    VERIFIE( not STILL_DOWN, "DOUBLE CLIC, UN MOUSE_UP ATTEND : STILL_DOWN VRAI" );
    VERIFIE( not WAIT_MOUSE_UP, "DOUBLE CLIC, UN MOUSE_UP ATTEND : WAIT_MOUSE_UP VRAI" );
    ATTENDU( EVERY_EVENT, MOUSE_DOWN, 5, "DOUBLE CLIC, LE SECOND (WAIT_MOUSE_UP A RETIRE LE MOUSE_UP)" );
    VERIFIE( STILL_DOWN, "DOUBLE CLIC, LE SECOND PRIS : STILL_DOWN FAUX" );
    POST_EVENT( MOUSE_UP, 6, null );
    VERIFIE( not WAIT_MOUSE_UP, "DOUBLE CLIC, FIN : WAIT_MOUSE_UP VRAI" );

    SET_EVENT_MASK( EVERY_EVENT - MOUSE_UP );								--| LE MOUSE_UP N'EST PAS POSTE : LE BOUTON
    POST_EVENT( MOUSE_DOWN, 7, null );									--| EST POURTANT RELACHE
    ATTENDU( EVERY_EVENT, MOUSE_DOWN, 7, "MASQUE SANS MOUSE_UP, LE CLIC" );
    POST_EVENT( MOUSE_UP, 8, null );
    VERIFIE( not BUTTON, "MASQUE SANS MOUSE_UP, BOUTON RELACHE : BUTTON VRAI" );
    VERIFIE( not STILL_DOWN, "MASQUE SANS MOUSE_UP, BOUTON RELACHE : STILL_DOWN VRAI" );
    VERIFIE( not WAIT_MOUSE_UP, "MASQUE SANS MOUSE_UP, BOUTON RELACHE : WAIT_MOUSE_UP VRAI" );
    SET_EVENT_MASK( EVERY_EVENT );

    VIDE;												--| LA FILE PLEINE DE FRAPPES : LE MOUSE_UP
    POST_EVENT( MOUSE_DOWN, 9, null );									--| ENTRE QUAND MEME
    ATTENDU( EVERY_EVENT, MOUSE_DOWN, 9, "FILE PLEINE, LE CLIC" );
    for V in LONG range 1 .. 20 loop POST_EVENT( KEY_DOWN, V, null ); end loop;
    POST_EVENT( MOUSE_UP, 10, null );
    OS_EVENT_AVAIL( NONE + MOUSE_UP, E );
    VERIFIE( E.WHAT = MOUSE_UP, "FILE PLEINE DE FRAPPES : LE MOUSE_UP EST PERDU" );
    VERIFIE( not STILL_DOWN, "FILE PLEINE DE FRAPPES, BOUTON RELACHE : STILL_DOWN VRAI" );
    VIDE;
  end LE_BOUTON;

--______________________________________________________________________________________________________________________

  procedure RESERVES_A_PART is
    E			  : EVENT_RECORD;
  begin
    SCENE( 4, "POST_EVENT DES GENRES QUE LA FILE NE PORTE PAS : RIEN N'EST POSTE" );
    VIDE;
    for T in EVENT_TYPE loop
      if T / RESERVES then
        POST_EVENT( T, 7, null );
        OS_EVENT_AVAIL( EVERY_EVENT, E );
        VERIFIE( E.WHAT = NULL_EVENT, "POST_EVENT( " & EVENT_TYPE'IMAGE( T ) & " ) : LA FILE PORTE " & QUOI( E ) );
        FLUSH_EVENTS( EVERY_EVENT, NONE );
      end if;
    end loop;
  end RESERVES_A_PART;

--______________________________________________________________________________________________________________________

  procedure ACTIVATIONS is
    W1, W2		  : WINDOWS.WINDOW;
    E			  : EVENT_RECORD;
    procedure PROCHAIN ( E :out EVENT_RECORD ) is								--| LE PROCHAIN EVENEMENT QUI N'EST NI NUL NI UNE
      X			  : EVENT_RECORD;								--| MISE A JOUR (AU PLUS 40 DEMANDES)
    begin
      for I in 1 .. 40 loop
        GET_NEXT_EVENT( EVERY_EVENT, X );
        SERT( X );
        if X.WHAT /= NULL_EVENT and X.WHAT /= UPDATE_EVENT then
          E := X;
          return;
        end if;
      end loop;
      E := X;
    end PROCHAIN;
    procedure PURGE is										--| JUSQU'A DEUX EVENEMENTS NULS DE SUITE
      X			  : EVENT_RECORD;
      N			  : NATURAL		  := 0;
    begin
      for I in 1 .. 60 loop
        GET_NEXT_EVENT( EVERY_EVENT, X );
        SERT( X );
        if X.WHAT = NULL_EVENT then N := N + 1; else N := 0; end if;
        exit when N = 2;
      end loop;
    end PURGE;
  begin
    SCENE( 5, "ACTIVATION : LE BIT N'EST VRAI QUE DANS L'EVENEMENT D'ACTIVATION" );
    VIDE;
    W1 := WINDOWS.NEW_WINDOW( ( ( H => 40, V => 60 ), ( H => 240, V => 160 ) ), "Un" );
    W2 := WINDOWS.NEW_WINDOW( ( ( H => 90, V => 110 ), ( H => 290, V => 210 ) ), "Deux" );
    PURGE;
    WINDOWS.SELECT_WINDOW( W1 );
    PROCHAIN( E );
    VERIFIE( E.WHAT = ACTIVATE_EVENT and then MEMORY."="( E.MESSAGE, EN_POIGNEE( W2 ) ) and then not E.MODIF( ACTIVATION ),
             "SELECT_WINDOW( UN ) : D'ABORD LA DESACTIVATION DE DEUX ; " & QUOI( E ) & " ACTIVATION "
             & BOOLEAN'IMAGE( E.MODIF( ACTIVATION ) ) );
    PROCHAIN( E );
    VERIFIE( E.WHAT = ACTIVATE_EVENT and then MEMORY."="( E.MESSAGE, EN_POIGNEE( W1 ) ) and then E.MODIF( ACTIVATION ),
             "SELECT_WINDOW( UN ) : PUIS L'ACTIVATION DE UN ; " & QUOI( E ) & " ACTIVATION "
             & BOOLEAN'IMAGE( E.MODIF( ACTIVATION ) ) );
    POST_EVENT( KEY_DOWN, 65, null );
    PROCHAIN( E );
    VERIFIE( E.WHAT = KEY_DOWN and then E.VALUE = 65, "LA FRAPPE APRES L'ACTIVATION : " & QUOI( E ) );
    VERIFIE( not E.MODIF( ACTIVATION ), "LA FRAPPE APRES L'ACTIVATION PORTE LE BIT ACTIVATION" );
    WINDOWS.SELECT_WINDOW( W2 );
    EVENT_AVAIL( EVERY_EVENT, E );
    VERIFIE( E.WHAT = ACTIVATE_EVENT and then MEMORY."="( E.MESSAGE, EN_POIGNEE( W1 ) ),
             "SELECT_WINDOW( DEUX ), EVENT_AVAIL : " & QUOI( E ) & " AU LIEU DE LA DESACTIVATION DE UN" );
    PROCHAIN( E );
    VERIFIE( E.WHAT = ACTIVATE_EVENT and then MEMORY."="( E.MESSAGE, EN_POIGNEE( W1 ) ) and then not E.MODIF( ACTIVATION ),
             "SELECT_WINDOW( DEUX ), APRES EVENT_AVAIL : " & QUOI( E ) & " AU LIEU DE LA DESACTIVATION DE UN" );
    PROCHAIN( E );
    VERIFIE( E.WHAT = ACTIVATE_EVENT and then MEMORY."="( E.MESSAGE, EN_POIGNEE( W2 ) ) and then E.MODIF( ACTIVATION ),
             "SELECT_WINDOW( DEUX ) : PUIS L'ACTIVATION DE DEUX ; " & QUOI( E ) );
    WINDOWS.DISPOSE_WINDOW( W2 );
    WINDOWS.DISPOSE_WINDOW( W1 );
    PURGE;
  end ACTIVATIONS;

--______________________________________________________________________________________________________________________

  procedure LE_MASQUE is
    E			  : EVENT_RECORD;
  begin
    SCENE( 6, "LE MASQUE DU PROGRAMME (SET_EVENT_MASK) FILTRE CE QUI EST POSTE" );
    VIDE;
    SET_EVENT_MASK( NONE + MOUSE_DOWN + DYN_EVENT );
    POST_EVENT( KEY_DOWN, 1, null ); POST_EVENT( MOUSE_DOWN, 2, null ); POST_EVENT( MOUSE_UP, 3, null );
    POST_EVENT( DYN_EVENT, 4, null ); POST_EVENT( DISK_EVENT, 5, null );
    ATTENDU( EVERY_EVENT, MOUSE_DOWN, 2, "MASQUE MOUSE_DOWN ET DYN_EVENT, 1" );
    ATTENDU( EVERY_EVENT, DYN_EVENT, 4, "MASQUE MOUSE_DOWN ET DYN_EVENT, 2" );
    ATTENDU( EVERY_EVENT, NULL_EVENT, 0, "MASQUE MOUSE_DOWN ET DYN_EVENT, 3" );
    VERIFIE( not BUTTON, "LE MOUSE_UP MASQUE : BUTTON VRAI" );
    SET_EVENT_MASK( EVERY_EVENT - KEY_UP );
    POST_EVENT( KEY_UP, 6, null ); POST_EVENT( KEY_DOWN, 7, null );
    ATTENDU( EVERY_EVENT, KEY_DOWN, 7, "MASQUE SANS KEY_UP" );
    SET_EVENT_MASK( NONE + KEY_DOWN );									--| LA SOURIS MASQUEE : LE BOUTON SUIVI
    POST_EVENT( MOUSE_DOWN, 8, null );
    VERIFIE( BUTTON, "LE MOUSE_DOWN MASQUE : BUTTON FAUX" );
    POST_EVENT( MOUSE_UP, 9, null );
    VERIFIE( not BUTTON, "LE MOUSE_UP MASQUE APRES LE MOUSE_DOWN MASQUE : BUTTON VRAI" );
    ATTENDU( EVERY_EVENT, NULL_EVENT, 0, "MASQUE SANS LA SOURIS" );
    VIDE;
  end LE_MASQUE;

--______________________________________________________________________________________________________________________

  procedure HASARDS is										--| CONTRE UN MODELE DE LA FILE
    type ELEMENT		  is record
                                  T			  : EVENT_TYPE;
                                  V			  : LONG;
                                end record;
    type FILE_MODELE	  is array ( 1 .. 20 ) of ELEMENT;
    F			  : FILE_MODELE;
    N			  : NATURAL		  := 0;
    MASQUE		  : EVENT_MASK		  := EVERY_EVENT;
    ENFONCE		  : BOOLEAN		  := FALSE;
    COMPTE		  : LONG			  := 1000;
    E			  : EVENT_RECORD;
    OP			  : NATURAL;
    ECART			  : BOOLEAN		  := FALSE;

    procedure OTE ( I :POSITIVE ) is
    begin
      for J in I .. N - 1 loop F( J ) := F( J + 1 ); end loop;
      N := N - 1;
    end OTE;

    function  PREMIER ( M :EVENT_MASK ) return NATURAL is
    begin
      for I in 1 .. N loop
        if F( I ).T / M then return I; end if;
      end loop;
      return 0;
    end PREMIER;

    function  TENU return BOOLEAN is									--| STILL_DOWN DU MODELE
    begin
      return ENFONCE and PREMIER( SOURIS ) = 0;
    end TENU;

    function  UN_MASQUE return EVENT_MASK is
      M			  : EVENT_MASK		  := NONE;
    begin
      for I in POSTABLES'RANGE loop
        if HASARD( 4 ) > 0 then M := M + POSTABLES( I ); end if;
      end loop;
      return M;
    end UN_MASQUE;

    procedure COMPARE ( OU :STRING; I :NATURAL ) is							--| E CONTRE L'ELEMENT I DU MODELE (0 : NUL)
    begin
      if I = 0 then
        if E.WHAT /= NULL_EVENT then
          ECHEC( "OPERATION" & INTEGER'IMAGE( OP ) & ", " & OU & " : " & QUOI( E ) & " AU LIEU DE RIEN" ); ECART := TRUE;
        end if;
      elsif E.WHAT /= F( I ).T or else E.VALUE /= F( I ).V then
        ECHEC( "OPERATION" & INTEGER'IMAGE( OP ) & ", " & OU & " : " & QUOI( E ) & " AU LIEU DE "
               & EVENT_TYPE'IMAGE( F( I ).T ) & " " & IMG( F( I ).V ) );
        ECART := TRUE;
      end if;
    end COMPARE;

  begin
    SCENE( 7, "AU HASARD :" & INTEGER'IMAGE( NB_OPS ) & " OPERATIONS CONTRE UN MODELE DE LA FILE" );
    VIDE;
    for K in 1 .. NB_OPS loop
      OP := K;
      exit when ECART;										--| APRES UN ECART LE MODELE N'EST PLUS SUR
      case HASARD( 100 ) is
        when 0 .. 49 =>										--| POSTER
          declare
            T		  : EVENT_TYPE;
          begin
            if HASARD( 10 ) = 0 then
              T := EVENT_TYPE'VAL( EVENT_TYPE'POS( EN_ARRIERE_PLAN ) + HASARD( 9 ) );				--| EN_ARRIERE_PLAN .. NULL_EVENT
            else
              T := POSTABLES( HASARD( 8 ) );
            end if;
            COMPTE := COMPTE + 1;
            POST_EVENT( T, COMPTE, null );
            if T = MOUSE_DOWN then ENFONCE := TRUE; elsif T = MOUSE_UP then ENFONCE := FALSE; end if;
            if not ( T / RESERVES ) and then T / MASQUE then
              if N = 20 then
                declare
                  R		  : NATURAL		  := PREMIER( NONE + MOUSE_MOVE + AUTO_KEY );
                begin
                  if R = 0 then R := 1; end if;
                  OTE( R );
                end;
              end if;
              N := N + 1;
              F( N ) := ( T, COMPTE );
            end if;
          end;
        when 50 .. 64 =>										--| PRENDRE
          declare
            M		  : constant EVENT_MASK	  := UN_MASQUE;
            I		  : constant NATURAL	  := PREMIER( M );
          begin
            GET_OS_EVENT( M, E );
            COMPARE( "GET_OS_EVENT", I );
            if I > 0 then OTE( I ); end if;
          end;
        when 65 .. 72 =>										--| EXPLORER
          declare
            M		  : constant EVENT_MASK	  := UN_MASQUE;
          begin
            OS_EVENT_AVAIL( M, E );
            COMPARE( "OS_EVENT_AVAIL", PREMIER( M ) );
          end;
        when 73 .. 76 =>										--| PURGER
          declare
            FM		  : constant EVENT_MASK	  := UN_MASQUE;
            SM		  : EVENT_MASK		  := NONE;
            I		  : POSITIVE		  := 1;
          begin
            if HASARD( 2 ) = 0 then SM := NONE + POSTABLES( HASARD( 8 ) ); end if;
            FLUSH_EVENTS( FM, SM );
            while I <= N loop
              exit when F( I ).T / SM;
              if F( I ).T / FM then OTE( I ); else I := I + 1; end if;
            end loop;
          end;
        when 77 .. 81 =>										--| LE MASQUE
          if HASARD( 3 ) = 0 then MASQUE := EVERY_EVENT; else MASQUE := UN_MASQUE; end if;
          SET_EVENT_MASK( MASQUE );
        when 82 .. 87 =>
          if BUTTON /= ENFONCE then
            ECHEC( "OPERATION" & INTEGER'IMAGE( OP ) & " : BUTTON " & BOOLEAN'IMAGE( not ENFONCE ) ); ECART := TRUE;
          end if;
        when 88 .. 93 =>
          if STILL_DOWN /= TENU then
            ECHEC( "OPERATION" & INTEGER'IMAGE( OP ) & " : STILL_DOWN " & BOOLEAN'IMAGE( not TENU ) ); ECART := TRUE;
          end if;
        when others =>
          declare
            ATTENDU_WMU	  : constant BOOLEAN	  := TENU;
          begin
            if WAIT_MOUSE_UP /= ATTENDU_WMU then
              ECHEC( "OPERATION" & INTEGER'IMAGE( OP ) & " : WAIT_MOUSE_UP " & BOOLEAN'IMAGE( not ATTENDU_WMU ) );
              ECART := TRUE;
            end if;
            if not ATTENDU_WMU and then PREMIER( NONE + MOUSE_UP ) > 0 then
              OTE( PREMIER( NONE + MOUSE_UP ) );
            end if;
          end;
      end case;
    end loop;
    if not ECART then										--| A LA FIN, LA FILE ENTIERE
      for I in 1 .. N loop
        GET_OS_EVENT( EVERY_EVENT, E );
        COMPARE( "LA FILE FINALE", I );
        exit when ECART;
      end loop;
      if not ECART then
        GET_OS_EVENT( EVERY_EVENT, E );
        COMPARE( "LA FILE FINALE, APRES LE DERNIER", 0 );
      end if;
    end if;
    VIDE;
  end HASARDS;

--______________________________________________________________________________________________________________________

  procedure LE_PILOTE is										--| LE SCRIPT AGIT SUR L'ECRAN XVFB A CHAQUE
    E			  : EVENT_RECORD;								--| "ACTION N"
    K			  : INTEGER		  := -1;
    CARTE			  : KEY_MAP;
    procedure ACTION ( N :POSITIVE ) is
    begin
      DIT( "ACTION" & POSITIVE'IMAGE( N ) );
    end ACTION;
    procedure ATTENDS ( T :EVENT_TYPE; OU :STRING ) is							--| LE PROCHAIN T (AU PLUS DIX SECONDES)
      FIN			  : constant CALENDAR.TIME	  := CALENDAR."+"( CALENDAR.CLOCK, 10.0 );
      X			  : EVENT_RECORD;
    begin
      loop
        GET_NEXT_EVENT( EVERY_EVENT, X );
        SERT( X );
        if X.WHAT = T then
          E := X;
          return;
        end if;
        if CALENDAR.">"( CALENDAR.CLOCK, FIN ) then
          ECHEC( OU & " : PAS DE " & EVENT_TYPE'IMAGE( T ) & " EN DIX SECONDES" );
          E := X;
          return;
        end if;
      end loop;
    end ATTENDS;
    function  CAR return CHARACTER is
    begin
      return CHARACTER'VAL( E.VALUE mod 256 );
    end CAR;
    function  MODIFS return STRING is
    begin
      return "CTRL " & BOOLEAN'IMAGE( E.MODIF( CTRL ) ) & ", ALT " & BOOLEAN'IMAGE( E.MODIF( ALT ) ) & ", MAJUSCULE "
             & BOOLEAN'IMAGE( E.MODIF( MAJUSCULE ) );
    end MODIFS;
    procedure ATTENDS_BOUTON ( B :BOOLEAN ) is								--| QUE BUTTON VAILLE B (AU PLUS CINQ SECONDES,
    begin												--| SANS PRENDRE D'EVENEMENT)
      for I in 1 .. 100 loop
        exit when BUTTON = B;
        delay 0.05;
      end loop;
    end ATTENDS_BOUTON;
  begin
    SCENE( 8, "LE PILOTE X11 : TOUCHES DE MODIFICATION, CARTE DES TOUCHES, BOUTON (ACTIONS DU SCRIPT PAR xdotool)" );
    VIDE;
    SET_EVENT_MASK( EVERY_EVENT );

    ACTION( 1 );											--| COMMANDE-Q
    ATTENDS( KEY_DOWN, "COMMANDE-Q" );
    VERIFIE( CAR = 'q' and E.MODIF( ALT ) and not E.MODIF( MAJUSCULE ) and not E.MODIF( CTRL ),
             "COMMANDE-Q : '" & CAR & "', " & MODIFS & " (LA TOUCHE COMMANDE EST ALT)" );
    ACTION( 2 );											--| MAJUSCULE-A
    ATTENDS( KEY_DOWN, "MAJUSCULE-A" );
    VERIFIE( CAR = 'A' and E.MODIF( MAJUSCULE ) and not E.MODIF( ALT ), "MAJUSCULE-A : '" & CAR & "', " & MODIFS );
    ACTION( 3 );											--| B SEUL
    ATTENDS( KEY_DOWN, "B SEUL" );
    VERIFIE( CAR = 'b' and not E.MODIF( MAJUSCULE ) and not E.MODIF( ALT ) and not E.MODIF( CTRL ),
             "B SEUL : '" & CAR & "', " & MODIFS );
    VERIFIE( not E.MODIF( ACTIVATION ), "B SEUL : LE BIT ACTIVATION" );

    ACTION( 4 );											--| A TENU
    ATTENDS( KEY_DOWN, "A TENU" );
    K := INTEGER( E.VALUE / 256 );
    if K in KEY_MAP'RANGE then
      GET_KEYS( CARTE );
      VERIFIE( CARTE( K ), "A TENU : GET_KEYS NE MONTRE PAS LA TOUCHE" & INTEGER'IMAGE( K ) );
    else
      ECHEC( "A TENU : CODE DE TOUCHE" & INTEGER'IMAGE( K ) & " HORS DE LA CARTE" );
    end if;
    ACTION( 5 );											--| A RELACHE
    ATTENDS( KEY_UP, "A RELACHE" );
    if K in KEY_MAP'RANGE then
      GET_KEYS( CARTE );
      VERIFIE( not CARTE( K ), "A RELACHE : GET_KEYS MONTRE ENCORE LA TOUCHE" & INTEGER'IMAGE( K ) );
    end if;

    ACTION( 6 );											--| COMMANDE TENUE, BOUTON ENFONCE
    ATTENDS( MOUSE_DOWN, "COMMANDE-CLIC" );
    VERIFIE( E.MODIF( ALT ), "COMMANDE-CLIC : " & MODIFS );
    VERIFIE( GLOBALES.CUR_MODIFIERS( ALT ), "COMMANDE-CLIC : LA GLOBALE QUE LISENT DRAG_WINDOW ET TE_KEY N'A PAS ALT" );
    VERIFIE( BUTTON, "COMMANDE-CLIC, BOUTON TENU : BUTTON FAUX" );
    FLUSH_EVENTS( NONE + MOUSE_MOVE, NONE );
    VERIFIE( STILL_DOWN, "COMMANDE-CLIC, BOUTON TENU : STILL_DOWN FAUX" );
    ACTION( 7 );											--| BOUTON ET COMMANDE RELACHES
    ATTENDS_BOUTON( FALSE );
    VERIFIE( not BUTTON, "BOUTON RELACHE : BUTTON VRAI" );
    VERIFIE( not WAIT_MOUSE_UP, "BOUTON RELACHE : WAIT_MOUSE_UP VRAI" );
    OS_EVENT_AVAIL( NONE + MOUSE_UP, E );
    VERIFIE( E.WHAT = NULL_EVENT, "BOUTON RELACHE : WAIT_MOUSE_UP N'A PAS RETIRE LE MOUSE_UP" );
    ACTION( 8 );											--| FIN DES ACTIONS
    VIDE;
  end LE_PILOTE;

--______________________________________________________________________________________________________________________

  procedure EQUIVALENTS is										--| MENUS.MENU_KEY : LE MENU ET LA LIGNE D'UN
    use MENUS;											--| EQUIVALENT CLAVIER (LOT 6M : SANS LA CASSE,
    UN, DEUX		  : MENU;									--| LES LIGNES COMPTEES DANS CHAQUE MENU). LE
    BASE			  : INTEGER		  := 0;						--| MENU EST RENDU PAR SA PLACE DANS LA BARRE,
    procedure CLE ( C :CHARACTER; MI, LI :INTEGER ) is							--| QUI A DEJA DES MENUS DU SYSTEME : MI EST
      R			  : constant COORD		  := MENU_KEY( C );					--| COMPTE A PARTIR DE CELUI DE 'A' (0 : AUCUN)
      M			  : INTEGER		  := 0;
    begin
      HILITE_MENU( 0 );
      if MI > 0 then M := BASE + MI - 1; end if;
      VERIFIE( INTEGER( R.MI ) = M and INTEGER( R.LI ) = LI,
               "MENU_KEY( '" & C & "' ) : (" & INTEGER'IMAGE( INTEGER( R.MI ) ) & "," & INTEGER'IMAGE( INTEGER( R.LI ) )
               & " ) AU LIEU DE (" & INTEGER'IMAGE( M ) & "," & INTEGER'IMAGE( LI ) & " )" );
    end CLE;
  begin
    SCENE( 9, "MENU_KEY : LE MENU ET LA LIGNE D'UN EQUIVALENT CLAVIER, SANS LA CASSE" );
    SET_MENU_BAR( GET_NEW_M_BAR( 0 ) );
    UN   := NEW_MENU( 101, "Un" );
    APPEND_MENU( UN, "Alpha/A;Beta;Gamma/G" );
    DEUX := NEW_MENU( 102, "Deux" );
    APPEND_MENU( DEUX, "Delta/D;#;Epsilon/E;Zeta/Z" );
    INSERT_MENU( UN, THE_END );
    INSERT_MENU( DEUX, THE_END );
    DRAW_MENU_BAR;
    BASE := INTEGER( MENU_KEY( 'A' ).MI );
    HILITE_MENU( 0 );
    VERIFIE( BASE > 0, "MENU_KEY( 'A' ) NE TROUVE PAS ALPHA" );
    CLE( 'A', 1, 1 ); CLE( 'g', 1, 3 ); CLE( 'D', 2, 1 ); CLE( 'e', 2, 3 ); CLE( 'z', 2, 4 ); CLE( 'Q', 0, 0 );
    SET_MENU_BAR( NO_MBAR );
  end EQUIVALENTS;

--______________________________________________________________________________________________________________________

  procedure BUREAU is
  begin
    MOI := CUR_TSK;											--| LE BANC EST LE BUREAU
    GLOBALES.FINDER_TSK      := MOI;
    GLOBALES.INTERACTIVE_TSK := MOI;
    GLOBALES.INTERACTABLES   := NO_TSK;
    SET_GADR( MOI, MES_GLOBALES'ADDRESS );
    MENUS.SET_MENU_BAR( MENUS.NO_MBAR );

    declare
      NB_DRIVERS		  : constant SHORT		  := RESOURCES.COUNT_RESOURCES( ( 'D', 'R', 'V', 'R' ) );
      DRVR		  : DEVICES.DRIVER;
      RES_H		  : MEMORY.HDL;
      ID			  : SHORT;
      RTYP		  : TYPES.RES_TYPE;
      NAME		  : STRING( 1 .. 32 );
    begin
      for I in 1 .. NB_DRIVERS loop
        RES_H := RESOURCES.GET_IND_RESOURCE( ( 'D', 'R', 'V', 'R' ), I );
        RESOURCES.GET_RES_INFO( RES_H, ID, RTYP, NAME );
        DEVICES.OPEN_DRIVER( DRVR, ID );
      end loop;
    end;
    SET_EVENT_MASK( EVERY_EVENT );
    DRAW.SET_PORT( WINDOWS.GET_W_MGR_PORT );

    declare											--| LE VOLUME INSERE : SON DISK_EVENT
      E			  : EVENT_RECORD;
    begin
      for I in 1 .. 200 loop
        GET_OS_EVENT( NONE + DISK_EVENT, E );
        exit when E.WHAT = DISK_EVENT;
        delay 0.05;
      end loop;
    end;

    declare
      P			  : TEXT_IO.FILE_TYPE;
      package ENTIERS	  is new TEXT_IO.INTEGER_IO( INTEGER );
    begin
      TEXT_IO.OPEN( P, TEXT_IO.IN_FILE, "ESSAI_EVENEMENTS.PARAM" );
      ENTIERS.GET( P, GRAINE ); ENTIERS.GET( P, NB_OPS );
      TEXT_IO.CLOSE( P );
    exception
      when others => null;
    end;
    GERME := LONG( GRAINE );

    begin LA_FILE;	       exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
    begin DEBORDEMENT;     exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
    begin LE_BOUTON;       exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
    begin RESERVES_A_PART; exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
    begin ACTIVATIONS;     exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
    begin LE_MASQUE;       exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
    begin HASARDS;	       exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
    begin LE_PILOTE;       exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); DIT( "ACTION 8" ); end;
    begin EQUIVALENTS;     exception when others => ECHEC( "EXCEPTION DANS LA SCENE" ); end;
    if ECHECS_SCENE > 0 then DIT( "  " & IMG( LONG( ECHECS_SCENE ) ) & " ECHEC(S)" ); end if;

    DIT( "BILAN" & NATURAL'IMAGE( ECHECS ) & " ECHEC(S)" );
    ASM_CODE.SLIT;
    ASM_CODE.HALTED := TRUE;

  exception
    when others =>
      DIT( "  ECHEC EXCEPTION NON RATTRAPEE (VOIR LE MESSAGE QUI SUIT)" );
      ASM_CODE.SLIT;
      ASM_CODE.HALTED := TRUE;
      raise;
  end BUREAU;


  procedure GO is											--| COMME FINDER_CODE.GO
    use SYSTEM;
    STK_SIZE		  : constant SBYTES		  := 128 * 1024;
    HEAP_SIZE		  : constant SBYTES		  := 1024 * 1024 - STK_SIZE;
    function TO_ADDRESS	  is new UNCHECKED_CONVERSION( ZONE, ADDRESS );
  begin
    MES_GLOBALES.MEM_SIZE := 1024 * 1024;
    MES_GLOBALES.STK_SIZE := STK_SIZE;
    NEW_ZONE( HEAP_SIZE, STK_SIZE );
    NOYAU.GO( "Finder", HEAP_SIZE, STK_SIZE, OFFSET_ADDRESS( TO_ADDRESS( GET_ZONE ), INT( MES_GLOBALES.MEM_SIZE ) ),
              BUREAU'ADDRESS );
  end GO;

end	BANC_EVENEMENTS;
