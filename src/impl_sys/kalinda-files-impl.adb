with Text_IO;
with UNCHECKED_CONVERSION, IO_EXCEPTIONS;
with GLOBALES;

separate( KALINDA.FILES )
--======================================================================================================================

		package body			IMPL				is

--======================================================================================================================

  use SYSTEM, TYPES, MEMORY, DRAW, WINDOWS, TOOL_UTILS, DEVICES;


--|		OPERATIONS SUR LES PARTITIONS

--  FUNCTION  ACCES_PARTITION		( ON_PERIPH :PERIPHERAL )		RETURN PARTITION;			--| (0)

					--  OPERATIONS SUR LES VOLUMES

  procedure FORMAT			( PER :PERIPHERAL; VOL_NAME :STRING );					--| (1)
  function  MOUNT			( PER :PERIPHERAL )					return VOLUME;	--| (2)
  procedure FLUSH_VOL		( VOL :VOLUME );							--| (3)
  procedure UNMOUNT			( VOL :in out VOLUME );						--| (4)
  procedure OFFLINE			( VOL :VOLUME );							--| (5)
  procedure EJECT			( VOL :VOLUME );							--| (6)
  procedure SET_EXTERNAL_DATA		( DATA :ADDRESS; FOR_VOLUME :VOLUME );					--| (7)
  function  GET_EXTERNAL_DATA		( OF_VOLUME :VOLUME )				return ADDRESS;	--| (8)

					--  ACCES AUX VOLUMES

  function  FIRST_VOLUME								return VOLUME;	--| (9)
  function  NEXT_VOL		( TO_VOLUME :VOLUME )				return VOLUME;	--| (10)
  function  VOLNAMED		( NOM :STRING )					return VOLUME;	--| (11)
  function  PARVOL			( OFFOLDER :FOLDER)					return VOLUME;	--| (12)

					--  INFORMATIONS SUR LES VOLUMES
  procedure NAME_OF_VOL		( VOL :VOLUME; NAME :in out FILNAM );					--| (13)
  function  VOL_PERIPHERAL		( OF_VOLUME : VOLUME )				return PERIPHERAL;	--| (14)
  function  ROOT_FOLDER		( OF_VOLUME : VOLUME )				return FOLDER;	--| (15)

  procedure CREATE			( PATH_NAME :STRING; FROM_FOLDER :FOLDER := NO_FOLDER );			--| (16)
  procedure OPEN			( FILE :in out FILE_TYPE; MODE :FILE_MODE; NAME :STRING;			--| (17)
 	  			  FORM :STRING:= ""; FROM_FOLDER :FOLDER := NO_FOLDER);
  procedure CLOSE			( FILE :in out FILE_TYPE );						--| (18)
  procedure CAT_DELETE		( PATH_NAME :STRING; FROM_FOLDER :in out FOLDER );			--| (19)
  procedure DELETE			( FILE :in out FILE_TYPE );						--| (20)
  function  INDEX			( FILE :FILE_TYPE )					return NATURAL;	--| (21)
  procedure SET_INDEX		( FILE :FILE_TYPE; TO :NATURAL );					--| (22)
  function  SIZE			( FILE :FILE_TYPE )					return NATURAL;	--| (23)
  procedure SET_SIZE		( FILE :FILE_TYPE; LEOF :NATURAL );					--| (24)
  function  MODE			( FILE :in FILE_TYPE )				return FILE_MODE;	--| (25)
  function  NAME			( FILE :in FILE_TYPE )				return STRING_HDL;	--| (26)
  function  FORM			( FILE :in FILE_TYPE )				return STRING_HDL;	--| (27)
  function  IS_OPEN			( FILE :in FILE_TYPE )				return BOOLEAN;	--| (28)
  procedure ALLOCATE		( FILE :FILE_TYPE; SIZE :in out POSITIVE;				--| (29)
 	  			  CONTIGUS :BOOLEAN:= FALSE );
  procedure FLUSH_FILE		( FILE :FILE_TYPE );						--| (30)
  function  VOLOF			( FILE :FILE_TYPE )					return VOLUME;	--| (31)
  procedure FILE_INPUT		( FILE :FILE_TYPE; SIZE :POSITIVE; A :ADDRESS );				--| (32)
  procedure FILE_OUTPUT 		( FILE :FILE_TYPE; SIZE :POSITIVE; A :ADDRESS );				--| (33)


					--  MOUVEMENTS DE DOSSIERS ET FICHIERS

  function  ACCESS_FOLDER		( PATH_NAME :STRING; FROM_FOLDER :FOLDER )		return FOLDER;	--| (34)
  procedure RENAME			( OLD_NAME, NEW_NAME :STRING; FROMFOLDER :FOLDER );			--| (35)
  procedure CAT_MOVE		( NOM :STRING; FROMFOLDER :FOLDER; TOFOLDER :FOLDER );			--| (36)

  function  GET_VOL_INFO		( OFVOLUME :VOLUME )				return VOL_INFO;	--| (37)
  procedure SET_VOL_INFO		( VI :VOL_INFO; FORVOLUME :VOLUME );					--| (38)
  procedure PRINTTREES		( V :VOLUME );							--| (39)
  procedure GET_F_INFO		( PATH_NAME :STRING; FROM_FOLDER :FOLDER; FI :in out FINFO );		--| (40)
  procedure SET_F_INFO		( PATH_NAME :STRING; FROM_FOLDER :FOLDER; FI :FINFO );			--| (41)
  function  GET_CAT_INFO		( PATH_NAME :STRING; FROM_FOLDER :FOLDER;				--| (42)
				  INDEX :NATURAL:= 0 ) 				return CATINFO;
  procedure SET_CAT_INFO		( PATH_NAME :STRING; FROM_FOLDER :FOLDER;				--| (43)
				  THE_CATINFO :CATINFO );
  function  SAME_FILE		( F1, F2 :FILE_TYPE )				return BOOLEAN;	--| (44) LOT 6J
  procedure CLOSE_FILES_OF		( OWNER :NOYAU.TSK );						--| (45) LOT 6K


  FILES_TOC		:constant DISPATCH.TOC ( 0..45 ) := (						--| TABLE DE SAUT
					-- 0  A  7
			FORMAT'ADDRESS,			FORMAT'ADDRESS,
--			NULL_ADDRESS,			FORMAT'ADDRESS,
			MOUNT'ADDRESS,			FLUSH_VOL'ADDRESS,
			UNMOUNT'ADDRESS,			OFFLINE'ADDRESS,
			EJECT'ADDRESS,			SET_EXTERNAL_DATA'ADDRESS,
					-- 8  A  15
			GET_EXTERNAL_DATA'ADDRESS,		FIRST_VOLUME'ADDRESS,
			NEXT_VOL'ADDRESS,			VOLNAMED'ADDRESS,
			PARVOL'ADDRESS,			NAME_OF_VOL'ADDRESS,
			VOL_PERIPHERAL'ADDRESS,		ROOT_FOLDER'ADDRESS,
					-- 16  A  23
			CREATE'ADDRESS,			FILES.IMPL.OPEN'ADDRESS,
			CLOSE'ADDRESS,			CAT_DELETE'ADDRESS,
			DELETE'ADDRESS,			INDEX'ADDRESS,
			SET_INDEX'ADDRESS,			SIZE'ADDRESS,
					-- 24  A  31
			SET_SIZE'ADDRESS,			MODE'ADDRESS,
			NAME'ADDRESS,			FORM'ADDRESS,
			IS_OPEN'ADDRESS,			ALLOCATE'ADDRESS,
			FLUSH_FILE'ADDRESS,			VOLOF'ADDRESS,
					-- 32  A  39
			FILE_INPUT'ADDRESS,			FILE_OUTPUT'ADDRESS,
			ACCESS_FOLDER'ADDRESS,		RENAME'ADDRESS,
			CAT_MOVE'ADDRESS,			GET_VOL_INFO'ADDRESS,
			SET_VOL_INFO'ADDRESS,		PRINTTREES'ADDRESS,
					-- 40  A  43
			GET_F_INFO'ADDRESS,			SET_F_INFO'ADDRESS,
                              GET_CAT_INFO'ADDRESS,		SET_CAT_INFO'ADDRESS,
                                                  -- 44 (LOT 6J)
                              SAME_FILE'ADDRESS,			CLOSE_FILES_OF'ADDRESS			--| 45 (LOT 6K)
			);


