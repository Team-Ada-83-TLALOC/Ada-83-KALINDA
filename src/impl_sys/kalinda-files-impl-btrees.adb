--	1	2	3	4	5	6	7	8	9	10	11	12

separate ( KALINDA.FILES.IMPL )


			package body	BTREES			is



  function  NODE_INPUT	is new CACHES.INPUT ( NODE );
  procedure NODE_OUTPUT	is new CACHES.OUTPUT( NODE );




	procedure			BTOPEN			( T	:in out TREE;
							  VOL	:VOLUME )
  is
    IDX			: OFILE			:= ALLOCENQUEUEFCB( VOL ).IDX;
    VO			: VOLS.OBJET		renames VCB( VOL ).HVOL.all.all;
    VH			: VOL_HDR			renames VO.E;
    FC			: FCB			renames VO.T( IDX );
  begin
    T.FIL:= (VOL, IDX);										--| FILETYPE DU FICHIER ARBRE
    FC := (											--| ALLOUER ET REMPLIR LE FCB
	NEXT		=> VH.OPENFILES,								--| POUR LE CHAINAGE
	VOL		=> VOL,									--| VOLUME SUPPORT
	DATAFORK		=> TRUE,									--| NATURE DATA OU RESOURCE
	IOWNER		=> 0,									--| ID DU PARENT
	IFIL		=> 1,									--| ID DE FICHIER
	FLAGS		=> (others=> FALSE),							--| PAS DE CARACTERE SPECIAL
	NAM		=> (0, (others=>' ')),							--| LE NOM SIMPLE
	LEOF		=> LONG( T.NBUSEDBLOCS ) * TYPES.DISK_BLOC'LENGTH,				--| FIN LOGIQUE AU NB DE BLOCS UTILISES
	PEOF		=> LONG( T.NBBLOCS )     * TYPES.DISK_BLOC'LENGTH,				--| FIN PHYSIQUE AU NB DE BLOCS DISPONIBLES
	MARK		=> 0,									--| MARQUE AU DEBUT
	ALLOC		=> T.ALLOC,								--| REPORTER AU FICHIER LE CLUMP DU VOLUME
	EXT		=> T.XTT,									--| LE TRIPLET INITIAL D'EXTENSIONS
	SHARED_STATUS	=> NO,
	MODE		=> INOUT_FILE,								--| MODE D'OUVERTURE ADA
	NAME		=> null,									--| NOM DE FICHIER COMPLET AVEC CHEMIN
	FORM		=> null									--| OPTIONS EVENTUELLES
	);
    VH.OPENFILES := IDX;

  end	BTOPEN;



	procedure			BTFLUSH			( T :TREE )
  is
    VR			: VCB_REC			renames VCB( T.FIL.VOL );
    VH			: VOL_HDR			renames VR.HVOL.all.all.E;
    C			: CACHES.BLOC_CACHE		:= VH.CACHE;
  begin
    CACHES.FLUSH( CACHE => C, FIL => T.FIL );
    DSK_VOL_INFO_OUTPUT( VH.PERIPH, 3, VR.DSK_INFO );

  end	BTFLUSH;



	procedure			BTCLOSE			( T :in out TREE )
  is
  begin
    BTFLUSH( T );
    DEQUEUE_FREE_FCB( T.FIL );

  end	BTCLOSE;


										pragma PAGE;

	procedure			GET_BT_NODE		( F	:FILE_TYPE;
							  TR	:in out TREE;
							  NN	:out NODENUM )
   is												--| DONNE LE No D'UN NOEUD NEUF, PRIS APRES LA FIN LOGIQUE DU FICHIER ARBRE
    FC		: FCB		renames VCB( F.VOL ).HVOL.all.all.T( F.IDX );

  begin												--| LES NOEUDS LIBERES NE SONT PAS RECYCLES (VOIR DEL_BT_NODE)
    if TR.NBUSEDBLOCS >= TR.NBBLOCS then								--| IL NE RESTE PLUS DE BLOCS LIBRE
      declare
        SIZE	: LONG	:= TYPES.DISK_BLOC'SIZE / STORAGE_UNIT;						--| TAILLE D'UN NOUVEAU BLOC
      begin
        SYNC_ALLOCATE( F, POSITIVE( SIZE ) );								--| DEMANDE UN NOUVEAU BLOC
        TR.NBBLOCS:= FLOB_OFS( FC.PEOF / SIZE );								--| CHANGEMENT DU NOMBRE TOTAL DE BLOCS
      end;
    end if;

    FC.LEOF        := FC.LEOF + TYPES.DISK_BLOC'LENGTH;							--| REPOSITIONNER LA FIN LOGIQUE
    TR.NBUSEDBLOCS := TR.NBUSEDBLOCS + 1;								--| UN NOUVEAU BLOC UTILISE
    NN             := NODENUM( TR.NBUSEDBLOCS );								--| CE DERNIER DONNE SON NUMERO

  end	GET_BT_NODE;




	procedure			DEL_BT_NODE		( TR :in out TREE;
							  NN :NODENUM )
  is
    F		: FILE_TYPE	:= TR.FIL;
    FC		: FCB		renames VCB( F.VOL ).HVOL.all.all.T( F.IDX );
    N		: NODE		:= NODE_INPUT( F, FLOB ( NN ) );					--| AMENER LE BLOC A LIBERER (IL PEUT Y AVOIR DES OPERATIONS A FAIRE AVEC)
  begin
    case N.KIND is
    when STEM =>											--| POUR UN NOEUD TIGE, RIEN A FAIRE
      null;
    when LEAF =>											--| POUR UN NOEUD FEUILLE, IL FAUT DESENCHAINER LE BLOC DE SES PRECEDENT ET SUIVANT

      if N.PREC /= 0 then
        declare
          NP	: NODE		:= NODE_INPUT( F, FLOB ( N.PREC ) );
        begin
          NP.NEXT := N.NEXT;
          NODE_OUTPUT( F, FLOB( N.PREC ), NP );
        end;
      end if;

      if N.NEXT /= 0 then
        declare
          NS	: NODE		:= NODE_INPUT( F, FLOB( N.NEXT ) );
        begin
          NS.PREC := N.PREC;
          NODE_OUTPUT ( F, FLOB( N.NEXT ), NS );
        end;
      end if;

    when others =>
      null;--    RAISE INTERNALEXCEPTION;
    end case;

    declare
      FN			: NODE( FREE );								--| UN NOEUD LIBRE PROPREMENT INITIALISE
    begin
      FN.NEXT := 0;
      NODE_OUTPUT( F, FLOB( NN ), FN );									--| LE BLOC EST MARQUE LIBRE MAIS N'EST PAS RECYCLE : LES NUMEROS
    end;												--| DE NOEUDS NEUFS SUIVENT NBUSEDBLOCS (VOIR GET_BT_NODE)

  end	DEL_BT_NODE;

										pragma PAGE;

  function  NUMBERBEFOREEQUAL	(  N :NODE; KEY :KEY_TYPE ) return ELTCOUNT;




	procedure			DESCENTE_INSERTION		( NN	:in out NODENUM;
							  TR	:in out TREE;
							  FEUIL	:LEAFELT;
							  INDIC	:in out INDICATION;
							  INSERTUP:out STEMELT )
  is
    N		: NODE		:= NODE_INPUT( TR.FIL, FLOB( NN ) );
    ELTBEFORE	: ELTCOUNT	:= NUMBERBEFOREEQUAL( N, FEUIL.KEY );					--| 0 POSSIBLE DANS UNE FEUILLE DONT LA PREMIERE CLE A ETE SUPPRIMEE
  begin
    case N.KIND is

    when STEM =>											--| ON EST DESCENDU DANS UN NOEUD INTERMEDIAIRE
      declare
        INSERTTIGE	: STEMELT;									--| EVENTUELLE TIGE POUR UN BLOC AJOUTE (SUITE A UNE INSERTION DEBORDANTE CAUSE D'UNE PARTITION)
      begin
        if ELTBEFORE = 0 then ELTBEFORE := 1; end if;							--| CLE INFERIEURE A TOUTES LES TIGES : PREMIER FILS
        DESCENTE_INSERTION( N.PTR( ELTBEFORE ).DAT, TR, FEUIL, INDIC, INSERTTIGE );				--| DESCENDRE DANS LA TIGE DE CE NIVEAU AU NIVEAU INFERIEUR

--|------------ REMONTEE
        if INDIC = INSERT then									--| A LA REMONTEE ON A UNE INSERTION A FAIRE

          if N.NUMELT < STEMELTCOUNT'LAST								--| IL RESTE UNE PLACE
          then
            N.PTR( ELTBEFORE+2 .. N.NUMELT+1 ) := N.PTR( ELTBEFORE+1 .. N.NUMELT );				--| RECOPIER LES RECS PLUS LOIN
            N.PTR( ELTBEFORE+1 ) := INSERTTIGE;
            N.NUMELT := N.NUMELT + 1;
            NODE_OUTPUT( TR.FIL, FLOB( NN ), N );
            INDIC := NEANT;										--| RIEN A FAIRE AU DESSUS
          else											--| PAS DE PLACE POUR INSERER
            declare
              NNEWN		: NODENUM;
              NEWN		: NODE( STEM );								--| NOEUD A PREPARER
              NCOPY		: ELTCOUNT	:= N.NUMELT - ELTBEFORE;					--| NOMBRE DE RECS A DEPLACER
            begin
              GET_BT_NODE( TR.FIL, TR, NNEWN );								--| OBTENIR UN No DE BLOC FICHIER
              NEWN.NUMELT   := NCOPY + 1;								--| NOMBRE D'ELEMENTS DANS LE NOUVEAU NOEUD
              NEWN.PTR( 1 ) := INSERTTIGE;								--| METTRE LA FEUILLE DANS LE NOUVEAU NOEUD
              NEWN.PTR( 2 .. NCOPY+1 ) := N.PTR( ELTBEFORE+1 .. N.NUMELT );					--| RECOPIER LES RECS POST INSERTION DANS LE NOEUD SUIVANT

              N.NUMELT := N.NUMELT - NCOPY;								--| NOMBRE D'ELEMENTS DANS L'ANCIEN NOEUD
              NODE_OUTPUT( TR.FIL, FLOB( NN ), N );							--| REECRIRE LE NOEUD TIGE SCINDE
              INSERTUP := ( FEUIL.KEY, NNEWN );								--| TIGE A INSERER EN REMONTANT
              NODE_OUTPUT( TR.FIL, FLOB( NNEWN ), NEWN );							--| ECRIRE LE NOEUD
            end;
          end if;

        end if;
      end;

    when LEAF =>											--| ON EST ARRIVE DANS UN NOEUD FEUILLE
      if N.NUMELT < LEAFELTCOUNT'LAST then								--| IL RESTE UNE PLACE
        N.REC( ELTBEFORE+2 .. N.NUMELT+1 ) := N.REC( ELTBEFORE+1 .. N.NUMELT );					--| RECOPIER LES RECS PLUS LOIN
        N.REC( ELTBEFORE+1 ) := FEUIL;
        N.NUMELT := N.NUMELT + 1;
        INDIC    := NEANT;										--| RIEN A FAIRE AU DESSUS
        NODE_OUTPUT( TR.FIL, FLOB( NN ), N );
      else											--| PAS DE PLACE POUR INSERER
        declare
          NNEWN	: NODENUM;
          NEWN	: NODE( LEAF );									--| NOEUD A PREPARER
          NCOPY	: ELTCOUNT		:= N.NUMELT - ELTBEFORE;					--| NOMBRE DE RECS A DEPLACER
        begin
          GET_BT_NODE ( TR.FIL, TR, NNEWN );								--| OBTENIR UN No DE BLOC FICHIER
          if ELTBEFORE = 0 then									--| LA CLE PRECEDE LA PREMIERE DE LA FEUILLE PLEINE (APRES SUPPRESSIONS) :
            NCOPY := N.NUMELT - 1;									--| N GARDE FEUIL ET R1, LE NOUVEAU NOEUD RECOIT R2 .. RN
            NEWN.REC( 1 .. NCOPY ) := N.REC( 2 .. N.NUMELT );
            NEWN.NUMELT := NCOPY;
            N.REC( 2 ) := N.REC( 1 );
            N.REC( 1 ) := FEUIL;
            N.NUMELT := 2;
            INSERTUP := ( NEWN.REC( 1 ).KEY, NNEWN );							--| TIGE A INSERER EN REMONTANT
          else
            NEWN.REC( 1 ) := FEUIL;									--| METTRE LA FEUILLE DANS LE NOUVEAU NOEUD
            NEWN.REC( 2 .. NCOPY+1 ) := N.REC( ELTBEFORE+1 .. N.NUMELT );					--| RECOPIER LES RECS POST INSERTION DANS LE NOEUD SUIVANT
            NEWN.NUMELT := NCOPY + 1;									--| NOMBRE D'ELEMENTS DANS LE NOUVEAU NOEUD
            N.NUMELT := N.NUMELT - NCOPY;								--| NOMBRE D'ELEMENTS DANS L'ANCIEN NOEUD
            INSERTUP := ( FEUIL.KEY, NNEWN );								--| TIGE A INSERER EN REMONTANT
          end if;
          NEWN.PREC   := NN;										--| CHAINER
          NEWN.NEXT   := N.NEXT;
          NODE_OUTPUT( TR.FIL, FLOB( NNEWN ), NEWN );							--| ECRIRE LE NOUVEAU NOEUD

          N.NEXT   := NNEWN;										--| CHAINER
          NODE_OUTPUT( TR.FIL, FLOB( NN ), N );								--| ECRIRE LE NOEUD NN (MODIFIE EN CHAINAGE)
        end;
      end if;

    when others =>
      null;
    end case;

  end	DESCENTE_INSERTION;
										pragma PAGE;




	procedure			BTADD			( T	:in out TREE;
							  KEY	:KEY_TYPE;
							  DATA	:NODEDATA )
  is
    INDIC		: INDICATION	:= INSERT;
    TIGEREMONTEE	: STEMELT;
  begin
    DESCENTE_INSERTION ( T.BTROOT, T, (KEY, DATA), INDIC, TIGEREMONTEE );
    if INDIC = INSERT then
      declare
        NNEWN	: NODENUM;
        NEWN	: NODE( STEM );									--| NOEUD A PREPARER
        N		: NODE		:= NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );				--| NOEUD RACINE ACTUEL (POUR PRENDRE LA CLE 1)
        KEY	: KEY_TYPE;
      begin
        GET_BT_NODE( T.FIL, T, NNEWN );									--| OBTENIR UN No DE BLOC FICHIER
        if N.KIND = STEM then
          KEY := N.PTR( 1 ).KEY;									--| PREMIERE CLE DE LA RACINE ACTUELLE
        else
          KEY := N.REC( 1 ).KEY;
        end if;
        NEWN.PTR( 1 ) := ( KEY, T.BTROOT );								--| LA REINSERER
        NEWN.PTR( 2 ) := TIGEREMONTEE;									--| TIGE REMONTEE DE L'INSERTION
        NEWN.NUMELT   := 2;										--| NOMBRE D'ELEMENTS DANS LE NOUVEAU NOEUD
        NODE_OUTPUT( T.FIL, FLOB( NNEWN ), NEWN );							--| ECRIRE LE NOEUD

        T.BTROOT := NNEWN;										--| MENTIONNER COMME NOUVELLE RACINE
      end;
    end if;

  end	BTADD;





	procedure			BTFIND			( T	:TREE;
							  KEY	:KEY_TYPE;
							  TROUVEE :out KEY_TYPE;
							  DATA	:out NODEDATA )
  is
    N	: NODE	:= NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );						--| LE NOEUD RACINE
  begin

