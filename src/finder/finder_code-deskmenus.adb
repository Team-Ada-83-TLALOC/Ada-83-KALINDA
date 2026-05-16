
separate ( FINDER_CODE )
--======================================================================================================================

		package body			DESKMENUS				is

--======================================================================================================================

  CHN_FICHIER		: constant STRING	:=							--| CHAINE  DE L ENTETE DE MENU FICHIER
    		"File";
  CHN_MENU_FICHIER		: constant STRING	:=							--| CHAINE DEFINITION DU MENU FICHIER
      		"New Folder"	& "/N(;"
      	&	"Open"		& "/O(;"
      	&	"Close"		& "/W(;"
      	&	"#;"
      	&	"Informations"	& "/I(;"
      	&	"Duplicate"	& "/D(;"
      	&	"#;"
      	&	"Search"		& "/F(;"
      	&	"#;"
      	&	"Print Format;"
      	&	"Print"		& "/P("
	;

  CHN_EDITION		: constant STRING	:=							--| CHAINE DE L ENTETE DE MENU EDITION
      		"Edition";
  CHN_MENU_EDITION		: constant STRING	:=							--| CHAINE DEFINITION DU MENU EDITION
      		"Cancel"		& "/Z(;"
      	&	"#;"
      	&	"Cut"		& "/X(;"
      	&	"Copy"		& "/C(;"
      	&	"Paste"		& "/V(;"
      	&	"Erase"		& "(;"
      	&	"Select All"	& "/A(;"
      	&	"#;"
      	&	"Clipboard"
	;

  CHN_RANGEMENT		: constant STRING	:=							--| CHAINE DE L ENTETE DE MENU RANGEMENT
      		"Cleanup";
  CHN_MENU_RANGEMENT	: constant STRING	:=							--| CHAINE DEFINITION DU MENU RANGEMENT
      		"Clean window"	& "(;"
      	&	"Empty trash..."	& "(;"
      	&	"#;"
      	&	"Eject"		& "/E(;"
      	&	"Initialize"	& "(;"
      	&	"#;"
      	&	"Restart"		& ";"
      	&	"Shutdown"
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
  DESK_MBAR := GET_MENU_BAR;										--| RECOPIE DE LA BARRE SYSTEME MINIMALE (APPLI ET SYSTEME "POMME")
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
