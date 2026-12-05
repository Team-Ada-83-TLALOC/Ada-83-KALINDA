--------------------------------------------------------------------------------
-- KALINDA Ada 83 Operating System
-- Copyright (C) 2000-2025 Vincent MORIN - Université de Bretagne Occidentale
--
-- This program is free software: you can redistribute it and/or modify
-- it under the terms of the GNU General Public License as published by
-- the Free Software Foundation, either version 3 of the License, or
-- (at your option) any later version.
--
-- This program is distributed in the hope that it will be useful,
-- but WITHOUT ANY WARRANTY; without even the implied warranty of
-- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
-- GNU General Public License for more details.
--
-- You should have received a copy of the GNU General Public License
-- along with this program. If not, see <https://www.gnu.org/licenses/>.
--------------------------------------------------------------------------------

------------------------------------------------------------------------------------------------------------------------
--		MEMORY.ADS		Vincent MORIN		30/11/2000
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	A	B	C

with SYSTEM, TYPES;
use  SYSTEM, TYPES;

						------
		package				MEMORY
is						------

  type ZONE			is private;							--| ESPACE CONTENANT LES BLOCS FIXES OU RELOGEABLES
  NO_ZONE				: constant ZONE;							--| INDICATEUR ZONE INEXISTANTE

  subtype PTR			is SYSTEM.ADDRESS;							--| POINTEUR A UN BLOC FIXE, RENOMMAGE DE L'ADRESSE
  type HDL			is access PTR;							--| HANDLE, POIGNEE, POINTEUR DE POINTEUR GENERIQUE
  type SBYTES			is new LONG;							--| TYPE TAILLE POUR DISTINGUER LES CAPACITES EN UNITES SYSTEMES DES TAILLES EN BITS
   
  type HDL_ATTR			is ( LOCKED, PURGEABLE, RESOURCE, INROM );				--| ATTRIBUTS D'UNE POIGNEE SUR UN OCTET
				for HDL_ATTR use ( 1, 2, 4, 8 );					--| MOTIFS AIDANT A LA DETECTION D ERREUR
  type HDL_ATTRS			is array( HDL_ATTR ) of BOOLEAN;
				  pragma PACK( HDL_ATTRS ); for HDL_ATTRS'SIZE use 8;


		-- INITIALIZATION AND ALLOCATION
  
  procedure NEW_ZONE		( HEAP_SIZE :SBYTES;						--| (0) CREATION D'UNE ZONE (DEVIENT COURANTE) AVEC ESPACE POUR LES BLOCS
       				  STACK_SIZE :SBYTES := 0; MASTERS :LONG := 0;				--|     ESPACE POUR UNE PILE, NOMBRE DE POINTEURS MAITRES POUR POIGNEES
       				  P_GROW_ZONE :ADDRESS := NULL_ADDRESS );				--|     PROCEDURE DE GAIN DE PLACE
  procedure MORE_MASTERS;										--| (1) AJOUTE UN BLOC (FIXE) DE POINTEURS MAITRES (POUR PLUS DE POIGNEES)
     
		-- HEAP ZONE ACCESS
  
  function  GET_ZONE							return ZONE;		--| (2) REND LA ZONE EN COURS D'UTILISATION
  procedure SET_ZONE		( Z :ZONE );							--| (3) CHOISIT LA ZONE COURANTE A UTILISER
  function  SYSTEM_ZONE							return ZONE;		--| (4) REND LA ZONE DU SYSTEME
  function  ORIG_ZONE							return ZONE;		--| (5) REND LA ZONE ORIGINE (CELLE AU DEMARRAGE DU SYSTEME DANS LAQUELLE SONT LES AUTRES)
   
		-- ALLOCATING AND RELEASING UNTYPED RELOCATABLE BLOCKS					--| CORRESPOND AUX OPERATIONS ORIGINALES DU MACINTOSH, PREFERER UTILISER LES RELOGEABLES TYPES (PLUS BAS)
  
  function  NEW_EMPTY_HANDLE							return HDL;		--| (6) POIGNEE NON TYPEE (EVITER L USAGE) VIDE DE DONNEES (INSIDE MACINTOSH VOL 4)
  function  NEW_HANDLE		( NB_BITS :LONG )				return HDL;		--| (7) POIGNEE NON TYPEE AVEC DONNEES DE TAILLE FIXE
  procedure DISPOS_HANDLE		( H :in out HDL);							--| (8) DETRUIRE LA POIGNEE NON TYPEE
  function  GET_HANDLE_SIZE		( H :HDL )				return SBYTES;		--| (9) TAILLE DU BLOC MOBILE
  procedure SET_HANDLE_SIZE		( H :HDL; NB_BITS :LONG );						--| (10) RETAILLE LE BLOC MOBILE
  function  HANDLE_ZONE		( H :HDL )				return ZONE;		--| (11) REND LA ZONE DU BLOC RELOGEABLE
  function  RECOVER_HANDLE		( P :PTR )				return HDL;		--| (12) POIGNEE NON TYPEE RECONSTITUEE A PARTIR D UN PTR
  procedure REALLOC_HANDLE		( H :HDL; NB_BITS :LONG );						--| (13) REALLOUE DE L ESPACE POUR UNE POIGNEE VIDEE
       
		-- ALLOCATING AND RELEASING UNTYPED NONRELOCATABLE BLOCKS
  
  function  NEW_PTR			( NB_BITS :LONG; Z :ZONE:= GET_ZONE )		return PTR;		--| (14) ALLOUER UN BLOC FIXE
  procedure DISPOS_PTR		( P :PTR );							--| (15) DETRUIRE LE BLOC FIXE
  function  GET_PTR_SIZE		( P :PTR )				return LONG;		--| (16) TAILLE DES DONNEES DU BLOC FIXE (EN BITS)
  procedure SET_PTR_SIZE		( P :PTR; NB_BITS :LONG );						--| (17) ALLONGER LE BLOC FIXE
  function  PTR_ZONE		( P :PTR )				return ZONE;		--| (18) REND LA ZONE DU BLOC FIXE

		-- FREEING SPACE IN THE HEAP
  
  function  FREE_MEM		( Z :ZONE:= GET_ZONE )			return SBYTES;		--| (19) ESPACE LIBRE (NON NECESSAIREMENT CONTIGU) EN OCTETS
  function  MAX_BLOCK		( Z :ZONE:= GET_ZONE )			return LONG;		--| (20) PLUS GRANDE TAILLE DE BLOC CONTIGU EN BITS (INSIDE MACINTOSH VOL 4)
  procedure MAX_MEM			( NB_BITS :out LONG; Z :ZONE:= GET_ZONE );				--| (21) COMPACTE ET PURGE REND L ESPACE CONTIGU MAXIMUM
  function  COMPACT_MEM		( NB_BITS :LONG; Z :ZONE:= GET_ZONE )		return LONG;		--| (22) COMPACTE JUSQU A TROUVER L ESPACE DEMANDE
  procedure RESRV_MEM		( NB_BITS :LONG; Z :ZONE:= GET_ZONE );					--| (23) RESERVE PAR TOUS MOYENS EN POSITION BASSE
  procedure PURGE_SPACE		( TOTAL, CONTIG :out LONG; Z :ZONE:= GET_ZONE );				--| (24) ESPACE POSSIBLE PAR PURGE (INSIDE MACINTOSH VOL 4)
  procedure PURGE_MEM		( NB_BITS :LONG; Z :ZONE:= GET_ZONE );					--| (25) PURGE JUSQU A TROUVER L ESPACE DEMANDE
  procedure EMPTY_HANDLE		( H :in out HDL );							--| (26) VIDER DES DONNEES (SANS DETRUIRE LA POIGNEE NON TYPEE)

		-- PROPERTIES OF RELOCATABLE BLOCKS
  
  procedure HLOCK			( H :HDL );							--| VERROUILLER LA POIGNEE
  procedure HUNLOCK			( H :HDL );							--| DEVERROUILLER LA POIGNEE
  procedure HPURGE			( H :HDL );							--| INDIQUER COMME PURGEABLE (VIDAGE DES DONNEES POSSIBLE)
  procedure HNO_PURGE		( H :HDL );							--| INDIQUER COMME NON PURGEABLE (VIDAGE DES DONNEES IMPOSSIBLE)
  procedure H_SET_R_BIT		( H :HDL );							--| INDIQUER COMME POIGNEE RESSOURCE (INSIDE MACINTOSH VOL 4)
  procedure H_CLR_R_BIT		( H :HDL );							--| INDIQUER COMME POIGNEE NON RESSOURCE (INSIDE MACINTOSH VOL 4)
  function  H_GET_STATE		( H :HDL )				return HDL_ATTRS;		--| ACCEDER AUX ATTRIBUTS (INSIDE MACINTOSH VOL 4)
  procedure H_SET_STATE		( H :HDL; FLAGS :HDL_ATTRS );						--| POSITIONNER LES ATTRIBUTS (INSIDE MACINTOSH VOL 4)
  function  IS_RESOURCE		( H :HDL )				return BOOLEAN;		--| TESTER SI POIGNEE RESSOURCE

		-- GROW ZONE OPERATIONS
  
  procedure SET_GROW_ZONE		( GROW_ZONE :ADDRESS; Z :ZONE:= GET_ZONE );				--| ROUTINE UTILISATEUR DE GAIN DE PLACE
  function  GZ_SAVE_HND							return HDL;		--| (29) BLOC RELOGEABLE A NE PAS BOUGER AVEC GROW_ZONE (LOT 6A : PAR LA TABLE)
   
		-- MISCELLANEOUS ROUTINES
  
  function  TOP_MEM								return PTR;		--| (27) FIN DE RAM
  procedure MOVE_HHI		( H :HDL );							--| (28) DEPLACE UN BLOC MOBILE
										pragma PAGE;

		-- ALLOCATING AND RELEASING TYPED RELOCATABLE BLOCKS					--| IL FAUT PREFERER LES BLOCS TYPES
    
  generic
    type CONTENU			is private;							--| TYPE PRIVE POUR LE CONTENU DE HANDLE
  --|-------------------------------------------------------------------------------------------------------------------

			package		HANDLES		is

  --|-------------------------------------------------------------------------------------------------------------------

    type OBJET;											--| BLOC
    type PTR			is access OBJET;							--| ACCES AU BLOC (SUSCEPTIBLE DE CHANGER DE VALEUR SI LE BLOC EST DEPLACE)
    type HDL			is access PTR;							--| ACCES INDIRECT AU BLOC VIA PTR (HDL A UNE VALEUR FIXE)
    type OBJET			is record
				  O    : CONTENU;							--| LE CONTENU
				  NEXT : HDL;							--| POUR UN CHAINAGE EVENTUEL (MIS INTENTIONNELLEMENT APRES LE O ! )
				end record;

    function  NEW_EMPTY_HANDLE					return HDL;			--| RESERVE UNE POIGNEE DESTINEE A CONTENIR LE TYPE SPECIFIQUE MAIS ENCORE VIDE
    function  NEW_HANDLE						return HDL;			--| RESERVE UNE POIGNEE AVEC L'ESPACE NECESSAIRE POUR LE TYPE SPECIFIQUE
    procedure DISPOS_HANDLE		( H :in out HDL );							--| DESALLOUE LE BLOC
    function  TO_HDL		( H :HDL )			return MEMORY.HDL;			--| CONVERTIT LA POIGNEE A BLOC SPECIFIQUE EN POIGNEE GENERALE "NON TYPEE" ECHANGEABLE
    function  TO_HDL		( H :MEMORY.HDL )			return HDL;			--| CONVERTIT LA POIGNEE GENERALE "NON TYPEE" ECHANGEABLE EN POIGNEE A BLOC SPECIFIQUE
          
  --|-------------------------------------------------------------------------------------------------------------------
  end HANDLES;


  generic
    type ENTETE			is limited private;							--| TYPE POUR UNE ENTETE D'OBJET (EVENTUELLEMENT VIDE)
    type ELEMENT			is limited private;							--| TYPE QUELCONQUE POUR LES ELEMENTS DE TABLEAU (EVENTUELLEMENT VIDE)
    type INDICE			is (<>);								--| TYPE DISCRET POUR L'INDICE (SI TABLEAU)
  --|-------------------------------------------------------------------------------------------------------------------
												--| BLOCS MOBILES TABLEAUX A ENTETE
			package		TABLES		is

  --|-------------------------------------------------------------------------------------------------------------------

    type OBJET ( PREMIER, DERNIER :INDICE );								--| BLOC AVEC BORNES D INDICE
    type PTR			is access OBJET;							--| ACCES AU BLOC (SUSCEPTIBLE DE CHANGER DE VALEUR SI LE BLOC EST DEPLACE)
    type HDL			is access PTR;							--| ACCES INDIRECT AU BLOC VIA PTR (HDL A UNE VALEUR FIXE)

    type TABLE_ELEMENTS		is array( INDICE range <> ) of ELEMENT;
    type OBJET ( PREMIER, DERNIER : INDICE ) is record
				  E     : ENTETE;							--| ENTETE EVENTUELLE
				  NEXT  : HDL;							--| POUR UN CHAINAGE EVENTUEL (LES CONTROLES OU LES FENETRES)
				  T     : TABLE_ELEMENTS( PREMIER..DERNIER );				--| LES BORNES DE LA TABLE EN TETE
				end record;
         
    function  NEW_EMPTY_HANDLE						return HDL;		--| RESERVE UNE POIGNEE VIDE DE DONNEES
    function  NEW_HANDLE		( NB_OF_ELEMENTS :NATURAL )			return HDL;		--| RESERVE UNE POIGNEE AVEC UN NOMBRE D ELEMENTS
    procedure DISPOS_HANDLE		( H :in out HDL );							--| DETRUIT UNE POIGNEE
    function  TO_HDL		( H :HDL )				return MEMORY.HDL;		--| CONVERSION EN POIGNEE NON TYPEE (USAGE POUR LES PROPRIETES)
    function  TO_HDL		( H :MEMORY.HDL )				return HDL;		--| CONVERTIT LA POIGNEE GENERALE "NON TYPEE" ECHANGEABLE EN POIGNEE A BLOC SPECIFIQUE
      
    -- RETAILLE DES ENTETES/TABLE
      
    function  GET_HANDLE_SIZE		( H :HDL )				return NATURAL;		--| DONNE LE NOMBRE D'ELEMENTS DE LA TABLE
    procedure SET_HANDLE_SIZE		( H :HDL; NB_OF_ELEMENTS :NATURAL );					--| RETAILLE LA TABLE AU NOMBRE D'ELEMENTS INDIQUE (LA VIDE PAR DEFAUT)
    procedure REALLOC_HANDLE		( H :HDL; NB_OF_ELEMENTS :NATURAL );					--| REALLOUE UNE POIGNEE VIDE DE DONNEES AU NOMBRE D'ELEMENTS INDIQUE
            