STEM_DESCENT:
    while N.KIND = STEM loop										--| POUR TOUS LES NOEUDS TIGES (FAIRE LA DESCENTE)
      declare
        TROUVEE_TIGE	: BOOLEAN	:= FALSE;
      begin
SEARCH_INFEQ:
        for NT in reverse 1..N.NUMELT loop								--| PARCOURIR LES ENREGISTREMENTS TIGES EN DESCENDANT LES CLES
          if N.PTR( NT ).KEY <= KEY then								--| A LA PREMIERE CLE DE TIGE <= A LA CLE DE RECHERCHE, DESCENDRE
            N := NODE_INPUT( T.FIL, FLOB( N.PTR( NT ).DAT ) );						--| POURSUIVRE LA RECHERCHE DANS CE NOEUD
            TROUVEE_TIGE := TRUE;
            exit SEARCH_INFEQ;
          end if;
        end loop SEARCH_INFEQ;
        if not TROUVEE_TIGE then									--| CLE INFERIEURE A TOUTES : AUCUNE FEUILLE NE LA CONTIENT
          raise LEAFNOTFOUND;										--| (LA DESCENTE BOUCLAIT SANS FIN)
        end if;
      end;
    end loop STEM_DESCENT;										--| ON EST SUR UN NOEUD FEUILLE

