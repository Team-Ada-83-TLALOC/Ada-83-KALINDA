
separate ( FINDER_CODE )
--======================================================================================================================

		package body			DESKMENUS				is

--======================================================================================================================

  CHN_FICHIER		: constant STRING	:=							--| CHAINE  DE L ENTETE DE MENU FICHIER
    		"Fichier";
  CHN_MENU_FICHIER		: constant STRING	:=							--| CHAINE DEFINITION DU MENU FICHIER
      		"Nouveau dossier"	& "/N(;"
      	&	"Ouvrir"		& "/O(;"
      	&	"Fermer"		& "/W(;"
      	&	"#;"
      	&	"Lire les informations"	& "/I(;"
      	&	"Dupliquer"	& "/D(;"
	&	"Remettre en place"	& "/Y(;"
      	&	"#;"
      	&	"Rechercher"	& "/F(;"
      	&	"#;"
      	&	"Format d'impression;"
      	&	"Imprimer"	& "/P("
	;

  CHN_EDITION		: constant STRING	:=							--| CHAINE DE L ENTETE DE MENU EDITION
      		"Edition";									--| PAS DE E MAJUSCULE ACCENTUE DANS CHICAGO
  CHN_MENU_EDITION		: constant STRING	:=							--| CHAINE DEFINITION DU MENU EDITION
      		"Annuler"		& "/Z(;"
      	&	"#;"
      	&	"Couper"		& "/X(;"
      	&	"Copier"		& "/C(;"
      	&	"Coller"		& "/V(;"
      	&	"Effacer"		& "(;"
      	&	"Tout s" & E_AIGU & "lectionner"	& "/A(;"
      	&	"#;"
      	&	"Presse-papiers"
	;

  CHN_RANGEMENT		: constant STRING	:=							--| CHAINE DE L ENTETE DE MENU RANGEMENT
      		"Rangement";
  CHN_MENU_RANGEMENT	: constant STRING	:=							--| CHAINE DEFINITION DU MENU RANGEMENT
      		"Ranger la fen" & E_CIRC & "tre"	& "(;"
      	&	"Vider la Corbeille..."	& "(;"
      	&	"#;"
      	&	"Ejecter"		& "/E(;"
      	&	"Initialiser..."	& "(;"
      	&	"#;"
      	&	"Red" & E_AIGU & "marrer;"
      	&	"Eteindre"
	;


--______________________________________________________________________________________________________________________

	procedure				DISPOSE_ALL_MENUS				is

begin
  DISPOSE_MENU( M_FICHIER );
  DISPOSE_MENU( M_EDITION );
  DISPOSE_MENU( M_RANGEMENT );

end	DISPOSE_ALL_MENUS;


  use MENUS;


  
begin
  DESK_MBAR := GET_MENU_BAR;										--| RECOPIE DE LA BARRE SYSTEME MINIMALE (PROGRAMME ET SYSTEME "PLUME")
  SET_MENU_BAR( DESK_MBAR );										--| SE METTRE SUR CETTE COPIE

  M_FICHIER := NEW_MENU( ELT_MENU_BUREAU'POS( MENU_FICHIER ), CHN_FICHIER );					--| CREER LE MENU FICHIER
  APPEND_MENU( M_FICHIER, CHN_MENU_FICHIER );								--| AJOUTER LES ITEMS
  INSERT_MENU( M_FICHIER, BEFORE=> THE_END );								--| INSERER DANS LA BARRE

  M_EDITION := NEW_MENU( ELT_MENU_BUREAU'POS( MENU_EDITION ), CHN_EDITION );					--| CREER LE MENU EDITION
  APPEND_MENU( M_EDITION, CHN_MENU_EDITION );								--| AJOUTER LES ITEMS
  INSERT_MENU( M_EDITION, BEFORE=> THE_END );								--| INSERER DANS LA BARRE

  M_RANGEMENT := NEW_MENU( ELT_MENU_BUREAU'POS( MENU_RANGEMENT ), CHN_RANGEMENT );				--| CREER LE MENU RANGEMENT
  APPEND_MENU( M_RANGEMENT, CHN_MENU_RANGEMENT );								--| AJOUTER LES ITEMS
  INSERT_MENU( M_RANGEMENT, BEFORE=> THE_END );								--| INSERER DANS LA BARRE

  DRAW_MENU_BAR;
--======================================================================================================================
end	DESKMENUS;
