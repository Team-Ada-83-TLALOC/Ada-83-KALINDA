--	BONJOUR			APPLICATION DE DEMONSTRATION DU CHARGEMENT (DEMONSTRATEUR 4)
--
--	UN PROGRAMME PRINCIPAL ADA 83 ORDINAIRE, SANS PARAMETRE. IL NE VOIT QUE L'INTERFACE DE KALINDA (src/api) ;
--	SES APPELS PASSENT PAR LES TABLES DU SYSTEME DEJA CHARGE (src/api_bdy ET src/impl_appl/dispatch.ads).
--	UN CLIC DANS LA FENETRE : FIN NORMALE. SA CASE DE FERMETURE : EXIT_TO_SHELL. LA TOUCHE E : EXCEPTION NON TRAITEE.
--	DEPUIS LE LOT 4A, LE PROGRAMME A SA PROPRE ZONE ; LA BIBLIOTHEQUE EST DECHARGEE A SA FIN (LANCEMENT NUMERO 1 A
--	CHAQUE FOIS).

with UNCHECKED_CONVERSION;
with TYPES, MEMORY, KALINDA, COMPTEUR;
use  TYPES, KALINDA;

	procedure		BONJOUR			is

  use DRAW, WINDOWS, EVENTS, SEGMENT_LOADER;

  function TO_WINDOW		is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );

  CADRE				: constant RECT		:= ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 270 ) );
  W				: WINDOW;
  E				: EVENT_RECORD;
  FINI				: BOOLEAN		:= FALSE;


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
    LIGNE(  90, "Clic dans la fen" & E_CIRC & "tre : fin normale." );
    LIGNE( 108, "Case de fermeture : EXIT_TO_SHELL." );
    LIGNE( 126, "Touche E : exception non trait" & E_AIGU & "e." );
  end DESSINE;


  procedure EXCEPTION_VOLONTAIRE ( TOUCHE :LONG ) is
    type TABLE			is array ( 1 .. 3 ) of NATURAL;
    T				: TABLE			:= ( others=> 0 );
  begin
    T( INTEGER( TOUCHE mod 256 ) ) := 1;							--| UN INDICE HORS DES BORNES : CONSTRAINT_ERROR
  end EXCEPTION_VOLONTAIRE;


begin
  COMPTEUR.LANCEMENTS := COMPTEUR.LANCEMENTS + 1;
  W := NEW_WINDOW( CADRE, "Bonjour" );
  SET_PORT( PORT_OF( W ) );

  while not FINI loop
    GET_NEXT_EVENT( EVERY_EVENT, E );
    case E.WHAT is
    when UPDATE_EVENT =>
      if TO_WINDOW( E.MESSAGE ) = W then							--| LES MISES A JOUR DES FENETRES DU BUREAU
        BEGIN_UPDATE( W );									--| ATTENDRONT LE RETOUR AU BUREAU
        DESSINE;
        END_UPDATE( W );
      end if;
    when MOUSE_DOWN =>
      declare
        F			: WINDOW;
        LIEU			: WIN_ZONE;
      begin
        FIND_WINDOW( E.WHERE, F, LIEU );
        if F = W then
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
      if E.VALUE mod 256 = CHARACTER'POS( 'e' ) or E.VALUE mod 256 = CHARACTER'POS( 'E' ) then
        EXCEPTION_VOLONTAIRE( E.VALUE );
      end if;
    when others =>
      null;
    end case;
  end loop;

  DISPOSE_WINDOW( W );
end BONJOUR;