SEARCH_LEAF:
    for NT in reverse 1..N.NUMELT loop									--| PARCOURIR LES ENREGISTREMENTS FEUILLES EN DESCENDANT LES CLES
      if N.REC( NT ).KEY <= KEY then									--| LA CLE DE FEUILLE EST <= A LA CLE DE RECHERCHE
        exit when EXACTFIND and then not (N.REC( NT ).KEY = KEY);						--| EXCEPTION SI L'ON DOIT TROUVER EXACTEMENT LA FEUILLE ET QU'IL N'Y A PAS EGALITE DES CLES (CAS DU CATALOGUE)
        TROUVEE := N.REC( NT ).KEY;
        DATA    := N.REC( NT ).DAT;
        return;											--| RENDRE CE QUI A ETE TROUVE
      end if;
    end loop SEARCH_LEAF;

    raise LEAFNOTFOUND;										--| EXCEPTION SI L'ELEMENT EST INTROUVABLE

  end	BTFIND;

	procedure			BTNEXT			( T	:TREE;
							  KEY	:KEY_TYPE;
							  TROUVEE :out KEY_TYPE;
							  DATA	:out NODEDATA )
  is												--| PLUS PETITE CLE STRICTEMENT SUPERIEURE A KEY, LEAFNOTFOUND S'IL N'Y EN A PAS
    N		: NODE		:= NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );				--| LE NOEUD RACINE
    RACINE_FEUILLE	: constant BOOLEAN	:= N.KIND = LEAF;							--| ARBRE REDUIT A SA RACINE : PAS DE FEUILLE VOISINE
    NT		: ELTCOUNT;
  begin
