with TEXT_IO; use TEXT_IO;
with DISPATCH, UNCHECKED_CONVERSION, DEPENDANCES_MACHINE;

separate( MEMORY )
--============================================================================================================

		package body	IMPL		is

--============================================================================================================

		-- SPECIFICATIONS DE ROUTINES POUR INCLUSION DANS LA TABLE D APPEL

  procedure NEW_ZONE		( HEAP_SIZE :SBYTES;					--| (0)
       				  STACK_SIZE :SBYTES := 0; MASTERS :LONG := 0;
       				  P_GROW_ZONE :ADDRESS := NULL_ADDRESS );
  procedure MORE_MASTERS;									--| (1)
  
  function  GET_ZONE							return ZONE;	--| (2)
  procedure SET_ZONE		( Z :ZONE );						--| (3)
  function  SYSTEM_ZONE							return ZONE;	--| (4)
  function  ORIG_ZONE							return ZONE;	--| (5)
   
  function  NEW_EMPTY_HANDLE							return HDL;	--| (6)
  function  NEW_HANDLE		( NB_BITS :LONG )				return HDL;	--| (7)
  procedure DISPOS_HANDLE		( H :in out HDL);						--| (8)
  function  GET_HANDLE_SIZE		( H :HDL )				return SBYTES;	--| (9)
  procedure SET_HANDLE_SIZE		( H :HDL; NB_BITS :LONG );						--| (10) LOT 6A : H EN MODE IN, COMME LA SPECIFICATION
  function  HANDLE_ZONE		( H :HDL )				return ZONE;	--| (11)
  function  RECOVER_HANDLE		( P :PTR )				return HDL;	--| (12)
  procedure REALLOC_HANDLE		( H :HDL; NB_BITS :LONG );					--| (13)

  function  NEW_PTR			( NB_BITS :LONG; Z :ZONE := GET_ZONE )		return PTR;	--| (14)
  procedure DISPOS_PTR		( P :PTR );						--| (15)
  function  GET_PTR_SIZE		( P :PTR )				return LONG;	--| (16)
  procedure SET_PTR_SIZE		( P :PTR; NB_BITS :LONG );					--| (17)
  function  PTR_ZONE		( P :PTR )				return ZONE;	--| (18)
  
  function  FREE_MEM		( Z :ZONE := GET_ZONE )			return SBYTES;	--| (19)
  function  MAX_BLOCK		( Z :ZONE := GET_ZONE )			return LONG;	--| (20)
  procedure MAX_MEM			( NB_BITS :out LONG;
				  Z :ZONE := GET_ZONE );					--| (21)
  function  COMPACT_MEM		( NB_BITS :LONG; Z :ZONE := GET_ZONE )		return LONG;	--| (22)
  procedure RESRV_MEM		( NB_BITS :LONG; Z :ZONE := GET_ZONE );				--| (23)
  procedure PURGE_SPACE		( TOTAL, CONTIG :out LONG;
				  Z :ZONE := GET_ZONE );					--| (24)
  procedure PURGE_MEM		( NB_BITS :LONG; Z :ZONE := GET_ZONE );				--| (25)
  procedure EMPTY_HANDLE		( H :in out HDL );						--| (26)
  
  function  TOP_MEM								return PTR;	--| (27)
  procedure MOVE_HHI		( H :HDL );						--| (28)
  function  GZ_SAVE_HND							return HDL;		--| (29) LOT 6A


