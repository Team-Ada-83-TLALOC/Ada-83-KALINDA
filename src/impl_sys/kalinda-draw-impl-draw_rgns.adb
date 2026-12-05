--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
-----------------------------------------------------------------------------------------------------------------------------------------------------------------
SEPARATE (KALINDA.DRAW.IMPL)
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--|		DRAW_RGNS
PACKAGE BODY DRAW_RGNS IS
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
   
--|-------------------------------------------------------------------------------------------------------------------------------------------------------------
--|		FUNCTION H_PT
FUNCTION H_PT ( P :POINT_2D ) RETURN SHORT IS								--| LOT 6B : LE H EST SIGNE (POINT_2D = V * 65536 + H)
BEGIN 
  RETURN SHORT( ( P + 32_768 ) MOD 65_536 - 32_768 );
END;
--|-------------------------------------------------------------------------------------------------------------------------------------------------------------
--|		FUNCTION DECOMPOSE
FUNCTION DECOMPOSE ( P :POINT_2D ) RETURN POINT IS
  H			  : CONSTANT SHORT		  := H_PT( P );
BEGIN 
  RETURN ( V => SHORT( ( P - POINT_2D( H ) ) / 65_536 ), H => H );						--| LOT 6B : LA DIVISION EST EXACTE, LE H SIGNE EST OTE AVANT
END;
--|-------------------------------------------------------------------------------------------------------------------------------------------------------------
--|		FUNCTION COMPOSE
FUNCTION COMPOSE ( C :POINT ) RETURN POINT_2D IS
  HAUT			  : POINT_2D		  := POINT_2D( C.V ) * 65_536;			--| POIDS FORTS
  BAS			  : POINT_2D		  := POINT_2D( C.H );				--| LOT 6B : H SIGNE, AJOUTE ; L'ORDRE DES POINT_2D EST L'ORDRE (V, H)
BEGIN 
  RETURN HAUT + BAS;							--| RENDRE LA SOMME (JUXTAPOSITION) COMME POINT_2D
END;
--|#############################################################################################################################################################
--|		PROCEDURE TRIER
PROCEDURE TRIER ( C :IN OUT COLLECTEUR ) IS						--| TRIER DOUBLEMENT LES POINTS EXTREMITES DE SEGMENTS PAR CLE V ET SOUS CLE H, ATTENTION AU CARACTERE BIG OU LITTLE ENDIAN DU PROCESSEUR	
  USE COLLECTEURS;
  O	: COLLECTEURS.OBJET RENAMES C.ALL.ALL;
      
      
  PROCEDURE TRI_TRANCHE ( BAS, HAUT :SHORT ) IS
    B	: SHORT	:= BAS;
    H	: SHORT	:= HAUT;
    HM1, BP1: SHORT;
    TEMP	: POINT_2D;
  BEGIN
    LOOP
      LOOP
        EXIT WHEN (B >= H) OR ELSE (O.T(B) > O.T(H)); 						--| JONCTION DES INDICES OU ELEMENTS EN ORDRE CONTRAIRE, LES ECHANGER	
        H := H - 1;								--| ELEMENTS DANS L'ORDRE ET PAS DE JONCTION DES POINTEURS : BAISSER LE POINTEUR HAUT	
      END LOOP;								--| CONTINUER A COMPARER POUR BAISSER LE POINTEUR HAUT	
      TEMP := O.T(H); O.T(H):= O.T(B); O.T(B):= TEMP;						--| ECHANGE DES VALEURS	
      LOOP
        EXIT WHEN O.T(B) >= O.T(H);							--| ELEMENTS EN ORDRE CONTRAIRE : LES ECHANGER	
        B := B + 1;								--| MONTER LE POINTEUR BAS SI ELEMENTS DANS L'ORDRE	
      END LOOP;
      TEMP := O.T(H); O.T(H):= O.T(B); O.T(B):= TEMP;						--| ECHANGE DES VALEURS	
      EXIT WHEN B >= H;							--| JONCTION DES POINTEURS	
    END LOOP;
    HM1 := H - 1;								--| SOUS LE HAUT DE LA TRANCHE	
    IF BAS < HM1 THEN TRI_TRANCHE ( BAS, HM1 ); END IF;						--| TRIER LA TRANCHE BASSE	
         
    BP1 := B + 1;								--| DESSUS LE BAS DE LA TRANCHE	
    IF BP1 < HAUT THEN TRI_TRANCHE ( BP1, HAUT ); END IF;						--| TRIER LA TRANCHE HAUTE	
  END;
      