STEM_DESCENT:
    while N.KIND = STEM loop										--| DESCENTE COMME POUR BTFIND
      NT := 1;											--| A DEFAUT LA PREMIERE TIGE (CLE INFERIEURE A TOUTES)
SEARCH_INFEQ:
      for I in reverse 1..N.NUMELT loop
        if N.PTR( I ).KEY <= KEY then									--| PREMIERE CLE DE TIGE <= A LA CLE DE RECHERCHE
          NT := I;
          exit SEARCH_INFEQ;
        end if;
      end loop SEARCH_INFEQ;
      N := NODE_INPUT( T.FIL, FLOB( N.PTR( NT ).DAT ) );
    end loop STEM_DESCENT;
SEARCH_LEAVES:
    loop												--| PARCOURS MONTANT DE LA FEUILLE, PUIS DES FEUILLES SUIVANTES
      for I in 1..N.NUMELT loop
        if not ( N.REC( I ).KEY <= KEY ) then								--| PREMIERE CLE STRICTEMENT SUPERIEURE
          TROUVEE := N.REC( I ).KEY;
          DATA    := N.REC( I ).DAT;
          return;
        end if;
      end loop;
      exit SEARCH_LEAVES when RACINE_FEUILLE or else N.NEXT = NONODE;
      N := NODE_INPUT( T.FIL, FLOB( N.NEXT ) );								--| FEUILLE SUIVANTE (CHAINAGE NEXT DES FEUILLES)
    end loop SEARCH_LEAVES;

    raise LEAFNOTFOUND;										--| AUCUNE CLE SUPERIEURE DANS L'ARBRE

  end	BTNEXT;
										pragma PAGE;




	procedure			BTMODIFY			( T	:in out TREE;
							  KEY	:KEY_TYPE;
							  DATA	:NODEDATA	)
  is
    N	: NODE		:= NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );					--| LE NOEUD RACINE
    NN	: NODENUM		:= T.BTROOT;								--| LA RACINE, SI ELLE EST ELLE-MEME LA FEUILLE (ETAIT NON INITIALISE)
  begin

