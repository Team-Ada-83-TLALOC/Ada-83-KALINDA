--	BONJOUR_FENETRE		LA FENETRE DE BONJOUR ET CE QU'ELLE MONTRE (LOT 5G)

with UNCHECKED_CONVERSION;
with MEMORY, COMPTEUR;

	package body	BONJOUR_FENETRE		is

  use DRAW, WINDOWS, EVENTS;

  function TO_WINDOW		is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );
  function TO_CONTROL		is new UNCHECKED_CONVERSION( MEMORY.HDL, CONTROLS.CONTROL );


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
    if RETRACE then											--| LOT 5G
      LIGNE( 162, "Pendant la question : retrac" & E_AIGU & "e (touche F)." );
    else
      LIGNE( 162, "Pendant la question : en attente (touche F)." );
    end if;
    LIGNE( 180, "Commande-O : ouvrir, Commande-S : enregistrer." );
    if NB_DOCS = 0 then
      LIGNE( 204, "Aucun document." );
    else
      LIGNE( 204, "Document : " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
		  & " (" & IMAGE( NB_DOCS ) & " en tout)" );
      LIGNE( 222, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
    end if;
  end DESSINE;


  procedure METS_A_JOUR is										--| LOT 5E : EFFACER AVANT DE TRACER (LIMITE A LA
  begin												--| REGION A METTRE A JOUR) : LE TEXTE CHANGE
    BEGIN_UPDATE( W );
    ERASE_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
    DESSINE;
    END_UPDATE( W );
  end METS_A_JOUR;


  procedure FILTRE ( D :DIALOGS.DIALOG; EVT :EVENTS.EVENT_RECORD;						--| LOT 5G : COMME LE filterProc D'UNE APPLICATION DU
		     ITEM_HIT :out DIALOGS.ITEM_ID; GOT :out BOOLEAN ) is					--| MACINTOSH. MODAL_DIALOG DIFFERE LES MISES A JOUR
    use DIALOGS, CONTROLS;										--| DES AUTRES FENETRES DU PROGRAMME JUSQU'A LA FIN DU
    TYP				: ITEM_TYPE;							--| DIALOGUE ; LE FILTRE TRACE LA SIENNE TOUT DE SUITE
    ACTIF			: BOOLEAN;								--| ET REND FAUX (MODAL_DIALOG CONTINUE). UN FILTRE
    H				: MEMORY.HDL;							--| REMPLACE LE FILTRE STANDARD : LE RETOUR EST AUSSI
    BOITE			: RECT;									--| TRAITE ICI (OK, LE BOUTON CLIGNOTE)
  begin
    ITEM_HIT := NO_ITEM_ID;
    GOT      := FALSE;
    if EVT.WHAT = UPDATE_EVENT and then TO_WINDOW( EVT.MESSAGE ) = W and then RETRACE then
      METS_A_JOUR;
    elsif EVT.WHAT = KEY_DOWN and then CHAR'VAL( EVT.VALUE mod 256 ) = ASCII.CR then
      GET_D_ITEM( D, OK, TYP, ACTIF, H, BOITE );
      if TYP = DIALOGS.BUTTON then
	HILITE_CONTROL( TO_CONTROL( H ), BUTTON_OR_BOX );
	delay 0.13;
	HILITE_CONTROL( TO_CONTROL( H ), NOTHING );
      end if;
      ITEM_HIT := OK;
      GOT      := TRUE;
    end if;
  end FILTRE;

end	BONJOUR_FENETRE;