--|---------------------------------------------------------------------------------------------------------------------
  end TABLES;
										pragma PAGE;

		-- ALLOCATING AND RELEASING TYPED NON-RELOCATABLE BLOCKS
   
  generic
    type CONTENU			is private;							--| TYPE POUR LE CONTENU (TAILLE FIXE) DE BLOC FIXE
  --|-------------------------------------------------------------------------------------------------------------------

			package		PTRS		is

  --|-------------------------------------------------------------------------------------------------------------------
       
    type OBJET;
    type PTR			is access OBJET;
    type OBJET			is record
				  O     : CONTENU;							--| LE CONTENU
				  NEXT  : PTR;							--| POUR UN CHAINAGE EVENTUEL
				end record;
         
    function  NEW_PTR							return PTR;		--| ALLOCATION D UN BLOC FIXE
    procedure DISPOS_PTR		( P :in out PTR );							--| DESTRUCTION DE BLOC FIXE

  --|-------------------------------------------------------------------------------------------------------------------
  end PTRS;

   
   
  NO_ERR			  : constant EXCEPTION_CODE := 0;						--| LOT 6A : LES CODES SONT DES CONSTANTES (C'ETAIENT DES VARIABLES SANS VALEUR) ;
  MEMORY_FULL		  : constant EXCEPTION_CODE := -108;						--| memFullErr : PLUS DE PLACE (STORAGE_ERROR EST LEVE)
  HDL_IS_NIL		  : constant EXCEPTION_CODE := -109;						--| nilHandleErr : POIGNEE NULLE OU DEJA DETRUITE
  NO_FIX_BLK		  : constant EXCEPTION_CODE := -110;						--| memAdrErr : POINTEUR NUL, OU QUI NE DESIGNE PAS UN BLOC FIXE
  BLK_IS_FREE		  : constant EXCEPTION_CODE := -111;						--| memWZErr : OPERATION SUR UN BLOC LIBRE
  BAD_ZONE		  : constant EXCEPTION_CODE := -113;						--| memAZErr : ZONE ABIMEE (SON BLOC DE FIN NE LA DESIGNE PLUS)
  NOT_IN_ZONE		  : constant EXCEPTION_CODE := -114;						--| memPCErr : LE BLOC N'EST PAS CELUI DE SA POIGNEE
  NO_REL_BLK		  : constant EXCEPTION_CODE := -115;						--| memBCErr : POIGNEE QUI NE DESIGNE PAS UN BLOC RELOGEABLE
  BLK_IS_LOCKED		  : constant EXCEPTION_CODE := -117;						--| memLockedErr : BLOC VERROUILLE (OU DE LA ROM)
												--| LES AUTRES ERREURS LEVENT CONSTRAINT_ERROR. CES VALEURS SONT
  ERR			  : EXCEPTION_CODE	        := NO_ERR;						--| CELLES DE INSIDE MACINTOSH II-44. ERR GARDE LA DERNIERE ERREUR
												--| DU SYSTEME (DANS UNE APPLICATION, C'EST UNE COPIE QUI NE CHANGE PAS)

--|---------------------------------------------------------------------------------------------------------------------
										pragma PAGE;
private

  type IHDR			is new LONG;	for IHDR'SIZE use 32;				--| TYPE DERIVE POUR L'INDICAGE DES ENTETES DANS LE TABLEAU DE LA ZONE

  type ZONE_REC (LAST : IHDR);									--| STRUCTURE DE ZONE (VOIR PLUS BAS)
  type ZONE			is access ZONE_REC;							--| ZONE
  NO_ZONE				: constant ZONE	:= null;						--| CONSTANTE POUR L'ABSENCE DE ZONE
   
   
  type HDR_TYP			is ( FREE_BLK, FIX_BLK, REL_BLK, FREE_MAST, MAST );			--| NATURE DES ENTETES : BLOC LIBRE OU FIXE, BLOC RELOGEABLE OU POINTEUR MAITRE (LIBRE OU ALLOUE)
   
  type SHDRS			is new LONG;							--| TYPE DERIVE POUR LA TAILLE PHYSIQUE DES BLOCS EXPRIMEE EN NOMBRE D'ENTETES DE BLOC POINTE
  subtype POSITIVE_SHDRS		is SHDRS range 1..SHDRS'LAST;

  type BP_HDR;											--| ENTETE DE BLOC POINTE (VOIR PLUS BAS)
  type A_BP_HDR			is access BP_HDR;							--| POINTEUR A UNE ENTETE DE BLOC MOBILE
  type BP_HDR			is record								--| ENTETE DE BLOC POINTE
				  ADATA		: PTR;						--| CHAMP IMPERATIVEMENT EN TETE : UN ACCES VERS LES DONNEES DE BLOC (POUR UN BLOC POINTEUR MAITRE)
				  TYP		: HDR_TYP;					--| TYPE DU BLOC
				  ATTRS		: HDL_ATTRS;					--| INDICATEURS POUR UN MAITRE
				  ESPACE_VIDE	: UBYTE;						--| LES BLOCS ALLOUES PEUVENT AVOIR UN PETIT VIDE A CAUSE DE L'ALLOCATION PAR BLOC D'OCTETS
				  PHY_HSIZE	: POSITIVE_SHDRS;					--| TOUS LES BLOCS ONT UNE TAILLE PHYSIQUE NON NULLE EN NOMBRE D'ENTETES BP
				  Z		: ZONE;						--| LES BLOCS FIXES OU MAITRES ONT UNE REFERENCE A LA ZONE SUPPORT
				  H_NEXT_FREE	: A_BP_HDR;					--| UN BLOC MOBILE A UNE REFERENCE A SON POINTEUR MAITRE UN MAITRE LIBRE EST CHAINE
				end record;
   
  type ENTETEH			is new BP_HDR;							--| TYPE DERIVE POUR L'ENTETE DE BLOC MOBILE
   
  type ZONE_HDR			is record
				  ILIMIT		: IHDR;						--| INDICE DE LA DERNIERE ENTETE DU TAS UTILISABLE (APRES IL Y A UNE PILE SI CET INDICE DIFFERE DU ZONE_REC CZ'LAST)
				  ILAST		: IHDR;						--| INDICE DE LA PREMIERE ENTETE DE BLOC LIBRE APRES LAQUELLE IL N'Y A PLUS QUE DES BLOCS LIBRES (LA PILE PEUT DESCENDRE A L'ENTETE SUIVANTE)
				  IALLOC		: IHDR;						--| INDICE DE LA PREMIERE ENTETE POUR ESSAYER UNE ALLOCATION
				  IPURGE		: IHDR;						--| INDICE DE LA PREMIERE ENTETE POUR ESSAYER UNE PURGE
				  H_LIBRE		: A_BP_HDR;					--| PREMIERE HDL LIBRE
				  PURGE_PROC	: ADDRESS;					--| ROUTINE D'AVERTISSEMENT DE PURGE
				  ARGP		: ADDRESS;					--| ROUTINE POUR GAGNER DE LA PLACE
				  CHDLS		: LONG;						--| NOMBRE DE HDL ALLOUEES
				  CBFREE		: SBYTES;						--| NOMBRE D'UNITES DE STOCKAGE LIBRES
				  QUOTA		: LONG;						--| NOMBRE DE POINTEURS MAITRES ALLOUES A CHAQUE REQUETE HDL SUPPLEMENTAIRES (MOREMASTERS)
				end record;
   
  type CORPSZONE			is array ( IHDR range <> ) of BP_HDR;					--| LE CORPS DE LA ZONE EST CONSIDERE COMME UN TABLEAU D'ENTETES
   
  type ZONE_REC ( LAST : IHDR )	is record								--| LA STRUCTURE DE ZONE EST CONSTITUEE
				  EZ	: ZONE_HDR;						--| D'UNE ENTETE DE ZONE
				  CZ	: CORPSZONE ( 1..LAST );					--| D'UN CORPS DE ZONE
				end record;
   
  MIN_STK				: constant LONG	:= 1024;						--| TAILLE MINIMALE LAISSEE SOUS LE SOMMET DE PILE
  GZ_ROOT_HDL			: HDL;								--| HDL BLOC MOBILE A NE PAS BOUGER LORS D'UN GAIN DE PLACE PAR RGP
  GZ_ROOT_PTR			: PTR;								--| BLOC FIXE A NE PAS BOUGER LORS D'UN GAIN DE PLACE PAR RGP
   
  QUOTA_DEF			: constant LONG	:= 32;						--| NOMBRE DE POINTEURS MAITRES ALLOUES PAR DEFAUT
   
  CUR_ZONE, SYS_ZONE		: ZONE;								--| ACCES A DES ZONES PREDEFINIES
   
  TAILLE_PILE_APPLICATION,
  TAILLE_TAS_APPLICATION		: LONG;

	------
end	MEMORY;
	------

--	1	2	3	4	5	6	7	8	9	A	B	C
------------------------------------------------------------------------------------------------------------------------