STEM_DESCENT:
    while N.KIND = STEM loop										--| POUR TOUS LES NOEUDS TIGES (FAIRE LA DESCENTE)
SEARCH_INFEQ:
      for NT in reverse 1..N.NUMELT loop								--| PARCOURIR LES ENREGISTREMENTS TIGES EN DESCENDANT LES CLES
        if N.PTR( NT ).KEY <= KEY then									--| A LA PREMIERE CLE DE TIGE <= A LA CLE DE RECHERCHE, DESCENDRE
          NN := N.PTR( NT ).DAT;									--| CONSERVER LE NUMERO DE NOEUD (POUR LA REECRITURE DE FEUILLE)
          N  := NODE_INPUT( T.FIL, FLOB( NN ) );								--| POURSUIVRE LA RECHERCHE DANS CE NOEUD
          exit SEARCH_INFEQ;
        end if;
      end loop SEARCH_INFEQ;
    end loop STEM_DESCENT;

SEARCH_MODIFY_LEAF:											--| ON EST SUR UN NOEUD FEUILLE
    for NT in reverse 1..N.NUMELT loop									--| PARCOURIR LES ENREGISTREMENTS FEUILLES EN DESCENDANT LES CLES
      if N.REC( NT ).KEY <= KEY then									--| LA CLE DE FEUILLE EST <= A LA CLE DE RECHERCHE
        if N.REC( NT ).KEY = KEY then									--| SI EGALITE
          N.REC( NT ) := (KEY, DATA);									--| METTRE L'ELEMENT MODIFIE
          NODE_OUTPUT( T.FIL, FLOB( NN ), N );								--| ECRIRE LE NOEUD
	return;
        else
          raise LEAFNOTFOUND;										--| EXCEPTION ON DOIT TROUVER EXACTEMENT L'ELEMENT)
        end if;
      end if;
    end loop SEARCH_MODIFY_LEAF;

    raise LEAFNOTFOUND;										--| AUCUNE FEUILLE DE CLE <= A LA CLE DE RECHERCHE N'A PU ETRE TROUVEE

  end	BTMODIFY;




	function			NUMBERBEFOREEQUAL		( N	:NODE;
							  KEY	:KEY_TYPE )
							  return ELTCOUNT
  is
    NE		: ELTCOUNT	:= N.NUMELT;
  begin												--| PLUS GRANDE CLE <= A CELLE DE RECHERCHE ; 0 SI AUCUNE
    if N.KIND = STEM then
      while NE > 0 and then not ( N.PTR( NE ).KEY <= KEY ) loop
        NE := NE - 1;
      end loop;
    else
      while NE > 0 and then not ( N.REC( NE ).KEY <= KEY ) loop						--| FEUILLE VIDE OU PREMIERE CLE SUPPRIMEE : 0
        NE := NE - 1;
      end loop;
    end if;
    return NE;

  end	NUMBERBEFOREEQUAL;

										pragma PAGE;

	procedure			BTDELETE			( T	:in out TREE;
							  KEY	:KEY_TYPE )
  is												--| SUPPRESSION SANS REEQUILIBRAGE : LA CLE EST RETIREE DE SA FEUILLE,
    NN		: NODENUM		:= T.BTROOT;							--| QUI PEUT RESTER PEU REMPLIE, VOIRE VIDE (RECHERCHE EXACTE
    N		: NODE		:= NODE_INPUT( T.FIL, FLOB( NN ) );					--| INCHANGEE ; LES TIGES NE SONT PAS MODIFIEES)
  begin