--  use  NOYAU;

  type FALB_OFS		is new SHORT range 0 .. 2**15 - 1; 		for FALB_OFS'SIZE use 2*STORAGE_UNIT;
  subtype FALB_SIZ		is FALB_OFS  range 0 .. FALB_OFS'LAST;						--| SOUS TYPE POUR LES TAILLES EXPRIMEES EN NOMBRE DE BLOCS D'ALLOCATION FICHIER
  subtype FALB		is FALB_OFS  range 1 .. FALB_OFS'LAST;						--| SOUS TYPE NUMERO DE BLOC D'ALLOCATION FICHIER


			------------------------------------------------
			--  DONNEES DE CONTENU DU FICHIER EXTENSIONS  --

  type XTKEY		is record									--| CLE DE RECHERCHE POUR LES EXTENSIONS DE FICHIER	
			  DATAFORK	: BOOLEAN;						--| TYPE DE PARTIE DE FICHIER (DATA, RESSOURCE)	
			  IFIL		: FIL_ID;							--| IDENTIFICATEUR DU FICHIER SUR LE SUPPORT (SI N EST UN ENTIER, -N EST LA PARTIE RESSOURCES, +N LA PARTIE DONNEES)	
			  XT0_STARTALBF	: FALB;							--| NUMERO DU BLOC D'ALLOCATION FICHIER CORRESPONDANT AU BLOC D'ALLOCATION LOGIQUE DEBUT DE L'EXTENSION XT0 DU TRIPLET SUIVANT LA CLE	
			end record;
					for XTKEY'SIZE    use 8*SYSTEM.STORAGE_UNIT;			--| 8 OCTETS DE CLE

  type IXT		is range 1 .. 3;								--| INDICE DANS LE TRIPLET
  type XTREC		is record									--| TYPE POUR L'ELEMENT DE BASE DU PSEUDO FICHIER DES EXTENSIONS DE FICHIER
			  STARTALB	: ALB;							--| BLOC D'ALLOCATION DEVICE DE DEBUT D'UNE EXTENSION (SECTION) D'UN FICHIER	
			  SIZE		: FALB_SIZ;						--| NOMBRE DE BLOCS LOGIQUES DANS L'EXTENSION DU FICHIER
			end record;
					for XTREC'SIZE    use 4 * SYSTEM.STORAGE_UNIT;
  type XTTRIPLE		is array ( IXT'FIRST .. IXT'LAST ) of XTREC;
					for XTTRIPLE'SIZE use 12 * SYSTEM.STORAGE_UNIT;			--| ENREGISTREMENT FEUILLE DE L'ARBRE DES EXTENSIONS (3 EXTENSIONS SUCCESSIVES)	


			-----------------------------------------------
			--  DONNEES DE CONTENU DU FICHIER CATALOGUE  --

  type KT_REC_TYPE		is ( UP_LNK, DESK_REC, FILE_REC ); for KT_REC_TYPE use (0,1,2);			--| LA VALEUR NUMERIQUE JOUE SUR L'ORDRE DE CLASSEMENT
  type KTKEY ( KEY_TYPE :KT_REC_TYPE := DESK_REC ) is record						--| ENTREE D'INDEX	
			  IOWNER		: FOL_ID;							--| NUMERO DU DOSSIER DUQUEL RELEVE L'ELEMENT INDEXE PAR LA CLE
			  case KEY_TYPE is
			  when UP_LNK	=> null;							--| RIEN, L'ID DE DOSSIER CONTENANT SUFFIT POUR TROUVER UN LIEN REMONTANT
			  when DESK_REC	=> NAM	: FILNAM;						--| NOM DE L'ELEMENT CATALOGUE (FICHIER OU DOSSIER)
			  when FILE_REC	=> IFIL	: FIL_ID;						--| SERT LORSQUE L'ON OUVRE UN FICHIER, L'ID DU FICHIER EST UN ELEMENT DE LA CLE
			  end case;
			end record;
					for KTKEY'SIZE use 37*STORAGE_UNIT;
					for KTKEY use	record at mod 1;
					  IOWNER		at  0 range 0 .. 15;
					  IFIL		at  2 range 0 .. 15;
					  KEY_TYPE	at  4 range 0 .. 7;
					  NAM		at  5 range 0 .. 32*8-1;
					end record;

  type KTLEAF ( LTYPE :KT_REC_TYPE := FILE_REC ) is record
				  case LTYPE is
				  when UP_LNK =>
				    IUP_OWNER		: FOL_ID;					--| IDENTIFICATEUR DU DOSSIER CONTENANT LE DOSSIER ASSOCIE AU LIEN (PERMET LA REMONTEE)	
				    NAM			: FILNAM;					--| NOM DU DOSSIER AUQUEL EST ASSOCIE LE LIEN REMONTANT	
				  when DESK_REC =>
				    DINFO			: FINFO;
				  when FILE_REC =>
				    DAT_LEOF, DAT_PEOF	,					--| FINS DE FICHIER LOGIQUE ET PHYSIQUE	
				    RES_LEOF, RES_PEOF	: LONG;					--| FINS DE FICHIER LOGIQUE ET PHYSIQUE DE LA PARTIE RESSOURCE	
				    ALLOC			: ALB_SIZ;				--| NOMBRE DE BLOCS D'ALLOCATION A RESERVER A CHAQUE ALLOCATION	
				    DAT_XTT, RES_XTT	: XTTRIPLE;				--| LES TRIPLETS D'EXTENSIONS POUR LA PARTIE DATA ET LA PARTIE RESSOURCE
				  end case;
				end record;	pragma PACK( KTLEAF );

				for KTLEAF	use record at mod 4;
						LTYPE	at 60 range 0..7;

						IUP_OWNER	at 0 range 0..31;	
						NAM	at 4 range 0..32*STORAGE_UNIT-1;	

						DINFO	at 0 range 0..60*STORAGE_UNIT-1;

						DAT_LEOF	at  0 range 0.. 31;
						DAT_PEOF	at  4 range 0.. 31;
						RES_LEOF	at  8 range 0.. 31;
						RES_PEOF	at 12 range 0.. 31;	
						ALLOC	at 16 range 0.. 31;	
						DAT_XTT	at 20 range 0.. 12 * SYSTEM.STORAGE_UNIT -1;
						RES_XTT	at 32 range 0.. 12 * SYSTEM.STORAGE_UNIT -1;
		
						end record;


					for KTLEAF'SIZE use 61*STORAGE_UNIT;

  type SHARED_STATUS_TYPE	is ( YES, NO, NONE );


			------------------------------------------------------------------
			--  INFORMATIONS SUR SUPPORT SECONDAIRE CONCERNANT LES VOLUMES  --			--| UTILE AU FORMATTAGE D'UN SUPPORT, PLACE AU BLOC LOGIQUE 2 (LE BLOC LOGIQUE 1 EST CELUI DE BOOT)	

  type NODEPTR		is new LONG range 0 .. 2**31 - 1;						--| POINTEUR DE NOEUD D'ARBRE
  subtype NODENUM		is NODEPTR range 1 .. NODEPTR'LAST;						--| NUMERO DE NOEUD D'ARBRE

  type TREE		is record
			  ALLOC		: ALB_SIZ;						--| NOMBRE DE BLOCS D'ALLOCATION POUR LE FICHIER ARBRE	
			  XTT		: XTTRIPLE;						--| LES TROIS PREMIERES EXTENSIONS DU FICHIER ARBRE	
			  BTROOT		: NODENUM;						--| LE BLOC FICHIER RACINE D'ARBRE
			  NBUSEDBLOCS	: FLOB_SIZ;						--| NB DE BLOCS UTILISES
			  NBBLOCS		: FLOB_SIZ;						--| NB DE BLOCS AU TOTAL
			  FIL		: FILE_TYPE;
			end record;

  type DSK_VOL_INFO		is record									--| INFORMATIONS DU VOLUME SUR LE DISQUE	
			  RECTYPE		: SHORT;							--| $4244 POUR L'ENREGISTREMENT DE VOLUME	
			  INFO		: VOL_INFO;						--| INFORMATIONS ACCESSIBLES PAR LIRE/ECRIREVOL_INFOUME
			  FIRSTALLOCLOB	: LOB;							--| PREMIER BLOC DISQUE DANS LA ZONE DES BLOCS ALLOUABLES	
			  CATTREE		: TREE;							--| INFOS FICHIER CAT	
			  XTTREE		: TREE;							--| INFOS FICHIER EXT	
			  NOM		: FILNAM;							--| CHAINE DU NOM (AVEC TAILLE EN TETE)	
			end record;


  --|-------------------------------------------------------------------------------------------------------------------

		package			CACHES				is

  --|-------------------------------------------------------------------------------------------------------------------

    type BLOC_CACHE	is private;
    type CACHE_PAGE	is private;


    function  NEWCACHE		( VOL :VOLUME )					return BLOC_CACHE;

    generic
      type BLOC is limited private;
    function  INPUT			( FIL :FILE_TYPE; POS :FLOB )				return BLOC;

    generic
      type BLOC is limited private;
    procedure OUTPUT		( FIL :FILE_TYPE; POS :FLOB; B :BLOC );

    procedure FLUSH			( CACHE :BLOC_CACHE );						--| ECRITURE DE TOUTES LES PAGES MODIFIEES (LOT 6H : LES PAGES
												--| SONT REPEREES PAR LEUR BLOC DU DISQUE, PLUS PAR UN FICHIER)
    procedure DESTROY		( CACHE :in out BLOC_CACHE );

  --|-------------------------------------------------------------------------------------------------------------------

  private
  --|-------------------------------------------------------------------------------------------------------------------

    type PAGE_INDEX		is range 0 .. 127;
    type CACHE_PAGE		is new PAGE_INDEX range 1 .. 126;
    type PAGE		is record
			  IPREC		: PAGE_INDEX;
			  INEXT		: PAGE_INDEX;
			  INVALID		: BOOLEAN;
			  MODIFIED	: BOOLEAN;
                                BLOC_DISQUE	: LOB;							--| LOT 6H : LE BLOC LOGIQUE DU DISQUE QUE PORTE LA PAGE
			  BLK		: TYPES.DISK_BLOC;			--| LE BLOC CACHE
			end record;

    type TABLE_CACHE	is array( CACHE_PAGE'FIRST .. CACHE_PAGE'LAST ) of PAGE;

    type CACHE_DESC		is record
			  VOL		: VOLUME;				--| VOLUME DES BLOCS CACHES
			  RECENT,
			  OLD		: CACHE_PAGE;
			  PAG		: TABLE_CACHE;			--| PAGES DE CACHE
			end record;

    package CD_PTRS		is new MEMORY.PTRS( CACHE_DESC );
    type BLOC_CACHE		is new CD_PTRS.PTR;

  --|-------------------------------------------------------------------------------------------------------------------
  end	CACHES;


  type BLOKMAP		is array (ALB range <>) of BOOLEAN;	pragma PACK( BLOKMAP );
  type ABLOKMAP		is access BLOKMAP;

  type VOL_HDR		is record
			  FLAGS		: VOL_FLAGS;
			  PERIPH		: DEVICES.PERIPHERAL;					--| PERIPHERIQUE LECTEUR
			  DESKTOP		: OFILE_NUMBER;						--| REFNUM DU FICHIER DESKTOP POUR LE VOLUME
			  OPENFILES	: OFILE_NUMBER;						--| LISTE DES FICHIERS OUVERTS SUR CE VOLUME
			  FREE_FCB_IDX	: OFILE_NUMBER;
			  AMAP		: ADDRESS;
			  CACHE		: CACHES.BLOC_CACHE;
			  EXTERNAL_DATA	: LONG;
			end record;
	for VOL_HDR use record at mod 8;
			AMAP		at  0 range 0 .. 63;
			CACHE		at  8 range 0 .. 63;
			FLAGS		at 16 range 0 .. 7;
			PERIPH		at 17 range 0 .. 7;
			DESKTOP		at 18 range 0 .. 7;
			OPENFILES		at 19 range 0 .. 7;
			FREE_FCB_IDX	at 20 range 0 .. 7;
			EXTERNAL_DATA	at 21 range 0 .. 31;
			end record;


  type PROPRIETESACCES	is ( OPENED, RWDU, READONLY, RESOURCEFORK, RR, FILECHANGED ); 			--| READ/WRITE/DATA/UNCHANGED, READ/RESOURCE FORK, RESOURCE FORK, FILE HAS BEEN MODIFIED

  type FCBFLAGS		is array( PROPRIETESACCES ) of BOOLEAN;
  type FCB		is record
			  VOL		: VOLUME;
			  NEXT		: OFILE_NUMBER;
			  DATAFORK	: BOOLEAN;						--| DONNEES OU RESSOURCES
			  IOWNER		: FOL_ID;
			  IFIL		: FIL_ID;							--| IDENTIFICATEUR DU FICHIER SUR LE SUPPORT
			  NAM		: FILNAM;							--| NOM SANS CHEMIN (POSITIONNE PAR TRANSLATE), RESSOURCE SI "~MACHIN"
			  FLAGS		: FCBFLAGS  := (others => FALSE);
			  LEOF,
			  PEOF,
			  MARK		: LONG;							--| FINS LOGIQUE ET PHYSIQUE, MARQUE UTILISATEUR	
			  ALLOC		: ALB_SIZ;						--| NOMBRE DE BLOCS D'ALLOCATION A PRENDRE POUR AGRANDIR LE FICHIER	
			  EXT		: XTTRIPLE;
			  SHARED_STATUS	: SHARED_STATUS_TYPE;					--| ETAT DE PARTAGE
			  MODE		: FILE_MODE;						--| MODE D'OUVERTURE ADA
			  NAME		: TOOL_UTILS.STRING_HDL;					--| NOM DE FICHIER COMPLET AVEC CHEMIN
			  FORM		: TOOL_UTILS.STRING_HDL;					--| OPTIONS EVENTUELLES
                                OUVREUR		: NOYAU.TSK;						--| LOT 6K : LA TACHE QUI A OUVERT LE CHEMIN D'ACCES (NO_TSK POUR LES ARBRES DU VOLUME)
			end record;

  package VOLS		is new MEMORY.TABLES( VOL_HDR, FCB, OFILE );

  task type SEMAPHORE is
    entry ATT;
    entry FIN;
  end;

  type SEMAPHORE_PTR	is access SEMAPHORE;

  type VCB_REC		is record									--| VOLUME CONTROL BLOCK
			  NEXT		: VOLUME;							--| CHAINE DES BLOCS DE VOLUMES MONTES PAR LE SYSTEME
			  DSK_INFO	: DSK_VOL_INFO;						--| INFORMATIONS PROVENANT DU DISQUE
			  HVOL		: VOLS.HDL;						--| INFORMATIONS COMPLEMENTAIRES ET BLOCS DE CONTROLE FICHIER
			  PERIPH		: DEVICES.PERIPHERAL;					--| PERIPHERIQUE SUPPORT DU VOLUME
			  VTSK		: SEMAPHORE_PTR;						--| TACHE SEMAPHORE DE VOLUME
			end record;

  type VCB_ARRAY		is array (VCB_INDEX) of VCB_REC;						--| TYPE TABLE DES VOLUMES
  VCB			: VCB_ARRAY;								--| LA TABLE DES VOLUMES


  procedure FINDXTT ( FIL :FILE_TYPE; KEY :XTKEY; TROUVEE :out XTKEY; XTT :out XTTRIPLE );			--| APPELLE UN BTFIND DECLARE PLUS BAS APRES LE GENERIQUE BTREES



  LISTE_DES_VOLUMES			: VOLUME		:= NO_VOLUME;
  FREE_VCB			: VOLUME		:= MAX_VOLUMES;
 
  type NAMEPARTTYPE			is ( VOLPART, FOLDERPART, FILEPART, UPPART );


  type NODEKIND			is ( FREE, STEM, LEAF );						--| INDICATEUR DE NOEUD TIGE OU FEUILLE	
  type ELTCOUNT			is range 0 .. 255;			for ELTCOUNT'SIZE use 1*STORAGE_UNIT;

  ID_ARBRE_EXTENSIONS		: constant FIL_ID	:= 3;						--| IDENTIFICATEURS DES DEUX FICHIERS ARBRES, COMME HFS (ILS
  ID_ARBRE_CATALOGUE		: constant FIL_ID	:= 4;						--| PARTAGEAIENT L'ID 1 : LEURS EXTENSIONS SE CONFONDAIENT)

  task body SEMAPHORE is
    BUSY	: BOOLEAN	:= FALSE;
  begin
    loop
      select
        when not BUSY	=> accept ATT		do BUSY := TRUE; end;
      or
        when BUSY		=> accept FIN		do BUSY := FALSE; end;
      or
        terminate;											--| ARRET DU SYSTEME : PLUS AUCUN APPELANT POSSIBLE
      end select;
    end loop;
  end;

  package body CACHES is separate;									--| DOIT ETRE MIS ICI 

  --|-------------------------------------------------------------------------------------------------------------------

		package			SYNC			is

  --|-------------------------------------------------------------------------------------------------------------------

    procedure SYNC_ALLOCATE		( FILE :FILE_TYPE; SIZE :in out POSITIVE; CONTIGUS :BOOLEAN:= TRUE );
    procedure SYNC_FLUSH		( VOL :VOLUME );
    procedure SYNC_UNMOUNT		( VOL :VOLUME );
    procedure SYNC_OFFLINE		( VOL :VOLUME );
    procedure SYNC_EJECT		( VOL :VOLUME );
    procedure SYNC_CREATE		( FOLD :FOLDER; NAM :FILNAM; ELT_TYPE :CAT_ELTTYPE );
    procedure SYNC_OPEN		( FILE :in out FILE_TYPE; MODE :FILE_MODE; NAME :STRING; FORM :STRING;
				  FOLD :FOLDER; NAM :FILNAM; ELT_TYPE :CAT_ELTTYPE );
    procedure SYNC_FLUSH		( FILE :FILE_TYPE );
    procedure SYNC_CLOSE		( FILE :in out FILE_TYPE );
    procedure SYNC_DELETE		( FOLD :FOLDER; NAM :FILNAM; ELT_TYPE :CAT_ELTTYPE );
    procedure SYNC_DELETE		( FILE :in out FILE_TYPE );
    procedure SYNC_RENAME	( FOLD :FOLDER; NAM :FILNAM; NOUVEAU :FILNAM );					--| CHANGE LE NOM D'UN ELEMENT DU DOSSIER FOLD
    procedure SYNC_CAT_MOVE	( FOLD :FOLDER; NAM :FILNAM; VERS :FOLDER );					--| DEPLACE L'ELEMENT NAM DE FOLD DANS LE DOSSIER VERS
    procedure SYNC_SET_INDEX		( FILE :FILE_TYPE; TO :NATURAL );
    procedure SYNC_INPUT		( FILE :FILE_TYPE; SIZE :POSITIVE; A :ADDRESS );
    procedure SYNC_OUTPUT		( FILE :FILE_TYPE; SIZE :POSITIVE; A :ADDRESS );
    procedure SYNC_SET_SIZE		( FILE :FILE_TYPE; LEOF :NATURAL );
    procedure SYNC_GET_CAT_INFO	( FOLD :FOLDER; NAM :FILNAM; ELT_TYPE :CAT_ELTTYPE; INDEX :NATURAL;
				  CI :out CATINFO );
    procedure SYNC_SET_CAT_INFO	( FOLD :FOLDER; NAM :FILNAM; ELT_TYPE :CAT_ELTTYPE; CI :CATINFO );

  --|-------------------------------------------------------------------------------------------------------------------
  end SYNC;
  use SYNC;											--| POUR BTREES


  generic
    type KEY_TYPE		is private;								--| TYPE CLE DE RECHERCHE ET DE CLASSEMENT
    type NODEDATA		is private;
    EXACTFIND		: BOOLEAN;
    ID_FICHIER		: FIL_ID;									--| IDENTIFICATEUR DU FICHIER QUI PORTE L'ARBRE
    with function "<="	( K1, K2 :KEY_TYPE ) return BOOLEAN is <>;					--| COMPARAISON <= DE CLES
    with function "="	( K1, K2 :KEY_TYPE ) return BOOLEAN is <>;					--| EGALITE DE CLES
  --|-------------------------------------------------------------------------------------------------------------------

		package			BTREES				is

  --|-------------------------------------------------------------------------------------------------------------------

    procedure BTOPEN	( T :in out TREE; VOL :VOLUME );
    procedure BTFLUSH	( T :TREE );
    procedure BTCLOSE	( T :in out TREE );

--|	MANIPULATION DES CLES ET ENREGISTREMENTS

    procedure BTADD		( T :in out TREE; KEY  :KEY_TYPE; DATA :NODEDATA );
    procedure BTMODIFY	( T :in out TREE; KEY :KEY_TYPE; DATA :NODEDATA );
    procedure BTFIND	( T :TREE; KEY :KEY_TYPE; TROUVEE :out KEY_TYPE; DATA :out NODEDATA );
    procedure BTNEXT	( T :TREE; KEY :KEY_TYPE; TROUVEE :out KEY_TYPE; DATA :out NODEDATA );		--| PLUS PETITE CLE STRICTEMENT SUPERIEURE A KEY
    procedure BTDELETE	( T :in out TREE; KEY :KEY_TYPE );
    procedure BTRESERVE	( T :in out TREE; INSERTIONS :POSITIVE );					--| LOT 6H : ASSEZ DE NOEUDS POUR TANT D'INSERTIONS, SINON USE_ERROR
												--| SANS AVOIR RIEN CHANGE A L'ARBRE

    LEAFNOTFOUND,
    DUPLICATEKEY,											--| LES CLES DOIVENT ETRE UNIQUES DANS L'ARBRE
    KEYNOTFOUND											--| EXCEPTION  POUR CLE INTROUVABLE
	:exception;

    NONODE		:constant NODEPTR		:= 0;
--| VALEUR SPECIALE POUR UTILISER COMME POINTEUR NIL (LE BLOC 1 CONTIENT LE PSEUDO FILE REC)

    type STEMELT		is record
			  KEY	: KEY_TYPE;							--| CLE DE RECHERCHE
			  DAT	: NODENUM;							--| ENREGISTREMENT REPERE
			end record;		--PRAGMA PACK( STEMELT );

    type LEAFELT		is record
			KEY	: KEY_TYPE;							--| CLE DE RECHERCHE
			DAT	: NODEDATA;							--| ENREGISTREMENT REPERE
		end record;		pragma PACK( LEAFELT );

    type PAIRE_DE_TIGES	is array ( 1 .. 2 ) of STEMELT;						--| LOT 6H : LA PLACE D'UNE TIGE DANS LA TABLE EST CELLE D'UN
												--| COMPOSANT, ALIGNEMENT COMPRIS (16 OCTETS POUR L'ARBRE DES
												--| EXTENSIONS, QUAND STEMELT'SIZE EN DIT 12 : LA TABLE DE 42
												--| TIGES FAISAIT 672 OCTETS, PLUS QUE LE BLOC)
    subtype STEMELTCOUNT	is ELTCOUNT range 0 .. (512 - 8 ) / ( PAIRE_DE_TIGES'SIZE / 2 / STORAGE_UNIT );
    subtype STEMELTNUM	is STEMELTCOUNT range 1..STEMELTCOUNT'LAST;

    subtype LEAFELTCOUNT	is ELTCOUNT range 0 .. (512 - 12) / ( LEAFELT'SIZE/STORAGE_UNIT );
    subtype LEAFELTNUM	is LEAFELTCOUNT range 1 .. LEAFELTCOUNT'LAST;

    type STEMELTTABLE	is array ( STEMELTNUM'FIRST .. STEMELTNUM'LAST ) of STEMELT;
    type LEAFELTTABLE	is array ( LEAFELTNUM'FIRST .. LEAFELTNUM'LAST ) of LEAFELT;

    type VIDE		is array (1 .. 504) of SBYTE;	pragma PACK(VIDE);

    type NODE( KIND :NODEKIND := LEAF)	is record								--| NOEUD D'ARBRE FEUILLE PAR DEFAUT
			NEXT		: NODEPTR;	
			case KIND is
			when FREE	=>								--| NOEUD LIBERE
			  NEGLIGER	: VIDE := (others=> 0);					--| BLOC VIDE (SOYONS PROPRES)
			when others	=>
			  NUMELT		: ELTCOUNT;						--| NOMBRE DE PLACES UTILISEES DANS LE NOEUD
			  case KIND is
			  when STEM	=>
			    PTR		: STEMELTTABLE;
			  when LEAF	=>
			    PREC		: NODEPTR;						--| POINTEURS DES BLOCS PRECEDENT ET SUIVANT DANS L'INDEX SUR LE SUPPORT SECONDAIRE (SERT AUSSI AU CHAINAGE DES BLOCS LIBRES	
			    REC		: LEAFELTTABLE;						--| TABLE DES ELEMENTS DE NOEUD
			  when others	=>
			    null;
			  end case;
			end case;
			end record;		pragma PACK(NODE);

    type INDICATION		is ( NEANT, MODIF, INSERT, DELETE );						--| INDICATIONS D'OPERATION LORS DU PARCOURS DE L'ARBRE

  --|-------------------------------------------------------------------------------------------------------------------
  end BTREES;


					---------------
	function				ALLOCENQUEUEFCB				( VOL :VOLUME )
										return FILE_TYPE

is
  IDX		: OFILE;
begin
  if VCB( VOL ).HVOL.all.all.E.FREE_FCB_IDX /= 0 then							--| IL EXISTE UN BLOC DEJA ALLOUE ET DISPONIBLE
    IDX := VCB( VOL ).HVOL.all.all.E.FREE_FCB_IDX;
    VCB( VOL ).HVOL.all.all.E.FREE_FCB_IDX := VCB( VOL ).HVOL.all.all.T( IDX ).NEXT;

  else												--| IL FAUT RESERVER DE LA PLACE POUR UN NOUVEAU BLOC
    declare
      TVOL	: NATURAL			:= VOLS.GET_HANDLE_SIZE( VCB( VOL ).HVOL ) + 1;			--| PRENDRE LA TAILLE PLUS 1
    begin
      if TVOL > MAX_OFILES then									--| LOT 6H : TROP DE FICHIERS OUVERTS (tmfoErr), ET NON
        raise IO_EXCEPTIONS.USE_ERROR;									--| CONSTRAINT_ERROR
      end if;
      IDX := OFILE( TVOL );										--| CONSERVER L'INDEX DU NOUVEAU BLOC FCB
      VOLS.SET_HANDLE_SIZE( VCB( VOL ).HVOL, TVOL );							--| AGRANDIR LA TABLE DES FCB (ELLE PEUT CHANGER DE PLACE : PAS
    end;												--| DE RENOMMAGE A TRAVERS CET APPEL)
  end if;
  VCB( VOL ).HVOL.all.all.T( IDX ).NEXT	 := 0;
  VCB( VOL ).HVOL.all.all.T( IDX ).FLAGS := ( others => FALSE );
  return ( VOL, IDX );

end	ALLOCENQUEUEFCB;
	--------------------------------------------------------------------------------------------------------------


					----------------
          procedure				LIBERE_FCB			( F :FILE_TYPE )

is												--| LOT 6H : LE BLOC QUITTE LA LISTE DES FICHIERS OUVERTS ET
  VO		: VOLS.OBJET		renames VCB( F.VOL ).HVOL.all.all;				--| REJOINT CELLE DES BLOCS LIBRES, OU ALLOCENQUEUEFCB LE
  VH		: VOL_HDR			renames VO.E;						--| REPRENDRA (DEQUEUE_FREE_FCB LE SORTAIT SEULEMENT DE LA
  VT		: VOLS.TABLE_ELEMENTS	renames VO.T;						--| PREMIERE : LA TABLE GRANDISSAIT A CHAQUE OUVERTURE, JUSQU'A
  I		: OFILE_NUMBER		:= VH.OPENFILES;						--| CONSTRAINT_ERROR A LA 256E)
  P		: OFILE_NUMBER		:= 0;
begin
  while I /= 0 loop
    if I = F.IDX then
      if P = 0 then
        VH.OPENFILES := VT( I ).NEXT;
      else
        VT( P ).NEXT := VT( I ).NEXT;
      end if;
      exit;
    end if;
    P := I;
    I := VT( I ).NEXT;
  end loop;
  VT( F.IDX ).FLAGS := ( others => FALSE );								--| PLUS OUVERT : CONTROLE_FICHIER REFUSERA UNE COPIE DE F
  VT( F.IDX ).NEXT	:= VH.FREE_FCB_IDX;
  VH.FREE_FCB_IDX	:= F.IDX;

end	LIBERE_FCB;
	--------------------------------------------------------------------------------------------------------------


  procedure DSK_VOL_INFO_OUTPUT is new DEVICES.OUTPUT( DSK_VOL_INFO );

  package body BTREES is separate;


					--------
	function				  "<="				( K1, K2 :KTKEY )
									return BOOLEAN
is
  A1	: INTEGER		:= INTEGER( K1.IOWNER );
  B1	: INTEGER		:= INTEGER( K2.IOWNER );
  A2	: INTEGER		:= KT_REC_TYPE'POS( K1.KEY_TYPE );
  B2	: INTEGER		:= KT_REC_TYPE'POS( K2.KEY_TYPE );
begin
												--| L'ID DE DOSSIER CONTENANT EST PRIORITAIRE
  if A1 /= B1 then
    return A1 < B1;
  end if;
  if A2 /= B2 then
    return A2 < B2;
  end if;

  case K1.KEY_TYPE is
  when UP_LNK	=> null;
  when DESK_REC	=>										--| LES RECORDS BUREAU SONT CLASSES PAR TAILLE_NOM/NOM
    declare
      L1		: NATURAL		:= NATURAL( K1.NAM.LEN );
      L2		: NATURAL		:= NATURAL( K2.NAM.LEN );
    begin
      declare
        MINL	: NATURAL		:= L1;
      begin
        if L2 < L1 then
          MINL := L2;
        end if;
        for IC in 1 .. MINL loop
          if K1.NAM.S( IC ) /= K2.NAM.S( IC ) then
            return K1.NAM.S( IC ) < K2.NAM.S( IC );
          end if;
        end loop;
        if L1 > L2 then
          return FALSE;
        end if;
      end;
    end;
  when FILE_REC	=>										--| LES RECORDS FICHIERS (POUR OUVERTURE) SONT CLASSES PAR ID
    return K1.IFIL <= K2.IFIL;
  end case;
  return TRUE;											--| EGALITE PARFAITE

end	"<=";
	--------------------------------------------------------------------------------------------------------------


					-------
	function				  "="				( K1, K2 :KTKEY )
									return BOOLEAN
is
begin
  if K1.KEY_TYPE /= K2.KEY_TYPE then
    return FALSE;
  end if;

  if K1.IOWNER /= K2.IOWNER then
    return FALSE;
  end if;

  case K1.KEY_TYPE is
  when UP_LNK	=> null;
  when DESK_REC	=>
    declare
      L1 : NATURAL := NATURAL( K1.NAM.LEN );
      L2 : NATURAL := NATURAL( K2.NAM.LEN );
    begin
      if K1.IOWNER /= K2.IOWNER or else L1 /= L2 then
        return FALSE;
      end if;
      declare
        MINL : NATURAL := L1;
      begin
        if L2 < L1 then
          MINL := L2;
        end if;
        for IC in 1..MINL loop
          if K1.NAM.S(IC) /= K2.NAM.S(IC) then
            return FALSE;
          end if;
        end loop;
      end;
    end;
  when FILE_REC	=>
    return K1.IFIL = K2.IFIL;
  end case;
  return TRUE;

end	"=";
	--------------------------------------------------------------------------------------------------------------


					--------
	function				  "<="				( K1, K2 :XTKEY )
									return BOOLEAN
is
begin
  if K1.DATAFORK /= K2.DATAFORK then									--| ORDRE LEXICOGRAPHIQUE : PARTIE (RESSOURCE AVANT DONNEES),
    return K2.DATAFORK;										--| PUIS FICHIER, PUIS BLOC DE DEPART. C'ETAIT L'ORDRE PRODUIT
  elsif K1.IFIL /= K2.IFIL then									--| (CHAQUE COMPOSANTE <=), QUI N'EST PAS TOTAL : DEUX CLES
    return K1.IFIL < K2.IFIL;										--| POUVAIENT N'ETRE NI <= NI >= L'UNE A L'AUTRE
  else
    return K1.XT0_STARTALBF <= K2.XT0_STARTALBF;
  end if;
end	"<=";
	--------------------------------------------------------------------------------------------------------------


					-------
	function				  "="					( K1, K2 :XTKEY )
										return BOOLEAN
is
begin
  return K1.DATAFORK = K2.DATAFORK
  and K1.IFIL = K2.IFIL
  and K1.XT0_STARTALBF = K2.XT0_STARTALBF;

end	"=";
	--------------------------------------------------------------------------------------------------------------


					-------
		package			XTTREES			is new BTREES(
 								KEY_TYPE	=> XTKEY,
 								NODEDATA	=> XTTRIPLE,
								EXACTFIND	=> FALSE,
								ID_FICHIER	=> ID_ARBRE_EXTENSIONS
 								);
					--------
		package			CATTREES			is new BTREES(
 								KEY_TYPE	=> KTKEY,
 								NODEDATA	=> KTLEAF,
								EXACTFIND	=> TRUE,
								ID_FICHIER	=> ID_ARBRE_CATALOGUE
 								);


                                                  ---------
          function				MAJUSCULE				( C :CHARACTER )
                                                                                          return CHARACTER
is												--| LOT 6H : LA MAJUSCULE D'UNE LETTRE, LETTRES ACCENTUEES DU
  K		: constant NATURAL		:= CHARACTER'POS( C );					--| LATIN-1 COMPRISES, POUR COMPARER DEUX NOMS SANS LA CASSE
begin
  if ( K >= 97 and K <= 122 ) or ( K >= 224 and K <= 254 and K /= 247 ) then
    return CHARACTER'VAL( K - 32 );
  end if;
  return C;

end	MAJUSCULE;
          --------------------------------------------------------------------------------------------------------------

                                                  --------
          function				MEME_NOM				( A, B :FILNAM )
                                                                                          return BOOLEAN
is												--| LOT 6H : DEUX NOMS EGAUX A LA CASSE PRES (HFS NE LA
begin												--| DISTINGUAIT PAS)
  if A.LEN /= B.LEN then
    return FALSE;
  end if;
  for IC in 1 .. NATURAL( A.LEN ) loop
    if MAJUSCULE( A.S( IC ) ) /= MAJUSCULE( B.S( IC ) ) then
      return FALSE;
    end if;
  end loop;
  return TRUE;

end	MEME_NOM;
          --------------------------------------------------------------------------------------------------------------

                                                  -----------
          procedure				CHERCHE_NOM			( FOLD   :FOLDER;
                                                                                            NOM    :in out FILNAM;
                                                                                            TROUVE :out BOOLEAN )
is												--| LOT 6H : L'ELEMENT DE CE NOM DANS LE DOSSIER FOLD, A LA
  CLE		: KTKEY			:= ( KEY_TYPE => DESK_REC, IOWNER => FOLD.ID, NAM => NOM );		--| CASSE PRES ; NOM REVIENT TEL QUE LE CATALOGUE L'ECRIT. LA
  TROUVEE		: KTKEY;										--| CLE EXACTE EST ESSAYEE D'ABORD ; A DEFAUT LE DOSSIER EST
  KTL		: KTLEAF;										--| PARCOURU (L'ORDRE DES CLES RESTE CELUI DES CODES : LES
begin												--| VOLUMES EXISTANTS NE CHANGENT PAS)
  TROUVE := FALSE;
  begin
    CATTREES.BTFIND( VCB( FOLD.VOL ).DSK_INFO.CATTREE, CLE, TROUVEE, KTL );
    TROUVE := TRUE;
    return;
  exception
    when CATTREES.LEAFNOTFOUND => null;
  end;
  CLE := ( KEY_TYPE => DESK_REC, IOWNER => FOLD.ID, NAM => ( 0, ( others => ' ' ) ) );				--| NOM VIDE : AVANT TOUT ELEMENT DU DOSSIER
  loop
    CATTREES.BTNEXT( VCB( FOLD.VOL ).DSK_INFO.CATTREE, CLE, TROUVEE, KTL );
    exit when TROUVEE.KEY_TYPE /= DESK_REC or else TROUVEE.IOWNER /= FOLD.ID;
    if MEME_NOM( TROUVEE.NAM, NOM ) then
      NOM	   := TROUVEE.NAM;
      TROUVE := TRUE;
      return;
    end if;
    CLE := TROUVEE;
  end loop;
exception
  when CATTREES.LEAFNOTFOUND => null;									--| FIN DU CATALOGUE

end	CHERCHE_NOM;
          --------------------------------------------------------------------------------------------------------------

                                                  ----------------
          procedure				CONTROLE_FICHIER			( FILE :FILE_TYPE )
is												--| LOT 6H : STATUS_ERROR SI FILE N'EST PAS UN FICHIER OUVERT
begin												--| (VOLUME NUL OU DEMONTE, BLOC DE CONTROLE RENDU) ; L'INDICE
  if FILE.VOL = NO_VOLUME or else VOLS."="( VCB( FILE.VOL ).HVOL, null ) then					--| DU VOLUME NUL LEVAIT CONSTRAINT_ERROR
    raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;
  if NATURAL( FILE.IDX ) > VOLS.GET_HANDLE_SIZE( VCB( FILE.VOL ).HVOL )
     or else not VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).FLAGS( OPENED ) then
    raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;

end	CONTROLE_FICHIER;
          --------------------------------------------------------------------------------------------------------------

                                                  --------
          procedure				EN_LIGNE				( VOL :VOLUME )
is												--| LOT 6H : NAME_ERROR SI LE VOLUME N'EST PAS MONTE, VOLOFFLINE
begin												--| S'IL EST EJECTE : SES ARBRES SONT FERMES ET SA CARTE RENDUE,
  if VOL = NO_VOLUME or else VOLS."="( VCB( VOL ).HVOL, null ) then						--| TOUT ACCES LIRAIT OU ECRIRAIT LE DISQUE QUI SE TROUVE DANS
    raise IO_EXCEPTIONS.NAME_ERROR;									--| LE LECTEUR
  end if;
  if VCB( VOL ).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then
    raise VOLOFFLINE;
  end if;

end	EN_LIGNE;
          --------------------------------------------------------------------------------------------------------------

                                                  -------
          procedure				PARTAGE				( FILE :FILE_TYPE )
is												--| LOT 6H : LES AUTRES CHEMINS D'ACCES OUVERTS SUR LE MEME
  VT		: VOLS.TABLE_ELEMENTS	renames VCB( FILE.VOL ).HVOL.all.all.T;				--| FICHIER PRENNENT SES FINS, SES EXTENSIONS ET SON ETAT
  F		: OFILE_NUMBER		:= VCB( FILE.VOL ).HVOL.all.all.E.OPENFILES;			--| MODIFIE (CHACUN GARDAIT LES SIENS : LE DERNIER FERME
begin												--| ECRASAIT AU CATALOGUE CE QUE L'AUTRE AVAIT ALLOUE)
  while F /= 0 loop
    if F /= FILE.IDX and then VT( F ).IFIL = VT( FILE.IDX ).IFIL then
      VT( F ).LEOF		     := VT( FILE.IDX ).LEOF;
      VT( F ).PEOF		     := VT( FILE.IDX ).PEOF;
      VT( F ).EXT		     := VT( FILE.IDX ).EXT;
      VT( F ).ALLOC		     := VT( FILE.IDX ).ALLOC;
      VT( F ).FLAGS( FILECHANGED ) := VT( FILE.IDX ).FLAGS( FILECHANGED );
    end if;
    F := VT( F ).NEXT;
  end loop;

end	PARTAGE;
          --------------------------------------------------------------------------------------------------------------
					----------						--| POUR LE DEBOGUAGE
	procedure				PRINTTREES			( V :VOLUME )
is
begin
  null;
end	PRINTTREES;
	--------------------------------------------------------------------------------------------------------------


					-------							--| DECLAREE PLUS HAUT POUR LE BLOCCACHES
	procedure				FINDXTT				( FIL :FILE_TYPE;
									  KEY :XTKEY;
									  TROUVEE :out XTKEY;
									  XTT :out XTTRIPLE )
is
begin
  XTTREES.BTFIND( VCB( FIL.VOL ).DSK_INFO.XTTREE, KEY, TROUVEE, XTT );

end	FINDXTT;
	--------------------------------------------------------------------------------------------------------------


  package body SYNC is separate;
  use SYNC;

--|---------------------------------------------------------------------------------------------------------------------

--|				OPERATIONS SUR LES VOLUMES

--|---------------------------------------------------------------------------------------------------------------------
  

					------
	procedure				FORMAT				( PER :PERIPHERAL;
									  VOL_NAME :STRING )

is
  CHNSANSTITRE		: constant FILNAM		:= (LEN => 10, S => "SANS TITRE                     ");
  CHNCORBEILLE		: constant FILNAM		:= (LEN =>  9, S => "CORBEILLE                      ");
  CHNVIDE			: constant FILNAM		:= (LEN =>  0, S => (others=>' '));
  INS			: constant CALENDAR.TIME	:= CALENDAR.CLOCK;
  MAXBLOCS		: constant		:= 2880;						--| LE NOMBRE TOTAL DE BLOCS PHYSIQUES SUR DISQUETTE
  procedure BLOC_OUTPUT	is new DEVICES.OUTPUT( TYPES.DISK_BLOC );
begin

--| LES BLOCS 1 ET 2 SONT RESERVES AU BOOT, LE BLOC 3 REÇOIT LES INFORMATIONS DE VOLUME, LE 4 LE BLOC DE LA CARTO, LE 5 LE ROOT NODE DE CATTREE

--|........................................................................................ (BLOC PHYSIQUE 3) BLOC INFORMATIONS DE VOLUME OCTET DEBUT 1025
  declare
    DV : DSK_VOL_INFO := (	RECTYPE		=> 16#564D#,
			INFO		=> (	CREATION_DATE	=> INS,
						MODIF_DATE	=> INS,
 						BACKUP_DATE	=> INS,
						FLAGS		=> (others=> FALSE),
						MAPSTART		=> 4,
						LOB_IN_ALB	=> 1,				--| UN SEUL BLOC LOGIQUE PAR BLOC D'ALLOCATION
						ALLOCATION	=> 4,				--| ALLOUER PAR 4 BLOCS D'ALLOCATION
						NBOFALB		=> MAXBLOCS - 4,			--| NOMBRE DE BLOCS D'ALLOCATION : LE NOMBRE TOTAL DE BLOCS PHYSIQUES MOINS 4 OCCUPES AU DEBUT
						NBOFFREEALB	=> MAXBLOCS - 48,			--| RESTENT LIBRES APRES LES 2 FOIS 22 BLOCS DES FICHIERS CATALOGUE ET EXTENSIONS ET LES 4 BLOCS RESERVES AU DEBUT
						IDLIBRE		=> 17,				--| PREMIER ID POUR LES NOUVEAUX ELEMENTS
						WRITECOUNT	=> 0,
						NBOFFOLDERS	=> 0,
						NBOFFILES		=> 0
					   ),
			FIRSTALLOCLOB	=> 5,
			CATTREE		=> (	ALLOC		=> 22,				--| NB DE BLOCS D'ALLOC A L'AGRANDISSEMENT
						XTT		=> ( (1, 22), (1, 0), (1, 0) ),	--| 22 BLOCS D'ALLOC DE 1 A 22 POUR LE FICHIER CATALOGUE
						BTROOT		=> 1,				--| No DE BLOC RACINE
						NBUSEDBLOCS	=> 1,				--| UN SEUL BLOC UTILISE (POUR LA RACINE)
						NBBLOCS		=> 22,				--| 22 BLOCS AU TOTAL
						FIL		=> (0,1)
					   ),
			XTTREE		=> (
						ALLOC		=> 22,
						XTT		=> ( (23, 22), (1, 0), (1, 0) ),	--| 22 BLOCS D'ALLOC DE 23 A 44 POUR LE FICHIER EXTENSIONS
						BTROOT		=> 1,
						NBUSEDBLOCS	=> 1,				--| UN BLOC PORTANT UNE CLE/DATA DE FIN D'ARBRE
						NBBLOCS		=> 22,
						FIL		=> (0,1)
					   ),
			NOM		=> COPY( VOL_NAME )
			);
  begin
    DSK_VOL_INFO_OUTPUT( PER, 3, DV );
  end;

--|........................................................................................ (BLOC PHYSIQUE 4) BLOC BITMAP OCCUPATION DES BLOCS D'ALLOCATION OCTET DEBUT 1537
  declare
    MBM4			: constant		:= MAXBLOCS-4;
    type MAP		is array (1 .. MBM4) of BOOLEAN;
				pragma PACK( MAP ); for MAP'SIZE use 512 * STORAGE_UNIT;
    BLOKMAP		: MAP			:= (others => FALSE);				--(1 .. 44 => TRUE, 45..MAP'LAST => FALSE);
    procedure MAP_OUTPUT is new DEVICES.OUTPUT ( MAP );
  begin
    BLOKMAP( 1 .. 44 ) := ( others =>TRUE );
    MAP_OUTPUT( PER, 4, BLOKMAP );
  end;

--|........................................................................................ (BLOC PHYSIQUE 5) PREMIER BLOC DU FICHIER DES EXTENSIONS
  declare
    NODE		: CATTREES.NODE( LEAF );
    procedure CATTREES_NODE_OUTPUT is new DEVICES.OUTPUT ( CATTREES.NODE );
  begin
    NODE.NUMELT := 5;
    NODE.PREC   := 0;										--| ATTENTION A CA : LA RACINE N'A PAS DE PRECEDENT, CE CHAMP, SI NON NUL, DONNE LE PREMIER BLOC RECYCLE
    NODE.NEXT   := 0;
--| UPLINK ZERO
    NODE.REC( 1 ) := ( KEY => (KEY_TYPE =>UP_LNK, IOWNER =>0),
		 DAT => (UP_LNK, IUP_OWNER =>0, NAM =>CHNVIDE)
	         );
--| DESKREC ROOT
    NODE.REC( 2 ) := ( KEY => (KEY_TYPE =>DESK_REC, IOWNER =>0, NAM =>CHNSANSTITRE),
		   DAT => (    	LTYPE	=> DESK_REC,
 			   	DINFO	=> (	ELTYP	=> FOLDER_ELT,
						CREATION_DATE	=> INS,
						MODIF_DATE	=> INS,
						ICON_LOCUS	=> (0,0),
						ICON_ID		=> TOOL_UTILS.DISK_ICON_ID,
						AWAY_FROM		=> 0,				--| ID REPERTOIRE D'APPARTENANCE QUAND MIS SUR LE BUREAU (EXCEPTION POUR LE REPERTOIRE 0 : UTILISE COMME VOLID)
						FLAGS		=> (ON_DESK=> TRUE, others=> FALSE),
						VALENCE		=> 1,
						IFOL		=> 1,				--| FOLDER 1
						WIN		=> NO_WINDOW,
						WIN_PORT_RECT	=> ( TOP_LEFT=> (H=> 60, V=> 80), BOT_RIGHT=> (H=> 460, V=> 330) ), --| POINT = (H, V)
						SCROLL_POS	=> (0,0),
						OPEN_CHAIN	=> 0
						)
			    )
		);
--| UPLINK ROOT
    NODE.REC( 3 ) := ( KEY => (KEY_TYPE =>UP_LNK, IOWNER =>1),
		   DAT => (UP_LNK, IUP_OWNER =>0, NAM =>CHNSANSTITRE)
		 );
--| DESKREC DU TRASH FOLDER
    NODE.REC( 4 ):= ( KEY	=> (KEY_TYPE =>DESK_REC, IOWNER =>1, NAM =>CHNCORBEILLE),
		  DAT	=> (	LTYPE	=> DESK_REC,
				DINFO	=> (	ELTYP		=> FOLDER_ELT,
						CREATION_DATE	=> INS,
						MODIF_DATE	=> INS,
						ICON_LOCUS	=> (0,0),
						ICON_ID		=>  TOOL_UTILS.TRASH_ICON_ID,
						AWAY_FROM		=> 0,
						FLAGS		=> (ON_DESK=> TRUE, others=> FALSE),
                                                            VALENCE		=> 0,				--| LOT 6H : VIDE (ETAIT 1 ; MOUNT RECOMPTE)
						IFOL		=> 2,				--| FOLDER 2
						WIN		=> NO_WINDOW,
						WIN_PORT_RECT	=> ( TOP_LEFT=> (H=> 60, V=> 80), BOT_RIGHT=> (H=> 460, V=> 330) ), --| POINT = (H, V)
						SCROLL_POS	=> (0,0),
						OPEN_CHAIN	=> 0
						)
				 )
		);
--| UPLINK DU TRASH FOLDER

declare
  K	: KTKEY	:= (KEY_TYPE =>UP_LNK, IOWNER =>2);
  D	: KTLEAF	:= (UP_LNK, IUP_OWNER =>1, NAM =>CHNCORBEILLE);
begin

    NODE.REC( 5 ):= ( KEY	=> (KEY_TYPE =>UP_LNK, IOWNER =>2),
		  DAT	=> (UP_LNK, IUP_OWNER =>1, NAM =>CHNCORBEILLE)
		);
end;
    CATTREES_NODE_OUTPUT( PER, 5, NODE );
  end;
--|........................................................................................ (BLOC PHYSIQUE 27) PREMIER BLOC DU FICHIER DES EXTENSIONS
  declare
    NODE : XTTREES.NODE (LEAF);
    procedure XTTREES_NODE_OUTPUT is new DEVICES.OUTPUT ( XTTREES.NODE );
  begin
    NODE.NUMELT := 1;							--| UN SEUL ELEMENT (LA CLE BUTEE D'ARBRE)
    NODE.PREC := 0;								--| ATTENTION A CA : LA RACINE N'A PAS DE SUIVANT, CE CHAMP, SI NON NUL, DONNE LE PREMIER BLOC RECYCLE
    NODE.NEXT := 0;

--| CLE ET REC 0
    NODE.REC(1):= (
    KEY	=> (DATAFORK=> FALSE, IFIL => 0, XT0_STARTALBF => 1),
    DAT	=> (others=> (1,0))
	);
    XTTREES_NODE_OUTPUT ( PER, 27, NODE );
  end;

end	FORMAT;
	--------------------------------------------------------------------------------------------------------------

					-----
          procedure				RECOMPTE_CORBEILLE			( VOL :VOLUME )
                                                  ------------------
is												--| LOT 6H : FORMAT DONNAIT A LA CORBEILLE VIDE UNE VALENCE DE
  DVI		: DSK_VOL_INFO		renames VCB( VOL ).DSK_INFO;					--| 1, QUE TOUS LES VOLUMES PORTENT : ELLE EST RECOMPTEE AU
  CLE		: KTKEY			:= ( KEY_TYPE => DESK_REC, IOWNER => 2, NAM => ( 0, ( others => ' ' ) ) );	--| MONTAGE
  TROUVEE		: KTKEY;
  LIEN, BUREAU	: KTLEAF;
  CONTENU		: KTLEAF;
  N		: NATURAL			:= 0;
begin
  begin
    loop
      CATTREES.BTNEXT( DVI.CATTREE, CLE, TROUVEE, CONTENU );
      exit when TROUVEE.KEY_TYPE /= DESK_REC or else TROUVEE.IOWNER /= 2;
      N	:= N + 1;
      CLE := TROUVEE;
    end loop;
  exception
    when CATTREES.LEAFNOTFOUND => null;
  end;
  if N > 255 then
    N := 255;
  end if;
  CATTREES.BTFIND( DVI.CATTREE, ( KEY_TYPE => UP_LNK, IOWNER => 2 ), TROUVEE, LIEN );				--| LE LIEN REMONTANT DE LA CORBEILLE : SON NOM
  CLE := ( KEY_TYPE => DESK_REC, IOWNER => LIEN.IUP_OWNER, NAM => LIEN.NAM );
  CATTREES.BTFIND( DVI.CATTREE, CLE, TROUVEE, BUREAU );
  if NATURAL( BUREAU.DINFO.VALENCE ) /= N then
    BUREAU.DINFO.VALENCE := UBYTE( N );
    CATTREES.BTMODIFY( DVI.CATTREE, CLE, BUREAU );
  end if;
exception
  when CATTREES.LEAFNOTFOUND => null;									--| PAS DE CORBEILLE SUR CE VOLUME

end	RECOMPTE_CORBEILLE;
          --------------------------------------------------------------------------------------------------------------

                                                  -----
	function				MOUNT				( PER :PERIPHERAL )
									return VOLUME

is
  function DSK_VOL_INFO_INPUT	is new DEVICES.INPUT ( DSK_VOL_INFO );
  DVI		: DSK_VOL_INFO		:= DSK_VOL_INFO_INPUT ( PER, 3 ); 				--| LIRE LE DSKVOLINFO AU BLOC 3
  VOL		: VOLUME;

  procedure REMET_EN_LIGNE ( V :VOLUME ) is								--| UN VOLUME EJECTE (HORS LIGNE) EST REINSERE, PEUT-ETRE DANS
    subtype BMAP is BLOKMAP( 1 .. VCB( V ).DSK_INFO.INFO.NBOFALB );						--| L'AUTRE LECTEUR : RELIRE SA CARTOGRAPHIE, ROUVRIR SES ARBRES,
    function MAP_INPUT is new DEVICES.INPUT( BMAP );							--| REPARTIR D'UN CACHE NEUF (SES PAGES SONT REPEREES PAR DES
  begin												--| FCB QUE D'AUTRES FICHIERS ONT PU REPRENDRE)
    VCB( V ).PERIPH                 := PER;
    VCB( V ).HVOL.all.all.E.PERIPH  := PER;
    CACHES.DESTROY( VCB( V ).HVOL.all.all.E.CACHE );
    VCB( V ).HVOL.all.all.E.CACHE   := CACHES.NEWCACHE( V );
    VCB( V ).HVOL.all.all.E.AMAP    := MEMORY.NEW_PTR( BMAP'SIZE );
    declare
      MAP	: BMAP;	for MAP use at VCB( V ).HVOL.all.all.E.AMAP;
    begin
      MAP := MAP_INPUT( PER, 4 );
    end;
    XTTREES.BTOPEN ( VCB( V ).DSK_INFO.XTTREE, V );							--| LOT 6H : L'ARBRE DES EXTENSIONS D'ABORD (VOIR PLUS BAS)
    CATTREES.BTOPEN( VCB( V ).DSK_INFO.CATTREE, V );
    VCB( V ).HVOL.all.all.E.FLAGS( IS_OFFLINE ) := FALSE;
  end REMET_EN_LIGNE;
begin
  if DVI.RECTYPE /= 16#564D# then return NO_VOLUME; end if;							--| SI LE TYPE DE VOLUME EST INCORRECT TERMINER TOUT DE SUITE
            
			LOOK_MOUNTED:
  declare
    V_PARCOURS		: VOLUME		:= FIRST_VOLUME;						--| PARCOURS AU PREMIER VOLUME EVENTUEL
    use CALENDAR;											--| POUR L EGALITE
  begin
    while V_PARCOURS /= NO_VOLUME loop									--| POUR TOUS LES VOLUMES LISTES
      if VCB( V_PARCOURS ).DSK_INFO.INFO.CREATION_DATE = DVI.INFO.CREATION_DATE					--| SI MEME DATE DE CREATION
         and VCB( V_PARCOURS ).DSK_INFO.NOM = DVI.NOM							--| ET MEME NOM
      then 
        if VCB( V_PARCOURS ).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then						--| VOLUME EJECTE QUE L'ON REINSERE : IL ETAIT RENDU TEL QUEL,
          REMET_EN_LIGNE( V_PARCOURS );									--| ARBRES FERMES ET CARTOGRAPHIE RENDUE
          return V_PARCOURS;
        elsif DEVICES."="( VCB( V_PARCOURS ).PERIPH, PER ) then						--| LE MEME DISQUE, DEJA MONTE DANS CE LECTEUR
          return V_PARCOURS;
        end if;											--| EN LIGNE DANS L'AUTRE LECTEUR : C'EST UNE COPIE DU DISQUE
												--| (MEME NOM, MEME DATE), MONTEE COMME UN AUTRE VOLUME ; ELLE
												--| ETAIT CONFONDUE AVEC L'ORIGINAL, DONT L'ICONE ETAIT AJOUTEE
												--| UNE SECONDE FOIS AU BUREAU
      end if;
      V_PARCOURS := NEXT_VOL ( TO_VOLUME=> V_PARCOURS );							--| CONTINUER LE PARCOURS SI PAS TROUVE
    end loop;
  end		LOOK_MOUNTED;

  if FREE_VCB = NO_VOLUME then									--| S'IL N'Y A PLUS DE BLOC VOLUME
    raise TOO_MANY_VOLUMES;										--| ERREUR
  end if;
  VOL      := FREE_VCB;    										--| PRENDRE UN BLOC LIBRE
  FREE_VCB := VCB( VOL ).NEXT;									--| DETACHER LE VCB_REC

  VCB( VOL ).NEXT := LISTE_DES_VOLUMES;									--| CHAINER SUR LA LISTE DES VOLUMES
  LISTE_DES_VOLUMES := VOL;         
  if VCB( VOL ).VTSK = null then
    VCB( VOL ).VTSK := new SEMAPHORE;
  end if;
--|	CREER LE SEMAPHORE DE SERIALISATION
    VCB( VOL ) := (   NEXT		=> VCB( VOL ).NEXT,							--| CHAINAGE DU VCB : L'ANCIENNE TETE (ETAIT LISTE_DES_VOLUMES, SOIT VOL LUI-MEME)
		  DSK_INFO	=> DVI,								--| LIRE LE DSKVOLINFO AU DEBUT DU BLOC 3
		  HVOL		=> VOLS.NEW_HANDLE( 0 ),
		  PERIPH		=> PER,
                      VTSK		=> VCB( VOL ).VTSK							--| LOT 6H : LA TACHE DU NUMERO DE VOLUME, GARDEE D'UN MONTAGE
												--| A L'AUTRE (CHAQUE MONTAGE EN CREAIT UNE, JAMAIS FINIE)
                  	);

  declare
    subtype BMAP		is BLOKMAP( 1 .. DVI.INFO.NBOFALB );
  begin


    VCB( VOL ).HVOL.all.all.E := (
                  		FLAGS		=> (others=> FALSE),
                  		PERIPH		=> PER,							--| REPORTER LE PERIPH POUR LES OPERATIONS D'ENTREE-SORTIE
                  		DESKTOP		=> 0,							--| PAS DE FICHIER DESKTOP A CE NIVEAU
                  		OPENFILES		=> 0,
               		FREE_FCB_IDX	=> 0,
                  		AMAP		=> MEMORY.NEW_PTR ( BMAP'SIZE ),				--| ALLOUER LA CARTOGRAPHIE,
                  		CACHE		=> CACHES.NEWCACHE( VOL ),
                  		EXTERNAL_DATA	=> 0
               		);
    declare
      MAP		: BMAP;	for MAP use at VCB(VOL).HVOL.all.all.E.AMAP;
      function MAP_INPUT is new DEVICES.INPUT( BMAP );
    begin
      MAP := MAP_INPUT( PER, 4 );
      declare											--| LE COMPTE DES BLOCS LIBRES EST RECALCULE SUR LA CARTE :
        LIBRES	: ALB_SIZ	:= 0;									--| LES VOLUMES ANTERIEURS AU LOT 2D NE LE TENAIENT PAS
      begin
        for B in MAP'RANGE loop
          if not MAP( B ) then LIBRES := LIBRES + 1; end if;
        end loop;
        if LIBRES /= VCB( VOL ).DSK_INFO.INFO.NBOFFREEALB then
          TEXT_IO.PUT_LINE( "MOUNT blocs libres recomptes " & ALB_SIZ'IMAGE( LIBRES )
                          & " (le volume en annoncait " & ALB_SIZ'IMAGE( VCB( VOL ).DSK_INFO.INFO.NBOFFREEALB ) & ")" );
          VCB( VOL ).DSK_INFO.INFO.NBOFFREEALB := LIBRES;
        end if;
      end;
    end;

  end;
  XTTREES.BTOPEN ( VCB( VOL ).DSK_INFO.XTTREE, VOL );							--| OUVRIR LES ARBRES. LOT 6H : CELUI DES EXTENSIONS D'ABORD, LE
  CATTREES.BTOPEN( VCB( VOL ).DSK_INFO.CATTREE, VOL );							--| CATALOGUE Y CHERCHE SES BLOCS AU-DELA DE SON TRIPLET (DANS
												--| L'AUTRE ORDRE, UN CATALOGUE DE PLUS DE TROIS EXTENSIONS
												--| EMPECHAIT DE MONTER LE VOLUME)
  RECOMPTE_CORBEILLE( VOL );										--| LOT 6H
  return VOL;

end	MOUNT;
	--------------------------------------------------------------------------------------------------------------


					---------
	procedure				FLUSH_VOL					( VOL :VOLUME )

is
begin
  if VOL = NO_VOLUME or else VOLS."="( VCB( VOL ).HVOL, null ) then return; end if;				--| LOT 6H : NI NUL NI DEMONTE
  VCB( VOL ).VTSK.ATT;
  begin
    if not VCB( VOL ).HVOL.all.all.E.FLAGS( IS_OFFLINE ) then						--| LOT 6H : UN VOLUME EJECTE N'A RIEN A ECRIRE (SA CARTE EST
      SYNC_FLUSH( VOL );										--| RENDUE : C'EST UNE ZONE LIBEREE QUI PARTAIT SUR LE DISQUE DU
    end if;											--| LECTEUR)
  exception
    when others => VCB( VOL ).VTSK.FIN;									--| LOT 6H : NE JAMAIS GARDER LE VERROU DU VOLUME SUR EXCEPTION
      raise;
  end;
  VCB( VOL ).VTSK.FIN;

end	FLUSH_VOL;
	--------------------------------------------------------------------------------------------------------------


					-------
	procedure				UNMOUNT				( VOL :in out VOLUME )

is
begin
  if VOL = NO_VOLUME or else VOLS."="( VCB( VOL ).HVOL, null ) then return; end if;
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_UNMOUNT( VOL );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
  VCB( VOL ).VTSK.FIN;
  VOL := NO_VOLUME;

end	UNMOUNT;
	--------------------------------------------------------------------------------------------------------------


					-------
	procedure				OFFLINE				( VOL :VOLUME )

is
begin
  if VOL = NO_VOLUME or else VOLS."="( VCB( VOL ).HVOL, null ) then return; end if;
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_OFFLINE( VOL );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
  VCB( VOL ).VTSK.FIN;

end	OFFLINE;
	--------------------------------------------------------------------------------------------------------------


					-----
	procedure				EJECT				( VOL :VOLUME )

is
begin
  if VOL = NO_VOLUME or else VOLS."="( VCB( VOL ).HVOL, null ) then return; end if;
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_EJECT( VOL );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
  VCB( VOL ).VTSK.FIN;

end	EJECT;
	--------------------------------------------------------------------------------------------------------------


					-----------------
	procedure				SET_EXTERNAL_DATA			( DATA :ADDRESS;
									  FOR_VOLUME :VOLUME )
is
begin
  null;

end	SET_EXTERNAL_DATA;
	--------------------------------------------------------------------------------------------------------------


					-----------------
	function				GET_EXTERNAL_DATA			( OF_VOLUME :VOLUME )
									return ADDRESS
is
begin
  return NULL_ADDRESS;

end	GET_EXTERNAL_DATA;
	--------------------------------------------------------------------------------------------------------------


--|---------------------------------------------------------------------------------------------------------------------

					--  ACCES AUX VOLUMES

--|---------------------------------------------------------------------------------------------------------------------


					------------
	function				FIRST_VOLUME				return VOLUME
is
begin
  return LISTE_DES_VOLUMES;

end	FIRST_VOLUME;
	--------------------------------------------------------------------------------------------------------------


					--------
	function				NEXT_VOL				( TO_VOLUME :VOLUME )
									return VOLUME
is
begin
  return VCB( TO_VOLUME ).NEXT;

end	NEXT_VOL;
	--------------------------------------------------------------------------------------------------------------


--|---------------------------------------------------------------------------------------------------------------------

					--  INFORMATIONS SUR LES VOLUMES

--|---------------------------------------------------------------------------------------------------------------------


					--------
	function				VOLNAMED					( NOM :STRING )
										return VOLUME

is
  VOL	: VOLUME		:= LISTE_DES_VOLUMES;
begin
  while VOL /= NO_VOLUME loop
    declare
      FN	: FILNAM;
    begin
      NAME_OF_VOL( VOL, FN );
      if NOM'LENGTH <= 31 and then MEME_NOM( FN, COPY( NOM ) ) then						--| LOT 6H : A LA CASSE PRES, COMME LES NOMS D'ELEMENTS
        return VOL;
      else
        VOL := VCB( VOL ).NEXT;
      end if;
    end;
  end loop;
  return NO_VOLUME;

end	VOLNAMED;
	--------------------------------------------------------------------------------------------------------------


					------
	function				PARVOL				( OFFOLDER :FOLDER )
									return VOLUME
is
begin
  return OFFOLDER.VOL;

end	PARVOL;
	--------------------------------------------------------------------------------------------------------------

					-----------
	procedure				NAME_OF_VOL			( VOL :VOLUME;
									NAME :in out FILNAM )

is
  L	: NATURAL		:= NATURAL( NAME.LEN );
begin
  if VOL = NO_VOLUME then NAME.LEN := 0; return; end if;
  NAME := VCB( VOL ).DSK_INFO.NOM;

end	NAME_OF_VOL;
	--------------------------------------------------------------------------------------------------------------


					--------------
	function				VOL_PERIPHERAL			( OF_VOLUME :VOLUME )
									return DEVICES.PERIPHERAL
is
begin
  if OF_VOLUME = NO_VOLUME then return NO_PERIPHERAL; end if;
  return VCB( OF_VOLUME ).PERIPH;									--| LE PERIPHERIQUE OÙ EST LE VOLUME

end	VOL_PERIPHERAL;
	--------------------------------------------------------------------------------------------------------------


					-----------
	function				ROOT_FOLDER			( OF_VOLUME : VOLUME )
									return FOLDER
is
begin
  if OF_VOLUME = NO_VOLUME then return NO_FOLDER; end if;
  return (OF_VOLUME, 1);

end	ROOT_FOLDER;
	--------------------------------------------------------------------------------------------------------------


--|---------------------------------------------------------------------------------------------------------------------

					--  OPERATIONS SUR LES FICHIERS

--|---------------------------------------------------------------------------------------------------------------------

					---------
          procedure				PARCOURT_CHEMIN			( BASE :FOLDER;
									  PATH_NAME :STRING;
									  FOLD :out FOLDER;
									  NAME :out FILNAM;
									  ELT_TYPE :out CAT_ELTTYPE )
is
  ND		: POSITIVE	:= PATH_NAME'FIRST;
  NF		: POSITIVE	:= PATH_NAME'LAST;
  PARTSTART,
  PARTEND,
  REMAINSTART	: NATURAL;
  PARTTYPE	: NAMEPARTTYPE;
  FOLLOW		: FOLDER		:= BASE;								--| SERT AU PARCOURS DU CHEMIN SPECIFIE

  --|-------------------------------------------------------------------------------------------------------------------
  --|	PROCEDURE EXTRACTNAMEPART
  procedure EXTRACTNAMEPART ( NOM :STRING; PARTSTART, PARTEND, REMAINSTART :out NATURAL; PARTTYPE :out NAMEPARTTYPE ) is
  
    SEPPOS	: NATURAL;
  
    function INDEX ( NOM : STRING; C :CHARACTER ) return NATURAL is
    begin
      for NC in NOM'range loop
        if NOM( NC ) = C then
          return NC;
        end if;
      end loop;
      return 0;
    end;

  begin
    SEPPOS := INDEX( NOM, ':' );
    if SEPPOS = 0 then										--| PAS DE ":", CAS "MACHIN"
      PARTSTART   := NOM'FIRST;									--| INITIALISER LE DEBUT DE SECTION
      PARTEND     := NOM'LAST;									--| ET LA FIN
      REMAINSTART := 0;										--| ET LE RESTE (ALOUETTE)
      PARTTYPE    := FILEPART;									--| C'EST UNE SECTION FICHIER

    elsif SEPPOS = NOM'FIRST then									--| CAS ":" OU ":MACHIN..." OU "::..."
      if NOM'LAST = NOM'FIRST then									--| CAS ":" (DESIGNE LE REPERTOIRE COURANT, SIGNIFIE "ICI")
        PARTSTART   := 0;
        PARTEND     := 0;
        REMAINSTART := 0;
        PARTTYPE    := FOLDERPART;									--| SECTION DOSSIER
      else											--| CAS ":MACHIN" OU "::", LA CHAINE EST PLUS LONGUE QU'UN SEUL CARACTERE
        if NOM( NOM'FIRST+1 ) = ':' then								--| CAS "::" SUIT UN SECOND ":" (INDICATION DE REMONTEE)
          PARTSTART   := NOM'FIRST;									--| DEBUT DE SECTION
          PARTEND     := NOM'FIRST;									--| ET MEME FIN (CONTIENT SEULEMENT LE PREMIER ':')
          REMAINSTART := NOM'FIRST+1;									--| DEBUT DU RESTE COMMENCE SUR LE SECOND ":"
          PARTTYPE    := UPPART;									--| INDIQUER UNE SECTION REMONTEE
        else											--| CAS ":MACHIN...", IL Y A UN OU PLUSIEURS CARACTERES NON ":"
          declare
            SEPPOS2 : NATURAL := INDEX( NOM(SEPPOS + 1 .. NOM'LAST), ':');					--| CHERCHER UN SECOND ":" DANS LE RESTE
          begin
            PARTSTART := SEPPOS+1;									--| DEBUT AU DELA DU ":" INITIAL
            if SEPPOS2 /= 0 then									--| IL Y A UN AUTRE ":" PLUS LOIN (NOM DE REPERTOIRE ENTRE LES DEUX)
              PARTEND     := SEPPOS2-1;									--| FIN AVANT LE SECOND ":"
              REMAINSTART := SEPPOS2;									--| DEBUT DU RESTE AU SECOND ":"
              PARTTYPE    := FOLDERPART;								--| INDIQUER UNE SECTION REPERTOIRE
            else											--| PAS DE ":" PLUS LOIN
              PARTEND     := NOM'LAST;									--| FIN DE LA SECTION EN FIN
              REMAINSTART := 0;									--| PAS DE RESTE
              PARTTYPE    := FILEPART;									--| SECTION FICHIER (PARTIE DATA)
            end if;
          end;
        end if;
      end if;
												--| CAS MACHIN: OU MACHIN:TRUC...
    else												--| IL Y A UN ":" MAIS EN POSITION INTERMEDIAIRE OU FINALE
      PARTSTART := NOM'FIRST;										--| DEBUT DE SECTION AU DEBUT DU NOM
      PARTTYPE  := VOLPART;										--| ON AURA UNE PARTIE VOLUME DEBUTANT AU PREMIER CARACTERE
      if SEPPOS = NOM'LAST then									--| LE ':' EST EN POSITION FINALE (CAS "MACHIN:" )
        PARTEND := NOM'LAST-1;									--| FIN DE SECTION AVANT LE ":" DE FIN
        REMAINSTART := 0;										--| EN PARTIE FINALE INDIQUER L'ABSENCE DE POURSUITE
      else											--| LE ":" EST EN PARTIE INTERMEDIAIRE
        PARTEND     := SEPPOS-1;									--| FIN DE SECTION AVANT LE ":"
        REMAINSTART := SEPPOS;									--| EN INTERMEDIAIRE INDIQUER LA POURSUITE SUR LE SEPARATEUR
      end if;
    end if;
  end;

begin
  ELT_TYPE := FILE_ELT;										--| PAR DEFAUT FICHIER
  loop
    EXTRACTNAMEPART( PATH_NAME( ND .. NF ), PARTSTART, PARTEND, REMAINSTART, PARTTYPE );
    case PARTTYPE is

    when VOLPART =>											--| SECTION MACHIN: QUI DESIGNE UN VOLUME
      FOLLOW := NO_FOLDER;										--| CHEMIN COMPLET : LE DOSSIER DE DEPART EST IGNORE, COMME DANS
												--| INSIDE MACINTOSH (IL FAISAIT REFUSER LE CHEMIN : NAME_ERROR)
      if FOLLOW.VOL = NO_VOLUME then									--| IL NE DEVRAIT PAS Y AVOIR DEJA UNE INDICATION DE VOLUME (DANS BASE)
        FOLLOW.VOL := VOLNAMED( PATH_NAME( PARTSTART .. PARTEND ) );						--| CHERCHER LE VOLUME INDIQUE
        if FOLLOW.VOL = NO_VOLUME then									--| SI PAS DE TEL VOLUME
          raise IO_EXCEPTIONS.NAME_ERROR;								--| ERREUR
        end if;
        EN_LIGNE( FOLLOW.VOL );									--| LOT 6H : PAS UN VOLUME EJECTE
        FOLLOW.ID := 1;										--| ET L'ON DONNE LE REPERTOIRE RACINE DU VOLUME AINSI NOMME
        if REMAINSTART = 0 then									--| CHEMIN "VOL:" SEUL : LE DOSSIER RACINE LUI-MEME,
          declare											--| DESIGNE COMME ":" DEPUIS LA RACINE (NAME ETAIT INDEFINI)
            KTL		: KTLEAF;
            CLETROUVEE	: KTKEY;
          begin
            CATTREES.BTFIND(	T		=> VCB( FOLLOW.VOL ).DSK_INFO.CATTREE,
				KEY		=> (KEY_TYPE=>UP_LNK, IOWNER=>1),			--| LIEN REMONTANT DE LA RACINE : SON NOM
				TROUVEE	=> CLETROUVEE,
				DATA		=> KTL
				);
            NAME     := KTL.NAM;
            FOLLOW   := ( FOLLOW.VOL, KTL.IUP_OWNER );							--| ET LE DOSSIER QUI LA CONTIENT
            ELT_TYPE := FOLDER_ELT;
          end;
        end if;
      else
         raise IO_EXCEPTIONS.NAME_ERROR;
      end if;

    when FOLDERPART =>										--| UNE SECTION DOSSIER ":TRUC"
      if FOLLOW.VOL = NO_VOLUME then
        raise IO_EXCEPTIONS.NAME_ERROR;
      end if;
        if PARTSTART = 0 or else PARTEND = PATH_NAME'LAST-1 then			--| IL N'Y A NORMALEMENT PLUS QU'UN ":" EN FIN (CHEMIN DE DOSSIER),
										--| OU LE ":" FINAL APRES "::" (LOT 5D)
        if PARTSTART = 0 then										--| CAS SPECIAL D'UN SEUL ":"
          declare
            KTL		: KTLEAF;
            CLETROUVEE	: KTKEY;
          RECHERCHE	: KTKEY := (KEY_TYPE=>UP_LNK, IOWNER=>FOLLOW.ID);			--| LOT 5D : LE DOSSIER ATTEINT (BASE AVANT, CE QUI
												--| FAUSSAIT "::")
          begin
          CATTREES.BTFIND( T => VCB( FOLLOW.VOL ).DSK_INFO.CATTREE,					--| ALLER CHERCHER LE LIEN REMONTANT (POUR L'ID DE PARENT)
			KEY	=> RECHERCHE,
			TROUVEE	=> CLETROUVEE,
			DATA	=> KTL
			);
            NAME := KTL.NAM;
          FOLLOW := (FOLLOW.VOL, KTL.IUP_OWNER);
          end;
        else											--| CAS DU "NOM:"
          NAME := COPY( PATH_NAME( PARTSTART .. PARTEND ) );							--| COPIER LE NOM
        end if;
        ELT_TYPE := FOLDER_ELT;									--| INDIQUER UN DOSSIER
        exit;
      else											--| C'EST UN DOSSIER INTERMEDIAIRE DU CHEMIN
        declare
          CI : CATINFO := GET_CAT_INFO( PATH_NAME( PARTSTART .. PARTEND ), FOLLOW );				--| FAIRE UN GETCATINFO POUR OBTENIR LE FOLDER SOUS JACENT
        begin
          if CI.ELTTYPE = FILE_ELT then									--| SI C'EST UN NOM DE FICHIER
            raise IO_EXCEPTIONS.NAME_ERROR;								--| ERREUR
          end if;											--| VERIFIER QUE LE NOM DESIGNE BIEN UN DOSSIER SINON ERREUR
          FOLLOW.ID := CI.IFOL;									--| ALTERER LA BASE DE RECHERCHE
        end;
      end if;

    when FILEPART =>										--| PARTIE FINALE POUR UN FICHIER
      if FOLLOW.VOL = NO_VOLUME then									--| IL FAUT UN VOLUME (EXPLICITE OU DANS BASE)
        raise IO_EXCEPTIONS.NAME_ERROR;
      end if;
      NAME := COPY( PATH_NAME( PARTSTART .. PARTEND ) );							--| COPIER LE NOM DE FICHIER

    when UPPART =>											--| SECTION REMONTEE "::"
      if FOLLOW.VOL = NO_VOLUME then									--| IL FAUT UN VOLUME (EXPLICITE OU DANS BASE)
        raise IO_EXCEPTIONS.NAME_ERROR;
      end if;
          if FOLLOW.ID = 1 then								--| LOT 5D : LA RACINE N'A PAS DE PARENT. LE PARENT
            raise IO_EXCEPTIONS.NAME_ERROR;						--| EST DONNE PAR LE LIEN REMONTANT (GET_CAT_INFO("::")
          end if;									--| RAPPELAIT TRANSLATE SANS FIN : STORAGE_ERROR)
          declare
            KTL		: KTLEAF;
            CLETROUVEE	: KTKEY;
          begin
            CATTREES.BTFIND(	T	=> VCB( FOLLOW.VOL ).DSK_INFO.CATTREE,
				KEY	=> (KEY_TYPE=>UP_LNK, IOWNER=>FOLLOW.ID),
				TROUVEE => CLETROUVEE,
				DATA	=> KTL
				);
            FOLLOW.ID := KTL.IUP_OWNER;						--| ALTERER LA BASE DE RECHERCHE
          end;
    end case;
    exit when REMAINSTART = 0;									--| SORTIR S'IL N'Y A PLUS DE SECTION DE CHEMIN
    ND := REMAINSTART;										--| SINON PRENDRE COMME INDICE DEBUT LE DEBUT DU RESTE
  end loop;
  FOLD := FOLLOW;
exception
  when CATTREES.LEAFNOTFOUND =>									--| LOT 5F : LE DOSSIER DE DEPART (OU UN DOSSIER DU
    raise IO_EXCEPTIONS.NAME_ERROR;									--| CHEMIN) N'EXISTE PLUS : SON LIEN REMONTANT EST ABSENT

end	PARCOURT_CHEMIN;
          --------------------------------------------------------------------------------------------------------------

                                                  ---------
          procedure				TRANSLATE				( BASE :FOLDER;
                                                                                            PATH_NAME :STRING;
                                                                                            FOLD :out FOLDER;
                                                                                            NAME :out FILNAM;
                                                                                            ELT_TYPE :out CAT_ELTTYPE )
is												--| LOT 6H : LE CHEMIN EST PARCOURU PAR PARCOURT_CHEMIN (L'ANCIEN
  F		: FOLDER;										--| TRANSLATE), PUIS LE NOM EST CHERCHE A LA CASSE PRES ET RENDU
  N		: FILNAM		:= ( 0, ( others => ' ' ) );						--| COMME LE CATALOGUE L'ECRIT : TOUTES LES OPERATIONS PAR NOM
  T		: CAT_ELTTYPE;									--| PASSENT ICI. UN CHEMIN OU UN NOM VIDE : NAME_ERROR (CREATE
  TROUVE		: BOOLEAN;									--| FAISAIT UN ELEMENT SANS NOM) ; UN VOLUME EJECTE : VOLOFFLINE
begin
  if PATH_NAME'LENGTH = 0 then
    raise IO_EXCEPTIONS.NAME_ERROR;
  end if;
  if BASE.VOL /= NO_VOLUME then
    EN_LIGNE( BASE.VOL );
  end if;
  PARCOURT_CHEMIN( BASE, PATH_NAME, F, N, T );
  EN_LIGNE( F.VOL );
  if N.LEN = 0 then
    raise IO_EXCEPTIONS.NAME_ERROR;
  end if;
  CHERCHE_NOM( F, N, TROUVE );
  FOLD	 := F;
  NAME	 := N;
  ELT_TYPE := T;

end	TRANSLATE;
	--------------------------------------------------------------------------------------------------------------


					----------------
	procedure				CATALOGUE_CHANGE								--| LOT 5E : UN PROGRAMME AUTRE QUE LE BUREAU A CHANGE
					----------------
is												--| LE CATALOGUE ; LE BUREAU LE VOIT A LA VERSION ET
begin												--| RELIT SES FENETRES OUVERTES (SES PROPRES CHANGEMENTS,
  if NOYAU."/="( NOYAU.CUR_TSK, GLOBALES.FINDER_TSK ) then							--| IL LES TIENT A JOUR LUI-MEME)
    if GLOBALES.VERSION_CATALOGUE = NATURAL'LAST then
      GLOBALES.VERSION_CATALOGUE := 0;
    else
      GLOBALES.VERSION_CATALOGUE := GLOBALES.VERSION_CATALOGUE + 1;
    end if;
  end if;
  if GLOBALES.VERSION_CATALOGUE_TOUS = NATURAL'LAST then							--| LOT 5F : ET TOUT CHANGEMENT, BUREAU COMPRIS : POUR
    GLOBALES.VERSION_CATALOGUE_TOUS := 0;								--| STANDARD FILE, QUI RELIT ALORS SES LISTES
  else
    GLOBALES.VERSION_CATALOGUE_TOUS := GLOBALES.VERSION_CATALOGUE_TOUS + 1;
  end if;
end	CATALOGUE_CHANGE;
	--------------------------------------------------------------------------------------------------------------


					------
	procedure				CREATE			( PATH_NAME :STRING;
								  FROM_FOLDER :FOLDER := NO_FOLDER )

is
  FOLD		: FOLDER;
  NAM		: FILNAM;
  ELT_TYPE	: CAT_ELTTYPE;
begin
  TRANSLATE( FROM_FOLDER, PATH_NAME, FOLD, NAM, ELT_TYPE );
  declare
    VOL	: constant VOLUME	:= FOLD.VOL;
  begin
    VCB( VOL ).VTSK.ATT;
    declare
      CLETROUVEE	: KTKEY;
      CL_1		: KTLEAF;
    begin
      CATTREES.BTFIND( VCB( VOL ).DSK_INFO.CATTREE, (DESK_REC, FOLD.ID, NAM), CLETROUVEE, CL_1 );			--| CHERCHER UN ELEMENT DE CE NOM DANS LE DOSSIER
      raise IO_EXCEPTIONS.USE_ERROR;									--| IL EXISTE DEJA : LE B-ARBRE NE DOIT PAS RECEVOIR DE CLE EN DOUBLE
    exception
      when CATTREES.LEAFNOTFOUND => null;								--| NOM LIBRE
    end;
    SYNC_CREATE( FOLD, NAM, ELT_TYPE );
    VCB( VOL ).VTSK.FIN;
    CATALOGUE_CHANGE;							--| LOT 5E : LE BUREAU RELIRA SES FENETRES
  exception
    when others => VCB( VOL ).VTSK.FIN;									--| NE JAMAIS GARDER LE VERROU DU VOLUME SUR EXCEPTION
      raise;
  end;

end	CREATE;
	--------------------------------------------------------------------------------------------------------------


					----
	procedure				OPEN			( FILE	    :in out FILE_TYPE;
								  MODE	    :FILE_MODE;
								  NAME	    :STRING;
								  FORM	    :STRING:= "";
								  FROM_FOLDER :FOLDER := NO_FOLDER )
is
  FOLD		: FOLDER;
  NAM		: FILNAM;
  ELT_TYPE	: CAT_ELTTYPE;
begin
  TRANSLATE( FROM_FOLDER, NAME, FOLD, NAM, ELT_TYPE );
  if FOLD.VOL = NO_VOLUME then raise IO_EXCEPTIONS.NAME_ERROR; end if;
  declare
    VOL	: VOLUME	:= FOLD.VOL;
  begin
    VCB( VOL ).VTSK.ATT;
    SYNC_OPEN( FILE, MODE, NAME, FORM, FOLD, NAM, ELT_TYPE );
    VCB( VOL ).VTSK.FIN;
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
end	OPEN;
	--------------------------------------------------------------------------------------------------------------


					-----
	procedure				CLOSE				( FILE :in out FILE_TYPE )

is
  VOL	:constant VOLUME		:= FILE.VOL;
begin
  CONTROLE_FICHIER( FILE );										--| LOT 6H : STATUS_ERROR (ETAIT CONSTRAINT_ERROR)
  EN_LIGNE( VOL );
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_CLOSE( FILE );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
  VCB( VOL ).VTSK.FIN;

end	CLOSE;
	--------------------------------------------------------------------------------------------------------------


					----------
	procedure				CAT_DELETE			( PATH_NAME   :STRING;
									  FROM_FOLDER :in out FOLDER )
is
  FOLD		: FOLDER;
  NAM		: FILNAM;
  ELT_TYPE	: CAT_ELTTYPE;
begin
  TRANSLATE ( FROM_FOLDER, PATH_NAME, FOLD, NAM, ELT_TYPE );
  declare
    VOL	: constant VOLUME	:= FOLD.VOL;
  begin
    VCB( VOL ).VTSK.ATT;
    SYNC_DELETE( FOLD, NAM, ELT_TYPE );
    VCB( VOL ).VTSK.FIN;
    CATALOGUE_CHANGE;							--| LOT 5E : LE BUREAU RELIRA SES FENETRES
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;

end	CAT_DELETE;
	--------------------------------------------------------------------------------------------------------------


					------
	procedure				DELETE				( FILE :in out FILE_TYPE )

is
  VOL	: constant VOLUME	:= FILE.VOL;
begin
  CONTROLE_FICHIER( FILE );
  EN_LIGNE( VOL );
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_DELETE( FILE );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
  VCB( VOL ).VTSK.FIN;
  CATALOGUE_CHANGE;							--| LOT 5E : LE BUREAU RELIRA SES FENETRES

end	DELETE;
	--------------------------------------------------------------------------------------------------------------


					-----
	function				INDEX					( FILE :FILE_TYPE )
                                                                                                    return NATURAL
is
begin
  CONTROLE_FICHIER( FILE );
  return NATURAL( VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).MARK );						--| LOT 6H : 0 AU DEBUT DU FICHIER (POSITIVE LEVAIT
												--| CONSTRAINT_ERROR)
end	INDEX;
	--------------------------------------------------------------------------------------------------------------


					---------
	procedure				SET_INDEX					( FILE  :FILE_TYPE;
                                                                                                    TO :NATURAL )

is
  VOL	:constant VOLUME	:= FILE.VOL;
begin
  CONTROLE_FICHIER( FILE );
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_SET_INDEX( FILE, TO );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
  VCB( VOL ).VTSK.FIN;

end	SET_INDEX;
	--------------------------------------------------------------------------------------------------------------


					----
	function				SIZE					( FILE :FILE_TYPE )
										return NATURAL
is
begin
  CONTROLE_FICHIER( FILE );
  return NATURAL( VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).LEOF );

end	SIZE;
	--------------------------------------------------------------------------------------------------------------


					--------
	procedure				SET_SIZE					( FILE :FILE_TYPE;
										LEOF :NATURAL )

is
  VOL	:constant VOLUME	:= FILE.VOL;
begin
  CONTROLE_FICHIER( FILE );
  EN_LIGNE( VOL );
  if VCB( VOL ).HVOL.all.all.T( FILE.IDX ).MODE = IN_FILE then						--| LOT 6H : UN CHEMIN EN LECTURE NE CHANGE PAS LE FICHIER
    raise IO_EXCEPTIONS.MODE_ERROR;
  end if;
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_SET_SIZE( FILE, LEOF );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
  VCB( VOL ).VTSK.FIN;

end	SET_SIZE;
	--------------------------------------------------------------------------------------------------------------


					----
	function				MODE				( FILE :in FILE_TYPE )
									return FILE_MODE
is
begin
  CONTROLE_FICHIER( FILE );
  return VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).MODE;

end	MODE;
	--------------------------------------------------------------------------------------------------------------


					----
	function				NAME				( FILE :in FILE_TYPE )
									return STRING_HDL
is
begin
  CONTROLE_FICHIER( FILE );
  return VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).NAME;

end	NAME;
	--------------------------------------------------------------------------------------------------------------


					----
	function				FORM				( FILE :in FILE_TYPE )
									return STRING_HDL
is
begin
  CONTROLE_FICHIER( FILE );
  return VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX ).FORM;

end	FORM;
	--------------------------------------------------------------------------------------------------------------


					-------
	function				IS_OPEN				( FILE :in FILE_TYPE )
									return BOOLEAN
is
begin
  return FILE.VOL /= 0;

end	IS_OPEN;
	--------------------------------------------------------------------------------------------------------------


					--------
	procedure				ALLOCATE				( FILE     :FILE_TYPE;
									  SIZE     :in out POSITIVE;
									  CONTIGUS :BOOLEAN:= FALSE )
is
  VOL		: constant VOLUME		:= FILE.VOL;
begin
  CONTROLE_FICHIER( FILE );
  EN_LIGNE( VOL );
  if VCB( VOL ).HVOL.all.all.T( FILE.IDX ).MODE = IN_FILE then
    raise IO_EXCEPTIONS.MODE_ERROR;
  end if;
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_ALLOCATE( FILE, SIZE, CONTIGUS );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
  VCB( VOL ).VTSK.FIN;

end	ALLOCATE;
	--------------------------------------------------------------------------------------------------------------


					----------
	procedure				FLUSH_FILE			( FILE :FILE_TYPE )
is
  VOL		: constant VOLUME		:= FILE.VOL;
begin
  CONTROLE_FICHIER( FILE );
  EN_LIGNE( VOL );
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_FLUSH( FILE );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
  VCB( VOL ).VTSK.FIN;

end FLUSH_FILE;
	--------------------------------------------------------------------------------------------------------------


					-----
	function				VOLOF				( FILE :FILE_TYPE )
									return VOLUME
is
begin
  return FILE.VOL;

end	VOLOF;
	--------------------------------------------------------------------------------------------------------------


                                                  ---------
          function				SAME_FILE				( F1, F2 :FILE_TYPE )
                                                                                          return BOOLEAN
is												--| LOT 6J : DEUX CHEMINS D'ACCES OUVERTS SUR LA MEME PARTIE
begin												--| (DONNEES OU RESSOURCES) DU MEME FICHIER. FAUX SI L'UN DES
  if F1.VOL = NO_VOLUME or else F1.VOL /= F2.VOL or else VOLS."="( VCB( F1.VOL ).HVOL, null ) then			--| DEUX N'EST PAS OUVERT. OPEN_RES_FILE S'EN SERT POUR NE PAS
    return FALSE;											--| OUVRIR DEUX FOIS UN FICHIER DE RESSOURCES
  end if;
  if NATURAL( F1.IDX ) > VOLS.GET_HANDLE_SIZE( VCB( F1.VOL ).HVOL )
     or else NATURAL( F2.IDX ) > VOLS.GET_HANDLE_SIZE( VCB( F1.VOL ).HVOL ) then
    return FALSE;
  end if;
  return VCB( F1.VOL ).HVOL.all.all.T( F1.IDX ).FLAGS( OPENED )
     and then VCB( F1.VOL ).HVOL.all.all.T( F2.IDX ).FLAGS( OPENED )
     and then VCB( F1.VOL ).HVOL.all.all.T( F1.IDX ).IFIL = VCB( F1.VOL ).HVOL.all.all.T( F2.IDX ).IFIL
     and then VCB( F1.VOL ).HVOL.all.all.T( F1.IDX ).DATAFORK = VCB( F1.VOL ).HVOL.all.all.T( F2.IDX ).DATAFORK;

end	SAME_FILE;
	--------------------------------------------------------------------------------------------------------------


                                                  --------------
          procedure				CLOSE_FILES_OF			( OWNER :NOYAU.TSK )
is												--| LOT 6K : FERME, SUR TOUS LES VOLUMES, LES CHEMINS D'ACCES
  V		: VOLUME			:= FIRST_VOLUME;						--| OUVERTS PAR LA TACHE OWNER (FCB.OUVREUR). LE SEGMENT LOADER
  I		: OFILE_NUMBER;									--| L'APPELLE A LA FIN D'UN PROGRAMME : UN FICHIER LAISSE OUVERT
  F		: FILE_TYPE;									--| RESTAIT OCCUPE (NI SUPPRIME NI RENOMME) JUSQU'A L'ARRET, ET
begin												--| CE QU'IL AVAIT RECU N'ETAIT REPORTE AU CATALOGUE QU'ALORS.
  if NOYAU."="( OWNER, NOYAU.NO_TSK ) then								--| CHAQUE CHEMIN EST ESSAYE UNE FOIS : S'IL NE SE FERME PAS
    return;											--| (VOLUME EJECTE), IL N'A PLUS DE PROPRIETAIRE ET RESTE
  end if;												--| COMME AVANT CE LOT
  while V /= NO_VOLUME loop
    if not VOLS."="( VCB( V ).HVOL, null ) then
      loop
        I := VCB( V ).HVOL.all.all.E.OPENFILES;
        while I /= 0 and then NOYAU."/="( VCB( V ).HVOL.all.all.T( I ).OUVREUR, OWNER ) loop
          I := VCB( V ).HVOL.all.all.T( I ).NEXT;
        end loop;
        exit when I = 0;
        VCB( V ).HVOL.all.all.T( I ).OUVREUR := NOYAU.NO_TSK;
        F := ( V, I );
        begin
          CLOSE( F );
        exception
          when others => null;
        end;
      end loop;
    end if;
    V := NEXT_VOL( V );
  end loop;

end	CLOSE_FILES_OF;
	--------------------------------------------------------------------------------------------------------------


					----------
	procedure				FILE_INPUT				( FILE :FILE_TYPE;
										  SIZE :POSITIVE;
										  A    :ADDRESS )
is
  VOL		: constant VOLUME		:= FILE.VOL;
begin
  CONTROLE_FICHIER( FILE );
  EN_LIGNE( VOL );
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_INPUT( FILE, SIZE, A );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
  VCB( VOL ).VTSK.FIN;

end	FILE_INPUT;
	--------------------------------------------------------------------------------------------------------------


					-----------
	procedure				FILE_OUTPUT				( FILE :FILE_TYPE;
										  SIZE :POSITIVE;
										  A    :ADDRESS )
is
  VOL		: constant VOLUME		:= FILE.VOL;
begin
  CONTROLE_FICHIER( FILE );
  EN_LIGNE( VOL );
  if VCB( VOL ).HVOL.all.all.T( FILE.IDX ).MODE = IN_FILE then						--| LOT 6H : PAS D'ECRITURE PAR UN CHEMIN EN LECTURE
    raise IO_EXCEPTIONS.MODE_ERROR;
  end if;
  VCB( VOL ).VTSK.ATT;
  begin
    SYNC_OUTPUT( FILE, SIZE, A );
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
  VCB( VOL ).VTSK.FIN;

end	FILE_OUTPUT;
	--------------------------------------------------------------------------------------------------------------



--|---------------------------------------------------------------------------------------------------------------------

				--  MOUVEMENTS DE DOSSIERS ET FICHIERS

--|---------------------------------------------------------------------------------------------------------------------


					-------------
	function				ACCESS_FOLDER			( PATH_NAME   :STRING;
									  FROM_FOLDER :FOLDER )
									return FOLDER
is
  FOLD		: FOLDER;
  NAM			: FILNAM;
  ELT_TYPE		: CAT_ELTTYPE;
  CLETROUVEE		: KTKEY;
  CL_1		: KTLEAF;
begin
  TRANSLATE( FROM_FOLDER, PATH_NAME, FOLD, NAM, ELT_TYPE );							--| DOSSIER CONTENANT L'ELEMENT DESIGNE, ET SON NOM
  CATTREES.BTFIND(	T		=> VCB( FOLD.VOL ).DSK_INFO.CATTREE,					--| SON ENREGISTREMENT BUREAU
			KEY		=> (DESK_REC, FOLD.ID, NAM),
			TROUVEE	=> CLETROUVEE,
			DATA		=> CL_1
			);
  if CL_1.DINFO.ELTYP /= FOLDER_ELT then								--| L'ELEMENT DESIGNE N'EST PAS UN DOSSIER
    raise IO_EXCEPTIONS.NAME_ERROR;
  end if;
  return ( FOLD.VOL, CL_1.DINFO.IFOL );									--| LE DOSSIER LUI-MEME

exception
  when CATTREES.LEAFNOTFOUND =>									--| ELEMENT INEXISTANT
    raise IO_EXCEPTIONS.NAME_ERROR;

end	ACCESS_FOLDER;
	--------------------------------------------------------------------------------------------------------------


					------
	procedure				RENAME				( OLD_NAME, NEW_NAME :STRING;
									  FROMFOLDER :FOLDER )
is
  FOLD		: FOLDER;
  NAM			: FILNAM;
  ELT_TYPE		: CAT_ELTTYPE;
begin
  if NEW_NAME'LENGTH = 0 or NEW_NAME'LENGTH > 31 then							--| LONGUEUR D'UN FILNAM
    raise IO_EXCEPTIONS.NAME_ERROR;
  end if;
  for I in NEW_NAME'RANGE loop
    if NEW_NAME( I ) = ':' then									--| UN NOM SIMPLE NE CONTIENT PAS LE SEPARATEUR DE CHEMIN
      raise IO_EXCEPTIONS.NAME_ERROR;
    end if;
  end loop;
  TRANSLATE( FROMFOLDER, OLD_NAME, FOLD, NAM, ELT_TYPE );							--| DOSSIER CONTENANT L'ELEMENT ET SON NOM ACTUEL
  declare
    VOL		: constant VOLUME	:= FOLD.VOL;
  begin
    VCB( VOL ).VTSK.ATT;
    SYNC_RENAME( FOLD, NAM, TYPES.COPY( NEW_NAME ) );
    VCB( VOL ).VTSK.FIN;
    CATALOGUE_CHANGE;							--| LOT 5E : LE BUREAU RELIRA SES FENETRES
  exception
    when others => VCB( VOL ).VTSK.FIN;									--| NE JAMAIS GARDER LE VERROU DU VOLUME SUR EXCEPTION
      raise;
  end;

end	RENAME;
	--------------------------------------------------------------------------------------------------------------


					--------
	procedure				CAT_MOVE				( NOM	   :STRING;
									  FROMFOLDER :FOLDER;
									  TOFOLDER   :FOLDER )
is
  FOLD		: FOLDER;
  NAM		: FILNAM;
  ELT_TYPE	: CAT_ELTTYPE;
begin
  TRANSLATE( FROMFOLDER, NOM, FOLD, NAM, ELT_TYPE );							--| DOSSIER CONTENANT L'ELEMENT ET SON NOM
  if TOFOLDER.VOL /= FOLD.VOL then									--| LE DEPLACEMENT SE FAIT DANS UN MEME VOLUME (badMovErr) :
    raise IO_EXCEPTIONS.USE_ERROR;									--| ENTRE VOLUMES, C'EST UNE COPIE
  end if;
  declare
    VOL	: constant VOLUME := FOLD.VOL;
  begin
    VCB( VOL ).VTSK.ATT;
    SYNC_CAT_MOVE( FOLD, NAM, TOFOLDER );
    VCB( VOL ).VTSK.FIN;
    CATALOGUE_CHANGE;							--| LOT 5E : LE BUREAU RELIRA SES FENETRES
  exception
    when others => VCB( VOL ).VTSK.FIN;									--| NE JAMAIS GARDER LE VERROU DU VOLUME SUR EXCEPTION
      raise;
  end;

end	CAT_MOVE;
	--------------------------------------------------------------------------------------------------------------


--|---------------------------------------------------------------------------------------------------------------------

				--  OPERATIONS SPECIALES VOLUMES

--|---------------------------------------------------------------------------------------------------------------------


					------------
	function				GET_VOL_INFO			( OFVOLUME :VOLUME )
									return VOL_INFO
is
  INFO	: VOL_INFO	:= VCB( OFVOLUME ).DSK_INFO.INFO;					--| LOT 5E : L'ETAT HORS LIGNE EST CELUI DU VOLUME MONTE
begin												--| (L'INFORMATION LUE SUR LE DISQUE NE LE PORTAIT PAS :
  INFO.FLAGS( IS_OFFLINE ) := VOLS."="( VCB( OFVOLUME ).HVOL, null )						--| LOT 6H : UN VOLUME DEMONTE (SA TABLE EST RENDUE) SE DIT HORS
                              or else VCB( OFVOLUME ).HVOL.all.all.E.FLAGS( IS_OFFLINE );				--| LIGNE : LE BUREAU INTERROGE ENCORE SON VOLUME DE DEMARRAGE
												--| APRES L'AVOIR JETE
  return INFO;

end	GET_VOL_INFO;
	--------------------------------------------------------------------------------------------------------------


					------------
	procedure				SET_VOL_INFO			( VI        :VOL_INFO;
									  FORVOLUME :VOLUME )
is
begin
  VCB( FORVOLUME ).DSK_INFO.INFO := VI;

end	SET_VOL_INFO;
	--------------------------------------------------------------------------------------------------------------


--|---------------------------------------------------------------------------------------------------------------------

				--  INFORMATION DES DOSSIERS ET FICHIERS

--|---------------------------------------------------------------------------------------------------------------------


					----------
	procedure				GET_F_INFO			( PATH_NAME   :STRING;
									  FROM_FOLDER :FOLDER;
									  FI 	    :in out FINFO )
is
  FOLD		: FOLDER;
  NAM		: FILNAM;
  ELT_TYPE	: CAT_ELTTYPE;
  CLETROUVEE	: KTKEY;
  CL_1		: KTLEAF;
begin
  TRANSLATE( FROM_FOLDER, PATH_NAME, FOLD, NAM, ELT_TYPE );
  CATTREES.BTFIND(	T	=> VCB( FOLD.VOL ).DSK_INFO.CATTREE,
		KEY	=> (DESK_REC, FOLD.ID, NAM),
		TROUVEE	=> CLETROUVEE,
		DATA	=> CL_1
		);
 FI := CL_1.DINFO;
exception
  when CATTREES.LEAFNOTFOUND =>									--| LOT 5F : ELEMENT ABSENT : NAME_ERROR (fnfErr), COMME
    raise IO_EXCEPTIONS.NAME_ERROR;									--| GET_CAT_INFO (L'EXCEPTION DU B-ARBRE S'ECHAPPAIT)

end	GET_F_INFO;
	--------------------------------------------------------------------------------------------------------------


					----------
	procedure				SET_F_INFO			( PATH_NAME :STRING;
									FROM_FOLDER :FOLDER;
									FI :FINFO )
is
  FOLD		: FOLDER;
  NAM		: FILNAM;
  ELT_TYPE	: CAT_ELTTYPE;
  CLETROUVEE	: KTKEY;
  ACTUEL		: KTLEAF;
begin
  TRANSLATE( FROM_FOLDER, PATH_NAME, FOLD, NAM, ELT_TYPE );
  CATTREES.BTFIND(	T	=> VCB( FOLD.VOL ).DSK_INFO.CATTREE,						--| LOT 6H : L'ENREGISTREMENT ACTUEL. FILES TIENT LE GENRE, LA
                    KEY	=> ( DESK_REC, FOLD.ID, NAM ),						--| VALENCE ET L'IDENTIFICATEUR : ILS SONT GARDES (L'APPELANT
                    TROUVEE	=> CLETROUVEE,								--| ECRIVAIT LE FINFO ENTIER : UNE VALENCE LUE AVANT UNE
                    DATA	=> ACTUEL									--| CREATION, OU UN IDENTIFICATEUR FAUX, PASSAIENT AU CATALOGUE)
		);
  if FI.ELTYP /= ACTUEL.DINFO.ELTYP then
    raise IO_EXCEPTIONS.USE_ERROR;
  end if;
  declare
    NOUVEAU	: KTLEAF		:= ( DESK_REC, FI );
  begin
    NOUVEAU.DINFO.VALENCE := ACTUEL.DINFO.VALENCE;
    case FI.ELTYP is
      when FILE_ELT	  => NOUVEAU.DINFO.IFIL := ACTUEL.DINFO.IFIL;
      when FOLDER_ELT => NOUVEAU.DINFO.IFOL := ACTUEL.DINFO.IFOL;
    end case;
    CATTREES.BTMODIFY (	T	=> VCB( FOLD.VOL ).DSK_INFO.CATTREE,
			KEY	=> ( DESK_REC, FOLD.ID, NAM ),
                              DATA	=> NOUVEAU
                      );
  end;
  CATALOGUE_CHANGE;								--| LOT 5E : TYPE, CREATEUR, LIEU : LE BUREAU RELIRA
exception
  when CATTREES.LEAFNOTFOUND =>									--| LOT 5F : ELEMENT ABSENT : NAME_ERROR (fnfErr), COMME
    raise IO_EXCEPTIONS.NAME_ERROR;									--| GET_CAT_INFO (L'EXCEPTION DU B-ARBRE S'ECHAPPAIT)

end	SET_F_INFO;
	--------------------------------------------------------------------------------------------------------------


					------------
	function				GET_CAT_INFO			( PATH_NAME   :STRING;
									  FROM_FOLDER :FOLDER;
									  INDEX	    :NATURAL := 0 )
									return CATINFO
is
  FOLD		: FOLDER;
  NAM		: FILNAM;
  ELT_TYPE	: CAT_ELTTYPE;
  THE_CATINFO	: CATINFO;
begin
  TRANSLATE( FROM_FOLDER, PATH_NAME, FOLD, NAM, ELT_TYPE );
  declare
    VOL		: constant VOLUME	:= FOLD.VOL;
  begin
    VCB( VOL ).VTSK.ATT;
    SYNC_GET_CAT_INFO( FOLD, NAM, ELT_TYPE, INDEX, THE_CATINFO );
    VCB( VOL ).VTSK.FIN;
  exception
    when others => VCB( VOL ).VTSK.FIN;									--| NE JAMAIS GARDER LE VERROU DU VOLUME SUR EXCEPTION
      raise;
  end;
  return THE_CATINFO;

end	GET_CAT_INFO;
	--------------------------------------------------------------------------------------------------------------


					------------
	procedure				SET_CAT_INFO			( PATH_NAME :STRING;
									  FROM_FOLDER :FOLDER;
									  THE_CATINFO :CATINFO )
is
  FOLD		: FOLDER;
  NAM		: FILNAM;
  ELT_TYPE	: CAT_ELTTYPE;
begin
  TRANSLATE( FROM_FOLDER, PATH_NAME, FOLD, NAM, ELT_TYPE );
  declare
    VOL		: constant VOLUME	:= FOLD.VOL;
  begin
    VCB( VOL ).VTSK.ATT;
    SYNC_SET_CAT_INFO ( FOLD, NAM, ELT_TYPE, THE_CATINFO );
    VCB( VOL ).VTSK.FIN;
    CATALOGUE_CHANGE;										--| LOT 6H : UN INDICATEUR A CHANGE, LE BUREAU RELIRA
  exception
    when others => VCB( VOL ).VTSK.FIN;
      raise;
  end;
end	SET_CAT_INFO;
	--------------------------------------------------------------------------------------------------------------


begin

  for I in VCB'range loop
    VCB( I ).NEXT := I - 1;
  end loop;

  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_FILES ) := FILES_TOC'ADDRESS;					--| PORTER L'ADRESSE DE TOC FILES DANS LA TABLE DES TOCS DU SYSTEME
  end if;

--======================================================================================================================
end	IMPL;
