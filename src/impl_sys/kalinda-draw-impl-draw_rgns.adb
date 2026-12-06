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
PROCEDURE AJOUTE_SEGMENT ( D, F :POINT ) IS								--| LOT 6D : AU COLLECTEUR DE LA REGION EN CONSTRUCTION, PAR
BEGIN												--| AJOUTE_POINTS
  AJOUTE_POINTS( GET_PORT.ALL.ALL.O.RGN_SAVE, D, F );
END AJOUTE_SEGMENT;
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
--|#############################################################################################################################################################
--|  PROCEDURE REGION_DE_RANGEES
PROCEDURE REGION_DE_RANGEES ( R :IN OUT RGN_HDL; G, D :TABLE_RANGEES ) IS					--| LOT 6C : LA REGION DONT LA LIGNE V A LES PIXELS G( V ) <= H <
  NB			  : CONSTANT LONG		  := LONG( G'LENGTH );				--| D( V ) (AUCUN SI D( V ) <= G( V )). CHAQUE LIGNE DE LA REGION
  TAILLE			  : CONSTANT LONG		  := 6 * ( NB + 1 ) + 1;				--| EST LE OU EXCLUSIF DE L'INTERVALLE ET DE CELUI DE LA LIGNE
  IQ			  : SHORT			  := POSITIVE_SHORT'FIRST;				--| D'AVANT : AU PLUS 4 H, LE V ET LA MARQUE
  PG, PD			  : SHORT			  := 0;						--| L'INTERVALLE DE LA LIGNE PRECEDENTE (VIDE SI PD <= PG)
  CG, CD			  : SHORT;
  HAUT, BAS		  : SHORT			  := 0;
  GAUCHE			  : SHORT			  := SHORT'LAST;
  DROITE			  : SHORT			  := SHORT'FIRST;
  PREMIERE		  : BOOLEAN		  := TRUE;
  VAL			  : ARRAY ( 1 .. 4 ) OF SHORT;
  NV			  : NATURAL;
BEGIN
  IF RGNS."="( R, NULL ) THEN R := NEW_RGN; END IF;
  IF TAILLE > LONG( POSITIVE_SHORT'LAST ) - 1 THEN RAISE STORAGE_ERROR; END IF;					--| REGION TROP GRANDE (rgnTooBigErr)
  RGNS.SET_HANDLE_SIZE( R, NATURAL( TAILLE ) );
  DECLARE
    OS			  : RGNS.OBJET		  RENAMES R.ALL.ALL;
  BEGIN
    FOR K IN 0 .. NB LOOP										--| LA LIGNE APRES LA DERNIERE REFERME LA REGION
      IF K < NB THEN
        CG := G( G'FIRST + SHORT( K ) ); CD := D( D'FIRST + SHORT( K ) );
      ELSE
        CG := 0; CD := 0;
      END IF;
      NV := 0;
      IF PG < PD THEN VAL( 1 ) := PG; VAL( 2 ) := PD; NV := 2; END IF;
      IF CG < CD THEN
        VAL( NV + 1 ) := CG; VAL( NV + 2 ) := CD; NV := NV + 2;
        IF CG < GAUCHE THEN GAUCHE := CG; END IF;
        IF CD > DROITE THEN DROITE := CD; END IF;
      END IF;
      FOR A IN 2 .. NV LOOP										--| TRI PAR INSERTION
        FOR B IN REVERSE 2 .. A LOOP
          EXIT WHEN VAL( B - 1 ) <= VAL( B );
          CG := VAL( B ); VAL( B ) := VAL( B - 1 ); VAL( B - 1 ) := CG;
        END LOOP;
      END LOOP;
      DECLARE											--| DEUX VALEURS EGALES S'ANNULENT (PILE)
        S			  : NATURAL		  := 0;
      BEGIN
        FOR A IN 1 .. NV LOOP
          IF S > 0 AND THEN VAL( S ) = VAL( A ) THEN S := S - 1; ELSE S := S + 1; VAL( S ) := VAL( A ); END IF;
        END LOOP;
        NV := S;
      END;
      IF NV > 0 THEN										--| UNE LIGNE DE CHANGEMENT EN V
        BAS := G'FIRST + SHORT( K );
        IF PREMIERE THEN HAUT := BAS; PREMIERE := FALSE; END IF;
        OS.T( IQ ) := BAS; IQ := IQ + 1;
        FOR A IN 1 .. NV LOOP OS.T( IQ ) := VAL( A ); IQ := IQ + 1; END LOOP;
        OS.T( IQ ) := END_MARK; IQ := IQ + 1;
      END IF;
      IF K < NB THEN PG := G( G'FIRST + SHORT( K ) ); PD := D( D'FIRST + SHORT( K ) ); END IF;
    END LOOP;
    OS.T( IQ ) := END_MARK;
    IF PREMIERE THEN OS.E := ( ( 0, 0 ), ( 0, 0 ) );							--| AUCUN PIXEL
    ELSE OS.E := ( ( V => HAUT, H => GAUCHE ), ( V => BAS, H => DROITE ) ); END IF;
  END;
  RGNS.SET_HANDLE_SIZE( R, NATURAL( IQ ) );
  NORMALISER( R );
END REGION_DE_RANGEES;
--|#############################################################################################################################################################
--|  FUNCTION RACINE
FUNCTION RACINE ( N :LONG_LONG ) RETURN LONG_LONG IS							--| LOT 6C : LA PARTIE ENTIERE DE LA RACINE CARREE (NEWTON)
  X			  : LONG_LONG		  := N;
  Y			  : LONG_LONG;
BEGIN
  IF N <= 0 THEN RETURN 0; END IF;
  Y := ( X + 1 ) / 2;
  WHILE Y < X LOOP
    X := Y; Y := ( X + N / X ) / 2;
  END LOOP;
  RETURN X;
END RACINE;
--|#############################################################################################################################################################
--|  PROCEDURE LIGNE_OVALE
PROCEDURE LIGNE_OVALE ( CADRE :RECT; V :SHORT; G, D :OUT SHORT ) IS						--| LOT 6C : UN PIXEL EST DANS L'OVALE SI SON CENTRE EST DANS
  L			  : CONSTANT LONG_LONG	  := LONG_LONG( CADRE.TOP_LEFT.H );			--| L'ELLIPSE INSCRITE : AVEC X = 2H + 1 - (L + R),
  T			  : CONSTANT LONG_LONG	  := LONG_LONG( CADRE.TOP_LEFT.V );			--| Y = 2V + 1 - (T + B), W = R - L, H = B - T :
  RR			  : CONSTANT LONG_LONG	  := LONG_LONG( CADRE.BOT_RIGHT.H );			--| X*X*H*H + Y*Y*W*W <= W*W*H*H.
  B			  : CONSTANT LONG_LONG	  := LONG_LONG( CADRE.BOT_RIGHT.V );			--| SUR LA LIGNE V, LE PLUS GRAND X (DE LA PARITE DE L + R + 1)
  W			  : CONSTANT LONG_LONG	  := RR - L;					--| DONNE LES DEUX BOUTS
  H			  : CONSTANT LONG_LONG	  := B - T;
  Y			  : CONSTANT LONG_LONG	  := 2 * LONG_LONG( V ) + 1 - ( T + B );
  K			  : LONG_LONG;
  X			  : LONG_LONG;
BEGIN
  G := CADRE.TOP_LEFT.H; D := CADRE.TOP_LEFT.H;								--| VIDE A PRIORI
  IF W <= 0 OR H <= 0 OR Y * Y >= H * H THEN RETURN; END IF;
  K := W * W * ( H * H - Y * Y );
  X := RACINE( K / ( H * H ) );
  WHILE ( X + 1 ) * ( X + 1 ) * H * H <= K LOOP X := X + 1; END LOOP;
  WHILE X > 0 AND THEN X * X * H * H > K LOOP X := X - 1; END LOOP;
  IF X MOD 2 /= ( L + RR + 1 ) MOD 2 THEN X := X - 1; END IF;						--| X = 2H + 1 - (L + R) A LA PARITE DE L + R + 1
  IF X < 0 THEN RETURN; END IF;
  G := SHORT( ( L + RR - 1 - X ) / 2 );
  D := SHORT( ( L + RR - 1 + X ) / 2 + 1 );
END LIGNE_OVALE;
--|#############################################################################################################################################################
--|  PROCEDURE OVALE
PROCEDURE OVALE ( CADRE :RECT; R :IN OUT RGN_HDL; VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST ) IS		--| LOT 6C : L'OVALE INSCRIT DANS LE CADRE, RESTREINT AUX LIGNES
  V1			  : SHORT			  := CADRE.TOP_LEFT.V;				--| VMIN .. VMAX - 1 (LE TRACE N'A BESOIN QUE DES LIGNES VISIBLES)
  V2			  : SHORT			  := CADRE.BOT_RIGHT.V;
BEGIN
  IF V1 < VMIN THEN V1 := VMIN; END IF;
  IF V2 > VMAX THEN V2 := VMAX; END IF;
  IF EMPTY_RECT( CADRE ) OR V1 >= V2 THEN RECT_RGN( R, ( ( 0, 0 ), ( 0, 0 ) ) ); RETURN; END IF;
  DECLARE
    GA, DA		  : TABLE_RANGEES( V1 .. V2 - 1 );
  BEGIN
    FOR V IN GA'RANGE LOOP LIGNE_OVALE( CADRE, V, GA( V ), DA( V ) ); END LOOP;
    REGION_DE_RANGEES( R, GA, DA );
  END;
END OVALE;
--|#############################################################################################################################################################
--|  PROCEDURE RECT_ARRONDI
PROCEDURE RECT_ARRONDI ( CADRE :RECT; LARGEUR, HAUTEUR :SHORT; R :IN OUT RGN_HDL;				--| LOT 6C : LE RECTANGLE ARRONDI EST L'OVALE DE LARGEUR X
                         VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST ) IS				--| HAUTEUR PROMENE DANS LE CADRE (SOMME DE MINKOWSKI) : SES COINS
  L			  : CONSTANT SHORT		  := CADRE.TOP_LEFT.H;				--| SONT DES QUARTS D'OVALE, SES COTES DROITS. LARGEUR ET HAUTEUR
  T			  : CONSTANT SHORT		  := CADRE.TOP_LEFT.V;				--| SONT RAMENEES A CELLES DU CADRE ; NULLES, C'EST LE RECTANGLE
  W			  : CONSTANT SHORT		  := CADRE.BOT_RIGHT.H - CADRE.TOP_LEFT.H;
  H			  : CONSTANT SHORT		  := CADRE.BOT_RIGHT.V - CADRE.TOP_LEFT.V;
  OW			  : SHORT			  := LARGEUR;
  OH			  : SHORT			  := HAUTEUR;
  V1			  : SHORT			  := CADRE.TOP_LEFT.V;
  V2			  : SHORT			  := CADRE.BOT_RIGHT.V;
BEGIN
  IF V1 < VMIN THEN V1 := VMIN; END IF;
  IF V2 > VMAX THEN V2 := VMAX; END IF;
  IF EMPTY_RECT( CADRE ) OR V1 >= V2 THEN RECT_RGN( R, ( ( 0, 0 ), ( 0, 0 ) ) ); RETURN; END IF;
  IF OW > W THEN OW := W; END IF;
  IF OH > H THEN OH := H; END IF;
  IF OW <= 0 OR OH <= 0 THEN										--| COINS CARRES
    RECT_RGN( R, ( ( V => V1, H => L ), ( V => V2, H => CADRE.BOT_RIGHT.H ) ) );
    RETURN;
  END IF;
  DECLARE
    PETIT			  : CONSTANT RECT		  := ( ( V => T, H => L ), ( V => T + OH, H => L + OW ) );	--| L'OVALE DES COINS, EN HAUT A GAUCHE
    AO, BO		  : TABLE_RANGEES( T .. T + OH - 1 );
    GA, DA		  : TABLE_RANGEES( V1 .. V2 - 1 );
    LO, HI		  : SHORT;
  BEGIN
    FOR V IN AO'RANGE LOOP LIGNE_OVALE( PETIT, V, AO( V ), BO( V ) ); END LOOP;
    FOR V IN GA'RANGE LOOP										--| LA LIGNE V REUNIT LES LIGNES V - DY DE L'OVALE,
      LO := V - ( H - OH ); IF LO < T THEN LO := T; END IF;							--| 0 <= DY <= H - OH, ALLONGEES DE W - OW A DROITE
      HI := V; IF HI > T + OH - 1 THEN HI := T + OH - 1; END IF;
      GA( V ) := SHORT'LAST; DA( V ) := SHORT'FIRST;
      FOR VO IN LO .. HI LOOP
        IF AO( VO ) < BO( VO ) THEN
          IF AO( VO ) < GA( V ) THEN GA( V ) := AO( VO ); END IF;
          IF BO( VO ) + ( W - OW ) > DA( V ) THEN DA( V ) := BO( VO ) + ( W - OW ); END IF;
        END IF;
      END LOOP;
      IF DA( V ) <= GA( V ) THEN GA( V ) := L; DA( V ) := L; END IF;
    END LOOP;
    REGION_DE_RANGEES( R, GA, DA );
  END;
END RECT_ARRONDI;
--|#############################################################################################################################################################
--|  PROCEDURE AJOUTE_REGION
PROCEDURE AJOUTE_REGION ( R :RGN_HDL ) IS								--| LOT 6C : SES POINTS D'INVERSION VONT AU COLLECTEUR DE LA
  E			  : RECT;									--| REGION EN CONSTRUCTION (OU EXCLUSIF, COMME LES CADRES)
BEGIN
  IF EMPTY_RGN( R ) THEN RETURN; END IF;
  E := R.ALL.ALL.E;
  IF R.ALL.ALL.T'LENGTH = 0 THEN									--| UN RECTANGLE : SES QUATRE COINS
    AJOUTE_SEGMENT( E.TOP_LEFT, ( V => E.TOP_LEFT.V, H => E.BOT_RIGHT.H ) );
    AJOUTE_SEGMENT( ( V => E.BOT_RIGHT.V, H => E.TOP_LEFT.H ), E.BOT_RIGHT );
    RETURN;
  END IF;
  DECLARE
    POINTS		  : COLLECTEUR;
    NP			  : SHORT;
  BEGIN
    DEVELOPPE_EN_POINTS( R, POINTS );
    NP := POINTS.ALL.ALL.T'FIRST;
    WHILE NP < POINTS.ALL.ALL.E LOOP									--| PAR PAIRES (CHAQUE LIGNE A UN NOMBRE PAIR DE H)
      AJOUTE_SEGMENT( DECOMPOSE( POINTS.ALL.ALL.T( NP ) ), DECOMPOSE( POINTS.ALL.ALL.T( NP + 1 ) ) );
      NP := NP + 2;
    END LOOP;
    COLLECTEURS.DISPOS_HANDLE( POINTS );
  END;
END AJOUTE_REGION;
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--|  PROCEDURE AJOUTE_POINTS
PROCEDURE AJOUTE_POINTS ( C :COLLECTEUR; D, F :POINT ) IS							--| LOT 6D : DEUX POINTS D'INVERSION AU COLLECTEUR C. PLEIN, IL
  ID			  : CONSTANT LONG		  := LONG( C.ALL.ALL.E );				--| GRANDIT DE MOITIE (C'ETAIT DE 64 POINTS) ; AU-DELA DE 32 767
  NL			  : LONG;									--| POINTS, STORAGE_ERROR
BEGIN
  IF ID + 2 > LONG( C.ALL.ALL.T'LENGTH ) THEN
    NL := LONG( C.ALL.ALL.T'LENGTH ) + LONG( C.ALL.ALL.T'LENGTH ) / 2 + 64;
    IF NL > LONG( POSITIVE_SHORT'LAST ) THEN NL := LONG( POSITIVE_SHORT'LAST ); END IF;
    IF ID + 2 > NL THEN RAISE STORAGE_ERROR; END IF;
    COLLECTEURS.SET_HANDLE_SIZE( C, NATURAL( NL ) );
  END IF;
  DECLARE
    O			  : COLLECTEURS.OBJET	  RENAMES C.ALL.ALL;				--| RENOMME APRES L'AGRANDISSEMENT
  BEGIN
    O.T( SHORT( ID + 1 ) ) := COMPOSE( D ); O.T( SHORT( ID + 2 ) ) := COMPOSE( F );
    O.E := SHORT( ID + 2 );
  END;
END AJOUTE_POINTS;
--|#############################################################################################################################################################
--|  FUNCTION NOUVEAU_COLLECTEUR
FUNCTION NOUVEAU_COLLECTEUR RETURN COLLECTEUR IS								--| LOT 6D : UN COLLECTEUR VIDE (32 PLACES)
  C			  : COLLECTEUR		  := COLLECTEURS.NEW_HANDLE( 32 );
BEGIN
  C.ALL.ALL.E := 0;
  RETURN C;
END NOUVEAU_COLLECTEUR;
--|#############################################################################################################################################################
--|  PROCEDURE REGION_DU_COLLECTEUR
PROCEDURE REGION_DU_COLLECTEUR ( C :IN OUT COLLECTEUR; R :IN OUT RGN_HDL ) IS					--| LOT 6D : LES POINTS TRIES, LES PAIRES DE POINTS EGAUX
												--| ANNULEES (OU EXCLUSIF), LA REGION FABRIQUEE ; LE COLLECTEUR
  PROCEDURE ELIMINER_LES_REDONDANTS IS									--| EST LIBERE. C'ETAIT DANS CLOSE_RGN : LES POINTS TRIES PASSENT
    O			  : COLLECTEURS.OBJET	  RENAMES C.ALL.ALL;				--| DANS UNE PILE, UN POINT EGAL AU SOMMET L'EFFACE
    SOMMET		  : SHORT			  := O.T'FIRST - 1;
  BEGIN
    FOR NP IN O.T'FIRST .. O.E LOOP
      IF SOMMET >= O.T'FIRST AND THEN O.T( SOMMET ) = O.T( NP ) THEN
        SOMMET := SOMMET - 1;
      ELSE
        SOMMET := SOMMET + 1; O.T( SOMMET ) := O.T( NP );
      END IF;
    END LOOP;
    O.E := SOMMET;
  END ELIMINER_LES_REDONDANTS;
BEGIN
  TRIER( C );
  ELIMINER_LES_REDONDANTS;
  IF C.ALL.ALL.E > 16_383 THEN									--| FABRIQUER PREND 2 * E + 1 VALEURS (rgnTooBigErr)
    COLLECTEURS.DISPOS_HANDLE( C ); RAISE STORAGE_ERROR;
  END IF;
  FABRIQUER( R, C );
  COLLECTEURS.DISPOS_HANDLE( C );
END REGION_DU_COLLECTEUR;
--|#############################################################################################################################################################
--|  PROCEDURE AJOUTE_ARETE
PROCEDURE AJOUTE_ARETE ( C :COLLECTEUR; A, B :POINT; VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST ) IS
												--| LOT 6D : L'ARETE A-B, AUX COINS DES PIXELS, EN ESCALIER. SUR
												--| LA LIGNE V, ELLE LAISSE A SA DROITE LES PIXELS DONT LE CENTRE
												--| EST A DROITE DE L'ARETE OU DESSUS : H >= X( V ), AVEC
												--| X( V ) = PLAFOND( H( V + 1/2 ) - 1/2 ). SES POINTS
												--| D'INVERSION : (V, X( V - 1 )) ET (V, X( V )), PUIS LES BOUTS.
												--| LES LIGNES HORS DE VMIN .. VMAX Y SONT RAMENEES : LA REGION
												--| EST JUSTE DANS LA BANDE (LE TRACE N'A BESOIN QUE D'ELLE)
  HT, BS			  : POINT;								--| LE BOUT HAUT, LE BOUT BAS
  N			  : LONG_LONG;								--| LA HAUTEUR DE L'ARETE
  R0, R1, XP, X		  : SHORT;
  FUNCTION BORNE ( V :SHORT ) RETURN SHORT IS
  BEGIN
    IF V < VMIN THEN RETURN VMIN; ELSIF V > VMAX THEN RETURN VMAX; END IF;
    RETURN V;
  END BORNE;
  FUNCTION COLONNE ( V :SHORT ) RETURN SHORT IS								--| X( V ) EN ENTIERS : PLAFOND( NUM / DEN )
    NUM			  : CONSTANT LONG_LONG	  := 2 * N * LONG_LONG( HT.H )
                                                                 + ( LONG_LONG( BS.H ) - LONG_LONG( HT.H ) ) * ( 2 * ( LONG_LONG( V ) - LONG_LONG( HT.V ) ) + 1 ) - N;
    DEN			  : CONSTANT LONG_LONG	  := 2 * N;
  BEGIN
    IF NUM >= 0 THEN RETURN SHORT( ( NUM + DEN - 1 ) / DEN ); END IF;
    RETURN SHORT( -( ( -NUM ) / DEN ) );
  END COLONNE;
BEGIN
  IF A.V = B.V THEN											--| HORIZONTALE : SES DEUX BOUTS
    AJOUTE_POINTS( C, ( V => BORNE( A.V ), H => A.H ), ( V => BORNE( B.V ), H => B.H ) );
    RETURN;
  END IF;
  IF A.V < B.V THEN HT := A; BS := B; ELSE HT := B; BS := A; END IF;
  N := LONG_LONG( BS.V ) - LONG_LONG( HT.V );
  R0 := HT.V; IF R0 < VMIN THEN R0 := VMIN; END IF;
  R1 := BS.V; IF R1 > VMAX THEN R1 := VMAX; END IF;
  IF R0 >= R1 THEN											--| AUCUNE LIGNE DANS LA BANDE : LES BOUTS, RAMENES
    AJOUTE_POINTS( C, ( V => BORNE( HT.V ), H => HT.H ), ( V => BORNE( BS.V ), H => BS.H ) );
    RETURN;
  END IF;
  XP := HT.H;											--| EN HAUT : DU BOUT A X( R0 ) (LES LIGNES AU-DESSUS DE LA BANDE
  FOR V IN R0 .. R1 - 1 LOOP										--| S'Y ANNULENT DEUX A DEUX)
    X := COLONNE( V );
    IF X /= XP THEN AJOUTE_POINTS( C, ( V => V, H => XP ), ( V => V, H => X ) ); END IF;
    XP := X;
  END LOOP;
  IF XP /= BS.H THEN AJOUTE_POINTS( C, ( V => R1, H => XP ), ( V => R1, H => BS.H ) ); END IF;
END AJOUTE_ARETE;
--|#############################################################################################################################################################
--|  FUNCTION CADRE_DU_POLYGONE
FUNCTION CADRE_DU_POLYGONE ( P :POLY_HDL ) RETURN RECT IS							--| LOT 6D : LE PLUS PETIT RECTANGLE QUI CONTIENT LES POINTS
  E			  : RECT;									--| ((0,0),(0,0) S'IL N'Y EN A PAS)
  Q			  : POINT;
BEGIN
  IF POLYGONS."="( P, NULL ) OR ELSE P.ALL.ALL.T'LENGTH = 0 THEN RETURN ( ( 0, 0 ), ( 0, 0 ) ); END IF;
  Q := P.ALL.ALL.T( P.ALL.ALL.T'FIRST );
  E := ( Q, Q );
  FOR K IN P.ALL.ALL.T'RANGE LOOP
    Q := P.ALL.ALL.T( K );
    IF Q.V < E.TOP_LEFT.V THEN E.TOP_LEFT.V := Q.V; END IF;
    IF Q.H < E.TOP_LEFT.H THEN E.TOP_LEFT.H := Q.H; END IF;
    IF Q.V > E.BOT_RIGHT.V THEN E.BOT_RIGHT.V := Q.V; END IF;
    IF Q.H > E.BOT_RIGHT.H THEN E.BOT_RIGHT.H := Q.H; END IF;
  END LOOP;
  RETURN E;
END CADRE_DU_POLYGONE;
--|#############################################################################################################################################################
--|  PROCEDURE AJOUTE_AU_POLYGONE
PROCEDURE AJOUTE_AU_POLYGONE ( P :POLY_HDL; DEPART, ARRIVEE :POINT ) IS					--| LOT 6D : LA LIGNE DEPART-ARRIVEE AU POLYGONE EN CONSTRUCTION :
  N			  : CONSTANT NATURAL	  := P.ALL.ALL.T'LENGTH;				--| LE DEPART S'IL N'EST PAS DEJA SON DERNIER POINT, PUIS
  D			  : CONSTANT POINT		  := DEPART;					--| L'ARRIVEE (COPIES : LE POLYGONE PEUT BOUGER)
  A			  : CONSTANT POINT		  := ARRIVEE;
  AVEC_DEPART		  : BOOLEAN		  := TRUE;
  DERNIER			  : POINT;
BEGIN
  IF N > 0 THEN
    DERNIER := P.ALL.ALL.T( P.ALL.ALL.T'LAST );
    AVEC_DEPART := DERNIER.V /= D.V OR DERNIER.H /= D.H;
  END IF;
  IF AVEC_DEPART THEN
    POLYGONS.SET_HANDLE_SIZE( P, N + 2 );
    P.ALL.ALL.T( P.ALL.ALL.T'LAST - 1 ) := D;
  ELSE
    POLYGONS.SET_HANDLE_SIZE( P, N + 1 );
  END IF;
  P.ALL.ALL.T( P.ALL.ALL.T'LAST ) := A;
END AJOUTE_AU_POLYGONE;
--|#############################################################################################################################################################
--|  PROCEDURE REGION_DU_POLYGONE
PROCEDURE REGION_DU_POLYGONE ( P :POLY_HDL; R :IN OUT RGN_HDL; VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST ) IS
												--| LOT 6D : L'INTERIEUR DU POLYGONE FERME (DU DERNIER POINT AU
  C			  : COLLECTEUR		  := NOUVEAU_COLLECTEUR;				--| PREMIER), PAR LA PARITE : SES ARETES EN ESCALIER, LIGNES
  PREMIER, DERNIER		  : SHORT;								--| VMIN .. VMAX - 1
  PA, PB			  : POINT;
BEGIN
  IF POLYGONS."/="( P, NULL ) AND THEN P.ALL.ALL.T'LENGTH > 0 THEN
    PREMIER := P.ALL.ALL.T'FIRST; DERNIER := P.ALL.ALL.T'LAST;
    FOR K IN PREMIER .. DERNIER LOOP
      PA := P.ALL.ALL.T( K );										--| COPIES : LE COLLECTEUR QUI GRANDIT PEUT DEPLACER LE POLYGONE
      IF K < DERNIER THEN PB := P.ALL.ALL.T( K + 1 ); ELSE PB := P.ALL.ALL.T( PREMIER ); END IF;
      AJOUTE_ARETE( C, PA, PB, VMIN, VMAX );
    END LOOP;
  END IF;
  REGION_DU_COLLECTEUR( C, R );
END REGION_DU_POLYGONE;
--|#############################################################################################################################################################
--|  PROCEDURE RAYON
PROCEDURE RAYON ( ANGLE :LONG; X, Y :OUT LONG_LONG ) IS							--| LOT 6D : LA DIRECTION DE L'ANGLE (DEGRES ; 0 EN HAUT, 90 A
  A			  : CONSTANT LONG		  := ANGLE MOD 360;					--| DROITE), Y VERS LE HAUT : ( SIN, COS ) * 2**24, PAR LA TABLE
  Q			  : CONSTANT LONG		  := A / 90;					--| ET SES SYMETRIES (EXACTES)
  K			  : CONSTANT SHORT		  := SHORT( A MOD 90 );
  S			  : CONSTANT LONG_LONG	  := LONG_LONG( SINUS( K ) );
  C			  : CONSTANT LONG_LONG	  := LONG_LONG( SINUS( 90 - K ) );
BEGIN
  CASE Q IS
    WHEN 0      => X := S;  Y := C;
    WHEN 1      => X := C;  Y := -S;
    WHEN 2      => X := -S; Y := -C;
    WHEN OTHERS => X := -C; Y := S;
  END CASE;
END RAYON;
--|#############################################################################################################################################################
--|  FUNCTION DANS_SECTEUR
FUNCTION DANS_SECTEUR ( PX, PY, X1, Y1, X2, Y2 :LONG_LONG ) RETURN BOOLEAN IS					--| LOT 6D : LE POINT (PX, PY) EST-IL DANS LE SECTEUR QUI VA DU
  CW1			  : CONSTANT LONG_LONG	  := Y1 * PX - X1 * PY;				--| RAYON 1 AU RAYON 2 DANS LE SENS DES AIGUILLES (AU PLUS UN
  D1			  : CONSTANT LONG_LONG	  := X1 * PX + Y1 * PY;				--| DEMI-TOUR) ? LE RAYON 1 EN FAIT PARTIE, PAS LE RAYON 2 (ON
  CW2			  : CONSTANT LONG_LONG	  := Y2 * PX - X2 * PY;				--| COMPARE LES PRODUITS VECTORIELS, PUIS LES PRODUITS SCALAIRES
  D2			  : CONSTANT LONG_LONG	  := X2 * PX + Y2 * PY;				--| SUR LA DROITE D'UN RAYON). LE CENTRE N'EN FAIT PAS PARTIE
BEGIN
  RETURN ( CW1 > 0 OR ( CW1 = 0 AND D1 > 0 ) ) AND ( CW2 < 0 OR ( CW2 = 0 AND D2 < 0 ) );
END DANS_SECTEUR;
--|#############################################################################################################################################################
--|  PROCEDURE SECTEUR
PROCEDURE SECTEUR ( CADRE :RECT; DEBUT, ETENDUE :LONG; R :IN OUT RGN_HDL; VMIN, VMAX, HMIN, HMAX :SHORT ) IS
												--| LOT 6D : LES PIXELS DE L'OVALE (LIGNES VMIN .. VMAX - 1,
												--| COLONNES HMIN .. HMAX - 1) DONT LE CENTRE EST DANS LE SECTEUR
												--| [DEBUT, DEBUT + ETENDUE[ (1 <= ETENDUE <= 180). LES ANGLES
												--| SONT RAPPORTES AU RECTANGLE : 45 VA AU COIN HAUT DROIT. LE
												--| SECTEUR EST CONVEXE : UN INTERVALLE PAR LIGNE
  L			  : CONSTANT LONG_LONG	  := LONG_LONG( CADRE.TOP_LEFT.H );
  T			  : CONSTANT LONG_LONG	  := LONG_LONG( CADRE.TOP_LEFT.V );
  RR			  : CONSTANT LONG_LONG	  := LONG_LONG( CADRE.BOT_RIGHT.H );
  B			  : CONSTANT LONG_LONG	  := LONG_LONG( CADRE.BOT_RIGHT.V );
  W			  : CONSTANT LONG_LONG	  := RR - L;
  HT			  : CONSTANT LONG_LONG	  := B - T;
  V1			  : SHORT			  := CADRE.TOP_LEFT.V;
  V2			  : SHORT			  := CADRE.BOT_RIGHT.V;
  X1, Y1, X2, Y2		  : LONG_LONG;
BEGIN
  IF V1 < VMIN THEN V1 := VMIN; END IF;
  IF V2 > VMAX THEN V2 := VMAX; END IF;
  IF EMPTY_RECT( CADRE ) OR V1 >= V2 THEN RECT_RGN( R, ( ( 0, 0 ), ( 0, 0 ) ) ); RETURN; END IF;
  RAYON( DEBUT, X1, Y1 ); RAYON( DEBUT + ETENDUE, X2, Y2 );
  DECLARE
    GA, DA		  : TABLE_RANGEES( V1 .. V2 - 1 );
    G, D, PREM, DERN	  : SHORT;
    TROUVE		  : BOOLEAN;
    PY			  : LONG_LONG;
  BEGIN
    FOR V IN GA'RANGE LOOP										--| LE CENTRE DU PIXEL (H, V), RAPPORTE AU CARRE : X = 2H + 1 -
      LIGNE_OVALE( CADRE, V, G, D );									--| (L + R) FOIS LA HAUTEUR, Y = -(2V + 1 - (T + B)) FOIS LA
      IF G < HMIN THEN G := HMIN; END IF;								--| LARGEUR
      IF D > HMAX THEN D := HMAX; END IF;
      PY := ( ( T + B ) - 1 - 2 * LONG_LONG( V ) ) * W;
      TROUVE := FALSE; PREM := 0; DERN := 0;
      FOR H IN G .. D - 1 LOOP
        IF DANS_SECTEUR( ( 2 * LONG_LONG( H ) + 1 - ( L + RR ) ) * HT, PY, X1, Y1, X2, Y2 ) THEN
          IF NOT TROUVE THEN PREM := H; TROUVE := TRUE; END IF;
          DERN := H;
        END IF;
      END LOOP;
      IF TROUVE THEN GA( V ) := PREM; DA( V ) := DERN + 1; ELSE GA( V ) := 0; DA( V ) := 0; END IF;
    END LOOP;
    REGION_DE_RANGEES( R, GA, DA );
  END;
END SECTEUR;
--|#############################################################################################################################################################
--|  FUNCTION ANGLE_DU_POINT
FUNCTION ANGLE_DU_POINT ( CADRE :RECT; PT :POINT ) RETURN SHORT IS						--| LOT 6D : PT_TO_ANGLE. L'ANGLE A (0 .. 359) DU SECTEUR [A, A + 1[
  L			  : CONSTANT LONG_LONG	  := LONG_LONG( CADRE.TOP_LEFT.H );			--| QUI CONTIENT LE POINT, RAPPORTE AU RECTANGLE (C'EST LA
  T			  : CONSTANT LONG_LONG	  := LONG_LONG( CADRE.TOP_LEFT.V );			--| TRONCATURE) ; 0 AU CENTRE. UNE LARGEUR OU UNE HAUTEUR NULLE
  RR			  : CONSTANT LONG_LONG	  := LONG_LONG( CADRE.BOT_RIGHT.H );			--| OU NEGATIVE COMPTE POUR 1
  B			  : CONSTANT LONG_LONG	  := LONG_LONG( CADRE.BOT_RIGHT.V );
  W			  : LONG_LONG		  := RR - L;
  HT			  : LONG_LONG		  := B - T;
  PX, PY, X1, Y1, X2, Y2	  : LONG_LONG;
BEGIN
  IF W <= 0 THEN W := 1; END IF;
  IF HT <= 0 THEN HT := 1; END IF;
  PX := ( 2 * LONG_LONG( PT.H ) - ( L + RR ) ) * HT;
  PY := ( ( T + B ) - 2 * LONG_LONG( PT.V ) ) * W;
  IF PX = 0 AND PY = 0 THEN RETURN 0; END IF;
  RAYON( 0, X1, Y1 );
  FOR A IN 0 .. 359 LOOP
    RAYON( LONG( A ) + 1, X2, Y2 );
    IF DANS_SECTEUR( PX, PY, X1, Y1, X2, Y2 ) THEN RETURN SHORT( A ); END IF;
    X1 := X2; Y1 := Y2;
  END LOOP;
  RETURN 0;											--| JAMAIS : LES 360 SECTEURS COUVRENT LE PLAN MOINS LE CENTRE
END ANGLE_DU_POINT;
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END DRAW_RGNS;