STEM_DESCENT:
    while N.KIND = STEM loop										--| DESCENTE COMME POUR BTMODIFY
      declare
        NT	: ELTCOUNT	:= 1;
      begin
SEARCH_INFEQ:
        for I in reverse 1..N.NUMELT loop
          if N.PTR( I ).KEY <= KEY then
            NT := I;
            exit SEARCH_INFEQ;
          end if;
        end loop SEARCH_INFEQ;
        NN := N.PTR( NT ).DAT;
        N  := NODE_INPUT( T.FIL, FLOB( NN ) );
      end;
    end loop STEM_DESCENT;
SEARCH_DELETE_LEAF:
    for I in 1..N.NUMELT loop
      if N.REC( I ).KEY = KEY then									--| LA CLE EXACTE
        N.REC( I .. N.NUMELT-1 ) := N.REC( I+1 .. N.NUMELT );						--| TASSER LES SUIVANTES
        N.NUMELT := N.NUMELT - 1;
        NODE_OUTPUT( T.FIL, FLOB( NN ), N );								--| ECRIRE LA FEUILLE
        return;
      end if;
    end loop SEARCH_DELETE_LEAF;

    raise LEAFNOTFOUND;										--| CLE ABSENTE

  end	BTDELETE;


end				BTREES;

--	1	2	3	4	5	6	7	8	9	10	11	12