BEGIN
  IF O.E > O.T'FIRST THEN										--| LOT 6B : LE TRI DIRECT (V * 65536 + H, H SIGNE, EST DANS L'ORDRE (V, H)) ;
    TRI_TRANCHE( O.T'FIRST, O.E );									--| ZERO OU UN POINT : RIEN A TRIER (ON SORTAIT DE LA TABLE)
  END IF;
END;
--|#############################################################################################################################################################
--|  PROCEDURE NORMALISER
PROCEDURE NORMALISER ( LA_REGION :IN OUT RGN_HDL ) IS							--| LOT 6B : LA FORME NORMALE. VIDE : CADRE ((0,0),(0,0)) ET
  VIDE, RECTANGLE		  : BOOLEAN;								--| PAS DE DONNEES ; RECTANGLE : PAS DE DONNEES. UNE REGION
BEGIN												--| RECTANGULAIRE A DONNEES EN A NEUF : V1 G D M V2 G D M M
  IF RGNS."="( LA_REGION, NULL ) THEN RETURN; END IF;
  DECLARE
    O			  : RGNS.OBJET		  RENAMES LA_REGION.ALL.ALL;
  BEGIN
    VIDE := EMPTY_RECT( O.E ) OR ELSE O.T'LENGTH = 1;
    RECTANGLE := O.T'LENGTH = 9;
  END;
  IF VIDE OR RECTANGLE THEN
    RGNS.SET_HANDLE_SIZE( LA_REGION, 0 );
    IF VIDE THEN LA_REGION.ALL.ALL.E := ( ( 0, 0 ), ( 0, 0 ) ); END IF;
  END IF;
END NORMALISER;
--|#############################################################################################################################################################
--|	PROCEDURE FABRIQUER
PROCEDURE FABRIQUER ( LA_REGION :IN OUT RGN_HDL; C :COLLECTEUR ) IS					--| FABRIQUE LA REGION DEFINITIVE AU FORMAT V1 H1 H1' H2 H2' ... M V2 HH ... M M	 
  USE COLLECTEURS;											--| LOT 6B : LES POINTS SONT TRIES ET SANS DOUBLON ; ON LES LIT
  NQ			  : CONSTANT SHORT		  := C.ALL.ALL.E - POSITIVE_SHORT'FIRST + 1;		--| JUSQU'AU DERNIER OCCUPE (E), CHAQUE LIGNE PRENANT TOUS LES H
  IQ			  : SHORT			  := POSITIVE_SHORT'FIRST;				--| DE SON V (UN NOMBRE PAIR). INDICE DANS LA REGION
  IP			  : SHORT			  := POSITIVE_SHORT'FIRST;				--| INDICE DANS LA TABLE T DES POINTS COLLECTES
  P			  : POINT;
  HAUT, BAS, CURV		  : SHORT;
  G			  : SHORT			  := SHORT'LAST;
  D			  : SHORT			  := SHORT'FIRST;
BEGIN
  IF RGNS."="( LA_REGION, NULL ) THEN LA_REGION := NEW_RGN; END IF;
  IF NQ <= 0 THEN											--| AUCUN POINT : REGION VIDE
    RECT_RGN( LA_REGION, ( ( 0, 0 ), ( 0, 0 ) ) );
    RETURN;
  END IF;
  RGNS.SET_HANDLE_SIZE( LA_REGION, NATURAL( 2 * NQ + 1 ) );							--| AU PLUS : UN V ET UNE MARQUE PAR PAIRE DE POINTS, ET LA MARQUE FINALE
  DECLARE
    OS			  : RGNS.OBJET		  RENAMES LA_REGION.ALL.ALL;				--| RENOMMES APRES L'ALLOCATION (LE COLLECTEUR A PU BOUGER)
    OC			  : COLLECTEURS.OBJET	  RENAMES C.ALL.ALL;
  BEGIN	 
    CURV := DECOMPOSE( OC.T( IP ) ).V; HAUT := CURV;
    LOOP
      OS.T( IQ ) := CURV; IQ := IQ + 1;									--| LE V DE LA LIGNE
      LOOP
        P := DECOMPOSE( OC.T( IP ) );
        EXIT WHEN P.V /= CURV;
        OS.T( IQ ) := P.H; IQ := IQ + 1; IP := IP + 1;							--| SES H
        IF P.H < G THEN G := P.H; END IF;
        IF P.H > D THEN D := P.H; END IF;
        EXIT WHEN IP > OC.E;
      END LOOP;
      OS.T( IQ ) := END_MARK; IQ := IQ + 1;								--| LA MARQUE DE FIN DE LIGNE
      BAS := CURV;
      EXIT WHEN IP > OC.E;
      CURV := P.V;
    END LOOP;
    OS.T( IQ ) := END_MARK;										--| LA MARQUE DE FIN DE REGION
    OS.E := ( ( V => HAUT, H => G ), ( V => BAS, H => D ) );						--| LE CADRE
  END;
  RGNS.SET_HANDLE_SIZE( LA_REGION, NATURAL( IQ ) );							--| REDUIRE LA POIGNEE AU NECESSAIRE
  NORMALISER( LA_REGION );
END FABRIQUER;
--|#############################################################################################################################################################
--|	PROCEDURE XOR_SEGMENTS_LIGNE
PROCEDURE XOR_SEGMENTS_LIGNE ( SA, SB :SEGMENTS; SR :IN OUT SEGMENTS; IA, IB, IR :SHORT ) IS
  LA	: SHORT	:= IA;
  LB	: SHORT	:= IB;
  LR	: SHORT	:= IR;						--| ON NE MODIFIE PAS LES PARAMETRES
  HA, HB	: SHORT;
BEGIN
PRENDS_HAHB:
  LOOP HA:= SA.ALL.ALL.T(LA);     LA:= LA + 1;     HB:= SB.ALL.ALL.T(LB);     LB:= LB + 1;				--| PRENDRE LES DEBUTS DE SEGMENTS
COMPARE:
    LOOP
      IF (HA < HB) THEN							--| LE SEGMENT A COMMENCE AVANT LE B
        IF (HA = END_MARK) THEN							--| SI LE A SE TERMINE
          SR.ALL.ALL.T(LR):= HB;  LR:= LR + 1;     HB:= SB.ALL.ALL.T(LB);     LB:= LB + 1;				--| METTRE HB
        ELSE
          SR.ALL.ALL.T(LR):= HA;  LR:= LR + 1;     HA:= SA.ALL.ALL.T(LA);     LA:= LA + 1;				--| METTRE HA
        END IF; 
      ELSIF (HA > HB) THEN							--| LE SEGMENT B COMMENCE AVANT LE A
        IF (HB = END_MARK) THEN							--| SI LE B SE TERMINE
          SR.ALL.ALL.T(LR):= HA;  LR:= LR + 1;     HA:= SA.ALL.ALL.T(LA);     LA:= LA + 1;				--| METTRE HA
        ELSE
          SR.ALL.ALL.T(LR):= HB;  LR:= LR + 1;     HB:= SB.ALL.ALL.T(LB);     LB:= LB + 1;				--| METTRE HB
        END IF;
      ELSE								--| HA EGALE HB
        EXIT PRENDS_HAHB WHEN (HA = END_MARK);						--| SORTIE QUAND ON A ATTEINT LA FIN DES DEUX LIGNES DE SEGMENTS.
        EXIT COMPARE;							--| SINON ON BOUCLE SUR PRENDS_HAHB
      END IF;
    END LOOP COMPARE;
  END LOOP PRENDS_HAHB;
  SR.ALL.ALL.T(LR) := END_MARK;							--| ECRIRE LA MARQUE DE FIN
END;
--|#############################################################################################################################################################
--|	PROCEDURE XOR_SEGMENTS_LIGNE_LR
PROCEDURE XOR_SEGMENTS_LIGNE_LR ( SA, SB :SEGMENTS; SR :IN OUT SEGMENTS; IA, IB :SHORT; IR :IN OUT SHORT ) IS
  LA	: SHORT	:= IA;
  LB	: SHORT	:= IB;						--| ON NE MODIFIE PAS LES PARAMETRES
  HA, HB	: SHORT;
BEGIN
PRENDS_HAHB:
  LOOP HA := SA.ALL.ALL.T(LA); LA:= LA + 1; HB := SB.ALL.ALL.T(LB); LB := LB + 1;				--| PRENDRE LES DEBUTS DE SEGMENTS
COMPARE:
    LOOP
      IF HA < HB THEN							--| LE SEGMENT A COMMENCE AVANT LE B
        IF HA = END_MARK THEN							--| SI LE A SE TERMINE
          SR.ALL.ALL.T(IR) := HB; IR := IR + 1; HB := SB.ALL.ALL.T(LB); LB := LB + 1;				--| METTRE HB
        ELSE
          SR.ALL.ALL.T(IR) := HA; IR := IR + 1; HA := SA.ALL.ALL.T(LA); LA := LA + 1;				--| METTRE HA
        END IF; 
      ELSIF HA > HB THEN							--| LE SEGMENT B COMMENCE AVANT LE A
        IF HB = END_MARK THEN							--| SI LE B SE TERMINE
          SR.ALL.ALL.T(IR) := HA; IR:= IR + 1; HA := SA.ALL.ALL.T(LA); LA := LA + 1;				--| METTRE HA
        ELSE
          SR.ALL.ALL.T(IR) := HB; IR:= IR + 1; HB := SB.ALL.ALL.T(LB); LB := LB + 1;				--| METTRE HB
        END IF;
      ELSE								--| HA EGALE HB
        EXIT PRENDS_HAHB WHEN HA = END_MARK;						--| SORTIE QUAND ON A ATTEINT LA FIN DES DEUX LIGNES DE SEGMENTS.
        EXIT COMPARE;							--| SINON ON BOUCLE SUR PRENDS_HAHB
      END IF;
    END LOOP COMPARE;
  END LOOP PRENDS_HAHB;
  SR.ALL.ALL.T(IR):= END_MARK; IR := IR + 1;						--| ECRIRE LA MARQUE DE FIN ET AVANCER L'INDICE RENDU A L'EXTERIEUR
END;
--|#############################################################################################################################################################
--|	PROCEDURE XOR_ACCU
PROCEDURE XOR_ACCU ( SA :SEGMENTS; SQ, ST :IN OUT SEGMENTS; IA :IN OUT SHORT; IQ, TMP : SHORT ) IS
  LQ_I	: SHORT	:= IQ;
  TMP_I	: SHORT	:= TMP;						--| VARIABLES INTERNES MODIFIEES
  M	: SHORT;
BEGIN
  XOR_SEGMENTS_LIGNE ( SA, SQ, ST, IA, LQ_I, TMP_I );						--| COMBINER LES LIGNES EN OU EXCLUSIF	
  LOOP M := ST.ALL.ALL.T(TMP_I); SQ.ALL.ALL.T(LQ_I) := M;						--| RECOPIER LE RESULTAT DE TMP DANS LQ (ON METY DANS M POUR LE TEST DE SORTIE)	
    EXIT WHEN M = END_MARK;							--| SORTIR A LA MARQUE DE FIN DE LIGNE
    TMP_I := TMP_I + 1; LQ_I := LQ_I + 1;						--| AVANCER LES INDICES
  END LOOP;
  LOOP M := SA.ALL.ALL.T(IA); IA := IA + 1;						--| AVANCER LA A LA LIGNE SUIVANTE, APRES LA MARQUE DE FIN DE LA LIGNE TRAITEE 
    EXIT WHEN M = END_MARK;
  END LOOP;	
END;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE OPSEGMENTSDELIGNE
PROCEDURE OPSEGMENTSDELIGNE ( CA, CB :SEGMENTS; CR :IN OUT SEGMENTS; INDIC_1, INDIC_2 :BOOLEAN; IA, IB : SHORT; LR :IN OUT SHORT ) IS
  LA	: SHORT	:= IA;
  LB	: SHORT	:= IB;
  HA, HB	: SHORT;
  IND_1	: BOOLEAN	:= INDIC_1;
  IND_2	: BOOLEAN	:= INDIC_2;
BEGIN
  HA := CA.ALL.ALL.T(LA); LA := LA + 1; HB := CB.ALL.ALL.T(LB); LB := LB + 1;
  COMPARE:
  LOOP
    IF HA < HB THEN
      IF HA = END_MARK THEN
        IF (IND_1) THEN CR.ALL.ALL.T(LR) := HB; LR := LR + 1; END IF;
        HB := CB.ALL.ALL.T(LB); LB := LB + 1; IND_2 := NOT(IND_2);
      ELSE
        IF (IND_2) THEN CR.ALL.ALL.T(LR) := HA; LR := LR + 1; END IF;
        HA := CA.ALL.ALL.T(LA); LA := LA + 1; IND_1 := NOT(IND_1);
      END IF;
            
    ELSIF HA > HB THEN
      IF HB = END_MARK THEN
        IF (IND_2) THEN CR.ALL.ALL.T(LR) := HA; LR := LR + 1; END IF;
        HA := CA.ALL.ALL.T(LA); LA := LA + 1; IND_1 := NOT(IND_1);
      ELSE
        IF (IND_1) THEN CR.ALL.ALL.T(LR) := HB; LR := LR + 1; END IF;
        HB := CB.ALL.ALL.T(LB); LB := LB + 1; IND_2 := NOT(IND_2);
      END IF;
           
    ELSE
      EXIT WHEN HA = END_MARK;
      IF IND_1 = IND_2 THEN CR.ALL.ALL.T(LR) := HA; LR := LR + 1; END IF;
      HA := CA.ALL.ALL.T(LA); LA := LA + 1; IND_1 := NOT(IND_1);
      HB := CB.ALL.ALL.T(LB); LB := LB + 1; IND_2 := NOT(IND_2);
    END IF;
  END LOOP COMPARE;
  CR.ALL.ALL.T(LR) := HA; LR := LR + 1;
END;
--|-------------------------------------------------------------------------------------------------
PROCEDURE ANDLINESEGS ( CA, CB :SEGMENTS; CR :IN OUT SEGMENTS; LA, LB :SHORT; LR :IN OUT SHORT ) IS
BEGIN OPSEGMENTSDELIGNE( CA, CB, CR, FALSE, FALSE, LA, LB, LR ); END;
--|-------------------------------------------------------------------------------------------------
PROCEDURE ORLINESEGS ( CA, CB :SEGMENTS; CR :IN OUT SEGMENTS; LA, LB :SHORT; LR :IN OUT SHORT ) IS
BEGIN OPSEGMENTSDELIGNE( CA, CB, CR, TRUE, TRUE, LA, LB, LR); END;
--|-------------------------------------------------------------------------------------------------
PROCEDURE DIFFLINESEGS (CA, CB :SEGMENTS; CR :IN OUT SEGMENTS; LA, LB :SHORT; LR :IN OUT SHORT ) IS
BEGIN OPSEGMENTSDELIGNE( CA, CB, CR, FALSE, TRUE	, LA, LB, LR ); END;
--|#############################################################################################################################################################
--|	PROCEDURE CONTRACTE_SEGMENTS
PROCEDURE CONTRACTE_SEGMENTS ( SA :SEGMENTS; SR :IN OUT SEGMENTS; DH :SHORT; IA, IR :SHORT ) IS
  LA	: SHORT	:= IA;
  LR	: SHORT	:= IR;
  D, F, FINPRECEDENT, M: SHORT;
BEGIN
  IF DH >= 0 THEN								--| LES SEGMENTS SERONT REDUITS (CONTRACTION REELLE)	
    LOOP
      M:= SA.ALL.ALL.T(LA); 
      EXIT WHEN (M = END_MARK);
      D:= M; LA:= LA + 1; F:= SA.ALL.ALL.T(LA); LA:= LA + 1;
      D:= D + DH; F:= F - DH;
      IF (D < F) THEN SR.ALL.ALL.T(LR):= D; LR:= LR + 1; SR.ALL.ALL.T(LR):= F; LR:= LR + 1; END IF;
    END LOOP;
  ELSE								--| LES SEGMENTS SONT ELARGIS (DILATATION)	
    FINPRECEDENT := -32768;							--| VALEUR INITIALE POUR LA FIN DU SEGMENT PRECEDENT (QUI SERT A ASSOCIER DEUX SEGMENTS EN RECOUVREMENT)	
    LOOP
      M := SA.ALL.ALL.T(LA); 
      EXIT WHEN M = END_MARK;
      D := M; LA := LA + 1; F := SA.ALL.ALL.T(LA); LA := LA + 1;
      D := D + DH; F := F - DH;
      IF D <= FINPRECEDENT THEN LR := LR - 1; 
      ELSE SR.ALL.ALL.T(LR) := D; LR := LR + 1; END IF;
      SR.ALL.ALL.T(LR) := F; LR := LR + 1;
      FINPRECEDENT := F;
    END LOOP;
  END IF;
  SR.ALL.ALL.T(LR) := END_MARK;
END;
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
--|	PROCEDURE DEVELOPPE_EN_POINTS
PROCEDURE DEVELOPPE_EN_POINTS ( LA_REGION :RGN_HDL; C :OUT COLLECTEUR ) IS
  SA	: RGNS.OBJET	RENAMES LA_REGION.ALL.ALL;
  NB_POINTS	: NATURAL	:= 0;						--| NOMBRE DE POINTS QUI SERONT GENERES INIT A ZERO
  M	: SHORT;
BEGIN

COMPTE_LES_POINTS:								--| ON VA D'ABORD COMPTER LES PAIRES HH POUR L'ALLOCATION DE LA POIGNEE DES POINTS
  DECLARE
    IA	: SHORT	:= SA.T'FIRST;						--| INDICE DANS LE CONTENU DE LA REGION
  BEGIN
    LOOP								--| BOUCLE SUR LES LIGNES DU CONTENU
      M := SA.T(IA); IA := IA + 1;							--| PRENDRE UNE VALEUR (DE V EN PRINCIPE)
      EXIT WHEN M = END_MARK;							--| SI C'EST UNE MARQUE DE FIN C'EST LA FIN DE REGION
      LOOP								--| BOUCLE SUR LES SEGMENTS HH (CHAQUE H ENGENDRERA UN POINT VH)
        M := SA.T(IA); IA := IA + 1;							--| PRENDRE UNE VALEUR (PREMIER H OU MARQUE DE FIN DE LIGNE) ET AVANCER
        EXIT WHEN M = END_MARK;							--| SI C'EST UNE MARQUE DE FIN C'EST LA FIN DE LIGNE
        IA := IA + 1; NB_POINTS := NB_POINTS + 2;						--| SI C'EST UN H, AVANCER CAR ON A TOUJOURS DES PAIRES HH, COMPTER DEUX POINTS GENERES EN PLUS
      END LOOP;
    END LOOP;
  END COMPTE_LES_POINTS;

  DECLARE
    TEMP	: COLLECTEUR	:= COLLECTEURS.NEW_HANDLE( NB_POINTS );					--| ON SAIT LE NOMBRE DE POINTS, ALLOUER LE COLLECTEUR
    TMPO	: COLLECTEURS.OBJET	RENAMES TEMP.ALL.ALL;
    SA			  : RGNS.OBJET		  RENAMES LA_REGION.ALL.ALL;				--| LOT 6B : RENOMMEE A NOUVEAU, L'ALLOCATION A PU LA DEPLACER
    IA	: SHORT	:= SA.T'FIRST;						--| INDICE DANS LE CONTENU DE LA REGION
    IC	: SHORT	:= TEMP.ALL.ALL.T'FIRST;					--| INDICE DANS LE COLLECTEUR
    V	: SHORT;							--| VALEUR VERTICALE POUR UNE LIGNE
  BEGIN
    LOOP								--| BOUCLE SUR LES LIGNES DU CONTENU
      M := SA.T(IA); 							--| PRENDRE UNE VALEUR (DE V EN PRINCIPE)
      EXIT WHEN M = END_MARK;							--| SI C'EST UNE MARQUE DE FIN C'EST LA FIN DE REGION
      IA := IA + 1; V := M;							--| SI C'EST V, AVANCE AU H ET CONSERVER CETTE VALEUR V
      LOOP								--| BOUCLE SUR LES HH (CHAQUE H ENGENDRERA UN POINT VH)
        M := SA.T(IA); IA := IA + 1;							--| PRENDRE UNE VALEUR (PREMIER H OU MARQUE DE FIN DE LIGNE) ET AVANCER
        EXIT WHEN M = END_MARK;							--| SI C'EST UNE MARQUE DE FIN C'EST LA FIN DE LIGNE
        TMPO.T(IC) := COMPOSE ( (V=>V, H=>M) ); IC := IC + 1;					--| SINON, COMPOSER UN POINT ET L'ECRIRE AU COLLECTEUR
      END LOOP;
    END LOOP;
    TMPO.E := TMPO.T'LAST;							--| LE DERNIER INDICE OCCUPE EST LE DERNIER DU TABLEAU (JUSTE DIMENSIONNE)
    C := TEMP;								--| RENDRE LE COLLECTEUR
  END;
      
END DEVELOPPE_EN_POINTS;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE AJOUTE_SEGMENT
PROCEDURE AJOUTE_SEGMENT ( D, F :POINT ) IS
  USE COLLECTEURS;
  THE_PORT	: GRAF_PORT	:= GET_PORT;
  PORT	: GRAF_REC	RENAMES THE_PORT.ALL.ALL.O;
  COLL	: COLLECTEUR	:= PORT.RGN_SAVE;						--| EN COLLECTION, LE RGN_SAVE EST EN FAIT UN COLLECTEUR
  IL			  : SHORT			  := COLL.ALL.ALL.T'LAST;				--| INDICE DE LA DERNIERE PLACE DISPONIBLE EN FIN DE TABLE
  ID			  : SHORT			  := COLL.ALL.ALL.E;				--| INDICE DU DERNIER POINT STOCKE
BEGIN
  IF ID + 2 > IL THEN COLLECTEURS.SET_HANDLE_SIZE ( COLL, COLL.ALL.ALL.T'LENGTH + 64 ); END IF;			--| LOT 6B : IL FAUT DEUX PLACES (C'ETAIT ID >= IL) ; 64 POINTS DE PLUS
  DECLARE
    C			  : COLLECTEURS.OBJET	  RENAMES COLL.ALL.ALL;				--| LOT 6B : RENOMME APRES L'AGRANDISSEMENT, QUI A PU LE DEPLACER
  BEGIN
    C.T(ID+1) := COMPOSE ( D ); C.T(ID+2):= COMPOSE( F );							--| MEMORISER LES POINTS DE DEBUT ET DE FIN DU SEGMENT
    C.E := ID+2;											--| METTRE A JOUR LE DERNIER INDICE OCCUPE
  END;
END;
--|-------------------------------------------------------------------------------------------------
--|	PROCEDURE TRANSFEREREGION
PROCEDURE TRANSFEREREGION ( S :SEGMENTS; IFIN :SHORT; R :IN OUT RGN_HDL ) IS
  TAILLEDST	: NATURAL	:= NATURAL(IFIN-POSITIVE_SHORT'FIRST) + 1;				--| TAILLE DE LA DESTINATION (EGALE CELLE DE LA SOURCE)
  I_S, I_D	: POSITIVE_SHORT	:= POSITIVE_SHORT'FIRST;					--| INDICES INITIAUX POUR LA SOURCE ET LA DESTINATION
  M	: SHORT;
  H,G	: SHORT	:= +32767;						--| VALEURS INITIALES HAUT ET GAUCHE POUR LA DETERMINATION DU CADRE
  B,D	: SHORT	:= -32767;						--| VALEURS INITIALES BAS ET DROITE POUR LA DETERMINATION DU CADRE
BEGIN
  RGNS.SET_HANDLE_SIZE ( R, TAILLEDST );
  LOOP
    M := S.ALL.ALL.T(I_S); I_S := I_S + 1; R.ALL.ALL.T(I_D) := M; I_D := I_D + 1;				--| LIRE ET TRANSFERER LE V OU LA MARQUE
    EXIT WHEN M = END_MARK;							--| TERMINER SI C'EST LA MARQUE
    IF M < H THEN H:= M; END IF; 
    IF M > B THEN B:= M; END IF;							--| SI C'EST V METTRE A JOUR EVENTUELLEMENT LES BORNES HAUTE ET BASSE
    LOOP
      M := S.ALL.ALL.T(I_S); I_S := I_S + 1; R.ALL.ALL.T(I_D) := M; I_D := I_D + 1;				--| LIRE ET TRANSFERER UN H OU UNE MARQUE
      EXIT WHEN M = END_MARK;							--| SI C'EST UNE MARQUE, SORTIR
      IF M < G THEN G:= M; END IF; 
      IF M > D THEN D:= M; END IF;							--| SI C'EST H, METTRE A JOUR EVENTUELLEMENT LES BORNES GAUCHE ET DROITE
    END LOOP;
  END LOOP;
  IF (B <= H) OR (D <= G) THEN H := 0; G := 0; B := 0; D := 0; END IF;					--| METTRE A 0 UN RECTANGLE VIDE
  R.ALL.ALL.E := ( (V=> H, H=> G),(V=> B, H=> D) );						--| REPORTER LE CADRE DETERMINE
  NORMALISER( R );											--| LOT 6B : NEUF VALEURS, C'EST UN RECTANGLE ; AUCUNE LIGNE, LA REGION VIDE
END;
--|#############################################################################################################################################################
--|	PROCEDURE OPERATION_RGN
PROCEDURE OPERATION_RGN ( OP :OPRGN; SRCRGNA, SRCRGNB :RGN_HDL; DSTRGN:IN OUT RGN_HDL ) IS
  INTERRECT	: RECT;
  --|-------------------------------------------------------------------------------------------------
  --|	PROCEDURE GENERALRECTRGN
  PROCEDURE GENERALRECTRGN ( R :RGN_HDL; RR :OUT RGN_HDL ) IS
    CADRE	: RECT	:= R.ALL.ALL.E;
    TMP	: RGN_HDL	:= RGNS.NEW_HANDLE( 9 );		--| ALLOUER UNE NOUVELLE PETITE TABLE
  BEGIN
    TMP.ALL.ALL.E:= CADRE;				--| REPORTER LE CADRE   
    TMP.ALL.ALL.T := (
	CADRE.TOP_LEFT.V,  CADRE.TOP_LEFT.H, CADRE.BOT_RIGHT.H, END_MARK,
	CADRE.BOT_RIGHT.V, CADRE.TOP_LEFT.H, CADRE.BOT_RIGHT.H, END_MARK,
	END_MARK
               );
    RR := TMP;
  END;
  --|-------------------------------------------------------------------------------------------------
  --|	PROCEDURE COEUR_INTERSECTION
  PROCEDURE COEUR_INTERSECTION ( SA_E, SB_E :SEGMENTS; SQA_E, SQB_E, STMP_1, STMP_2, SC :IN OUT SEGMENTS; IC :IN OUT SHORT ) IS
    SA		: SEGMENTS	:= SA_E; 
    SB		: SEGMENTS	:= SB_E; 
    SQA		: SEGMENTS	:= SQA_E; 
    SQB		: SEGMENTS	:= SQB_E; 
    LAV		: SHORT	:= SA.ALL.ALL.T(POSITIVE_SHORT'FIRST);
    LBV		: SHORT	:= SB.ALL.ALL.T(POSITIVE_SHORT'FIRST);
    LA, LB		: SHORT	:= POSITIVE_SHORT'FIRST + 1;
    LQA, LQB		: POSITIVE_SHORT	:= POSITIVE_SHORT'FIRST;
    M		: SHORT;
    TMP		: SHORT;
  BEGIN
    LOOP
      IF LAV = LBV THEN
        TMP := IC; XOR_SEGMENTS_LIGNE( SA, SQA, SC, LA, LQA, TMP );					--| DANS SC : CUMUL FUTUR A	
        TMP := POSITIVE_SHORT'FIRST; XOR_SEGMENTS_LIGNE ( SB, SQB, STMP_2, LB, LQB, TMP );				--| DANS STMP_2 : CUMUL FUTUR B	
        TMP := POSITIVE_SHORT'FIRST; ANDLINESEGS ( SC, STMP_2, STMP_1, IC, POSITIVE_SHORT'FIRST, TMP );			--| DANS STMP_1 : INTERSECTION DES CUMULS FUTURS	
        TMP := POSITIVE_SHORT'FIRST; ANDLINESEGS ( SQA, SQB, STMP_2, LQA, LQB, TMP );				--| DANS STMP_2 : INTERSECTION DES CUMULS ACTUELS	
        SC.ALL.ALL.T(IC):= LAV; IC:= IC + 1; 						--| DERNIERE DESTINATION	
        TMP:= IC; XOR_SEGMENTS_LIGNE_LR( STMP_1, STMP_2, SC, POSITIVE_SHORT'FIRST, POSITIVE_SHORT'FIRST, TMP );			--| SECT CUMULS FUTURS - SECT CUMULS ACTUELS	
        IF   TMP = IC+1
        THEN IC := IC - 1; 
        ELSE IC := TMP;
        END IF;
        XOR_ACCU ( SA, SQA, STMP_1, LA, LQA, POSITIVE_SHORT'FIRST );					--| METTRE A JOUR LE CUMUL SUR RGNA	
        M:= SA.ALL.ALL.T(LA); 
        EXIT WHEN M = END_MARK;							--| UNE MARQUE DE FIN APRES LA FIN DE LIGNE, LA REGION EST FINIE	
        LAV:= M; LA:= LA + 1;							--| M N'EST PAS UNE MARQUE DE FIN MAIS LA COORDONNEE V DE LA NOUVELLE LIGNE A, METTRE LA SUR LE DEBUT DE LIGNE	
        XOR_ACCU ( SB, SQB, STMP_1, LB, LQB, POSITIVE_SHORT'FIRST );					--| METTRE A JOUR LE CUMUL SUR RGNA	
        M:= SB.ALL.ALL.T(LB); 
        EXIT WHEN M = END_MARK;							--| UNE MARQUE DE FIN APRES LA FIN DE LIGNE, LA REGION EST FINIE	
        LBV:= M; LB:= LB + 1;							--| M N'EST PAS UNE MARQUE DE FIN MAIS LA COORDONNEE V DE LA NOUVELLE LIGNE A, METTRE LA SUR LE DEBUT DE LIGNE	
      ELSE
        IF LAV > LBV THEN
          DECLARE								--| PERMUTER AU BESOIN LES ROLES DE LAV ET LBV POUR FAIRE COMME SI LAV < LBV
            TEMPL: SHORT:= LA; TEMPV: SHORT:= LAV; TEMPLQ: SHORT:= LQA;
            TEMPS: SEGMENTS:= SA; TEMPSQ: SEGMENTS:= SQA;
          BEGIN
            LA:= LB; LB:= TEMPL;	LQA:= LQB; LQB:= TEMPLQ;	LAV:= LBV; LBV:= TEMPV;
            SA:= SB; SB:= TEMPS;	SQA:= SQB; SQB:= TEMPSQ;
          END;
        END IF;
        SC.ALL.ALL.T(IC):= LAV; IC:= IC + 1;
        TMP:= IC; ANDLINESEGS( SA, SQB, SC, LA, LQB, TMP);						--| FAIRE LA COMBINAISON EN V = LQAV, LA OÙ SE PRODUIT UNE NOUVEAUTE	
        IF   TMP = IC+1
        THEN IC:= IC - 1; 
        ELSE IC:= TMP;
        END IF;
        XOR_ACCU( SA, SQA, STMP_1, LA, LQA, POSITIVE_SHORT'FIRST );					--| METTRE A JOUR LE CUMUL SUR RGNA	
        M:= SA.ALL.ALL.T(LA); 
        EXIT WHEN M = END_MARK;							--| UNE MARQUE DE FIN APRES LA FIN DE LIGNE, LA REGION EST FINIE	
        LAV:= M; LA:= LA + 1;							--| M N'EST PAS UNE MARQUE DE FIN MAIS LA COORDONNEE V DE LA NOUVELLE LIGNE A, METTRE LA SUR LE DEBUT DE LIGNE	
      END IF;
    END LOOP;
  END;
  --|-------------------------------------------------------------------------------------------------
  --|	PROCEDURE COEUR_UNION
  PROCEDURE COEUR_UNION ( SA_E, SB_E :SEGMENTS; SQA_E, SQB_E, STMP_1, STMP_2, SC :IN OUT SEGMENTS; IC :IN OUT SHORT ) IS
    SA		: SEGMENTS	:= SA_E; 
    SB		: SEGMENTS	:= SB_E; 
    SQA		: SEGMENTS	:= SQA_E; 
    SQB		: SEGMENTS	:= SQB_E; 
    LAV		: SHORT	:= SA.ALL.ALL.T(POSITIVE_SHORT'FIRST);
    LBV		: SHORT	:= SB.ALL.ALL.T(POSITIVE_SHORT'FIRST);
    LA, LB		: SHORT	:= POSITIVE_SHORT'FIRST + 1;
    LQA, LQB		: SHORT	:= POSITIVE_SHORT'FIRST;
    M		: SHORT;
    TMP		: SHORT;
  BEGIN
    LOOP
      IF LAV = LBV THEN
        TMP := IC;		XOR_SEGMENTS_LIGNE    ( SA,  SQA,    SC,        LA, LQA, TMP);			--| DANS LC : CUMUL FUTUR A	
        TMP := POSITIVE_SHORT'FIRST;	XOR_SEGMENTS_LIGNE    ( SB,  SQB,    STMP_2,    LB, LQB, TMP);			--| DANS TMP_2 : CUMUL FUTUR B	
        TMP := POSITIVE_SHORT'FIRST;	ORLINESEGS	  ( SC,  STMP_2, STMP_1,    IC, POSITIVE_SHORT'FIRST, TMP);			--| DANS TMP_1 : UNION DES CUMULS FUTURS	
        TMP := POSITIVE_SHORT'FIRST;	ORLINESEGS	  ( SQA, SQB,    STMP_2,    LQA, LQB, TMP);			--| DANS TMP_2 : UNION DES CUMULS ACTUELS	
        SC.ALL.ALL.T(IC):= LAV; IC := IC + 1;						--| DERNIERE DESTINATION	
        TMP := IC;		XOR_SEGMENTS_LIGNE_LR ( STMP_1, STMP_2, SC,   POSITIVE_SHORT'FIRST, POSITIVE_SHORT'FIRST, TMP);		--| UNION CUMULS FUTURS XOR UNION CUMULS ACTUELS	
        IF  TMP = IC+1  THEN  IC := IC-1;  ELSE  IC := TMP;  END IF;
               
        XOR_ACCU ( SA, SQA, STMP_1,   LA, LQA, POSITIVE_SHORT'FIRST);					--| METTRE A JOUR LE CUMUL SUR RGNA	
        XOR_ACCU ( SB, SQB, STMP_1,   LB, LQB, POSITIVE_SHORT'FIRST);					--| METTRE A JOUR LE CUMUL SUR RGNB	
               
        M := SA.ALL.ALL.T(LA);
        IF  M = END_MARK  THEN
          IF  (LBV = 32767)  THEN  RETURN;  ELSE  LAV:= 32767;  END IF;
        ELSE  LAV := M;  LA := LA + 1;							--| M N'EST PAS UNE MARQUE DE FIN MAIS LA COORDONNEE V DE LA NOUVELLE LIGNE A, METTRE LA SUR LE DEBUT DE LIGNE	
        END IF;
        M := SB.ALL.ALL.T(LB);
        IF  M = END_MARK  THEN
          IF  (LAV = 32767)  THEN  RETURN;  ELSE  LBV:= 32767;  END IF;
        ELSE  LBV := M;  LB := LB + 1;							--| M N'EST PAS UNE MARQUE DE FIN MAIS LA COORDONNEE V DE LA NOUVELLE LIGNE A, METTRE LA SUR LE DEBUT DE LIGNE	
        END IF;
      ELSE
        IF (LAV > LBV) THEN
          DECLARE								--| PERMUTER AU BESOIN LES ROLES DE LAV ET LBV POUR FAIRE COMME SI LAV < LBV
            TEMPL		: SHORT	:= LA;
            TEMPV		: SHORT	:= LAV;
            TEMPLQ		: SHORT	:= LQA;
            TEMPS		: SEGMENTS	:= SA;
            TEMPSQ		: SEGMENTS	:= SQA;
          BEGIN
            LA := LB;  LB := TEMPL;	LQA := LQB;  LQB := TEMPLQ;	LAV:= LBV; LBV:= TEMPV;
            SA := SB;  SB := TEMPS;	SQA := SQB;  SQB := TEMPSQ;
          END;
        END IF;
               
        SC.ALL.ALL.T(IC):= LAV; IC:= IC + 1; TMP:= IC; DIFFLINESEGS( SA, SQB, SC, LA, LQB, TMP);				--| FAIRE LA COMBINAISON EN V = LQAV, LA OÙ SE PRODUIT UNE NOUVEAUTE	
        IF (TMP = IC+1) THEN IC:= IC-1; 
        ELSE IC := TMP; END IF;
        XOR_ACCU ( SA, SQA, STMP_1, LA, LQA, POSITIVE_SHORT'FIRST );					--| METTRE A JOUR LE CUMUL SUR RGNA	
        M:= SA.ALL.ALL.T(LA);
        IF  (M = END_MARK)  THEN
          IF  (LBV = 32767)  THEN  RETURN;  ELSE  LAV:= 32767;  END IF;
        ELSE  LAV := M;  LA := LA + 1;							--| M N'EST PAS UNE MARQUE DE FIN MAIS LA COORDONNEE V DE LA NOUVELLE LIGNE A, METTRE LA SUR LE DEBUT DE LIGNE	
        END IF;
      END IF;
    END LOOP;
  END;
  --|-------------------------------------------------------------------------------------------------
  --|	PROCEDURE COEUR_DIFFERENCE
  PROCEDURE COEUR_DIFFERENCE ( SA, SB :SEGMENTS; SQA, SQB, STMP_1, STMP_2, SC :IN OUT SEGMENTS; IC :IN OUT SHORT ) IS
    LAV	: SHORT	:= SA.ALL.ALL.T(POSITIVE_SHORT'FIRST);
    LBV	: SHORT	:= SB.ALL.ALL.T(POSITIVE_SHORT'FIRST);
    LA, LB	: SHORT	:= POSITIVE_SHORT'FIRST + 1;
    LQA, LQB: CONSTANT SHORT	:= POSITIVE_SHORT'FIRST;
    M	: SHORT;
    TMP	: SHORT;
  BEGIN
    LOOP
      IF  ( LAV = LBV )  THEN
        TMP := POSITIVE_SHORT'FIRST;	DIFFLINESEGS ( SQA, SQB, STMP_1,   LQA, LQB, TMP);				--| TMP_1 := LQA - LQB (LQAC)	
        XOR_ACCU	( SA, SQA, STMP_2,   LA, LQA, POSITIVE_SHORT'FIRST);					--| METTRE A JOUR LE CUMUL SUR RGNA	
        XOR_ACCU	( SB, SQB, STMP_2,   LB, LQB, POSITIVE_SHORT'FIRST);					--| METTRE A JOUR LE CUMUL SUR RGNA	
        TMP := POSITIVE_SHORT'FIRST;	DIFFLINESEGS ( SQA, SQB, STMP_2,   LQA, LQB, TMP);				--| TMP_2 := LQA' - LQB'	
             
        SC.ALL.ALL.T(IC) := LAV; IC := IC + 1;
        TMP := IC;  XOR_SEGMENTS_LIGNE_LR ( STMP_1, STMP_2, SC, POSITIVE_SHORT'FIRST, POSITIVE_SHORT'FIRST, TMP);			--| FAIRE LA COMBINAISON EN V = LQAV, LA OÙ SE PRODUIT UNE NOUVEAUTE	
        IF  (TMP = IC+1)  THEN IC := IC - 1; 
        ELSE IC := TMP; END IF;
               
        M:= SB.ALL.ALL.T(LB);
        IF  ( M = END_MARK )  THEN
          LBV := 32767;  SQB.ALL.ALL.T(LQB) := END_MARK;
        ELSE  LBV := M;  LB := LB + 1;							--| M N'EST PAS UNE MARQUE DE FIN MAIS LA COORDONNEE V DE LA NOUVELLE LIGNE A, METTRE LA SUR LE DEBUT DE LIGNE	
        END IF;
        M:= SA.ALL.ALL.T(LA);
        EXIT WHEN  ( M = END_MARK );
        LAV:= M; LA:= LA + 1;							--| M N'EST PAS UNE MARQUE DE FIN MAIS LA COORDONNEE V DE LA NOUVELLE LIGNE A, METTRE LA SUR LE DEBUT DE LIGNE	
      ELSIF LAV < LBV THEN							--| INTERSECTION DE LA AVEC LQA	
        SC.ALL.ALL.T(IC):= LAV; IC:= IC + 1;
        TMP:= IC; DIFFLINESEGS ( SA, SQB, SC,   LA, LQB, TMP);					--| FAIRE LA COMBINAISON EN V = LQAV, LA OÙ SE PRODUIT UNE NOUVEAUTE	
        IF (TMP = IC+1) THEN IC:= IC - 1; 
        ELSE IC:= TMP; END IF;
               
        XOR_ACCU ( SA, SQA, STMP_1, LA, LQA, POSITIVE_SHORT'FIRST );					--| METTRE A JOUR LE CUMUL SUR RGNA	
        M:= SA.ALL.ALL.T(LA);
        EXIT WHEN M = END_MARK;
        LAV:= M; LA:= LA + 1;							--| M N'EST PAS UNE MARQUE DE FIN MAIS LA COORDONNEE V DE LA NOUVELLE LIGNE A, METTRE LA SUR LE DEBUT DE LIGNE	
      ELSE								--| INTERSECTION DE LB ET LQB	
        SC.ALL.ALL.T(IC):= LBV; IC:= IC + 1;
        TMP:= IC; ANDLINESEGS( SQA, SB, SC, LQA, LB, TMP );						--| FAIRE LA COMBINAISON EN V = LQAV, LA OÙ SE PRODUIT UNE NOUVEAUTE	
        IF (TMP = IC+1) THEN IC:= IC - 1; 
        ELSE IC:= TMP; END IF;
              
        XOR_ACCU( SB, SQB, STMP_1, LB, LQB, POSITIVE_SHORT'FIRST );					--| METTRE A JOUR LE CUMUL SUR RGNA	
        M:= SB.ALL.ALL.T(LB);
        IF M = END_MARK THEN
          LBV:= 32767; SQB.ALL.ALL.T(LQB):= END_MARK;
        ELSE LBV:= M; LB:= LB + 1;							--| M N'EST PAS UNE MARQUE DE FIN MAIS LA COORDONNEE V DE LA NOUVELLE LIGNE A, METTRE LA SUR LE DEBUT DE LIGNE	
        END IF;
      END IF;
    END LOOP;
  END;
  --|-------------------------------------------------------------------------------------------------
  --|	PROCEDURE COEUR_XOR
  PROCEDURE COEUR_XOR ( SA_E, SB_E :SEGMENTS; STMP_1 :IN OUT SEGMENTS; SC :IN OUT SEGMENTS; IC :IN OUT SHORT ) IS
    SA	: SEGMENTS	:= SA_E; 
    SB	: SEGMENTS	:= SB_E; 
    LAV	: SHORT	:= SA.ALL.ALL.T(POSITIVE_SHORT'FIRST);
    LBV	: SHORT	:= SB.ALL.ALL.T(POSITIVE_SHORT'FIRST);
    LA, LB	: SHORT	:= POSITIVE_SHORT'FIRST + 1;
    M	: SHORT;
  BEGIN
    LOOP
      IF (LAV = LBV) THEN							--| LIGNES SUR LA MEME COORDONNEE VERTICALE	
        XOR_SEGMENTS_LIGNE( SA, SB, STMP_1, LA, LB, POSITIVE_SHORT'FIRST );					--| LE CHANGEMENT COMBINE DES DEUX LIGNES
        IF STMP_1.ALL.ALL.T( POSITIVE_SHORT'FIRST ) /= END_MARK THEN						--| LOT 6B : S'IL EST VIDE, PAS DE LIGNE
          SC.ALL.ALL.T(IC):= LAV; IC:= IC + 1;
          DECLARE SRC: SHORT:= POSITIVE_SHORT'FIRST;
          BEGIN											--| RECOPIER LA COMBINAISON LQTMP SUR LE RESULTAT LQB
            LOOP M := STMP_1.ALL.ALL.T(SRC); SC.ALL.ALL.T(IC):= M;
              SRC:= SRC + 1; IC:= IC + 1;
              EXIT WHEN (M = END_MARK);
            END LOOP;
          END;
        END IF;
        LOOP M:= SA.ALL.ALL.T(LA); LA:= LA + 1; 
          EXIT WHEN M = END_MARK; END LOOP;						--| AVANCER LA A LA LIGNE SUIVANTE	
        M:= SA.ALL.ALL.T(LA);
        IF (M = END_MARK) THEN
          IF (LBV = 32767) THEN 
            RETURN; 
          ELSE LAV:= 32767; END IF;
        ELSE LAV:= M; LA:= LA + 1;							--| M N'EST PAS UNE MARQUE DE FIN MAIS LA COORDONNEE V DE LA NOUVELLE LIGNE A, METTRE LA SUR LE DEBUT DE LIGNE	
        END IF;
        LOOP M:= SB.ALL.ALL.T(LB); LB:= LB + 1; 
          EXIT WHEN M = END_MARK; END LOOP;						--| AVANCER LB A LA LIGNE SUIVANTE	
        M:= SB.ALL.ALL.T(LB);
        IF M = END_MARK THEN
          IF LAV = 32767 THEN 
            RETURN; 
          ELSE LBV:= 32767; END IF;
        ELSE LBV:= M; LB:= LB + 1;							--| M N'EST PAS UNE MARQUE DE FIN MAIS LA COORDONNEE V DE LA NOUVELLE LIGNE A, METTRE LA SUR LE DEBUT DE LIGNE	
        END IF;
      ELSE								--| LIGNES A COORDONNEES VERTICALES DIFFERENTES
        IF (LAV > LBV) THEN
          DECLARE								--| PERMUTER AU BESOIN LES ROLES DE LAV ET LBV POUR FAIRE COMME SI LAV < LBV
            TEMPL: SHORT:= LA; TEMPV: SHORT:= LAV;
            TEMPS: SEGMENTS:= SA;
          BEGIN
            LA:= LB; LB:= TEMPL;	LAV:= LBV; LBV:= TEMPV;
            SA:= SB; SB:= TEMPS;
          END;
        END IF;
        SC.ALL.ALL.T(IC):= LAV; IC:= IC + 1;
        LOOP M:= SA.ALL.ALL.T(LA); SC.ALL.ALL.T(IC):= M; LA:= LA + 1; IC:= IC + 1;				--| AVANCER LA A LA LIGNE SUIVANTE EN RECOPIANT SUR SC
          EXIT WHEN M = END_MARK;
        END LOOP;	
        M:= SA.ALL.ALL.T(LA);
        IF (M = END_MARK) THEN
          IF LBV = 32767 THEN 
            RETURN; 
          ELSE LAV:= 32767; END IF;
        ELSE LAV:= M; LA:= LA + 1;							--| M N'EST PAS UNE MARQUE DE FIN MAIS LA COORDONNEE V DE LA NOUVELLE LIGNE A, METTRE LA SUR LE DEBUT DE LIGNE	
        END IF;
      END IF;
    END LOOP;
  END COEUR_XOR;
      
      
BEGIN
--|	RESULTATS PARTICULIERS EN CAS DE REGIONS IDENTIQUES		
  IF RGNS."=" ( SRCRGNA , SRCRGNB ) THEN
    IF (OP = OPDIFF) OR ELSE (OP = OPXOR) THEN SET_EMPTY_RGN ( DSTRGN ); 
      RETURN;								--| DIFFERENCE OU XOR DE REGIONS IDENTIQUES, RESULTAT VIDE	
    ELSE COPY_RGN ( SRCRGNA, DSTRGN ); 
      RETURN;								--| L'OPERATION EST UNION OU INTERSECTION ET LES REGIONS SONT IDENTIQUES : RECOPIER L'UNE DES REGIONS	
    END IF;
  END IF;
--|	CAS PARTICULIERS DE REGIONS VIDES ET DE RECOUVREMENT VIDE
  DECLARE
    CADREA	: RECT	:= SRCRGNA.ALL.ALL.E;
    CADREB	: RECT	:= SRCRGNB.ALL.ALL.E;
  BEGIN
    IF (OP = OPUNION) OR ELSE (OP = OPXOR) THEN						--| OPERATIONS UNION OU XOR	
      IF CADREA.BOT_RIGHT.H <= CADREA.TOP_LEFT.H THEN						--| SI REGION A VIDE
        COPY_RGN ( SRCRGNB, DSTRGN ); 
        RETURN;								--| RENDRE B
      END IF;
      IF CADREB.BOT_RIGHT.H <= CADREB.TOP_LEFT.H THEN						--| SI REGION B VIDE
        COPY_RGN ( SRCRGNA, DSTRGN ); 
        RETURN;								--| RENDRE A
      END IF;
    ELSE								--| OPERATIONS DIFFERENCE OU INTERSECTION
      IF (OP = OPDIFF) THEN							--| OPERATION DIFF A - B
        IF CADREB.BOT_RIGHT.H <= CADREB.TOP_LEFT.H THEN						--| SI REGION B VIDE
          COPY_RGN ( SRCRGNA, DSTRGN ); 
          RETURN;								--| RENDRE A
        END IF;
      END IF;
      INTERRECT:= N_RECT_INTERSECT( (CADREA, CADREB) );						--| EXAMINER L'INTERSECTION DES CADRES
      IF EMPTY_RECT ( INTERRECT ) THEN							--| INTERSECTION VIDE
        IF (OP = OPSECT) THEN SET_EMPTY_RGN ( DSTRGN ); 
          RETURN;								--| A ET B SANS RECOUPEMENT, RENDRE VIDE
        ELSE COPY_RGN ( SRCRGNA, DSTRGN ); 
          RETURN;								--| DIFF A- B SANS RECOUVREMENT, RETOUR DE A --| L'INTERSECTION EST VIDE, IL N'Y A RIEN A TRACER	
        END IF;
      ELSE								--| INTERSECTION NON VIDE
        IF (OP = OPSECT) THEN							--| OPERATION INTERSECTION
          IF (SRCRGNA.ALL.ALL.T'LENGTH = 0) AND THEN (SRCRGNB.ALL.ALL.T'LENGTH = 0) THEN				--| LES DEUX REGIONS SONT RECTANGULAIRES
            RECT_RGN ( DSTRGN, INTERRECT ); 
            RETURN;								--| RENDRE L'INTERSECTION
          END IF;
        END IF;
      END IF;
    END IF;   
  END;

  DECLARE
    TAORIG		  : CONSTANT LONG		  := SRCRGNA.ALL.ALL.T'LENGTH;			--| TAILLE ORIGINALE DE SRCRGNA ( SI RECTANGULAIRE, IL Y AURA CREATION DE RA REGION TEMPORAIRE RECTANGULAIRE)
    TBORIG		  : CONSTANT LONG		  := SRCRGNB.ALL.ALL.T'LENGTH;			--| TAILLE ORIGINALE DE SRCRGNB ( SI RECTANGULAIRE, IL Y AURA CREATION DE RB REGION TEMPORAIRE RECTANGULAIRE)
    TMAX			  : CONSTANT LONG		  := LONG( POSITIVE_SHORT'LAST ) - 1;			--| LOT 6B : LA PLUS GRANDE TABLE (INDICES SUR 16 BITS)
    TSOUSBLOCTRAVAIL	  : LONG			  := 1024 + 4 * ( TAORIG + TBORIG );			--| LOT 6B : LES CUMULS ONT AU PLUS TAORIG + TBORIG VALEURS ;
  BEGIN												--| LE RESULTAT EST PLUS PETIT EN PRATIQUE
    IF TSOUSBLOCTRAVAIL > TMAX THEN TSOUSBLOCTRAVAIL := TMAX; END IF;
  UNE_TENTATIVE:
  LOOP
  DECLARE
    SQA, SQB, STMP_1, STMP_2, SC: SEGMENTS := RGNS.NEW_HANDLE( NATURAL( TSOUSBLOCTRAVAIL ) );			--| ALLOCATION DES TABLES DE TRAVAIL
    IC	: SHORT	:= POSITIVE_SHORT'FIRST;					--| INDICE SUR LE BLOC DE TRAVAIL RESULTAT, MIS AU DEBUT
    RA	: RGN_HDL	:= SRCRGNA;						--| DUPLICATA POUR REMPLACEMENT DANS LE CAS DU RECTANGLE GENERAL
    RB	: RGN_HDL	:= SRCRGNB;						--| DUPLICATA POUR REMPLACEMENT DANS LE CAS DU RECTANGLE GENERAL
    PROCEDURE LIBERER ( T :IN OUT SEGMENTS ) IS								--| LOT 6B : UNE TABLE PEUT ETRE DEJA LIBEREE (POIGNEE NULLE)
    BEGIN
      IF RGNS."/="( T, NULL ) THEN DISPOSE_RGN( T ); END IF;
    END LIBERER;
  BEGIN
    SQA.ALL.ALL.T(POSITIVE_SHORT'FIRST):= END_MARK;						--| LIGNE VIDE POUR LES XOR_ACCU
    SQB.ALL.ALL.T(POSITIVE_SHORT'FIRST):= END_MARK;						--| LIGNE VIDE POUR LES XORSEGMENTSDELIGNE_LR
    IF (TAORIG = 0) THEN GENERALRECTRGN( SRCRGNA, RA ); END IF;					--| SI A EST UNE REGION RECTANGULAIRE, DONC SANS DONNEES DE SEGMENTS, REMPLACER PAR UNE REGION A DONNEES RECTANGULAIRES
    IF (TBORIG = 0) THEN GENERALRECTRGN( SRCRGNB, RB ); END IF;					--| SI B EST UNE REGION RECTANGULAIRE, DONC SANS DONNEES DE SEGMENTS, REMPLACER PAR UNE REGION A DONNEES RECTANGULAIRES
    IF (OP = OPSECT) THEN
      COEUR_INTERSECTION( RA, RB, SQA, SQB, STMP_1, STMP_2, SC, IC );
    ELSIF (OP = OPUNION) THEN
      COEUR_UNION( RA, RB, SQA, SQB, STMP_1, STMP_2, SC, IC );
    ELSIF (OP = OPDIFF) THEN
      COEUR_DIFFERENCE( RA, RB, SQA, SQB, STMP_1, STMP_2, SC, IC );
    ELSIF (OP = OPXOR) THEN
      COEUR_XOR( RA, RB, STMP_1, SC, IC );								--| LOT 6B : DANS L'ORDRE DES PARAMETRES (RESULTAT DANS SC)
    END IF;
    DISPOSE_RGN ( SQA ); DISPOSE_RGN ( SQB ); DISPOSE_RGN ( STMP_1 ); DISPOSE_RGN ( STMP_2 );				--| LIBERER LES BLOCS TEMPORAIRES DE TRAVAIL SAUF SCL
    IF (IC = POSITIVE_SHORT'FIRST) THEN SET_EMPTY_RGN ( DSTRGN );					--| PAS DE PROGRES SUR LES LIGNES STOCKEES, REGION VIDE	
    ELSE
      SC.ALL.ALL.T(IC):= END_MARK;
      TRANSFEREREGION ( SC, IC, DSTRGN );						--| RECOPIER DANS LA DESTINATION LES DONNEES DU BLOC DE TRAVAIL RESULTAT
    END IF;
    DISPOSE_RGN( SC );							--| LIBERER LE BLOC DE TRAVAIL SC
    IF (TAORIG = 0) THEN DISPOSE_RGN (  RA ); END IF;						--| SI L'ON A ALLOUE UNE REGION A DONNEES RECTANGULAIRE, LA LIBERER
    IF (TBORIG = 0) THEN DISPOSE_RGN (  RB ); END IF;						--| SI L'ON A ALLOUE UNE REGION A DONNEES RECTANGULAIRE, LA LIBERER
    EXIT UNE_TENTATIVE;
  EXCEPTION
    WHEN CONSTRAINT_ERROR =>										--| LOT 6B : UNE TABLE DE TRAVAIL A DEBORDE : TOUT LIBERER, ET
      LIBERER( SQA ); LIBERER( SQB ); LIBERER( STMP_1 ); LIBERER( STMP_2 ); LIBERER( SC );			--| REPRENDRE AVEC LA PLUS GRANDE TABLE ; SI C'ETAIT DEJA ELLE,
      IF RGNS."/="( RA, SRCRGNA ) THEN LIBERER( RA ); END IF;						--| LA REGION EST TROP GRANDE (rgnTooBigErr) : STORAGE_ERROR.
      IF RGNS."/="( RB, SRCRGNB ) THEN LIBERER( RB ); END IF;						--| LA DESTINATION N'A PAS CHANGE
      IF TSOUSBLOCTRAVAIL >= TMAX THEN RAISE STORAGE_ERROR; END IF;
      TSOUSBLOCTRAVAIL := TMAX;
  END;
  END LOOP UNE_TENTATIVE;
  END;
END;
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END DRAW_RGNS;
