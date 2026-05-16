--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789|
--        1         2         3         4         5         6         7         8         9         0	|
-- COPYRIGHT 2023	|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3  HTTP://WWW.GNU.ORG/LICENCES/	|

with SYSTEM;										--| POUR ADDRESS
--============================================================================================================

	package		DISPATCH		is						--| DEFINITIONS POUR LES TABLES DE DISPATCH DE ROUTINES SYSTEMES

--============================================================================================================

  INSTALLER_LES_IMPL	:constant BOOLEAN := TRUE;						--| ATTENTION CETTE BANNIERE INDIQUE QUE LE CODE SYSTEME EST INSTALLE DANS LES TABLES
	
  type TOC		is array ( NATURAL range <> ) of SYSTEM.ADDRESS;				--| TYPE TABLE D'ADRESSES DE ROUTINES SYSTEME (CHAQUE MODULE EN DECLARE UNE)
  type DICTOC		is array ( 0..21 ) of SYSTEM.ADDRESS;					--| TYPE DICTIONAIRE DE TABLES D ADRESSES (UNE POUR LE SYSTEME)

  ADRS_TOC		: DICTOC;								--| LA TABLE DES ADRESSES DES TABLES UTILISEE POUR LES APPELS SYSTEME

		-- NUMEROS DES UNITES POUR INDEXER LES TABLES DE SAUT

  NUMERO_UNITE_MEMORY	: constant := 0;
  NUMERO_UNITE_NOYAU	: constant := 1;
  NUMERO_UNITE_RESOURCES	: constant := 2;
  NUMERO_UNITE_DRAW		: constant := 3;
  NUMERO_UNITE_FONTS	: constant := 4;
  NUMERO_UNITE_EVENTS	: constant := 5;
  NUMERO_UNITE_WINDOWS	: constant := 6;
  NUMERO_UNITE_CONTROLS	: constant := 7;
  NUMERO_UNITE_MENUS	: constant := 8;
  NUMERO_UNITE_TEXT_EDIT	: constant := 9;
  NUMERO_UNITE_DIALOGS	: constant := 10;
  NUMERO_UNITE_DESK		: constant := 11;
  NUMERO_UNITE_SCRAP	: constant := 12;
  NUMERO_UNITE_TOOL_UTILS	: constant := 13;
  NUMERO_UNITE_PACKS	: constant := 14;
  NUMERO_UNITE_BIN_DEC	: constant := 15;
--NUMERO_UNITE_INTL		: CONSTANT := 16;
  NUMERO_UNITE_STANDARD_FILE	: constant := 17;
--NUMERO_UNITE_SEG_LOAD	: CONSTANT := 18;
  NUMERO_UNITE_FILES	: constant := 19;
  NUMERO_UNITE_DEVICES	: constant := 20;
  NUMERO_UNITE_DISK_INIT	: constant := 21;

--|-------------------------------------------------------------------------------------------------
end DISPATCH;
