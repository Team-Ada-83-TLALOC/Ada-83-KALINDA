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

with UNCHECKED_CONVERSION;
with TYPES, MEMORY, KALINDA, COMPTEUR;
use  TYPES, KALINDA;

	procedure		BONJOUR			is

  use DRAW, WINDOWS, EVENTS, SEGMENT_LOADER;

  function TO_WINDOW		is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );

  CADRE				: constant RECT		:= ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 320 ) );
  W				: WINDOW;
  E				: EVENT_RECORD;
  FINI				: BOOLEAN		:= FALSE;
  NB_DOCS			: NATURAL		:= 0;
  MESSAGE_RECU		: APP_MESSAGE		:= APP_OPEN;
  DOC_NOM			: FILNAM;
  DOC_TEXTE			: STRING( 1 .. 50 )	:= ( others => ' ' );
  DOC_LONGUEUR			: NATURAL		:= 0;

  procedure LIS			is new FILES.INPUT( CHARACTER );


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
    if NB_DOCS = 0 then
      LIGNE( 156, "Aucun document." );
    else
      LIGNE( 156, "Document : " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
                  & " (" & IMAGE( NB_DOCS ) & " en tout)" );
      LIGNE( 174, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
    end if;
  end DESSINE;


  procedure LIS_DOCUMENTS is							--| LES DOCUMENTS TRANSMIS PAR LE BUREAU : LE
    MESSAGE			: APP_MESSAGE	renames MESSAGE_RECU;			--| PREMIER EST LU (UNE LIGNE), TOUS SONT
    DOC				: APP_FILE;					--| MARQUES TRAITES
    F				: FILES.FILE_TYPE;
    C				: CHARACTER;
  begin
    COUNT_APP_FILES( MESSAGE, NB_DOCS );
    for I in 1 .. NB_DOCS loop
      GET_APP_FILES( I, DOC );
      if I = 1 then
        DOC_NOM := DOC.F_NAME;
        FILES.OPEN( F, FILES.IN_FILE, ":" & DOC.F_NAME.S( 1 .. NATURAL( DOC.F_NAME.LEN ) ), "", DOC.F_FOLDER );
        while DOC_LONGUEUR < DOC_TEXTE'LAST and DOC_LONGUEUR < FILES.SIZE( F ) loop
          LIS( F, C );
          exit when C = ASCII.LF;
          DOC_LONGUEUR := DOC_LONGUEUR + 1;
          DOC_TEXTE( DOC_LONGUEUR ) := C;
        end loop;
        FILES.CLOSE( F );
      end if;
      CLR_APP_FILES( I );
    end loop;
  end LIS_DOCUMENTS;


  procedure EXCEPTION_VOLONTAIRE ( TOUCHE :LONG ) is
    type TABLE			is array ( 1 .. 3 ) of NATURAL;
    T				: TABLE			:= ( others=> 0 );
  begin
    T( INTEGER( TOUCHE mod 256 ) ) := 1;							--| UN INDICE HORS DES BORNES : CONSTRAINT_ERROR
  end EXCEPTION_VOLONTAIRE;


begin
  COMPTEUR.LANCEMENTS := COMPTEUR.LANCEMENTS + 1;
  LIS_DOCUMENTS;
  if MESSAGE_RECU = APP_PRINT and NB_DOCS > 0 then					--| IMPRIMER : MONTRER, ATTENDRE, FINIR
    W := NEW_WINDOW( ( TOP_LEFT=> ( H=> 150, V=> 110 ), BOT_RIGHT=> ( H=> 510, V=> 190 ) ), "Impression" );
    SET_PORT( PORT_OF( W ) );
    LIGNE( 24, "Bonjour imprime " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
               & " (" & IMAGE( NB_DOCS ) & " document(s)) :" );
    LIGNE( 48, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
    delay 2.0;
    DISPOSE_WINDOW( W );
    return;
  end if;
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