--|	REMPLIR ICI LA TABLE DE SAUT DE MEMORY DONT L'ADRESSE SERA PLACEE DANS LA TABLE ADRS_TOC DE DISPATCH

  MEMORY_TOC	:constant DISPATCH.TOC ( 0..29 ) := (							--| TABLE DE SAUT
		 0 => IMPL.NEW_ZONE'ADDRESS,		 1 => IMPL.MORE_MASTERS'ADDRESS,
		 2 => IMPL.GET_ZONE'ADDRESS,		 3 => IMPL.SET_ZONE'ADDRESS,
		 4 => IMPL.SYSTEM_ZONE'ADDRESS,	 5 => IMPL.ORIG_ZONE'ADDRESS,
		 6 => IMPL.NEW_EMPTY_HANDLE'ADDRESS,	 7 => IMPL.NEW_HANDLE'ADDRESS,
		 8 => IMPL.DISPOS_HANDLE'ADDRESS,	 9 => IMPL.GET_HANDLE_SIZE'ADDRESS,
		10 => IMPL.SET_HANDLE_SIZE'ADDRESS,	11 => IMPL.HANDLE_ZONE'ADDRESS,
		12 => IMPL.RECOVER_HANDLE'ADDRESS,	13 => IMPL.REALLOC_HANDLE'ADDRESS,
		14 => IMPL.NEW_PTR'ADDRESS,		15 => IMPL.DISPOS_PTR'ADDRESS,
		16 => IMPL.GET_PTR_SIZE'ADDRESS,	17 => IMPL.SET_PTR_SIZE'ADDRESS,
		18 => IMPL.PTR_ZONE'ADDRESS,		19 => IMPL.FREE_MEM'ADDRESS,
		20 => IMPL.MAX_BLOCK'ADDRESS,		21 => IMPL.MAX_MEM'ADDRESS,
		22 => IMPL.COMPACT_MEM'ADDRESS,	23 => IMPL.RESRV_MEM'ADDRESS,
		24 => IMPL.PURGE_SPACE'ADDRESS,	25 => IMPL.PURGE_MEM'ADDRESS,
		26 => IMPL.EMPTY_HANDLE'ADDRESS,	27 => IMPL.TOP_MEM'ADDRESS,
                    28 => IMPL.MOVE_HHI'ADDRESS,		29 => IMPL.GZ_SAVE_HND'ADDRESS			--| LOT 6A
		);


  BP_HDR_SBYTES		: constant SBYTES	:= BP_HDR'SIZE / STORAGE_UNIT;		--| TAILLE DE L'ENTETE DE BLOC EN UNITES DE STOCKAGE

  HDRS_IN_RAM		: constant SHDRS	:= SHDRS(
      			 ( SBYTES( DEPENDANCES_MACHINE.RAM_SIZE )
      			   - (ZONE_HDR'SIZE + STORAGE_UNIT-1) / STORAGE_UNIT
         			 ) / BP_HDR_SBYTES		);				--| NOMBRE D'ENTETES DANS LA ZONE RAM

  subtype RAM_BLOC		is ZONE_REC( IHDR( HDRS_IN_RAM ) );				--| SOUS TYPE DU BLOC DE RAM (SERT POUR ALLOCATION SI CONTEXTE OS ENGLOBANT)
  RAM			: RAM_BLOC;						--| LA ZONE ORIGINE AVEC LAQUELLE TOUTE LA RAM EST GEREE
  for RAM use at DEPENDANCES_MACHINE.RAM_BASE;					--| PLAQUER SUR LE DEBUT DE RAM


  function  TO_A_BP_HDR 	is new UNCHECKED_CONVERSION( HDL, A_BP_HDR );
  function  TO_HDL	 	is new UNCHECKED_CONVERSION( A_BP_HDR, HDL );
       
   


  
  QUOTA_DEFAUT		: constant LONG		:= 32;
   
  MIN_STACK		: constant LONG		:=  16 * 1024;			--| 16 KO POUR LA PILE MINIMALE
  MIN_TAS			: constant LONG		:= 128 * 1024;			--| TAILLE PAR DEFAUT DU TAS APPLICATION 256 KO
   
  procedure BLOCK_MOVE ( Z :ZONE; ISRC, IDST :IHDR; COUNT :SHDRS );				--| PROCEDURE DE COPIE D ENTETES

  procedure VALIDATION_ZONE	( Z :ZONE; MSg :STRING );					--| POUR DEVERMINAGE
  DEBUG			: BOOLEAN			:= TRUE;

--::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
										--| TAILLE EN NB_BITS CONVERTIE EN UNITES DE STOCKAGE (OCTETS) CONTENANT LES BITS
	function		S_IN_BYTES	( BIT_COUNT :LONG ) return SBYTES is

--__________________________________________________________________________________________________
begin
  return SBYTES( (BIT_COUNT + STORAGE_UNIT-1) / STORAGE_UNIT );				--| ARRONDI AU NOMBRE SUPERIEUR
end	S_IN_BYTES;
pragma INLINE( S_IN_BYTES );
--__________________________________________________________________________________________________


--::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
										--| TAILLE EN UNITES DE STOCKAGE (OCTETS) CONVERTIE EN NB ENTETES CONTENANT LES OCTETS
	function		S_IN_HDRS		( BYTE_COUNT :SBYTES ) return SHDRS is

--__________________________________________________________________________________________________
begin 
  return SHDRS( (BYTE_COUNT + BP_HDR_SBYTES-1) / BP_HDR_SBYTES );				--| LA TAILLE EST ARRONDIE AU NOMBRE SUPERIEUR
end	S_IN_HDRS;
pragma INLINE( S_IN_HDRS );
--__________________________________________________________________________________________________


--|-------------------------------------------------------------------------------------------------

--|-------------------------------------------------------------------------------------------------
--|		FUNCTION HDR_OF_PTR			--| UN PTR POINTE SUR DES DONNEES (POUR PERMETTRE LA DOUBLE INDIRECTION) L'ENTETE EST AVANT
function HDR_OF_PTR ( P :PTR ) return A_BP_HDR is
  function TO_ABP_HDR	is new UNCHECKED_CONVERSION ( ADDRESS, A_BP_HDR );
begin 
  return TO_ABP_HDR( OFFSET_ADDRESS( P , INT(-BP_HDR'SIZE/STORAGE_UNIT) ) );		--| RETOURNER L'ACCES À L'ENTETE JUSTE AVANT LE PTR
end HDR_OF_PTR; 
pragma INLINE( HDR_OF_PTR );
--|-------------------------------------------------------------------------------------------------
--|		FUNCTION "+"			--| AUTORISE L'ADDITION D'UN DECALAGE DE TAILLE EN NB D'ENTETES SUR UN INDICE
function "+" ( I :IHDR; T :SHDRS ) return IHDR is
begin 
  return I + IHDR(T);
end "+";
-- pragma INLINE ( "+" ); 
--|-------------------------------------------------------------------------------------------------
--|		FUNCTION "-"			--| AUTORISE LA SOUSTRACTION D'UN DECALAGE DE TAILLE EN NB D'ENTETES SUR UN INDICE
function "-" ( I :IHDR; T :SHDRS) return IHDR is
begin 
  return I - IHDR(T);
end "-";
-- pragma INLINE ( "-" ); 
--|-------------------------------------------------------------------------------------------------
--|		FUNCTION S_IN_BITS			--| TAILLE EN NB D ENTETES CONVERTIE EN NB_BITS
function S_IN_BITS ( T :SHDRS) return LONG is
begin 
  return LONG(T) * LONG( BP_HDR_SBYTES) * STORAGE_UNIT;			--| NB DE HDRS FOIS OCTETS PAR HDR FOIS BITS PAR UNITE DE STOCKAGE
end S_IN_BITS;
pragma INLINE ( S_IN_BITS );
--|-------------------------------------------------------------------------------------------------
--|		FUNCTION S_IN_BITS			--| TAILLE EN UNITES DE STOCKAGE CONVERTIE EN NB_BITS
function S_IN_BITS ( C :SBYTES) return LONG is
begin 
  return LONG(C) * STORAGE_UNIT;				--| NB OCTETS FOIS BITS PAR UNITE DE STOCKAGE
end S_IN_BITS;
pragma INLINE ( S_IN_BITS ); 
--|-------------------------------------------------------------------------------------------------
--|		FUNCTION S_IN_BYTES			--| TAILLE EN NB ENTETES CONVERTIE EN UNITES DE STOCKAGE
function S_IN_BYTES ( T :SHDRS ) return SBYTES is
begin 
  return SBYTES(T) * BP_HDR_SBYTES;				--| NB HDRS FOIS UNITES DE STOCKAGE PAR HDR
end S_IN_BYTES;
pragma INLINE ( S_IN_BYTES ); 
--|-------------------------------------------------------------------------------------------------
--|		FUNCTION S_IN_HDRS			--| TAILLE EN NB DE BITS CONVERTIE EN NB ENTETES CONTENANT LES BITS
function S_IN_HDRS( NB_BITS :LONG ) return SHDRS is
begin 
  return SHDRS( (NB_BITS + BP_HDR'SIZE -1) / BP_HDR'SIZE );			--| ARRONDI AU NOMBRE SUPERIEUR
end S_IN_HDRS;
pragma INLINE ( S_IN_HDRS ); 
--|-------------------------------------------------------------------------------------------------
   
--|-------------------------------------------------------------------------------------------------
--|	INITIALIZATION AND ALLOCATION
--|-------------------------------------------------------------------------------------------------
   
--|-------------------------------------------------------------------------------------------------
procedure UPD_FREE_BYTES ( Z :ZONE; FREED_HDRS :SHDRS ) is			--| AJOUTE ESPACE LIBRE EN UNITES DE STOCKAGE AU CHAMP DE ZONE CBFREE
begin Z.all.EZ.CBFREE := Z.all.EZ.CBFREE + S_IN_BYTES( FREED_HDRS ); end UPD_FREE_BYTES;
pragma INLINE ( UPD_FREE_BYTES );
--|-------------------------------------------------------------------------------------------------
--|                 PROCEDURE ERREUR                        --| LOT 6A : L'ERREUR EST NOTEE DANS ERR PUIS LEVEE (ERR := ... NE FAISAIT RIEN, LE TRAITEMENT CONTINUAIT)
procedure ERREUR ( CODE :EXCEPTION_CODE ) is
begin
  ERR := CODE;
  if CODE = MEMORY_FULL then
    raise STORAGE_ERROR;										--| PLUS DE PLACE : LA ZONE ET LE BLOC SONT LAISSES INTACTS
  end if;
  raise CONSTRAINT_ERROR;										--| MAUVAIS USAGE : POIGNEE NULLE, BLOC LIBRE, ZONE ABIMEE...
end ERREUR;
--|-------------------------------------------------------------------------------------------------
--|                 PROCEDURE RECADRE_IALLOC                --| LOT 6A : IALLOC NE DOIT PAS TOMBER DANS UN BLOC REFAIT SUR [DEBUT, FIN[ (FUSION, AGRANDISSEMENT)
procedure RECADRE_IALLOC ( Z :ZONE; DEBUT, FIN :IHDR ) is
begin
  if Z.all.EZ.IALLOC > DEBUT and Z.all.EZ.IALLOC < FIN then							--| SINON LA RECHERCHE SUIVANTE PARTAIT D'UNE FAUSSE EN-TETE, AU
    Z.all.EZ.IALLOC := DEBUT;										--| MILIEU DES DONNEES D'UN BLOC (ET POUVAIT Y ECRIRE)
  end if;
end RECADRE_IALLOC;
--|-------------------------------------------------------------------------------------------------
--|		PROCEDURE GAIN_PAR_COMPACTION		--| CHERCHE REQUIS ENTETES PAR COMPACTION DE LA ZONE Z
procedure GAIN_PAR_COMPACTION ( NEED :SHDRS; Z :ZONE; ABV :out IHDR; REAL_COMPACT :BOOLEAN; GAIN :out SHDRS ) is
  F		:IHDR	:= 1;		--| FRONT DE COMPACTION
  IBV, GND		:IHDR;			--| INDICE BLOC VIDE, PLANCHER
  CUR_BLK_SIZE, CHAMBER_SIZE	:SHDRS;
  MAX_CHAMBER		:SHDRS	:= 0;			--| LOT 5D : INITIALISE (SINON GAIN ALEATOIRE A LA PREMIERE COMPACTION REELLE)
  H		:A_BP_HDR;
  BLK		:CORPSZONE renames Z.all.CZ;		--| ALLEGE L'ECRITURE DES REFERENCES DE BLOCS PAR LEUR ENTETE

  procedure UPDATE_GND is
  begin
    if REAL_COMPACT then						--| EN CAS DE COMPACTION EFFECTIVE, LA CHAMBRE HAUTE CHANGE DE TAILLE (ELLE CUMULE L'ESPACE LIBERE PAR LA COMPACTION VERS LE BAS)
      BLK(GND):= (									--| LOT 5D : UN EN-TETE LIBRE COMPLET. APRES UN DEPLACEMENT, GND TOMBE SUR L'ANCIENNE EN-TETE DU BLOC
			TYP		=> FREE_BLK,						--| DESCENDU (RELOGEABLE) OU DANS SES DONNEES ; SEULE LA TAILLE Y ETAIT ECRITE : LA CHAMBRE RESTAIT
			PHY_HSIZE		=> CHAMBER_SIZE,						--| "PRISE" ET LA COMPACTION SUIVANTE LA DEPLACAIT EN RECRIVANT LE POINTEUR MAITRE DU BLOC DESCENDU
			ATTRS		=> (others => FALSE),
			ESPACE_VIDE	=> 0,
			Z		=> null,
			H_NEXT_FREE	=> null,
			ADATA		=> NULL_ADDRESS
			);
    end if;
    if CHAMBER_SIZE > MAX_CHAMBER then MAX_CHAMBER:= CHAMBER_SIZE; end if;		--| METTRE A JOUR LE GAIN MAX LE CAS ECHEANT
  end;
      
begin
ROOM_FIND:
  loop
    while (BLK(F).TYP /= FREE_BLK) and then (F < Z.all.EZ.ILIMIT) loop		--| CHERCHER UN BLOC LIBRE
      F := F + BLK(F).PHY_HSIZE;				--| MONTER LE FRONT
    end loop;
    GND := F; IBV := F; CHAMBER_SIZE := 0;			--| ON A TROUVE UN BLOC LIBRE OU BIEN ON EST AU DELA DE LA FIN DE ZONE, MARQUER LE BAS DE LA CHAMBRE COMMENCEE, INITIALISER LE HAUT ET LE VIDE DE CHAMBRE
ROOM_COMPACT:
    loop					--| TRAITER DE FAÇON REPETITIVE LE BLOC DE FRONT DE COMPACTION (LIBRE AU DEBUT)
      if F >= Z.all.EZ.ILIMIT then				--| LE BLOC DE FRONT DEPASSE LA FIN DE ZONE
        IBV:= 0; 
        exit ROOM_FIND;
      end if;
      CUR_BLK_SIZE := BLK(F).PHY_HSIZE;				--| PRENDRE LA TAILLE ET LES QUALITES DU FRONT DE COMPACTION
      if BLK(F).TYP = FREE_BLK then				--| LE BLOC DE FRONT EST LIBRE
        CHAMBER_SIZE := CHAMBER_SIZE + CUR_BLK_SIZE;			--| LE GAIN DE CHAMBRE EST AUGMENT
        exit ROOM_FIND when CHAMBER_SIZE >= NEED and REAL_COMPACT;		--| SI LA PLACE EST SUFFISANTE ET LA COMPACTION EST EFFECTIVE, ON TERMINE
      elsif BLK(F).TYP = FIX_BLK then				--| LE BLOC DE FRONT EST FIXE, ON TAPE UN PLAFOND
        if CHAMBER_SIZE /= 0 then UPDATE_GND; end if;			--| METTRE A JOUR LE BLOC PLANCHER
        exit ROOM_COMPACT;
      else					--| LE BLOC DE FRONT EST MOBILE (MAIS PEUT ETRE VERROUILLE, DONC FIXE)
        H := BLK(F).H_NEXT_FREE;				--| AINSI, ALLER REGARDER LE POINTEUR MAITRE
        if H.all.ATTRS(LOCKED) then				--| LE BLOC EST VERROUILLE, DONC FIXE
          if CHAMBER_SIZE /= 0 then UPDATE_GND; end if;			--| METTRE A JOUR LE BLOC GROUND
          exit ROOM_COMPACT;
        end if;
        if REAL_COMPACT then				--| LE BLOC EST EFFECTIVEMENT MOBILE ET L'ON COMPACTE REELLEMENT
          H.all.ADATA := PTR( Z.all.CZ(GND + SHDRS(1))'ADDRESS );		--| MODIFIER L'ADRESSE DU POINTEUR MAITRE VERS LE BLOC QUE L'ON VA DEPLACER
          BLOCK_MOVE( Z, F, GND, CUR_BLK_SIZE );			--| DEPLACER LES DONNEES DU BLOC
          GND := GND + CUR_BLK_SIZE;				--| MONTER LE SOL DE LA CHAMBRE COMPACTEE AU DESSUS DU BLOC DESCENDU
          IBV := GND;				--| POINTE LE BLOC VIDE EN HAUT DE CHAMBRE
        end if;
      end if;
      F:= F + CUR_BLK_SIZE;				--| MONTER LE FRONT D'EXPLORATION DE COMPACTION
    end loop ROOM_COMPACT;
    F := F + BLK(F).PHY_HSIZE;				--| MONTER LE FRONT
  end loop ROOM_FIND;

  if CHAMBER_SIZE /= 0 then UPDATE_GND; end if;			--| METTRE A JOUR LE BLOC GROUND
  Z.all.EZ.IALLOC := IBV; GAIN := MAX_CHAMBER;	ABV := IBV;		--| MENTIONNER LE BLOC FAVORABLE, RETOURNER LE MEILLEUR GAIN
end GAIN_PAR_COMPACTION;
--|-------------------------------------------------------------------------------------------------
--|		PROCEDURE PURGE_BLOC
procedure PURGE_BLOC ( Z :ZONE; H :A_BP_HDR; B :IHDR ) is
begin
  Z.all.CZ(B) := (					--| LE BLOC CONCERNE DEVIENT LIBRE
            	TYP	=> FREE_BLK,
            	PHY_HSIZE	=> Z.all.CZ(B).PHY_HSIZE,
            	ATTRS	=> (others => FALSE),
            	ESPACE_VIDE	=> 0,
            	Z	=> null,
            	H_NEXT_FREE	=> null,
            	ADATA	=> NULL_ADDRESS
            	);
         H.all.ADATA := NULL_ADDRESS;				--| ET LA POIGNEE EST VIDEE (LE BLOC MAITRE DE B PREND UN ADATA NUL)
end PURGE_BLOC;
--|-------------------------------------------------------------------------------------------------
--|		PROCEDURE GAIN_PAR_PURGE
procedure GAIN_PAR_PURGE ( NEED :SHDRS; Z :ZONE; BV :out IHDR; CONTIG :out SHDRS; PURGER :BOOLEAN; GAGNE :out SHDRS ) is
  B, F		:IHDR	:= 1;
  GAIN, CUMUL, CUMUL_MAX	:SHDRS	:= 0;
  T		:SHDRS;
  H		:A_BP_HDR;
  G		:HDR_TYP;
  BLK		:CORPSZONE renames Z.all.CZ;
begin
TRAITE_BLOC:
  loop
    G := BLK(F).TYP;  T := BLK(F).PHY_HSIZE;			--| PRENDRE QUALITES ET TAILLE DU BLOC
    if G = FREE_BLK then				--| UN BLOC LIBRE EST LE DEBUT D'UN EVENTUEL ESPACE CONTIGU
      CUMUL := CUMUL + T;
      if CUMUL >= NEED and PURGER then				--| SI PURGE EFFECTIVE, ON S'ARRETE DES QU'UN CONTIGU DE TAILLE REQUISE EST OBTENU
        BV := B; CONTIG := CUMUL; 
        goto FIN;
      end if;
      goto OK;
    elsif G = REL_BLK then				--| SI LE BLOC EST MOBILE
      H := BLK(F).H_NEXT_FREE;				--| POINTER LE PM ET PRENDRE SES QUALITES
      if not( H.all.ATTRS(LOCKED) ) and H.all.ATTRS(PURGEABLE) then		--| LE MOBILE EST NON VERROUILLE ET PURGEABLE
        GAIN := GAIN + T; 
        if PURGER then PURGE_BLOC ( Z, H, F ); end if;			--| AUGMENTER LE GAIN, LIBERER LE BLOC ET LA POIGNEE SI L'ON PURGE EFFECTIVEMENT
        CUMUL := CUMUL + T;										--| LOT 6A : LE BLOC PURGE PREND PART A L'ESPACE CONTIGU (IL ETAIT
        if CUMUL >= NEED and PURGER then								--| COMPTE COMME UN BLOC FIXE, SANS RAMENER LE CUMUL A ZERO)
          BV := B; CONTIG := CUMUL;
          goto FIN;
        end if;
        goto OK;
      end if;
    end if;
<<FIX>>					--| LE BLOC EST FIXE OU VERROUILLE OU NON PURGEABLE
    if CUMUL > CUMUL_MAX then CUMUL_MAX := CUMUL; end if;			--| METTRE A JOUR LE CUMUL MAX AU BESOIN
    exit TRAITE_BLOC when F >= Z.all.EZ.ILIMIT;			--| LE BLOC FIXE RENCONTRE EST LE BLOC MINIMAL DE FIN DE ZONE
    B := F + T;					--| MONTER LA BASE AU DESSUS DU FRONT
    CUMUL := 0;					--| LE CUMUL REPART A 0 A LA SUITE D'UN BLOC FIXE
<<OK>>
    F := F + T;					--| MONTER LE FRONT
  end loop TRAITE_BLOC;
      
  CONTIG := CUMUL_MAX; BV := 0;				--| RETOURNER LE CUMUL MAXIMAL, PAS DE BLOC DE BASE SATISFAISANT POUR REQUIS
 <<FIN>>
  if PURGER then UPD_FREE_BYTES ( Z, GAIN ); end if;							--| LOT 6A : SEULEMENT SI L'ON A PURGE (PURGE_SPACE, QUI NE FAIT QUE MESURER, GONFLAIT CBFREE)
  GAGNE := GAIN;					--| DANS TOUS LES CAS DONNER LE GAIN TOTAL OU SUFFISANT POUR REQUIS
end GAIN_PAR_PURGE;
--|-------------------------------------------------------------------------------------------------
--|		FUNCTION PHY_HSIZE
function PHY_HSIZE ( REQ_BITS :LONG ) return SHDRS is			--| TAILLE PHYSIQUE (HDR + CONTENU) D UN BLOC POUR REQ_BITS
begin 
  return S_IN_HDRS ( REQ_BITS ) + 1;				--| TAILLE ARRONDIE VERS LE HAUT EXPRIMEE EN NOMBRE D'ENTETES (CELLES DE L'ESPACE REQUIS PLUS L'ENTETE REELLE)
end PHY_HSIZE;
pragma INLINE ( PHY_HSIZE ); 
--|-------------------------------------------------------------------------------------------------
function ALLOCATION_DE_BLOC ( BESOINENBITS :LONG; H :A_BP_HDR; Z :ZONE ) return IHDR is	--| ALLOUE UN BLOC POUR BESOINENBITS POUR LE MAITRE H EVENTUEL EN ZONE Z ET RETOURNE SON INDICE IHDR
  TB, TD	:SHDRS;
  B, IBDATA	:IHDR;
  G	:HDR_TYP;
  VIDEENFIN	:UBYTE;
  BLK	:CORPSZONE renames Z.all.CZ;

  idbg	:IHDR	:= 1;	-- pour debug script gdb temporaire

  --| - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  --|		PROCEDURE TROU_DE_BLOCS_LIBRES		--| CHERCHE REQUIS ENTETES EN BLOCS LIBRES CONTIGUS DANS LA ZONE Z, RETOURNE DISPOS (NOMBRE D'ENTETES DISPONIBLES)
  procedure TROU_DE_BLOCS_LIBRES( REQUIS :SHDRS; Z :ZONE; DISPO :out SHDRS; ITROU :out IHDR ) is
    TAILLE		:SHDRS;
    IALLOC		:IHDR:= Z.all.EZ.IALLOC;
    B, F		:IHDR;			--| BAS ET FRONT
    BLK		:CORPSZONE renames Z.all.CZ;		--| ALLEGE L'ECRITURE DES REFERENCES DE BLOCS PAR LEUR ENTETE
  begin
TENTATIVE_RECHERCHE:				--| DEUX TENTATIVES (L'UNE DE L'ALLOC, LA SECONDE DU DEBUT SI LA PREMIERE ECHOUE)
    loop					--| D'ABORD CHERCHER UN TROU (BLOC LIBRE
      B := IALLOC;					--| BLOC LE PLUS PROPRE A ETRE ALLOUE A LA SUITE DES OPERATIONS ANTERIEURES
      if B = 0 then B:= 1; end if;				--| S'IL N'Y EN A PAS, PRENDRE LE PREMIER DE LA ZONE
CHERCHE_LIBRE:
      loop					--| LOT 5D : PARCOURIR LES BLOCS, MESURER CHAQUE TROU LIBRE RENCONTRE, S'ARRETER AU PREMIER ASSEZ GRAND
        if B >= Z.all.EZ.ILIMIT then 
          goto FIN_TENTATIVE; end if;				--| SI LE BLOC COURANT EST PASSE AU DELA DU BLOC DE FIN DE ZONE FIN DE L'ESSAI
        TAILLE := BLK(B).PHY_HSIZE;				--| LA TAILLE DU TROU SERA CELLE DE BAS SI LE BLOC EST EFFECTIVEMENT LIBRE
        if BLK(B).TYP = FREE_BLK then				--| LE COURANT EST LIBRE
CUMUL_TROUS:
          loop				--| BOUCLER POUR CUMULER LES LIBRES CONSECUTIFS
            F := B + TAILLE;			--| INDICE DU BLOC ANTICIPE DANS FRONT
            exit when F >= Z.all.EZ.ILIMIT or else BLK(F).TYP /= FREE_BLK;	--| LE BLOC SUIVANT DEPASSE LA FIN DE ZONE OU EST NON LIBRE, LE TROU NE VA PAS PLUS LOIN
            TAILLE := TAILLE + BLK(F).PHY_HSIZE;		--| LE BLOC SUIVANT EST LIBRE, ACCROITRE LA TAILLE REPEREE, TRAITER LE BLOC LIBRE SUIVANT
          end loop CUMUL_TROUS;
          BLK(B).PHY_HSIZE:= TAILLE;			--| RETAILLER LE BLOC BASE DU TROU
          if TAILLE >= REQUIS then									--| LOT 6A : A LA TAILLE EXACTE AUSSI
            goto FIN; end if;			--| ON A TROUVE ASSEZ DE PLACE, ESSAI REUSSI
        end if;					--| TROU TROP PETIT OU BLOC PRIS : CONTINUER APRES LUI
        B:= B + TAILLE;				--| PASSER AU BLOC SUIVANT ET REESSAYER
      end loop CHERCHE_LIBRE;
 <<FIN_TENTATIVE>>					--| L'ESSAI A ECHOUE
      exit TENTATIVE_RECHERCHE when IALLOC = 0;			--| ON AVAIT ESSAYE DU DEBUT, ON SORT SUR ECHEC
      IALLOC := 0;					--| SINON ON FAIT UN SECOND ESSAI DU DEBUT
    end loop TENTATIVE_RECHERCHE;
    B := 0;					--| C'ETAIT L'ESSAI DU DEBUT DE LA ZONE, ECHEC TOTAL, ON RETOURNERA NIL
 <<FIN>>					--| FIN DES TENTATIVES DE TROUVER UN TROU DE BLOCS LIBRES
    Z.all.EZ.IALLOC := B; DISPO := TAILLE; ITROU := B;			--| MENTIONNER LE ALLOCPTR, LA TAILLE ET LE LIEU DU TROU EVENTUELLEMENT TROUVE
  end TROU_DE_BLOCS_LIBRES;
  --| - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  --|		PROCEDURE TROU_PAR_TOUS_MOYENS		--| ESSAYE DE TROUVER REQUIS ENTETES LIBRES PAR TOUS LES MOYENS POSSIBLES
  procedure TROU_PAR_TOUS_MOYENS ( NEED :SHDRS; AVAIL :out SHDRS; Z :ZONE; ITROU :out IHDR ) is
    B, BV	:IHDR;
    GAIN, CONTIG	:SHDRS;
    BYTE_NEED	:SBYTES;
  begin
    GAIN_PAR_COMPACTION ( NEED, Z, B, TRUE, GAIN );			--| QUE GAGNONS NOUS PAR COMPACTION EFFECTIVE
    if GAIN >= NEED then 
      goto FIN; end if;				--| ASSEZ D'ESPACE, C'EST BON
    GAIN_PAR_PURGE ( NEED, Z, BV, CONTIG, TRUE, GAIN );			--| PRENDRE LE GAIN PAR PURGE
    if BV /= 0 then											--| LOT 6A : LA PURGE A FAIT UN TROU CONTIGU ASSEZ GRAND : C'EST LUI
      B := BV; GAIN := CONTIG;									--| (ON RENDAIT LE GAIN TOTAL ET LE BLOC DE LA COMPACTION, NUL)
      goto FIN; end if;
    if GAIN /= 0 then										--| LOT 6A : DES BLOCS PURGES EPARS : COMPACTER DE NOUVEAU
      GAIN_PAR_COMPACTION ( NEED, Z, B, TRUE, GAIN );
      if GAIN >= NEED then
        goto FIN; end if;
    end if;

    if Z.all.EZ.ARGP /= NULL_ADDRESS then								--| LOT 6A : LA RGP, QU'IL Y AIT EU UN GAIN PAR PURGE OU NON
      loop
        BYTE_NEED:= S_IN_BYTES( NEED );				--| DEMANDE A LA RGP EN NB D'UNITES DE STOCKAGE
        declare
          function RGP ( NEED :SBYTES ) return SBYTES;			--| PROFIL DE LA RGP
          pragma INTERFACE ( ADA, RGP );			--| INTERFACER
          for RGP use at Z.all.EZ.ARGP;			--| ADRESSE D ICELLE
        begin
          GAIN:= S_IN_HDRS( RGP( BYTE_NEED ) );			--| CONVERTIR LE GAIN DE LA RGP APPELEE EN NB D'ENTETES
        end;
        if GAIN = 0 then 
          goto ECHEC; end if;				--| PASSAGES REPETES DE RGP. ARRET SI RGP NE DONNE RIEN
        GAIN_PAR_COMPACTION ( NEED, Z, B, TRUE, GAIN );			--| COMPACTION SUITE A RGP
        if GAIN >= NEED then 				--| REUSSITE
          goto FIN; end if;                 
        exit when GAIN = 0;				--| ARRET SI GAIN NUL
      end loop;
    end if;
 <<ECHEC>>	B := 0;				--| ECHEC, RETOURNER NIL
 <<FIN>>	AVAIL := GAIN; ITROU := B;			--| FIN, DONNER LE GAIN ET RETOURNER B (0 SI ECHEC)
  end TROU_PAR_TOUS_MOYENS;
  pragma INLINE (TROU_PAR_TOUS_MOYENS);			--| CETTE PROCEDURE N'EST MENTIONNEE QU'UNE FOIS
  --| - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  procedure DECOUPEBLK ( B :in out IHDR; T_DISPO, T_REQUISE :SHDRS; VIDEENHAUT :BOOLEAN; Z :ZONE ) is
    BVIDE	:IHDR	:= B;
    T_RESTE	:SHDRS	:= T_DISPO - T_REQUISE;
    BLK	:CORPSZONE renames Z.all.CZ;
  begin
    if VIDEENHAUT then
      BVIDE := B + T_REQUISE;				--| MONTER LE BLOC VIDE DE REQUIS OCTETS SINON MONTER LE BLOC PRIS DE RESTE 
    else
      B := B + T_RESTE;
    end if;
    if T_RESTE > 0 then								--| LOT 5F : UN TROU EXACTEMENT A LA TAILLE N'A PAS DE RESTE :
      BLK(BVIDE):= (										--| MARQUER LE BLOC LIBRE RESTANT
		TYP		=> FREE_BLK,
		PHY_HSIZE		=> T_RESTE,
		ATTRS		=> (others => FALSE),
		ESPACE_VIDE	=> 0,
		Z		=> null,
		H_NEXT_FREE	=> null,
		ADATA		=> NULL_ADDRESS
		);
    end if;									--| UN BLOC LIBRE DE TAILLE NULLE ETAIT ECRIT (CONSTRAINT_ERROR ;
										--| BLOC VIDE EN HAUT, SUR L'ENTETE DU BLOC SUIVANT)
    UPD_FREE_BYTES( Z, -T_REQUISE );								--| RETIRER LE NOMBRE D'ENTETES OCCUPEES
  end DECOUPEBLK;
      --|- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
begin					--| DEBUT ALLOCATION
  TB := PHY_HSIZE( BESOINENBITS );				--| TAILLE EFFECTIVE DU BLOC A TROUVER COMPTE TENU DE L'ENTETE
  TROU_DE_BLOCS_LIBRES ( TB, Z, TD, B );			--| CHERCHER D'ABORD UN TROU DE BLOCS LIBRES
  if B = 0 then TROU_PAR_TOUS_MOYENS( TB, TD, Z, B ); end if;		--| SI ECHEC, FAIRE UN TROU PAR TOUS LES MOYENS : COMPACTION, PURGEAGE ETC...
  if (B = 0) then return B;				--| SI ECHEC, ABANDONNER EN RETOURNANT 0
  else					--| ON A REUSSI A ALLOUER LE BLOC
    RECADRE_IALLOC( Z, B, B + TD );									--| LOT 6A : UN TROU FAIT DE PLUSIEURS BLOCS (PURGE) VA ETRE DECOUPE
    VIDEENFIN:= UBYTE( S_IN_BYTES( TB-1 ) - S_IN_BYTES( BESOINENBITS ) );

    if (H /= null) then				--| BLOC MOBILE
      G:= REL_BLK;					--| DONNEES DANS LE HAUT, BLOC MOBILE
      DECOUPEBLK ( B, TD, TB, FALSE, Z );			--| DECOUPER LE BLOC EN PARTIE OCCUPEE ET PARTIE LIBRE

      BLK(B):= (											--| MARQUER LE BLOC PRIS
		TYP		=> REL_BLK,
		PHY_HSIZE		=> TB,
		ATTRS		=> (others => FALSE),
		ESPACE_VIDE	=> VIDEENFIN,
		Z		=> Z,
		H_NEXT_FREE	=> H,
		ADATA		=> NULL_ADDRESS
		);
      H.all.ATTRS( LOCKED )    := FALSE;								--| REMPLIR LE PM
      H.all.ATTRS( PURGEABLE ) := FALSE;
      H.all.Z := Z;

    else												--| BLOC FIXE
      DECOUPEBLK( B, TD, TB, TRUE, Z );									--| DECOUPER LE BLOC EN PARTIE OCCUPEE ET PARTIE LIBRE
      BLK(B):= (											--| MARQUER LE BLOC PRIS
		TYP		=> FIX_BLK,
		PHY_HSIZE		=> TB,
		ATTRS		=> (others => FALSE),
		ESPACE_VIDE	=> VIDEENFIN,
		Z		=> Z,
		H_NEXT_FREE	=> null,
		ADATA		=> NULL_ADDRESS
		);
    end if;
         
    IBDATA:= B+IHDR(1);
    if H /= null then H.all.ADATA:= BLK(IBDATA)'ADDRESS; end if;		--| SI LE BLOC EST MOBILE, REMPLIR LA PARTIE POINTEUR DU PM
    return IBDATA;					--| RETOURNER L'INDICE DE LA ZONE DE DONNEES
  end if;
end ALLOCATION_DE_BLOC;
--|-------------------------------------------------------------------------------------------------
--|		FUNCTION BLK_USED_SIZE		--| TAILLE UTILISEE EN BITS
function BLK_USED_SIZE ( P :PTR ) return LONG is
  ABPH	:A_BP_HDR	:= HDR_OF_PTR( P );
begin
  return S_IN_BITS(
	S_IN_BYTES( ABPH.all.PHY_HSIZE - 1 ) - SBYTES( ABPH.all.ESPACE_VIDE )
            	);
end BLK_USED_SIZE;
--|-------------------------------------------------------------------------------------------------
--|		PROCEDURE DEGAGELESMOBILES		--| UTILISEE A LA RETAILLE ET A LA RESERVE
procedure DEGAGE_LES_MOBILES ( B :in out IHDR; BF :out IHDR; REQUIS :SHDRS; Z :ZONE ) is
  F		:IHDR		:= B;	--| LE FRONT EST AU DEBUT LA BASE
  H		:A_BP_HDR;
  CUMUL		:SHDRS		:= 0;								--| LOT 6A : NUL TANT QUE LA BASE N'EST PAS IMMOBILISEE
  TAILLE		:SHDRS;
  BLK		:CORPSZONE renames Z.all.CZ;

  procedure LIBERE_LA_BASE is										--| LOT 6A : LA BASE IMMOBILISEE REDEVIENT LIBRE SUR TOUTE LA PLACE
  begin												--| DEGAGEE, EN CAS DE SUCCES COMME D'ECHEC (UN ECHEC LAISSAIT UN
    if CUMUL /= 0 then										--| BLOC FIXE PERDU)
      BLK(B) := (
                    TYP		=> FREE_BLK,
                    PHY_HSIZE		=> CUMUL,
                    ATTRS		=> (others => FALSE),
                    ESPACE_VIDE	=> 0,
                    Z		=> null,
                    H_NEXT_FREE	=> null,
                    ADATA		=> NULL_ADDRESS
		);
      RECADRE_IALLOC( Z, B, B + CUMUL );
    end if;
  end LIBERE_LA_BASE;

begin
TRAITEFRONT: 
  loop
    if BLK(F).TYP = FIX_BLK then				--| ON EST TOMBE SUR UN OS (BLOQUE SUR UN FIXE AVANT D'AVOIR LA TAILLE REQUISE
      goto ECHEC;
    end if;

    TAILLE := BLK(F).PHY_HSIZE;				--| TAILLE DU BLOC (MOBILE OU LIBRE)

    if BLK(F).TYP = REL_BLK then				--| LE BLOC EST MOBILE
      H := BLK(F).H_NEXT_FREE;				--| ALLER CHERCHER LE POINTEUR MAITRE
      if H.all.ATTRS(LOCKED) then				--| SI LE BLOC EST VERROUILLE, ECHEC DU DEGAGEMENT POUR TROUVER L'ESPACE DEMANDE
        goto ECHEC;
      end if;

      declare
        ATTRS	: constant HDL_ATTRS	:= H.all.ATTRS;						--| LOT 6A : GARDES (L'ALLOCATION LES REMET A FAUX : UN BLOC DEPLACE
        VIDE	: constant UBYTE		:= BLK(F).ESPACE_VIDE;					--| N'ETAIT PLUS PURGEABLE) ET LA TAILLE EN OCTETS (ELLE ETAIT ARRONDIE)
        IDATA_DST	: IHDR;
      begin
        H.all.ATTRS(LOCKED) := TRUE;									--| LOT 6A : NI DEPLACE NI PURGE PENDANT QU'ON LUI CHERCHE UNE PLACE
        IDATA_DST := ALLOCATION_DE_BLOC ( S_IN_BITS(TAILLE-1), H, Z );		--| TENTER L'ALLOCATION D'UN BLOC MOBILE DE MEME TAILLE UTILE (PLUS HAUT EN MEMOIRE, SI POSSIBLE)
        H.all.ATTRS := ATTRS;
        if IDATA_DST /= 0 then				--| ALLOCATION REUSSIE
          BLOCK_MOVE ( Z, F+IHDR(1), IDATA_DST, TAILLE-1 );			--| TRANSFERER LES DONNEES
          BLK( IDATA_DST - SHDRS(1) ).ESPACE_VIDE := VIDE;
          UPD_FREE_BYTES ( Z, TAILLE );				--| RENDRE LES OCTETS DEGAGES
        elsif ATTRS(PURGEABLE) then									--| L'ALLOCATION A ECHOUE, MAIS L'ON PEUT PURGER LE BLOC
          PURGE_BLOC ( Z, H, F );
          UPD_FREE_BYTES ( Z, TAILLE );									--| LOT 6A : LA PLACE PURGEE EST LIBRE (ELLE N'ETAIT PAS COMPTEE)
        else
          goto ECHEC;										--| SI L'ON NE POUVAIT PAS PURGER LE BLOC, ECHEC DU DEGAGEMENT
        end if;
      end;
    end if;

    if F = B then											--| AU DEBUT, LORSQUE LE FRONT EST SUR LA BASE DU DEGAGEMENT
      BLK(B) := (											--| LE BLOC ETAIT AMOVIBLEE, ON LE BLOQUE EN LE DECLARANT FIXE (UTILE POUR B AU DEPART SEULEMENT)
		TYP		=> FIX_BLK,							--| ON LE BLOQUE
                    PHY_HSIZE		=> TAILLE,
		ATTRS		=> (others => FALSE),						--| PAS D'ATTRIBUTS, LE BLOC A ETE DEPLACE
                    ESPACE_VIDE	=> 0,
                    Z		=> Z,
		H_NEXT_FREE	=> null,								--| PAS DE REFERENCE A UN PTR MAITRE NI A UNE LISTE DE PM LIBRES
		ADATA		=> NULL_ADDRESS							--| PAS DE DONNEES SOUS PTR MAITRE
		);
      CUMUL := TAILLE;										--| AU DEBUT,IINITIALISATION DU CUMUL A LA TAILLE DU BLOC DE BASE
    else												--| EN COURS DE DEGAGEMENT (FRONT DIFFERENT DE LA BASE DE DEGAGEMENR)
      CUMUL := CUMUL + TAILLE;									--| ACCUMULER LA TAILLE DEGAGEE
      BLK(B).PHY_HSIZE := CUMUL;									--| LA BASE ENGLOBE TOUTE CETTE PLACE
    end if;
    RECADRE_IALLOC( Z, B, B + CUMUL );									--| LOT 6A : UN BLOC DEPLACE PEUT AVOIR ETE POSE DEVANT LE FRONT, DANS
												--| UN TROU QUE LA BASE VIENT D'ENGLOBER : IALLOC Y POINTAIT ENCORE, ET
												--| LE DEPLACEMENT SUIVANT ALLOUAIT DANS LA BASE (BLOCS SUPERPOSES)

	--| SORTIE NORMALE DE LA BOUCLE
    exit when CUMUL >= REQUIS;									--| SORTIE AVEC SUCCES DE LA BOUCLE DE DEGAGEMENT DE BLOCS : ASSEZ DE PLACE
    F := F + TAILLE;										--| SI LA PLACE EST INSUFFISANTE, MONTER LE FRONT ET LE TRAITER
  end loop TRAITEFRONT;

  LIBERE_LA_BASE;											--| ON EST SORTI AVEC ASSEZ DE PLACE DEGAGEE
  BF := F;											--| BLOC FRONTAL A RETOURNER
  return;

<<ECHEC>>
  LIBERE_LA_BASE;
  B:= 0; BF := F + BLK(F).PHY_HSIZE;									--| SINON, LE DEGAGEMENT A ECHOUE, INDIQUER L'ECHEC EN NILANT LA BASE ET RETOURNER LE FRONT MONTE

end DEGAGE_LES_MOBILES;
--|-------------------------------------------------------------------------------------------------
procedure FREEPM ( Z :ZONE; IPMX :in out IHDR ) is			--| INSERE UN POINTEUR MAITRE DANS LA LISTE DES LIBRES
  function EN_A_BP_HDR is new UNCHECKED_CONVERSION ( ADDRESS, A_BP_HDR );
  H	:A_BP_HDR	:= EN_A_BP_HDR ( Z.all.CZ(IPMX)'ADDRESS );
begin H.all := (
	TYP	=> FREE_MAST,
	PHY_HSIZE	=> 1,
	ATTRS	=> (others => FALSE),
	ESPACE_VIDE	=> 0,
	Z	=> null,
	H_NEXT_FREE	=> Z.all.EZ.H_LIBRE,
	ADATA	=> NULL_ADDRESS
	);
  Z.all.EZ.H_LIBRE := H;
end FREEPM;
--|-------------------------------------------------------------------------------------------------
function CORPS_HDL_SUPPLEMENTAIRES( Z :ZONE ) return A_BP_HDR is
  function EN_A_BP_HDR is new UNCHECKED_CONVERSION ( ADDRESS, A_BP_HDR );
  N_PM	:LONG	:= Z.all.EZ.QUOTA;			--| NOMBRE DE PM A RESRV_MEM D'UN COUP POUR CETTE ZONE
  NB_BITS	:LONG;
  IPMX	:IHDR;
begin
  if N_PM <= 0 then N_PM := QUOTA_DEFAUT; Z.all.EZ.QUOTA := N_PM; end if;		--| SI CE NOMBRE EST NEGATIF OU NUL, METTRE LE DEFAUT
  NB_BITS := S_IN_BITS( SHDRS(N_PM) );				--| TAILLE A RESRV_MEM POUR LE BLOC DE PM
  RESRV_MEM ( NB_BITS, Z );				--| FAIRE UNE RESERVE BASSE POUR UN BLOC FIXE DEFINITIVEMENT
  IPMX := ALLOCATION_DE_BLOC ( NB_BITS, null, Z );			--| FAIRE L'ALLOCATION DU BLOC (EXCEPTION MEMORY_FULL SI ECHEC)
  if IPMX = 0 then ERREUR( MEMORY_FULL ); end if;								--| LOT 6A : C'EST FAIT (FREEPM( Z, 0 ) : CONSTRAINT_ERROR)
  loop					--| CHAINER LES NOUVEAUX POINTEURS LIBRES
    FREEPM ( Z, IPMX ); IPMX := IPMX + SHDRS(1); N_PM := N_PM-1;
    exit when N_PM = 0;
  end loop;
  return EN_A_BP_HDR ( Z.all.CZ(IPMX - SHDRS(1))'ADDRESS );			--| RENDRE LE DERNIER PM LIBRE (CORRESPOND A Z.ALL.EZ.H_LIBRE D'AILLEURS)
end CORPS_HDL_SUPPLEMENTAIRES;
--|-------------------------------------------------------------------------------------------------
procedure STDPURGEPROC is
begin null; end;
--|-------------------------------------------------------------------------------------------------
   
  function EN_ZONE is new UNCHECKED_CONVERSION( ADDRESS, ZONE );
   


					--------
	procedure				NEW_ZONE			( HEAP_SIZE   :SBYTES;
								  STACK_SIZE  :SBYTES  := 0;
								  MASTERS     :LONG    := 0;
								  P_GROW_ZONE :ADDRESS := NULL_ADDRESS )
is

  HEAP_SSIZE		: constant SHDRS	:= S_IN_HDRS( HEAP_SIZE + 2 * BP_HDR_SBYTES -1 );			--| NOMBRE D'ENTETES DANS LE TAS POUR ASSURER LA SBYTES DEMANDEE
  STACK_SSIZE		: constant SHDRS	:= S_IN_HDRS( STACK_SIZE + BP_HDR_SBYTES -1 );			--| NOMBRE D'ENTETES DANS LA PILE
  TOTAL_SSIZE		: constant SHDRS	:= HEAP_SSIZE + STACK_SSIZE;					--| NOMBRE TOTAL D'ENTETES DANS LA ZONE (ARRONDI VERS LE HAUT A UN NOMBRE ENTIER DE BP_HDR_SBYTES)
  USABLE			: constant SBYTES	:= S_IN_BYTES( HEAP_SSIZE - 1 );				--| LOT 6A : LA TAILLE PHYSIQUE DU BLOC LIBRE INITIAL (CBFREE COMPTE LES BLOCS LIBRES EN-TETES COMPRISES)
      
  subtype NEW_ZONE_REC	is ZONE_REC( IHDR(TOTAL_SSIZE) );						--| DEFINITION DU TYPE CORRESPONDANT A LA ZONE CREEE
  NB_BITS			: constant LONG	:= NEW_ZONE_REC'SIZE;					--| TAILLE DE CETTE ZONE EN BITS
  IZ			: IHDR;
  NLLE_Z			: ZONE;
      
begin
  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "NEW_ZONE ENTREE" ); end if;

  RESRV_MEM( NB_BITS, CUR_ZONE );									--| FAIRE UNE RESERVE BASSE POUR UN BLOC FIXE DEFINITIVEMENT
  IZ     := ALLOCATION_DE_BLOC( NB_BITS, null, CUR_ZONE );							--| FAIRE L'ALLOCATION DU BLOC FIXE POUR CETTE ZONE
  if IZ = 0 then ERREUR( MEMORY_FULL ); end if;								--| LOT 6A
  NLLE_Z := EN_ZONE( CUR_ZONE.all.CZ( IZ )'ADDRESS );							--| CONVERTIR L'ADRESSE DU BLOC DE DONNEES EN ACCES DE ZONE

  declare
    type AIHDR		is access IHDR;
    function TO_AIHDR	is new UNCHECKED_CONVERSION( ADDRESS, AIHDR );
  begin
    TO_AIHDR( NLLE_Z.all.LAST'ADDRESS ).all := IHDR( TOTAL_SSIZE );						--| MODIFICATION DU DISCRIMINANT
  end;

  NLLE_Z.all.EZ := (
			ILIMIT		=> IHDR( HEAP_SSIZE ),					--| LE BLOC FIXE DE FIN A POUR INDICE LE NB D'ENTETES DANS LE TAS (ATTENTION PAS LA FIN DE PILE ! )
			ILAST		=> 1,							--| LE PREMIER BLOC LIBRE APRES LEQUEL IL N'Y A QUE DES LIBRES EST A L'ENTETE 1
			IALLOC		=> 0,							--| MISE A 0 DE L'IALLOC
			IPURGE		=> 1,							--| LE BLOC 1 EST AU NIVEAU DU POINTEUR QUI A FAIT LA RAZ
			H_LIBRE		=> null,
			PURGE_PROC	=> NULL_ADDRESS,						--| ENREGISTRER LE POINTEUR VERS LA PROCEDURE STANDARD DE PURGE
			ARGP		=> P_GROW_ZONE,						--| ENREGISTRER LA PROCEDURE D'AGRANDISSEMENT DE ZONE QUI EST PASSEE EN PARAMETRE
			CHDLS		=> 0,
			CBFREE		=> USABLE,						--| ON DISPOSE DE LA TAILLE UTILE EN NOMBRE D'OCTETS
			QUOTA		=> MASTERS						--| ENREGISTRER LE NOMBRE DE PM A ALLOUER A CHAQUE MOREMASTERS
			);
  NLLE_Z.all.CZ(1) := (										--| PREMIER BLOC DU TAS : LE LIBRE CONTENANT TOUTES LES ENTETES SAUF LA DERNIERE
			TYP		=> FREE_BLK,						--| BLOC LIBRE
			PHY_HSIZE		=> SHDRS( HEAP_SSIZE )-1,					--| TAILLE TOUT LE TAS SAUF L ENTETE/BLOC DE FIN
			ATTRS		=> (others => FALSE),					--| PAS D ATTRIBUTS
			ESPACE_VIDE	=> 0,							--| PAS DE VIDE
		 	Z		=> NLLE_Z,						--| ZONE EN COURS DE FABRICATION
		 	H_NEXT_FREE	=> null,							--| PAS DE CHAINAGE
			ADATA		=> NULL_ADDRESS						--| PAS DE DATA
			);
  NLLE_Z.all.CZ(IHDR(HEAP_SSIZE)) := (									--| DERNIER BLOC DU TAS : LE FIXE REDUIT A SON ENTETE
			TYP		=> FIX_BLK,						--| BLOC FIXE
			PHY_HSIZE		=> SHDRS( STACK_SSIZE + 1 ),					--| TAILLE D UNE SEULE ENTETE PLUS LA PILE
			ATTRS		=> (others => FALSE),					--| PAS D ATTRIBUTS
			ESPACE_VIDE	=> 0,							--| PAS DE VIDE
			Z		=> NLLE_Z,						--| POINTE LA ZONE EN FABRICATION
			H_NEXT_FREE	=> null,							--| PAS DE CHAINAGE
			ADATA		=> NULL_ADDRESS						--| PAS DE DATA
			);
  NLLE_Z.all.EZ.H_LIBRE := CORPS_HDL_SUPPLEMENTAIRES( NLLE_Z );						--| ENFIN : ALLOUER DES POINTEURS MAITRES CHAINES ET ENREGISTRER LE POINTEUR SUR LA CHAINE
  CUR_ZONE:= NLLE_Z;										--| LA ZONE COURANTE EST MISE SUR CETTE ZONE

  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "NEW_ZONE SORTIE" ); end if;

end	NEW_ZONE;


   
--|-------------------------------------------------------------------------------------------------
--|		PROCEDURE VERIF_Z			--| VERIFIE QUE Z POINTE BIEN UNE ZONE EN REGARDANT S'IL Y A BIEN UN INDICE DE BLOC FIXE DE FIN CE DERNIER POINTANT LA ZONE
procedure VERIF_Z( Z :ZONE ) is
begin 
  if Z = null or else Z /= Z.all.CZ( Z.all.EZ.ILIMIT ).Z then						--| ASSURER QUE LE BLOC DE FIN DE ZONE CONTIENT BIEN UNE REFERENCE A LA MEME ZONE
    ERREUR( BAD_ZONE );										--| SINON, Z N'ET PAS UNE ZONE OU EST DEVENUE ANORMALE (BLOC DE FIN RATISSE)
  end if;
end;
--|-------------------------------------------------------------------------------------------------
--|		PROCEDURE VERIF_BLK_Z		--| VERIFIE QUE LE BLOC N'EST PAS LIBRE, RETOURNE LA ZONE APRES VERIFICATION
procedure VERIF_BLK_Z( H :A_BP_HDR; ADATA :PTR; Z :in out ZONE ) is						--| !!! ---> NE PAS UTILISER SUR HDL VIDE (ADATA EST NULL)
  AB		: A_BP_HDR	:= HDR_OF_PTR( ADATA );						--| POINTER L'ENTETE DU BLOC DONT LES DONNEES SONT POINTEES PAR LE PTR ADATA
  G		: HDR_TYP		:= AB.all.TYP;							--| PRENDRE SON.TYP
begin
  if G = FREE_BLK then ERREUR( BLK_IS_FREE );								--| LE BLOC NE DOIT PAS ETRE LIBRE
  elsif H = null then										--| LOT 6A : UN POINTEUR DESIGNE UN BLOC FIXE
    if G /= FIX_BLK then ERREUR( NO_FIX_BLK ); end if;
    Z := AB.all.Z;											--| RETIRER LE POINTEUR DE ZONE DU BLOC FIXE
  else												--| LOT 6A : ET UNE POIGNEE, LE BLOC RELOGEABLE QUI EST LE SIEN
    if G /= REL_BLK then ERREUR( NO_REL_BLK ); end if;
    if AB.all.H_NEXT_FREE /= H then ERREUR( NOT_IN_ZONE ); end if;
    Z := H.all.Z;											--| RETIRER LE POINTEUR DE ZONE DU POINTEUR MAITRE
  end if;
  VERIF_Z( Z );											--| VERIFIER LA ZONE VERS LAQUELLE ON POINTE AINSI
end;
--|-------------------------------------------------------------------------------------------------
   
--|#################################################################################################
--|		PROCEDURE MORE_MASTERS
procedure MORE_MASTERS is
  H		: A_BP_HDR	:= CORPS_HDL_SUPPLEMENTAIRES( CUR_ZONE );			--| EXECUTER L'ALLOCATION ET LE CHAINAGE (EXCEPTION MEMORY_FULL SI ECHEC A L'ALLOCATION)
begin null;					--| RIEN D AUTRE A FAIRE, TOUT EST FAIT EN EFFET DE BORD DE LA DECLARATION
end MORE_MASTERS;
--|#################################################################################################
   
--|-------------------------------------------------------------------------------------------------
--|	HEAP ZONE ACCESS
--|-------------------------------------------------------------------------------------------------
   
--|#################################################################################################
--|		FUNCTION GET_ZONE
function GET_ZONE return ZONE is begin 
  return CUR_ZONE;
end GET_ZONE;
--|#################################################################################################
--|		PROCEDURE SET_ZONE
procedure SET_ZONE ( Z :ZONE ) is begin
  CUR_ZONE := Z;
end SET_ZONE;
--|#################################################################################################
--|		FUNCTION SYSTEM_ZONE
function SYSTEM_ZONE return ZONE is begin 
  return SYS_ZONE;
end SYSTEM_ZONE;
--|#################################################################################################
--|		FUNCTION ORIG_ZONE
function ORIG_ZONE return ZONE is
begin 
  return EN_ZONE( RAM'ADDRESS );
end ORIG_ZONE;
--|-------------------------------------------------------------------------------------------------
       
--|-------------------------------------------------------------------------------------------------
--|	FUNCTION LIMITEPILECOURANTE
function LIMITEPILECOURANTE return ADDRESS is
  IBFL	:IHDR	:= CUR_ZONE.all.EZ.ILIMIT;		--| INDICE DE LA DERNIERE ENTETE UTILISABLE DU TAS (BLOC LIBRE DE TAILLE 1 EN NOMBRE D'ENTETES)
begin
  return OFFSET_ADDRESS( CUR_ZONE.all.CZ(IBFL)'ADDRESS , INT( BP_HDR'SIZE/STORAGE_UNIT ) );	--| LA PILE A SA LIMITE A L'ENTETE JUSTE SUIVANTE
end;
--|-------------------------------------------------------------------------------------------------
--|	FUNCTION ABOVE_ZONE
function ABOVE_ZONE return ADDRESS is
begin
  return OFFSET_ADDRESS ( CUR_ZONE.all'ADDRESS , INT( CUR_ZONE.all'SIZE / STORAGE_UNIT ) );
end;
--|-------------------------------------------------------------------------------------------------
--
--|---------------------------------------------------------------------------------------------------------------------

--|				ALLOCATING AND RELEASING RELOCATABLE BLOCKS

--|---------------------------------------------------------------------------------------------------------------------
   

					----------------
	function				NEW_EMPTY_HANDLE			return HDL

is
  H		: A_BP_HDR;									--| POINTERA UNE ENTETE DE BLOC QUI SERVIRA DE POINTEUR MAITRE
  Z		: ZONE		:= CUR_ZONE;							--| ON TRAVAILLE SUR LA ZONE COURANTE
begin
  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "NEW_EMPTY_HANDLE ENTREE" ); end if;

  VERIF_Z( Z );											--| VERIFIER QUE Z (CURZONE) POINTE BIEN VERS UNE ZONE
  if Z.all.EZ.H_LIBRE = null then									--| S'IL NE RESTE AUCUN PM
    H := CORPS_HDL_SUPPLEMENTAIRES( Z );								--| ALLOUER UN AUTRE BLOC DE PM. (EXCEPTION MEMORY_FULL EN CAS DE PROBLEME A L'ALLOCATION)
  end if;
  H := Z.all.EZ.H_LIBRE; Z.all.EZ.H_LIBRE := H.all.H_NEXT_FREE;						--| RETIRER UN POINTEUR MAITRE
  H.all := (	TYP		=> MAST,								--| POINTEUR MAITRE
		PHY_HSIZE		=> 1,								--| PREND UNE SEULE CASE ENTETE
		ATTRS		=> (others => FALSE),						--| PAS D ATTRIBUTS
		ESPACE_VIDE	=> 0,								--| PAS DE VIDE
		Z		=> Z,								--| ZONE COURANTE VERIFIEE
		H_NEXT_FREE	=> null,								--| ROMPRE LE CHAINAGE
		ADATA		=> NULL_ADDRESS							--| PAS DE DONNEES
		);										--| REMPLIR LE POINTEUR MAITRE
  Z.all.EZ.CHDLS := Z.all.EZ.CHDLS + 1;									--| UNE POIGNEE DE PLUS

  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "NEW_EMPTY_HANDLE SORTIE" ); end if;					--| LOT 6A : AVANT LE RETURN (ELLE ETAIT APRES, JAMAIS FAITE)

  return TO_HDL( H );										--| ON RETOURNE LE POINTEUR D ENTETE SOUS FORME DE HDL (ACCES PTR)

end	NEW_EMPTY_HANDLE;
	--------------------------------------------------------------------------------------------------------------


					----------
	function				NEW_HANDLE			( NB_BITS :LONG  )
									return HDL

is
  Z		: ZONE		:= CUR_ZONE;
  H		: HDL		:= NEW_EMPTY_HANDLE;						--| ALLOUER LE PM. SI PROBLEME A L'ALLOCATION DU BLOC DE POINTEURS MAITRES, TERMINER;
  ABP		: A_BP_HDR	:= TO_A_BP_HDR( H );
  IDATA		: IHDR;
begin
  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "NEW_HANDLE ENTREE" ); end if;

  IDATA := ALLOCATION_DE_BLOC( NB_BITS, ABP, Z );								--| TENTER D'ALLOUER LE BLOC DEMANDE
  if IDATA = 0 then											--| SI ECHEC DE L'ALLOCATION DU BLOC RESTITUER LE POINTEUR MAITRE
    ABP.all := (	TYP		=> FREE_MAST,							--| REMETTRE EN LIBRE
		PHY_HSIZE		=> 1,								--| C ETAIT DEJA A UN POSITIONNE PAR NEW_EMPTY_HANDLE
		ATTRS		=> (others => FALSE),						--| CA AUSSI
		ESPACE_VIDE	=> 0,								--| PAREIL
		Z		=> null,								--| REMETTRE A PAS DE ZONE
		H_NEXT_FREE	=> Z.all.EZ.H_LIBRE,						--| RECHAINER EN LISTE LIBRE
		ADATA		=> NULL_ADDRESS							--| DEJA POSITIONNE
		);
    Z.all.EZ.H_LIBRE := ABP;										--| RANGER LE POINTEUR MAITRE TERMINER LE RECHAINAGE
    Z.all.EZ.CHDLS:= Z.all.EZ.CHDLS - 1;								--| UNE POIGNEE DE MOINS (LA VIDE INUTILEMENT ALLOUEE)
    ERREUR( MEMORY_FULL );										--| LOT 6A : STORAGE_ERROR (LA POIGNEE NULLE RENDUE N'ETAIT TESTEE
												--| NULLE PART : L'APPELANT LA DEREFERENCAIT)
  end if;

  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "NEW_HANDLE SORTIE" ); end if;

  return H;											--| RETOURNER H
end	NEW_HANDLE;
	--------------------------------------------------------------------------------------------------------------

					------------
	procedure				PROLOGUE_HDL			( H :A_BP_HDR;
									 Z :in out ZONE )
is
  ADATA		: PTR		:= H.all.ADATA;
begin
  if H.all.TYP /= MAST then ERREUR( HDL_IS_NIL ); end if;							--| LOT 6A : POIGNEE DEJA DETRUITE (SON MAITRE EST LIBRE)
  if (ADATA = NULL_ADDRESS) or else H.all.ATTRS( INROM ) then Z := H.all.Z;					--| POIGNEE VIDE OU BLOC DE ROM, RETOURNER LA ZONE CONTENUE DANS LE CHAMP ZP DU POINTEUR MAITRE
  else VERIF_BLK_Z( H, ADATA, Z );									--| S'IL Y A EFFECTIVEMENT DES DONNEES POINTEES, VERIFIER LE CHAINAGE DU BLOC VERS LA ZONE AINSI QUE CETTE DERNIERE
  end if;

end	PROLOGUE_HDL;
	--------------------------------------------------------------------------------------------------------------


					------------
	procedure				DETRUIRE_BLK			( P :PTR; Z :ZONE )

is
  ABPH		: A_BP_HDR	:= HDR_OF_PTR( P );
begin
  ABPH.all:= (	TYP		=> FREE_BLK,
		PHY_HSIZE		=> ABPH.all.PHY_HSIZE,
		ATTRS		=> (others => FALSE),
		ESPACE_VIDE	=> 0,
		Z		=> null,
		H_NEXT_FREE	=> null,
		ADATA		=> NULL_ADDRESS
		);
  UPD_FREE_BYTES ( Z, ABPH.all.PHY_HSIZE );			--| AJOUTE ESPACE LIBRE OCTETS AU CHAMP ZCBFREE

end	DETRUIRE_BLK;
	--------------------------------------------------------------------------------------------------------------


					------------
	procedure				EMPTY_HANDLE			( H :in out HDL )
is
  ABP		: A_BP_HDR	:= TO_A_BP_HDR( H );
  Z		: ZONE;
begin
  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "EMPTY_HANDLE ENTREE" ); end if;

  if (ABP = null) or else (ABP.all.ADATA = NULL_ADDRESS) then						--| RIEN A FAIRE SI LA POIGNEE EST NIL OU SI ELLE EST DEJA VIDE 
    return;
  end if;
  PROLOGUE_HDL ( ABP, Z );										--| VERIFIER LE BLOC, RETOURNER L'APM ET LA ZONE
  if ABP.all.ATTRS( INROM ) then									--| D'ABORD : SI LA POIGNEE POINTE UN BLOC ROM
    ABP.all.ADATA := NULL_ADDRESS; ABP.all.ATTRS( INROM ) := FALSE;						--| METTRE UN POINTEUR NIL ET ENLEVER LA MENTION BLOC DE ROM
    return;
  end if;
  if ABP.all.ATTRS( LOCKED ) then ERREUR( BLK_IS_LOCKED ); end if;						--| ENSUITE : SI LA POIGNEE EST.LOCKED, ON NE PEUT LA VIDER
  DETRUIRE_BLK( ABP.all.ADATA, Z ); ABP.all.Z := Z;							--| DETRUIRE LE BLOC ET MENTIONNER LA ZONE DANS ZONESAVE
  ABP.all.ADATA := NULL_ADDRESS;

  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "EMPTY_HANDLE SORTIE" ); end if;

end	EMPTY_HANDLE;
	--------------------------------------------------------------------------------------------------------------


					-------------
	procedure				DISPOS_HANDLE			( H :in out HDL )
is
  ABP		: A_BP_HDR	:= TO_A_BP_HDR ( H );
  Z		: ZONE;
begin
  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "DISPOS_HANDLE ENTREE" ); end if;

  if ABP /= null then										--| RIEN A FAIRE SI LA POIGNEE EST NIL
    PROLOGUE_HDL( ABP, Z );										--| VERIFIER LE BLOC, RETOURNER LA ZONE
    if not (ABP.all.ATTRS(INROM) or else ABP.all.ADATA = NULL_ADDRESS)  then					--| SI L'ON A UN BLOC ROM OU SINON PAS DE BLOC ON NE FERA RIEN
      DETRUIRE_BLK( ABP.all.ADATA, Z );									--| FAIRE LA DESTRUCTION
    end if;
    ABP.all := (	TYP		=> FREE_MAST,
		PHY_HSIZE		=> 1,
		ATTRS		=> (others => FALSE),
		ESPACE_VIDE	=> 0,
		Z		=> null,
		H_NEXT_FREE	=> Z.all.EZ.H_LIBRE,
		ADATA		=> NULL_ADDRESS
		); 
    Z.all.EZ.H_LIBRE := ABP;										--| RECUPERER LE POINTEUR MAITRE
    Z.all.EZ.CHDLS   := Z.all.EZ.CHDLS - 1;								--| UNE POIGNEE DE MOINS
    H := null;
  end if;

  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "DISPOS_HANDLE SORTIE" ); end if;

end	DISPOS_HANDLE;
--|#################################################################################################
--|		FUNCTION GET_HANDLE_SIZE
function GET_HANDLE_SIZE ( H :HDL ) return SBYTES is
  ABP	:A_BP_HDR	:= TO_A_BP_HDR ( H );
  Z	:ZONE;
begin
  if ABP = null then ERR := HDL_IS_NIL; return 0; end if;							--| LOT 6A : POIGNEE NULLE OU VIDE : TAILLE NULLE, COMME GETHANDLESIZE
  if ABP.all.ADATA = NULL_ADDRESS then return 0; end if;							--| (ON LISAIT UNE EN-TETE A L'ADRESSE -32 : VIOLATION D'ACCES)
  if ABP.all.ATTRS( INROM ) then									--| LOT 6A : UNE RESSOURCE DE LA ROM : SA LONGUEUR PRECEDE SES DONNEES
    declare											--| (IL N'Y A PAS D'EN-TETE DE BLOC)
      LONGUEUR	: LONG;
      for LONGUEUR use at OFFSET_ADDRESS( ABP.all.ADATA, -INT( LONG'SIZE / STORAGE_UNIT ) );
    begin
      return SBYTES( LONGUEUR );
    end;
  end if;
  VERIF_BLK_Z ( ABP, ABP.all.ADATA, Z );			--| VERIFIER
  return SBYTES( BLK_USED_SIZE( ABP.all.ADATA ) / STORAGE_UNIT );		--| RETOURNER LA TAILLE UTILE
end GET_HANDLE_SIZE;


--======================================================================================================================

--|---------------------------------------------------------------------------------------------------------------------
--|		PROCEDURE SET_SIZE
procedure SET_SIZE ( Z :ZONE; ADATA :PTR; ABP :A_BP_HDR; NB_BITS :LONG ) is					--| RETAILLE DE BLOC (FIXE SI ABP=NULL, MOBILE SINON)
  AEB			: A_BP_HDR		:= HDR_OF_PTR( ADATA );				--| ENTETE DU BLOC
  T_ACTUELLE		: constant SHDRS		:= AEB.all.PHY_HSIZE;				--| TAILLE PHYSIQUE ACTUELLE
  T_DEMANDEE		: constant SHDRS		:= PHY_HSIZE ( NB_BITS );				--| TAILLE PHYSIQUE EN ENTETES RESULTANT DE LA DEMANDE EN BITS
  INCREASE		: SHDRS			:= T_DEMANDEE - T_ACTUELLE;
  BLK			: CORPSZONE renames Z.all.CZ;		--| RENOMMAGE COMMODE
  function TO_ADDRESS	is new UNCHECKED_CONVERSION( A_BP_HDR, ADDRESS );
  OFS			: INT			:= DIFF_ADDRESS( TO_ADDRESS(AEB) , BLK(1)'ADDRESS );
  IB			: IHDR			:= IHDR( OFS / (BP_HDR'SIZE/STORAGE_UNIT) + 1 );		--| CALCUL DE L'INDICE DE L'ENTETE DE BLOC
  VIDE			: constant UBYTE		:= UBYTE( S_IN_BYTES( T_DEMANDEE - 1 ) - S_IN_BYTES( NB_BITS ) );	--| LOT 6A : LE VIDE DE FIN DE LA NOUVELLE TAILLE (ESPACE_VIDE N'ETAIT
												--| PAS MIS A JOUR : GET_HANDLE_SIZE RENDAIT L'ANCIENNE TAILLE)
  procedure LIBRE ( I :IHDR; T :SHDRS ) is								--| LOT 6A : ECRIRE UN BLOC LIBRE COMPLET
  begin
    BLK( I ) := (
                              TYP		=> FREE_BLK,
                              PHY_HSIZE		=> T,
			ATTRS		=> (others => FALSE),
			ESPACE_VIDE	=> 0,
			Z		=> null,
			H_NEXT_FREE	=> null,
			ADATA		=> NULL_ADDRESS
                  		);
  end LIBRE;

  procedure AGRANDIT_SUR_PLACE ( LIBRE_DERRIERE :SHDRS ) is							--| LOT 6A : LE BLOC PREND INCREASE ENTETES DU LIBRE QUI LE SUIT
  begin
    BLK( IB ).PHY_HSIZE := T_DEMANDEE;
    BLK( IB ).ESPACE_VIDE := VIDE;
    if LIBRE_DERRIERE > INCREASE then
      LIBRE( IB + T_DEMANDEE, LIBRE_DERRIERE - INCREASE );							--| LE BLOC LIBRE RESTANT
    end if;
    UPD_FREE_BYTES ( Z, -INCREASE );									--| CBFREE : LA PLACE PRISE, ET ELLE SEULE
  end AGRANDIT_SUR_PLACE;

  procedure PLEIN is										--| LOT 6A : ECHEC SIGNALE (IL ETAIT MUET : L'APPELANT ECRIVAIT
  begin												--| ALORS AU DELA DE SON BLOC)
    GZ_ROOT_HDL := null; GZ_ROOT_PTR := NULL_ADDRESS;
    ERREUR( MEMORY_FULL );
  end PLEIN;

begin
  if INCREASE <= 0 then										--| LOT 6A : MEME TAILLE PHYSIQUE OU RETRECISSEMENT (CAS SIMPLE)
    if INCREASE < 0 then
      BLK( IB ).PHY_HSIZE := T_DEMANDEE;								--| LA PARTIE BASSE GARDE LE BLOC
      LIBRE( IB + T_DEMANDEE, -INCREASE );								--| LE BLOC LIBRE RESTANT
      UPD_FREE_BYTES ( Z, -INCREASE );									--| MENTIONNER LES OCTETS LIBERES
    end if;
    BLK( IB ).ESPACE_VIDE := VIDE;
    return;
  end if;

--|	LE BLOC A RETAILLER DOIT ETRE AGRANDI (CAS PLUS COMPLEXE)

  GZ_ROOT_HDL := TO_HDL ( ABP );				--| CONSERVER LES POINTEURS DE POIGNEE ET DATA A NE PAS BOUGER POUR LE CAS OÙ L'ON DEPLACERAIT DES BLOCS
  GZ_ROOT_PTR := ADATA;

ETENDRE_SUR_LIBRE:            
  declare
    TO_FIND	: SHDRS;
  begin
--|	D'ABORD REGARDER S'IL Y A DE LA PLACE LIBRE DERRIERE LE BLOC POUR ETENDRE (SEUL CAS PRATICABLE SI FIXE OU MOBILE VERROUILLE
    declare
      BASE	:IHDR	:= IB + T_ACTUELLE;			--| POINTER LE PREMIER BLOC SUIVANT CELUI RETAILLE
      FREE_AFTER	:SHDRS	:= 0;			--| TAILLE REPEREE LIBRE DERRIERE LE BLOC A AGRANDIR MISE A 0
      FRONT	:IHDR	:= BASE;
    begin

      while BLK( FRONT ).TYP = FREE_BLK loop			--| SI LE BLOC DE FRONT EST LIBRE
        FREE_AFTER := FREE_AFTER + BLK( FRONT ).PHY_HSIZE;			--| CUMULER
        BLK( BASE ).PHY_HSIZE := FREE_AFTER;			--| RETAILLER LE BLOC DE BASE
        FRONT := BASE + FREE_AFTER;
      end loop;
      RECADRE_IALLOC( Z, IB, FRONT );									--| LOT 6A : LES LIBRES SONT FUSIONNES, LE BLOC VA PEUT-ETRE LES PRENDRE

      TO_FIND := INCREASE - FREE_AFTER;				--| COMBIEN A TROUVER ENCORE ?

      if FREE_AFTER >= INCREASE then				--| PLUS RIEN A TROUVER, IL N'Y A PAS BESOIN DE RECULER LE BLOC
        AGRANDIT_SUR_PLACE( FREE_AFTER );
        goto FIN;
      end if;

    end;

    if (ABP = null) or else ABP.all.ATTRS( LOCKED ) then goto DEGAGER_DERRIERE; end if;	--| BLOC FIXE OU MOBILE VERROUILLE : ON VA ESSAYER DE DEPLACER DES BLOCS DERRIERE

--|	LE BLOC EST MOBILE ET PAS VERROUILLE, ESSAYER DE PRENDRE DE LA PLACE DEVANT, TENTER DE TROUVER UN TROU DEVANT PAR ASSOCIATION DE BLOC LIBRES
    declare
      BL	:IHDR	:= 1;			--| INDICE TOUT AU DEBUT
      FL	:IHDR;
      FREE_BEFORE	:SHDRS;
      DEBUT	:IHDR;										--| LOT 6A : LE DEBUT DU TROU DEVANT
    begin

CONCAT_LIBRES:
      loop  
FIND_FREE:					--| CHERCHER UN BLOC LIBRE, DEBUT D'UN TROU
        loop
          if BL >= IB then				--| SI LE BLOC DE PARCOURS ARRIVE OU DEPASSE LE BLOC A RETAILLER
            goto DEGAGER_DERRIERE;				--| ON ARRETE SANS AVOIR TROUVE DE TROU LIBRE DEVANT LE BLOC A AGRANDIR (ON CHERCHE DE L'ESPACE AVANT CE BLOC)
          end if;
          FREE_BEFORE := BLK(BL).PHY_HSIZE;			--| LA TAILLE DU TROU SERA CELLE DE B SI LE BLOC EST EFFECTIVEMENT LIBRE
          exit when BLK(BL).TYP = FREE_BLK;			--| SORTIR SI LE COURANT EST LIBRE
          BL := BL + FREE_BEFORE; 				--| PASSER AU BLOC SUIVANT
          FREE_BEFORE := 0;				--| REINITIALISE LA TAILLE A ZERO
        end loop FIND_FREE;				--| ET REESSAYER
CUMUL_LIBRES:					--| ON A TROUVE UN BLOC LIBRE
        loop
          FL := BL + FREE_BEFORE;				--| BLOC ANTICIPE DANS FL (FRONT LIBRE)
          if FL = Z.all.EZ.IALLOC then				--| SI L'ON RENCONTRE L'ALLOCPTR
            Z.all.EZ.IALLOC := BL;				--| ON LE DESCEND SUR LA BASE DU TROU LIBRE EN CONCATENATION
          end if;
          exit when BLK(FL).TYP /= FREE_BLK;			--| LE BLOC SUIVANT EST NON LIBRE, LE TROU NE VA PAS PLUS LOIN
          FREE_BEFORE := FREE_BEFORE + BLK(FL).PHY_HSIZE;			--| SINON CUMULER LA TAILLE LIBRE
        end loop CUMUL_LIBRES;
                  					--| ON EST TOMBE SUR UN BLOC NON LIBRE
        BLK(BL).PHY_HSIZE := FREE_BEFORE;			--| RETAILLER LE BLOC LIBRE
        exit when FL = IB;				--| LE FRONT LIBRE A RENCONTRE LE BLOC A AGRANDIR
        BL := FL;					--| MONTER BL SUR FL
      end loop CONCAT_LIBRES;				--| ET REBOUCLER POUR TROUVER UN LIBRE

      if FREE_BEFORE >= TO_FIND then				--| SI LA TAILLE ALIGNEE DEVANT EST SUFFISANTE
      --|	IL Y A ASSEZ DE PLACE LIBRE DEVANT (AJOUTEE A LA PLACE LIBRE DERRIERE)
        DEBUT := BL;
        if FREE_BEFORE > TO_FIND then				--| S'IL RESTE DE QUOI FAIRE UN BLOC LIBRE DEVANT LE RECUL
          FREE_BEFORE := FREE_BEFORE - TO_FIND;			--| CALCULER LA TAILLE DU BLOC LAISSE LIBRE EN BAS
          BLK(BL).PHY_HSIZE := FREE_BEFORE;			--| ET LE RETAILLER
          BL := BL + FREE_BEFORE;				--| MONTER BL A L'EMPLACEMENT CHOISI
        end if;

            --|	ON RECULE LE BLOC MOBILE NON VERROUILLE (CE QUI LAISSERA LA PLACE JUSTE DESIREE DERRIERE)
        ABP.all.ADATA := PTR(Z.all.CZ( BL + SHDRS(1) )'ADDRESS);		--| POINTER SUR LE NOUVEAU DEBUT DE BLOC
        BLOCK_MOVE ( Z, IB, BL, T_ACTUELLE );			--| DESCENDRE LE BLOC A RETAILLER
        BLK(BL).PHY_HSIZE := T_DEMANDEE;			--| CHANGER SA TAILLE
        BLK(BL).ESPACE_VIDE := VIDE;									--| LOT 6A
        UPD_FREE_BYTES ( Z, -INCREASE );								--| LOT 6A : LA PLACE PRISE N'ETAIT PAS DECOMPTEE
        RECADRE_IALLOC( Z, DEBUT, BL + T_DEMANDEE );							--| LOT 6A : IALLOC SUR L'ANCIEN BLOC OU LE LIBRE PRIS DERRIERE
        goto FIN;
      end if;
    end;
  end ETENDRE_SUR_LIBRE;

--|	TENTER D'ALLONGER LE BLOC A ETENDRE VERS LES ADRESSES SUPERIEURES

<<DEGAGER_DERRIERE>>				--| IL Y A ASSEZ D'ESPACE LIBRE OU BIEN ON ESSAYE DE DEGAGER DE L'ESPACE DERRIERE

DEGAGEMENT_ARRIERE:
  declare
    IFR	:IHDR	:= IB + T_ACTUELLE;			--| POINTER LE PREMIER BLOC SUIVANT CELUI RETAILLE
    IFM	:IHDR;
    VERROU	:BOOLEAN	:= FALSE;
  begin
    if ABP /= null then VERROU := ABP.all.ATTRS(LOCKED); ABP.all.ATTRS(LOCKED) := TRUE; end if;			--| S IL EST MOBILE VERROUILLER LE BLOC A RETAILLER POUR NE PAS LE BOUGER PENDANT LE DEGAGEMENT
    DEGAGE_LES_MOBILES ( IFR, IFM, INCREASE, Z );								--| ON DEGAGE AU DESSUS PAR CUMUL LIBRE OU DEPLACEMENT DE BLOCS MOBILES (SI LE REQUIS EST <0 PAS DE PB, LE BLOC VIDE DE DERRIERE EST PRIS)
    if ABP /= null then ABP.all.ATTRS(LOCKED) := VERROU; end if;						--| S IL ETAIT MOBILE REMETTRE L ETAT DE VERROUILLAGE
    if IFR /= 0 then										--| DEGAGEMENT DERRIERE REUSSI : UN LIBRE D'AU MOINS INCREASE ENTETES
      AGRANDIT_SUR_PLACE( BLK( IFR ).PHY_HSIZE );								--| LOT 6A : CBFREE PERDAIT T_DEMANDEE AU LIEU D'INCREASE
      RECADRE_IALLOC( Z, IB, IFR + SHDRS(1) );
      goto FIN;
    end if;
  end DEGAGEMENT_ARRIERE;

--|	DEGAGEMENT DERRIERE ECHOUE
  if (ABP = null) or else ABP.all.ATTRS(LOCKED) then							--| LE BLOC EST FIXE OU MOBILE MAIS VERROUILLE
    PLEIN;
  end if;

--|	LE BLOC EST MOBILE NON VERROUILLE PAS D'AUTRE SOLUTION QUE DE FAIRE UNE REALLOCATION AILLEURS
REALLOUER:       
  declare
    ATTRS	      : constant HDL_ATTRS  := ABP.all.ATTRS;							--| LOT 6A : TOUS LES ATTRIBUTS SONT RENDUS TELS QUELS
    IDATA_SRC   : constant IHDR       := IB + SHDRS(1);
    IDATA_DST   : IHDR;
  begin
    ABP.all.ATTRS(LOCKED) := TRUE;									--| LE VERROUILLER POUR QU'IL NE PARTE PAS LORS DE L'ALLOCATION
    IDATA_DST := ALLOCATION_DE_BLOC ( NB_BITS, ABP, Z );
    ABP.all.ATTRS := ATTRS;
    if IDATA_DST = 0 then
      PLEIN;											--| LOT 6A : LE BLOC RESTE TEL QUEL
    end if;
    BLOCK_MOVE ( Z, IDATA_SRC, IDATA_DST, T_ACTUELLE-1 );							--| TRANFERER LES DONNEES AU DESSUS DE L'ENTETE
    LIBRE( IB, T_ACTUELLE );										--| LIBERER L'ANCIEN BLOC
    UPD_FREE_BYTES ( Z, T_ACTUELLE );									--| LOT 6A : SA PLACE EST LIBRE (ELLE N'ETAIT PAS COMPTEE)
  end REALLOUER;

<<FIN>>
  GZ_ROOT_HDL := null;										--| PLUS DE HDL
  GZ_ROOT_PTR := NULL_ADDRESS;									--| NI DE ADR A NE PLUS BOUGER

end	SET_SIZE;
	--------------------------------------------------------------------------------------------------------------


					---------------
          procedure				SET_HANDLE_SIZE			( H :HDL;
									  NB_BITS :LONG )

is
  ABP		: A_BP_HDR	:= TO_A_BP_HDR( H );						--| ADRESSE DU MAITRE
  Z		: ZONE;
  IDATA		: IHDR;
begin
  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "SET_HANDLE_SIZE ENTREE" ); end if;

  if ABP = null then										--| LOT 6A : POIGNEE NULLE : ERREUR (LE NEW_HANDLE FAIT ICI ETAIT PERDU,
    ERREUR( HDL_IS_NIL );										--| H ETANT EN MODE IN DANS LA SPECIFICATION)
  end if;
  PROLOGUE_HDL( ABP, Z );										--| VERIFIER LE BLOC, RETOURNER L'ADRESSE DU MAITRE ET LA ZONE
  if ABP.all.ATTRS( INROM ) then									--| PAS DE RETAILLE DES BLOCS ROM ; UN BLOC VERROUILLE PEUT
    ERREUR( BLK_IS_LOCKED );										--| CROITRE SUR PLACE (SET_SIZE)
  end if;

  if ABP.all.ADATA = NULL_ADDRESS then									--| LA POIGNEE EST VIDE
    declare
      ATTRS	: constant HDL_ATTRS	:= ABP.all.ATTRS;						--| LOT 6A : GARDES (L'ALLOCATION LES REMET A FAUX)
    begin
      IDATA := ALLOCATION_DE_BLOC( NB_BITS, ABP, Z );							--| TENTER D'ALLOUER LE BLOC DEMANDE (QUI REMPLIT LE MAITRE)
      ABP.all.ATTRS := ATTRS;
    end;
    if IDATA = 0 then ERREUR( MEMORY_FULL ); end if;							--| LOT 6A : (BLK( 0 ) : CONSTRAINT_ERROR)
  else												--| LA POIGNEE N'EST PAS VIDE
    SET_SIZE( Z, ABP.all.ADATA, ABP, NB_BITS );								--| LA RETAILLER
  end if;

  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "SET_HANDLE_SIZE SORTIE" ); end if;

end	SET_HANDLE_SIZE;
	--------------------------------------------------------------------------------------------------------------


--|#################################################################################################
--|		FUNCTION HANDLE_ZONE
function HANDLE_ZONE ( H :HDL ) return ZONE is
  Z	:ZONE;
  ABP	:A_BP_HDR	:= TO_A_BP_HDR ( H );
begin
  if ABP = null then ERREUR( HDL_IS_NIL ); end if;							--| SI LA POIGNEE EST NIL, UNE ERREUR SE PRODUIT
  PROLOGUE_HDL ( ABP, Z );				--| VERIFIER LE BLOC, RETOURNER L'APM ET LA ZONE
  return Z;					--| RETOURNER LA ZONE
end HANDLE_ZONE;
--|#################################################################################################
--|		FUNCTION RECOVER_HANDLE
function RECOVER_HANDLE ( P :PTR ) return HDL is
  ABPH		: A_BP_HDR	:= HDR_OF_PTR(P);						--| POINTER L'ENTETE DU BLOC
  G		: HDR_TYP		:= ABPH.all.TYP;						--| PRENDRE SON TYPE
  Z		: ZONE		:= ABPH.all.Z;
  H		: A_BP_HDR;
begin
  if G = FREE_BLK then ERR := BLK_IS_FREE; return null;			--| LE BLOC NE DOIT PAS ETRE LIBRE
  elsif G = FIX_BLK then ERR := BLK_IS_LOCKED; return null;			--| IL NE DOIT PAS ETRE FIXE NON PLUS
  else					--| LE BLOC EST MOBILE, ON CONTINUE
    VERIF_Z( Z );					--| VERIFIER LA ZONE VERS LAQUELLE ON POINTE AINSI
    H := ABPH.all.H_NEXT_FREE;				--| POINTER LE PM VIA LE DECALAGE SUR LA ZONE
    if H.all.ADATA /= P then ERR := NOT_IN_ZONE; end if;			--| SI LE PM EST MAUVAIS ON S'EST SANS DOUTE TROMPE DE ZONE
    return TO_HDL ( H );				--| TOUT EST BIEN, RETOURNER LA HDL TROUVEE
  end if;
end RECOVER_HANDLE;
	--------------------------------------------------------------------------------------------------------------


procedure REALLOC_HANDLE ( H :HDL; NB_BITS :LONG ) is
  Z	:ZONE;
  IB	:IHDR;
  ABP	:A_BP_HDR	:= TO_A_BP_HDR ( H );
begin
  if ABP = null then ERREUR( HDL_IS_NIL ); end if;							--| SI LA POIGNEE EST NIL, UNE ERREUR SE PRODUIT
  PROLOGUE_HDL ( ABP, Z );				--| VERIFIER LE BLOC, RETOURNER LA ZONE
  if ABP.all.ATTRS(LOCKED) or else ABP.all.ATTRS(INROM) then		--| POUR UNE POIGNEE POINTANT UN BLOC DE ROM OU.LOCKED
    ERREUR( BLK_IS_LOCKED );										--| PAS DE REALLOCATION POSSIBLE
  end if;
  if ABP.all.ADATA /= NULL_ADDRESS then									--| S'IL EXISTE DES DONNEES DERRIERE, LES DETRUIRE
    DETRUIRE_BLK ( ABP.all.ADATA, Z );
    ABP.all.ADATA := NULL_ADDRESS;									--| LOT 6A : POIGNEE VIDE SI L'ALLOCATION ECHOUE (ELLE DESIGNAIT LE BLOC LIBERE)
  end if;
  IB := ALLOCATION_DE_BLOC ( NB_BITS, ABP, Z );								--| TENTER D'ALLOUER LE BLOC DEMANDE (QUI REMPLIT LE MAITRE)
  if IB = 0 then ERREUR( MEMORY_FULL ); end if;								--| LOT 6A : (CZ( 0 ) : CONSTRAINT_ERROR)
end REALLOC_HANDLE;
--|#################################################################################################
   
--|-------------------------------------------------------------------------------------------------
--|		ALLOCATING AND RELEASING NONRELOCATABLE BLOCKS
--|-------------------------------------------------------------------------------------------------
   
--|#################################################################################################
--|		FUNCTION NEW_PTR
function NEW_PTR ( NB_BITS :LONG; Z :ZONE:= GET_ZONE ) return PTR is
  IB	:IHDR;
begin
  RESRV_MEM ( NB_BITS, Z );				--| FAIRE UNE RESERVE BASSE POUR PLACER LE BLOC FIXE AUSSI BAS QUE POSSIBLE
  IB := ALLOCATION_DE_BLOC ( NB_BITS, null, Z );			--| ALLOUER LE BLOC DEMAND
  if IB = 0 then ERREUR( MEMORY_FULL ); end if;								--| LOT 6A : (CZ( 0 ) : CONSTRAINT_ERROR)
  return PTR( Z.all.CZ(IB)'ADDRESS );
end NEW_PTR;
--|#################################################################################################
--|		PROCEDURE DISPOS_PTR
procedure DISPOS_PTR ( P :PTR ) is
  Z	:ZONE;
begin
  if P /= NULL_ADDRESS then				--| NE RIEN FAIRE SI POINTEUR NIL
    VERIF_BLK_Z( null, P, Z );				--| S'IL Y A EFFECTIVEMENT DES DONNEES POINTEES, VERIFIER LE CHAINAGE DU BLOC VERS LA ZONE AINSI QUE CETTE DERNIERE
    DETRUIRE_BLK( P, Z );				--| DETRUIRE LE BLOC
  end if;
end DISPOS_PTR;
--|#################################################################################################
--|		FUNCTION GET_PTR_SIZE
function GET_PTR_SIZE ( P :PTR ) return LONG is
  Z	:ZONE;
begin
  if P = NULL_ADDRESS then ERREUR( NO_FIX_BLK ); end if;			--| EXCEPTION SI POINTEUR NIL
  VERIF_BLK_Z ( null, P, Z );				--| VERIFIER
  return BLK_USED_SIZE( P );				--| RETOURNER LA TAILLE UTILISEE
end GET_PTR_SIZE;
--|#################################################################################################
--|		PROCEDURE SET_PTR_SIZE
procedure SET_PTR_SIZE ( P :PTR; NB_BITS :LONG ) is
  Z	:ZONE;
begin
  if P = NULL_ADDRESS then ERREUR( NO_FIX_BLK ); end if;			--| EXCEPTION SI POINTEUR NIL
  VERIF_BLK_Z ( null, P, Z );				--| VERIFIER
  SET_SIZE ( Z, P, null, NB_BITS );				--| TENTER LA RETAILLE DE BLOC FIXE (ABP=NULL)
end SET_PTR_SIZE;
--|#################################################################################################
--|		FUNCTION PTR_ZONE
function PTR_ZONE ( P :PTR ) return ZONE is
  Z: ZONE;
begin
  if P = NULL_ADDRESS then ERREUR( NO_FIX_BLK ); end if;			--| EXCEPTION SI POINTEUR NIL
    VERIF_BLK_Z ( null, P, Z );				--| SINON, VERIFIER LE CHAINAGE DU BLOC VERS LA ZONE AINSI QUE CETTE DERNIERE
    return Z;					--| RETOURNER LA ZONE
end PTR_ZONE;
--|-------------------------------------------------------------------------------------------------
   
--|-------------------------------------------------------------------------------------------------
--|	CONTROLLING SPACE IN STACK AND HEAP
--|-------------------------------------------------------------------------------------------------
--|#################################################################################################
--|		FUNCTION FREE_MEM;
function FREE_MEM ( Z :ZONE:= GET_ZONE ) return SBYTES is
begin
  return Z.all.EZ.CBFREE;
end FREE_MEM;
--|#################################################################################################
--|		FUNCTION MAX_BLOCK
function MAX_BLOCK ( Z :ZONE:= GET_ZONE ) return LONG is			--| RETOURNE LA TAILLE EN BITS DU PLUS GRAND CONTIGU POSSIBLEPAR COMPACTION (SANS LA FAIRE VRAIMENT)
  IBV	:IHDR;
  GAIN	:SHDRS;
begin
  GAIN_PAR_COMPACTION ( SHDRS'LAST, Z, IBV, FALSE, GAIN );			--| TESTER LE GAIN PAR COMPACTION AVEC UNE DEMANDE MAXIMALE
  if GAIN = 0 then return 0; end if;
  return S_IN_BITS( GAIN - 1 );									--| LOT 6A : LA TAILLE ALLOUABLE, SANS L'EN-TETE DU BLOC
end MAX_BLOCK;
--|#################################################################################################
--|		PROCEDURE MAX_MEM
procedure MAX_MEM ( NB_BITS :out LONG; Z :ZONE:= GET_ZONE ) is		--| PLUS GRAND CONTIGU APRES PURGE ET COMACTION EFFECTIVES
  INUTILE1, INUTILE2: SHDRS; INUTILE3: IHDR; TZ : ZONE:= Z; GAIN: SHDRS;
begin
  GAIN_PAR_PURGE( SHDRS'LAST, TZ, INUTILE3, INUTILE2, TRUE, INUTILE1 );		--| PURGER LE TAS AU MAXIMUM
  GAIN_PAR_COMPACTION( SHDRS'LAST, TZ, INUTILE3, TRUE, GAIN );		--| COMPACTER LE TAS AU MAXIMUM, RETOURNER LA TAILLE DU PLUS GRAND BLOC CONTIGU
  if GAIN = 0 then NB_BITS := 0; else NB_BITS := S_IN_BITS( GAIN - 1 ); end if;					--| LOT 6A : LA TAILLE ALLOUABLE
end MAX_MEM;
--|#################################################################################################
--|		FUNCTION COMPACT_MEM
function COMPACT_MEM ( NB_BITS :LONG; Z :ZONE:= GET_ZONE ) return LONG is
  IBV	:IHDR;
  REQUIS	:SHDRS	 := S_IN_HDRS( NB_BITS) + 1;
  GAIN	:SHDRS;
begin
  GAIN_PAR_COMPACTION ( REQUIS, Z, IBV, TRUE, GAIN ); 
  if GAIN = 0 then return 0; end if;
  return S_IN_BITS( GAIN - 1 );									--| LOT 6A : LA TAILLE ALLOUABLE
end COMPACT_MEM;
--|#################################################################################################
--|		PROCEDURE RESRV_MEM
procedure RESRV_MEM ( NB_BITS :LONG; Z :ZONE:= GET_ZONE ) is
  B	:IHDR	:= 1;			--| LE BAS DE TROU EST INITIALISE AU BLOC 1
  F	:IHDR;
  H	:A_BP_HDR;
  NEED	:SHDRS	:= PHY_HSIZE( NB_BITS );		--| DETERMINER LA TAILLE PHYSIQUE SUIVANT CE QUI EST REQUIS
  HOLE_SIZE	:SHDRS;
  BLK	:CORPSZONE renames Z.all.CZ;
begin
<<CHERCHE_TROU>>
  F := B; HOLE_SIZE := 0;				--| METTRE LE FRONT SUR LA BASE ET INITIALISER HOLE_SIZE
<<TRAITE_FRONT>>
  if BLK(F).TYP = FIX_BLK then 
    goto BLK_FIXE; end if;				--| SI LE BLOC EST FIXE ON VA REESSAYER PLUS HAUT
      
  if BLK(F).TYP = FREE_BLK then				--| SI LE BLOC EST LIBRE, IL EST CANDIDAT
    goto BLK_OK;
  end if;
      
  H := BLK(F).H_NEXT_FREE;				--| LE BLOC EST MOBILE, ALLER REGARDER LE POINTEUR MAITRE
  if H.all.ATTRS(LOCKED) then				--| SI CE POINTEUR MAITRE INDIQUE UN BLOC VERROUILLE, ALLER AU BLOC FIXE
    goto BLK_FIXE;
  end if;
<<BLK_OK>>
  HOLE_SIZE := HOLE_SIZE + BLK(F).PHY_HSIZE;			--| LE BLOC EST CANDIDAT, COMPTABILISER SA TAILLE EN HDRS
  if HOLE_SIZE >= NEED then				--| SI L'ON A ASSEZ D'ESPACE POTENTIEL
    DEGAGE_LES_MOBILES ( B, F, HOLE_SIZE, Z );			--| ESSAYER DE DEGAGER AILLEURS LES RELOGEABLES OU DE PURGER LES BLOCS MOBILES
    if B = 0 then B := F; 
      goto CHERCHE_TROU; end if;				--| LE DEGAGEMENT A ECHOUE, ON RECOMMENCE AU FRONT MONTE PAR DEGAGELESMOBILES
    Z.all.EZ.IALLOC := B;										--| LOT 6A : L'ALLOCATION QUI SUIT PARTIRA DE CE TROU BAS (ELLE PARTAIT
												--| D'IALLOC, PEUT-ETRE PLUS HAUT : LE BLOC FIXE N'Y ALLAIT PAS)
    return;					--| ON A REUSSI A FAIRE LA RESERVE, TERMINER
  else F := F + BLK(F).PHY_HSIZE; 
    goto TRAITE_FRONT;				--| PAS ASSEZ D'ESPACE POTENTIEL, TRAITER LE BLOC DE FRONT SUIVANT
  end if;    
 <<BLK_FIXE>>
  B := F + BLK(F).PHY_HSIZE;				--| MONTER LA BASE POTENTIELLE AU DESSUS DU FRONT
  if B < Z.all.EZ.ILIMIT then 
     goto CHERCHE_TROU; end if;				--| SI LE BFZ EST DEVANT, IL Y A ENCORE DE L'ESPOIR
end RESRV_MEM;
--|#################################################################################################
--|		PROCEDURE PURGE_SPACE
procedure PURGE_SPACE ( TOTAL, CONTIG :out LONG; Z :ZONE:= GET_ZONE ) is
  IBV :IHDR; GAINTOTAL, GAINCONTIG :SHDRS;
begin
  GAIN_PAR_PURGE ( SHDRS'LAST, Z, IBV, GAINCONTIG, FALSE, GAINTOTAL );		--| DEMANDER UN TRES GRAND ESPACE REQUIS
  TOTAL := S_IN_BITS( GAINTOTAL );
  CONTIG := S_IN_BITS( GAINCONTIG );
end PURGE_SPACE;
--|#################################################################################################
--|		PROCEDURE PURGE_MEM
procedure PURGE_MEM ( NB_BITS :LONG; Z :ZONE := GET_ZONE ) is
  NEED	:SHDRS	:= S_IN_HDRS(NB_BITS) + 1;
  TOTAL, CONTIG	:SHDRS;
  BV	:IHDR;
begin
  GAIN_PAR_PURGE ( NEED, Z, BV, CONTIG, TRUE, TOTAL );
end PURGE_MEM;
--|#################################################################################################
   
   
--|-------------------------------------------------------------------------------------------------
--|		GROW ZONE OPERATIONS
--|-------------------------------------------------------------------------------------------------

--|#################################################################################################
--|		PROCEDURE SET_GROW_ZONE;
procedure SET_GROW_ZONE ( GROW_ZONE :ADDRESS; Z :ZONE:= GET_ZONE ) is
begin 
  Z.all.EZ.ARGP := GROW_ZONE;
end SET_GROW_ZONE;
--|#################################################################################################
--|		FUNCTION GZ_SAVE_HND
function GZ_SAVE_HND return HDL is
begin 
  return GZ_ROOT_HDL;
end GZ_SAVE_HND;
--|-------------------------------------------------------------------------------------------------
--|		MISCELLANEOUS ROUTINES
--|-------------------------------------------------------------------------------------------------
   
--|-------------------------------------------------------------------------------------------------
--|		PROCEDURE BLOCK_MOVE
procedure BLOCK_MOVE ( Z :ZONE; ISRC, IDST :IHDR; COUNT :SHDRS ) is
  S	:IHDR	:= ISRC;
  D	:IHDR	:= IDST;
begin
  if (IDST = ISRC) or (COUNT = 0) then 
    return; end if;					--| NE RIEN FAIRE SI TRANSFERT A LA MEME ADRESSE
  if IDST < ISRC then				--| ADRESSES DE DESTINATION AU DESSOUS DE L'ADRESSE SOURCE, COPIER EN MONTANT
    for N in 1..COUNT loop Z.all.CZ(D):= Z.all.CZ(S);
      D:= D + SHDRS(1); S:= S+SHDRS(1);
    end loop;
  else					--| ADRESSES DESTINATION AU DESSUS DES ADRESSES SOURCES, COPIER EN DESCENDANT (UN RECOUVREMENT PEUT SE PRODUIRE)
    declare
      OFFSET	: SHDRS	:= COUNT - SHDRS(1);		--| DECALAGE DES POINTEURS A NOCTETS -1
    begin
      D := D + OFFSET; S := S + OFFSET;				--| MONTER LES POINTEURS
      for N in 1..COUNT loop Z.all.CZ(D):= Z.all.CZ(S);
        D:= D - SHDRS(1);
        S:= S - SHDRS(1);
      end loop;
    end;
  end if;
end BLOCK_MOVE;


--______________________________________________________________________________________________________________________

	function			TOP_MEM			return PTR is
begin 
  return PTR( OFFSET_ADDRESS( RAM.CZ( RAM.CZ'LAST )'ADDRESS, BP_HDR'SIZE/STORAGE_UNIT ) );

end	TOP_MEM;


					--------
	procedure				MOVE_HHI				( H :HDL )
is
  H1      	  :HDL      	  := H;
begin null;

end	MOVE_HHI;
	--------------------------------------------------------------------------------------------------------------


					---------------
	procedure				VALIDATION_ZONE			( Z :ZONE; MSG :STRING )

is
  I_PARCOURS		: IHDR		:= 1;
  ZONE_INVALIDE		: exception;
  BPH			: BP_HDR;

begin
  while I_PARCOURS <= Z.all.LAST loop
    BPH := Z.all.CZ( I_PARCOURS );

    declare
      PHY_SIZE_EXCESS	: BOOLEAN		:= LONG( BPH.PHY_HSIZE ) >= LONG( Z.all.LAST );
    begin
      if PHY_SIZE_EXCESS or (BPH.PHY_HSIZE = 0) then PUT( "TAILLE PHY ANORMALE " ); raise ZONE_INVALIDE; end if;
    end;

    case BPH.TYP is
    when MAST =>
      declare
        DIFF_ADR_BASSE	: INT		:= DIFF_ADDRESS( BPH.ADATA, Z.all'ADDRESS );
        DIFF_ADR_HAUTE	: INT		:= DIFF_ADDRESS( BPH.ADATA, Z.all.CZ( Z.all.LAST )'ADDRESS );
        ADATA_HORS_ZONE	: BOOLEAN		:= (DIFF_ADR_BASSE < 0) or (DIFF_ADR_HAUTE > 0);
      begin
        if ADATA_HORS_ZONE    then PUT( " ADATA HORS ZONE " ); raise ZONE_INVALIDE; end if;
        if BPH.PHY_HSIZE /= 1 then PUT( " TAILLE PHY /= 1 " ); raise ZONE_INVALIDE; end if;
      end;

    when REL_BLK | FIX_BLK =>
      declare
        ESP_VIDE_NOT_OK	: BOOLEAN		:= BPH.ESPACE_VIDE >= BP_HDR'SIZE / STORAGE_UNIT;
        REF_ZONE_INVAL	: BOOLEAN		:= BPH.Z /= Z;
      begin
        if ESP_VIDE_NOT_OK then PUT( " ESPACE VIDE EXCESSIF " ); raise ZONE_INVALIDE; end if;
        if REF_ZONE_INVAL  then PUT( " REF ZONE INCORRECTE " );  raise ZONE_INVALIDE; end if;
      end;

    when others => null;
    end case;

    I_PARCOURS := I_PARCOURS + SHDRS( BPH.PHY_HSIZE );
  end loop;

exception
  when CONSTRAINT_ERROR =>
    PUT_LINE( MSG & " ZONE INVALIDE ! (CONSTRAINT_ERROR) " & "HDR" & IHDR'IMAGE( I_PARCOURS ) );
  when ZONE_INVALIDE =>
    PUT_LINE( MSG & " ZONE INVALIDE ! " & "HDR" & IHDR'IMAGE( I_PARCOURS ) );

end	VALIDATION_ZONE;
	--------------------------------------------------------------------------------------------------------------


begin 

	-- A FAIRE AVANT TOUT APPEL A UNE ROUTINE DE MEMORY ! (SOUS CONDITION QUE L ON INSTALLE LES SERVICES DU SYSTEME

  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_MEMORY ) := MEMORY_TOC'ADDRESS;					--| METTRE L'ADRESSE DE LA TABLE DES ADRESSES DE ROUTINES DE MEMORY DANS LA TABLE DES TABLES
  end if;

	-- MAINTENANT MEMORY PEUT ËTRE APPELE PAR L INTERFACE

  declare
    function TO_ZONE is new UNCHECKED_CONVERSION( ADDRESS, ZONE );
  begin
    CUR_ZONE := ORIG_ZONE;

    declare
      ZL	: IHDR;	for ZL use at RAM.LAST'ADDRESS;
    begin
      ZL := IHDR(HDRS_IN_RAM);
    end;

    RAM.EZ := (	ILIMIT		=> RAM.CZ'LAST,							--| INDICE DE LA DERNIERE ENTETE DU TAS UTILISABLE (APRES IL Y A UNE PILE SI CET INDICE DIFFERE DE CZ'LAST)
		ILAST		=> RAM.CZ'LAST,							--| INDICE DE LA PREMIERE ENTETE DE BLOC LIBRE APRES LAQUELLE IL N'Y A PLUS QUE DES BLOCS LIBRES (LA PILE PEUT DESCENDRE A L'ENTETE SUIVANTE)
		IALLOC		=> 1,								--| INDICE DE LA PREMIERE ENTETE POUR ESSAYER UNE ALLOCATION
		IPURGE		=> 1,								--| INDICE DE LA PREMIERE ENTETE POUR ESSAYER UNE PURGE
		H_LIBRE		=> null,								--| PREMIERE HDL LIBRE
		PURGE_PROC	=> NULL_ADDRESS,							--| ROUTINE D'AVERTISSEMENT DE PURGE
		ARGP		=> NULL_ADDRESS,							--| ROUTINE POUR GAGNER DE LA PLACE
		CHDLS		=> 0,								--| NOMBRE DE HDL ALLOUEES
                    CBFREE		=> S_IN_BYTES( SHDRS( RAM.CZ'LAST ) - 1 ),				--| LOT 6A : LE BLOC LIBRE INITIAL (LE BLOC DE FIN EN EST RETIRE)
		QUOTA		=> 32								--| NOMBRE DE POINTEURS MAITRES ALLOUES A CHAQUE REQUETE HDLSUPPLEMENTAIRES
 	           );
    RAM.CZ( 1 ) := (										--| TOUTE LES PLACES SAUF LA DERNIERE (FIXE DE FIN)
		TYP		=> FREE_BLK,
		PHY_HSIZE		=> SHDRS( RAM.CZ'LAST ) - 1,						--| NOMBRE TOTAL D ENTETES MOINS LA FINALE
		ATTRS		=> (others => FALSE),
		ESPACE_VIDE	=> 0,
		Z		=> null,
		H_NEXT_FREE	=> null,
		ADATA		=> NULL_ADDRESS
		);
    RAM.CZ( RAM.CZ'LAST ) := (									--| LE FIXE DE FIN
		TYP		=> FIX_BLK,
		PHY_HSIZE		=> 1,
		ATTRS		=> (others => FALSE),
		ESPACE_VIDE	=> 0,
		Z		=> CUR_ZONE,
		H_NEXT_FREE	=> null,
		ADATA		=> NULL_ADDRESS
		);

	-- NOTE : CES ROUTINES SONT EN ACCES DIRECT (PAS DE DISPATCH PAR L INTERFACE)
    NEW_ZONE( HEAP_SIZE => 128 * 1024, STACK_SIZE => 32 *1024 );						--| 128 KO DE TAS ET 32 KO DE PILE SYSTEME PRISE DANS LA ZONE D'ORIGINE
    SYS_ZONE := CUR_ZONE;										--| LA NOUVELLE ZONE COURANTE EST GARDEE DANS SYS_ZONE
    CUR_ZONE := ORIG_ZONE;										--| SE REMETTRE DANS LA GRANDE ZONE D'ORIGINE
  end;
--============================================================================================================
end IMPL;
