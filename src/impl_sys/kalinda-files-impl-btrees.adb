--	1	2	3	4	5	6	7	8	9	10	11	12

separate ( KALINDA.FILES.IMPL )


			package body	BTREES			is



  function  NODE_INPUT	is new CACHES.INPUT ( NODE );
  procedure NODE_OUTPUT	is new CACHES.OUTPUT( NODE );


	procedure			REPARE_PREC		( T	:TREE )
  is												--| RETABLIR LE CHAINAGE ARRIERE (PREC) DES FEUILLES D'APRES LE
    NN		: NODEPTR	:= T.BTROOT;								--| CHAINAGE AVANT (NEXT) : AVANT LE LOT 2D, UNE SCISSION NE
    N		: NODE		:= NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );				--| METTAIT PAS A JOUR LE PREC DU SUIVANT. N'ECRIT QUE LES
    PREC	: NODEPTR	:= NONODE;									--| FEUILLES A CORRIGER
    COMPTE	: FLOB_SIZ	:= 0;								--| GARDE CONTRE UN CHAINAGE QUI BOUCLERAIT
  begin
    while N.KIND = STEM and then N.NUMELT > 0 loop							--| DESCENDRE A LA FEUILLE LA PLUS A GAUCHE
      NN := N.PTR( 1 ).DAT;
      N  := NODE_INPUT( T.FIL, FLOB( NN ) );
    end loop;
    while N.KIND = LEAF loop										--| PUIS SUIVRE LES FEUILLES
      if N.PREC /= PREC then
        N.PREC := PREC;
        NODE_OUTPUT( T.FIL, FLOB( NN ), N );
      end if;
      COMPTE := COMPTE + 1;
      exit when N.NEXT = NONODE or COMPTE > T.NBUSEDBLOCS;
      PREC := NN;
      NN   := N.NEXT;
      N    := NODE_INPUT( T.FIL, FLOB( NN ) );
    end loop;

  end	REPARE_PREC;




	procedure			BTOPEN			( T	:in out TREE;
							  VOL	:VOLUME )
  is
    IDX			: OFILE			:= ALLOCENQUEUEFCB( VOL ).IDX;
    VO			: VOLS.OBJET		renames VCB( VOL ).HVOL.all.all;
    VH			: VOL_HDR			renames VO.E;
    FC			: FCB			renames VO.T( IDX );
  begin
    if NODE'SIZE > TYPES.DISK_BLOC'SIZE then								--| LOT 6H : UN NOEUD DOIT TENIR DANS UN BLOC (CELUI DE L'ARBRE
      raise INTERNALEXCEPTION;									--| DES EXTENSIONS FAISAIT 678 OCTETS : SA FIN N'ETAIT PAS ECRITE)
    end if;
    T.FIL:= (VOL, IDX);										--| FILETYPE DU FICHIER ARBRE
    FC := (											--| ALLOUER ET REMPLIR LE FCB
	NEXT		=> VH.OPENFILES,								--| POUR LE CHAINAGE
	VOL		=> VOL,									--| VOLUME SUPPORT
	DATAFORK		=> TRUE,									--| NATURE DATA OU RESOURCE
	IOWNER		=> 0,									--| ID DU PARENT
		IFIL		=> ID_FICHIER,							--| ID DU FICHIER ARBRE (3 EXTENSIONS, 4 CATALOGUE)
          FLAGS		=> ( OPENED => TRUE, others => FALSE ),						--| OUVERT (LOT 6H : UN BLOC DE CONTROLE EN SERVICE LE DIT)
	NAM		=> (0, (others=>' ')),							--| LE NOM SIMPLE
	LEOF		=> LONG( T.NBUSEDBLOCS ) * TYPES.DISK_BLOC'LENGTH,				--| FIN LOGIQUE AU NB DE BLOCS UTILISES
	PEOF		=> LONG( T.NBBLOCS )     * TYPES.DISK_BLOC'LENGTH,				--| FIN PHYSIQUE AU NB DE BLOCS DISPONIBLES
	MARK		=> 0,									--| MARQUE AU DEBUT
	ALLOC		=> T.ALLOC,								--| REPORTER AU FICHIER LE CLUMP DU VOLUME
	EXT		=> T.XTT,									--| LE TRIPLET INITIAL D'EXTENSIONS
	SHARED_STATUS	=> NO,
	MODE		=> INOUT_FILE,								--| MODE D'OUVERTURE ADA
	NAME		=> null,									--| NOM DE FICHIER COMPLET AVEC CHEMIN
	FORM		=> null,									--| OPTIONS EVENTUELLES
          OUVREUR		=> NOYAU.NO_TSK								--| LOT 6K : LES ARBRES N'APPARTIENNENT A AUCUN PROGRAMME
	);
    VH.OPENFILES := IDX;
    REPARE_PREC( T );										--| CHAINAGE ARRIERE DES FEUILLES FIABLE POUR LA SUPPRESSION

  end	BTOPEN;



	procedure			BTFLUSH			( T :TREE )
  is
    VR			: VCB_REC			renames VCB( T.FIL.VOL );
    VH			: VOL_HDR			renames VR.HVOL.all.all.E;
    C			: CACHES.BLOC_CACHE		:= VH.CACHE;
  begin
    CACHES.FLUSH( CACHE => C );									--| LOT 6H : TOUTES LES PAGES (ELLES NE SONT PLUS A UN FICHIER)
    DSK_VOL_INFO_OUTPUT( VH.PERIPH, 3, VR.DSK_INFO );

  end	BTFLUSH;



	procedure			BTCLOSE			( T :in out TREE )
  is
  begin
    BTFLUSH( T );
    LIBERE_FCB( T.FIL );										--| LOT 6H : LE BLOC DE CONTROLE EST RENDU

  end	BTCLOSE;


										pragma PAGE;

	procedure			GET_BT_NODE		( F	:FILE_TYPE;
							  TR	:in out TREE;
							  NN	:out NODENUM )
   is												--| DONNE LE No D'UN NOEUD : UN NOEUD LIBERE S'IL Y EN A, SINON
    FC		: FCB		renames VCB( F.VOL ).HVOL.all.all.T( F.IDX );				--| UN NOEUD NEUF PRIS APRES LA FIN LOGIQUE DU FICHIER ARBRE

  begin
    for I in 1 .. TR.NBUSEDBLOCS loop									--| RECYCLER : LES NOEUDS LIBERES PORTENT LE GENRE FREE.
      declare											--| LA RECHERCHE PARCOURT LES BLOCS UTILISES (UN ARBRE
        N	: NODE		:= NODE_INPUT( F, FLOB( I ) );						--| DE CATALOGUE EN COMPTE QUELQUES DIZAINES) ; NI LISTE
      begin											--| A TENIR NI CHAMP A AJOUTER AU FORMAT DU VOLUME
        if N.KIND = FREE then
          NN := NODENUM( I );
          return;
        end if;
      end;
    end loop;

    if TR.NBUSEDBLOCS >= TR.NBBLOCS then								--| IL NE RESTE PLUS DE BLOCS LIBRE
      declare
        BLOC		: constant LONG	:= TYPES.DISK_BLOC'SIZE / STORAGE_UNIT;				--| TAILLE D'UN NOEUD
        DEMANDE	: POSITIVE	:= POSITIVE( BLOC );						--| EN SORTIE : OCTETS ALLOUES (UN GROUPE ENTIER)
      begin
        SYNC_ALLOCATE( F, DEMANDE );									--| DEMANDE UN NOUVEAU BLOC
        TR.NBBLOCS := FLOB_OFS( FC.PEOF / BLOC );								--| CHANGEMENT DU NOMBRE TOTAL DE BLOCS
        TR.XTT     := FC.EXT;										--| L'EMPLACEMENT DU FICHIER ARBRE EST GARDE AVEC LE VOLUME
      end;											--| (IL N'ETAIT PAS REPORTE : PERDU A LA RELANCE)
    end if;

    FC.LEOF        := FC.LEOF + TYPES.DISK_BLOC'LENGTH;							--| REPOSITIONNER LA FIN LOGIQUE
    TR.NBUSEDBLOCS := TR.NBUSEDBLOCS + 1;								--| UN NOUVEAU BLOC UTILISE
    NN             := NODENUM( TR.NBUSEDBLOCS );								--| CE DERNIER DONNE SON NUMERO

  end	GET_BT_NODE;




          procedure			BTRESERVE			( T	   :in out TREE;
                                                                        INSERTIONS :POSITIVE )
  is												--| LOT 6H : ASSEZ DE NOEUDS POUR TANT D'INSERTIONS (CHACUNE
    BLOC		: constant LONG	:= TYPES.DISK_BLOC'SIZE / STORAGE_UNIT;					--| PEUT SCINDER UN NOEUD PAR NIVEAU ET HAUSSER LA RACINE), EN
    N		: NODE		:= NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );				--| AGRANDISSANT LE FICHIER DE L'ARBRE AU BESOIN. SI LE VOLUME EST
    HAUTEUR	: NATURAL		:= 1;								--| PLEIN, USE_ERROR, ET L'ARBRE N'A PAS CHANGE : UNE INSERTION
    BESOIN, LIBRES	: FLOB_SIZ;									--| QUI MANQUAIT DE PLACE APRES AVOIR SCINDE UNE FEUILLE LAISSAIT
  begin												--| CELLE-CI HORS DE L'ARBRE
    while N.KIND = STEM and then N.NUMELT > 0 loop
      HAUTEUR := HAUTEUR + 1;
      N	    := NODE_INPUT( T.FIL, FLOB( N.PTR( 1 ).DAT ) );
    end loop;
    BESOIN := FLOB_SIZ( INSERTIONS * ( HAUTEUR + 1 ) );
    LIBRES := T.NBBLOCS - T.NBUSEDBLOCS;								--| LES BLOCS PAS ENCORE UTILISES,
    if LIBRES < BESOIN then										--| PUIS LES NOEUDS LIBERES
      for I in 1 .. T.NBUSEDBLOCS loop
        N := NODE_INPUT( T.FIL, FLOB( I ) );
        if N.KIND = FREE then
          LIBRES := LIBRES + 1;
          exit when LIBRES >= BESOIN;
        end if;
      end loop;
    end if;
    if LIBRES < BESOIN then
      declare
        FC	: FCB		renames VCB( T.FIL.VOL ).HVOL.all.all.T( T.FIL.IDX );
        DEMANDE	: POSITIVE	:= POSITIVE( LONG( BESOIN - LIBRES ) * BLOC );
      begin
        SYNC_ALLOCATE( T.FIL, DEMANDE );
        T.NBBLOCS := FLOB_OFS( FC.PEOF / BLOC );
        T.XTT     := FC.EXT;
      end;
    end if;

  end	BTRESERVE;

	procedure			LIBERE_NOEUD		( TR	:in out TREE;
							  NN	:NODENUM )
  is												--| MARQUER LE NOEUD LIBRE : GET_BT_NODE LE RECYCLERA ; C'EST
    FN		: NODE( FREE );									--| A L'APPELANT DE L'AVOIR SORTI DE L'ARBRE ET DU CHAINAGE
  begin												--| (DEL_BT_NODE DESENCHAINAIT PAR LE PREC, QUI N'ETAIT PAS TENU)
    FN.NEXT := NONODE;
    NODE_OUTPUT( TR.FIL, FLOB( NN ), FN );

  end	LIBERE_NOEUD;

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
        INSERTTIGE	: STEMELT;									--| EVENTUELLE TIGE POUR UN BLOC AJOUTE (SUITE A UNE INSERTION DEBORDANTE)
        MODIFIE	: BOOLEAN	:= FALSE;									--| CLE DE LA PREMIERE TIGE ABAISSEE
      begin
        if ELTBEFORE = 0 then										--| CLE INFERIEURE A TOUTES LES TIGES : PREMIER FILS, DONT
          ELTBEFORE := 1;										--| LA CLE DE TIGE DEVIENT CETTE CLE (SANS QUOI LA CLE
          N.PTR( 1 ).KEY := FEUIL.KEY;									--| INSEREE RESTAIT INTROUVABLE)
          MODIFIE := TRUE;
        end if;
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
              NEWN.PTR( 1 ) := INSERTTIGE;								--| METTRE LA TIGE REMONTEE EN TETE DU NOUVEAU NOEUD
              NEWN.PTR( 2 .. NCOPY+1 ) := N.PTR( ELTBEFORE+1 .. N.NUMELT );					--| RECOPIER LES RECS POST INSERTION DANS LE NOEUD SUIVANT

              N.NUMELT := N.NUMELT - NCOPY;								--| NOMBRE D'ELEMENTS DANS L'ANCIEN NOEUD
              NODE_OUTPUT( TR.FIL, FLOB( NN ), N );							--| REECRIRE LE NOEUD TIGE SCINDE
              INSERTUP := ( INSERTTIGE.KEY, NNEWN );							--| CLE DU NOUVEAU NOEUD : SA PREMIERE CLE (C'ETAIT LA CLE
              NODE_OUTPUT( TR.FIL, FLOB( NNEWN ), NEWN );							--| INSEREE, FAUSSE QUAND LA FEUILLE AVAIT ETE SCINDEE EN TETE)
            end;
          end if;

        elsif MODIFIE then										--| PREMIERE CLE ABAISSEE, SANS INSERTION A CE NIVEAU
          NODE_OUTPUT( TR.FIL, FLOB( NN ), N );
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
          if NEWN.NEXT /= NONODE then									--| LE SUIVANT PREND LE NOUVEAU NOEUD POUR PRECEDENT
            declare											--| (IL GARDAIT L'ANCIEN : LE CHAINAGE ARRIERE ETAIT FAUX)
              S	: NODE		:= NODE_INPUT( TR.FIL, FLOB( NEWN.NEXT ) );
            begin
              S.PREC := NNEWN;
              NODE_OUTPUT( TR.FIL, FLOB( NEWN.NEXT ), S );
            end;
          end if;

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
      declare
        NT	: ELTCOUNT	:= NUMBERBEFOREEQUAL( N, KEY );					--| PREMIERE CLE DE TIGE <= A LA CLE DE RECHERCHE
      begin
        if NT = 0 then										--| CLE INFERIEURE A TOUTES : ABSENTE
          raise LEAFNOTFOUND;										--| (LA DESCENTE BOUCLAIT SANS FIN)
        end if;
        NN := N.PTR( NT ).DAT;									--| CONSERVER LE NUMERO DE NOEUD (POUR LA REECRITURE DE FEUILLE)
        N  := NODE_INPUT( T.FIL, FLOB( NN ) );								--| POURSUIVRE LA RECHERCHE DANS CE NOEUD
      end;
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

	function			PREMIERE_CLE		( N	:NODE )
							return KEY_TYPE
  is												--| PREMIERE CLE D'UN NOEUD NON VIDE
  begin
    if N.KIND = STEM then return N.PTR( 1 ).KEY; else return N.REC( 1 ).KEY; end if;

  end	PREMIERE_CLE;


	function			MOITIE			( N	:NODE )
							return ELTCOUNT
  is												--| EN DESSOUS, LE NOEUD EST A FUSIONNER SI POSSIBLE
  begin
    if N.KIND = STEM then return ( STEMELTCOUNT'LAST + 1 ) / 2; else return ( LEAFELTCOUNT'LAST + 1 ) / 2; end if;

  end	MOITIE;


	procedure			RETIRE			( N	:in out NODE;
							  I	:ELTCOUNT )
  is												--| RETIRER L'ENTREE I D'UNE TIGE
  begin
    N.PTR( I .. N.NUMELT-1 ) := N.PTR( I+1 .. N.NUMELT );
    N.NUMELT := N.NUMELT - 1;

  end	RETIRE;


	procedure			DECHAINE			( TR	:TREE;
							  F	:NODE )
  is												--| SORTIR LA FEUILLE F DU CHAINAGE DES FEUILLES
  begin
    if F.PREC /= NONODE then
      declare
        P	: NODE		:= NODE_INPUT( TR.FIL, FLOB( F.PREC ) );
      begin
        P.NEXT := F.NEXT;
        NODE_OUTPUT( TR.FIL, FLOB( F.PREC ), P );
      end;
    end if;
    if F.NEXT /= NONODE then
      declare
        S	: NODE		:= NODE_INPUT( TR.FIL, FLOB( F.NEXT ) );
      begin
        S.PREC := F.PREC;
        NODE_OUTPUT( TR.FIL, FLOB( F.NEXT ), S );
      end;
    end if;

  end	DECHAINE;


	procedure			FUSIONNE			( TR	:in out TREE;
							  N	:in out NODE;
							  G	:ELTCOUNT )
  is												--| VERSER LE FILS G+1 DE LA TIGE N DANS LE FILS G S'ILS TIENNENT
    NG		: NODENUM	:= N.PTR( G ).DAT;								--| DANS UN NOEUD ; LE FILS G+1 EST LIBERE ET RETIRE DE N
    ND		: NODENUM	:= N.PTR( G+1 ).DAT;
    FG		: NODE		:= NODE_INPUT( TR.FIL, FLOB( NG ) );
    FD		: NODE		:= NODE_INPUT( TR.FIL, FLOB( ND ) );
  begin
    if FG.KIND /= FD.KIND then return; end if;
    if FG.KIND = LEAF then
      if FG.NUMELT + FD.NUMELT > LEAFELTCOUNT'LAST then return; end if;
      FG.REC( FG.NUMELT+1 .. FG.NUMELT+FD.NUMELT ) := FD.REC( 1 .. FD.NUMELT );
      FG.NUMELT := FG.NUMELT + FD.NUMELT;
      FG.NEXT   := FD.NEXT;										--| FD QUITTE LE CHAINAGE : SON SUIVANT SUIT DESORMAIS FG
      if FD.NEXT /= NONODE then
        declare
          S	: NODE		:= NODE_INPUT( TR.FIL, FLOB( FD.NEXT ) );
        begin
          S.PREC := NG;
          NODE_OUTPUT( TR.FIL, FLOB( FD.NEXT ), S );
        end;
      end if;
    else
      if FG.NUMELT + FD.NUMELT > STEMELTCOUNT'LAST then return; end if;
      FG.PTR( FG.NUMELT+1 .. FG.NUMELT+FD.NUMELT ) := FD.PTR( 1 .. FD.NUMELT );					--| CHAQUE ENTREE PORTE SA CLE : LA CONCATENATION SUFFIT
      FG.NUMELT := FG.NUMELT + FD.NUMELT;
    end if;
    NODE_OUTPUT ( TR.FIL, FLOB( NG ), FG );
    LIBERE_NOEUD( TR, ND );
    RETIRE      ( N, G+1 );
    if FG.NUMELT > 0 then
      N.PTR( G ).KEY := PREMIERE_CLE( FG );
    end if;

  end	FUSIONNE;


	procedure			SUPPRIME_DANS		( NN	:NODENUM;
							  TR	:in out TREE;
							  KEY	:KEY_TYPE;
							  N	:in out NODE )
  is												--| RETIRER KEY DU SOUS-ARBRE DE RACINE NN ; N EST CE NOEUD,
  begin												--| LU PAR L'APPELANT, RENDU MODIFIE ET DEJA ECRIT
    case N.KIND is

    when LEAF =>
      for I in 1 .. N.NUMELT loop
        if N.REC( I ).KEY = KEY then									--| LA CLE EXACTE
          N.REC( I .. N.NUMELT-1 ) := N.REC( I+1 .. N.NUMELT );						--| TASSER LES SUIVANTES
          N.NUMELT := N.NUMELT - 1;
          NODE_OUTPUT( TR.FIL, FLOB( NN ), N );
          return;
        end if;
      end loop;
      raise LEAFNOTFOUND;										--| CLE ABSENTE

    when STEM =>
      declare
        I		: ELTCOUNT	:= NUMBERBEFOREEQUAL( N, KEY );					--| LE FILS QUI PEUT CONTENIR LA CLE
        NF		: NODENUM;
        F		: NODE;
      begin
        if I = 0 then raise LEAFNOTFOUND; end if;								--| CLE INFERIEURE A TOUTES : ABSENTE
        NF := N.PTR( I ).DAT;
        F  := NODE_INPUT( TR.FIL, FLOB( NF ) );
        SUPPRIME_DANS( NF, TR, KEY, F );
        if F.NUMELT = 0 then										--| FILS VIDE : LE SORTIR DU CHAINAGE, LE LIBERER ET LE
          if F.KIND = LEAF then DECHAINE( TR, F ); end if;							--| RETIRER DE LA TIGE (QUI PEUT DEVENIR VIDE A SON TOUR)
          LIBERE_NOEUD( TR, NF );
          RETIRE( N, I );
        else
          N.PTR( I ).KEY := PREMIERE_CLE( F );								--| CLE DE TIGE = PREMIERE CLE DU FILS (EXACTE, CE QUE DEMANDE
          if F.NUMELT < MOITIE( F ) and N.NUMELT > 1 then							--| LA RECHERCHE PAR CLE INFERIEURE OU EGALE DES EXTENSIONS)
            if I < N.NUMELT then									--| FILS A MOINS D'A MOITIE PLEIN : FUSIONNER AVEC LE VOISIN
              FUSIONNE( TR, N, I );									--| DE DROITE, A DEFAUT CELUI DE GAUCHE
            else
              FUSIONNE( TR, N, I-1 );
            end if;
          end if;
        end if;
        NODE_OUTPUT( TR.FIL, FLOB( NN ), N );
      end;

    when FREE =>
      raise LEAFNOTFOUND;										--| NOEUD LIBRE DANS L'ARBRE : ARBRE ABIME

    end case;

  end	SUPPRIME_DANS;


	procedure			BTDELETE			( T	:in out TREE;
							  KEY	:KEY_TYPE )
  is												--| SUPPRESSION AVEC REEQUILIBRAGE : NOEUDS VIDES LIBERES, NOEUDS
    R		: NODE		:= NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );				--| A MOINS D'A MOITIE PLEINS FUSIONNES, CLES DE TIGES RECALEES,
  begin												--| PUIS RACINE ABAISSEE TANT QU'ELLE N'A QU'UN FILS
    SUPPRIME_DANS( T.BTROOT, T, KEY, R );
    loop
      exit when R.KIND /= STEM or else R.NUMELT > 1;
      if R.NUMELT = 1 then
        declare
          ANCIENNE	: constant NODENUM	:= T.BTROOT;
        begin
          T.BTROOT := R.PTR( 1 ).DAT;									--| LE FILS UNIQUE DEVIENT LA RACINE
          LIBERE_NOEUD( T, ANCIENNE );
          R := NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );
        end;
      else											--| PLUS AUCUN ELEMENT : LA RACINE REDEVIENT UNE FEUILLE VIDE
        declare
          V	: NODE( LEAF );
        begin
          V.NEXT   := NONODE;
          V.PREC   := NONODE;
          V.NUMELT := 0;
          NODE_OUTPUT( T.FIL, FLOB( T.BTROOT ), V );
        end;
        exit;
      end if;
    end loop;

  end	BTDELETE;


end				BTREES;

--	1	2	3	4	5	6	7	8	9	10	11	12
