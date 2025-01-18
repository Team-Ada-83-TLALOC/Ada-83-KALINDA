
separate ( IDE_CODE )
--======================================================================================================================

		package body			IDE_MENUS

--======================================================================================================================
is

  CHN_FICHIER		: constant STRING	:= "File";
  CHN_MENU_FICHIER		: constant STRING	:=
				"New text"		& "/N;"
			&	"Open"			& "/O;"
			&	"Close"			& "/W(;"
			&	"#;"
			&	"Print Format;"
			&	"Print"			& "/P("
			&	"#;"
			&	"Quit"			& "/Q"
			;

  CHN_EDITION		: constant STRING	:= "Edit";
  CHN_MENU_EDITION		: constant STRING	:=
				"Cancel"			& "/Z;"
			&	"#;"
			&	"Cut"			& "/X(;"
			&	"Copy"			& "/C(;"
			&	"Paste"			& "/V(;"
			&	"Erase"			& "(;"
			&	"Select All"		& "/A(;"
			&	"#;"
			&	"Clipboard"
			;

  CHN_PROJET		: constant STRING	:= "Project";
  CHN_MENU_PROJET		: constant STRING	:=
				"New..."			& ";"
			&	"Open..."			& ";"
			&	"Add files..."		& "(;"
			&	"#;"
			&	"Close"			& "(;"
			;


				-----------------
	procedure			DISPOSE_ALL_MENUS
is				-----------------

begin
  DISPOSE_MENU( M_FICHIER );
  DISPOSE_MENU( M_EDITION );
  DISPOSE_MENU( M_PROJET );

end	DISPOSE_ALL_MENUS;
	-----------------


  use MENUS;

begin
  IDE_MENUBAR := GET_MENU_BAR;
  SET_MENU_BAR( IDE_MENUBAR );

  M_FICHIER := NEW_MENU( ELTS_MENU_IDE'POS( MENU_FICHIER ), CHN_FICHIER );
  APPEND_MENU(  M_FICHIER,  CHN_MENU_FICHIER );
  INSERT_MENU(  M_FICHIER,  BEFORE=> THE_END );

  M_EDITION := NEW_MENU( ELTS_MENU_IDE'POS( MENU_EDITION ), CHN_EDITION );
  APPEND_MENU(  M_EDITION,  CHN_MENU_EDITION );
  INSERT_MENU(  M_EDITION,  BEFORE=> THE_END );

  M_PROJET := NEW_MENU( ELTS_MENU_IDE'POS( MENU_PROJET ), CHN_PROJET );
  APPEND_MENU(  M_PROJET,  CHN_MENU_PROJET );
  INSERT_MENU(  M_PROJET,  BEFORE=> THE_END );

  DRAW_MENU_BAR;
--======================================================================================================================
end	IDE_MENUS;
