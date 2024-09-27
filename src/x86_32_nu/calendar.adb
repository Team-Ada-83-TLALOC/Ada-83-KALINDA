--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
-----------------------------------------------------------------------------------------------------------------------------------------------------------------
WITH MACHINE_CODE; USE MACHINE_CODE;
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--|		CALENDAR
PACKAGE BODY CALENDAR IS
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

  MOMENT_DE_L_ALLUMAGE	: TIME;						--| VARIABLE CONTENANT LE MOMENT DE L'ELABORATION DU MODULE ADA.CALENDAR (SOUS FORME DE DECALAGE DE LA DATE DU JOUR A L'EPOQUE DE REFERENCE)
  ANNEE_REF		: CONSTANT YEAR_NUMBER	:= 1904;				--| ANNEE DE LA DATE DE REFERENCE (1 JAN 1904 0H)

  COMPTEUR_A_L_ALLUMAGE	: LONG_LONG_FLOAT;						--| NOMBRE DE CYCLES AU MOMENT DE L'ELABORATION (POUR CALCULER ENSUITE LES DIFFERENCES A L'APPEL DE CLOCK)
  CYCLES_PAR_MUSECONDE	: LONG_LONG_FLOAT;						--| NOMBRE DE CYCLES PROCESSEUR PAR MICROSECONDE

--|#################################################################################################
--|	FUNCTION "+"
FUNCTION "+" ( LEFT :TIME; RIGHT :DURATION ) RETURN TIME IS
BEGIN
  RETURN TIME( LONG_LONG_FLOAT(LEFT) + LONG_LONG_FLOAT(RIGHT) );					--| LA PASSAGE PAR LES LONG_LONG_FLOAT PERMET DE CONTOURNER LES LIMITATIONS DU NO_RUN_TIME DE GNAT
END;
--|#################################################################################################
--|	FUNCTION "+"
FUNCTION "+" ( LEFT :DURATION; RIGHT :TIME ) RETURN TIME IS
BEGIN
  RETURN TIME( LONG_LONG_FLOAT(LEFT) + LONG_LONG_FLOAT(RIGHT) );
END;
--|#################################################################################################
--|	FUNCTION "-"
FUNCTION "-" ( LEFT :TIME; RIGHT :DURATION )  RETURN TIME IS
BEGIN
  RETURN TIME( LONG_LONG_FLOAT(LEFT) - LONG_LONG_FLOAT(RIGHT) );
END;
--|#################################################################################################
--|	FUNCTION "-"
FUNCTION "-" (LEFT :TIME; RIGHT :TIME ) RETURN DURATION IS
BEGIN
  RETURN DURATION( LONG_LONG_FLOAT(LEFT) - LONG_LONG_FLOAT(RIGHT) );
END;
--|#################################################################################################
--|	FUNCTION "<"
FUNCTION "<" ( LEFT, RIGHT :TIME ) RETURN BOOLEAN IS
BEGIN RETURN DURATION( LEFT ) < DURATION( RIGHT ); END;
--|#################################################################################################
--|	FUNCTION "<="
FUNCTION "<=" ( LEFT, RIGHT :TIME ) RETURN BOOLEAN IS
BEGIN RETURN DURATION( LEFT ) <= DURATION( RIGHT ); END;
--|#################################################################################################
--|	FUNCTION ">"
FUNCTION ">" ( LEFT, RIGHT :TIME ) RETURN BOOLEAN IS
BEGIN RETURN DURATION( LEFT ) > DURATION( RIGHT ); END;
--|#################################################################################################
--|	FUNCTION ">="
FUNCTION ">=" ( LEFT, RIGHT :TIME ) RETURN BOOLEAN IS
BEGIN RETURN DURATION( LEFT ) >= DURATION( RIGHT ); END;
--|#################################################################################################

--|-------------------------------------------------------------------------------------------------
--|	FUNCTION COMPTEUR_PROCESSEUR						--| LECTURE DU COMPTEUR DE CYCLES PAR L'INSTRUCTION RDTSC
FUNCTION COMPTEUR_PROCESSEUR RETURN LONG_LONG_FLOAT IS
  TYPE DEMICOMPTEUR	IS MOD 2**32;							--| TYPE POUR LES DEUX PARTIES (EAX ET EDX) DU COMPTEUR PROCESSEUR
  VALH, VALB	: DEMICOMPTEUR;							--| VARIABLES POUR CES DEUX PARTIES DE COMPTEUR 64 BITS
BEGIN ASM(	"RDTSC"	&ASCII.LF & ASCII.HT&					--| LIRE LE COMPTEUR PROCESSEUR DANS EDX:EAX
	"MOV %%EDX, %0"	&ASCII.LF & ASCII.HT&					--| HAUT DU COMPTEUR DE EDX DANS VALH
	"MOV %%EAX, %1",							--| BAS DU COMPTEUR DE EAX DANS VALB
	(DEMICOMPTEUR'ASM_OUTPUT ("=m", VALH), DEMICOMPTEUR'ASM_OUTPUT ("=m", VALB)),				--| INTERFACAGE DE L'ASSEMBLEUR
	VOLATILE => TRUE
	);
  RETURN LONG_LONG_FLOAT(VALH) * LONG_LONG_FLOAT(2**32) + LONG_LONG_FLOAT(VALB);				--| RETOUR DE LA VALEUR EN LONG_LONG_FLOAT (PLUS GRAND FLOTTANT INTEL 80 BITS MANTISSE 64 BITS)
END;
--|#################################################################################################
--|	FUNCTION CLOCK
FUNCTION CLOCK RETURN TIME IS
  NB_MUSECONDES	: LONG_LONG_FLOAT	:= (COMPTEUR_PROCESSEUR - COMPTEUR_A_L_ALLUMAGE) / CYCLES_PAR_MUSECONDE;
BEGIN RETURN MOMENT_DE_L_ALLUMAGE + DURATION( 1.0E-6 * NB_MUSECONDES); END;					--| RETOURNER LE TEMPS CALCULE EN SECONDES
--|#################################################################################################
--|	FUNCTION DAY
FUNCTION DAY (DATE : TIME) RETURN DAY_NUMBER IS
  DY: YEAR_NUMBER; DM: MONTH_NUMBER; DD: DAY_NUMBER; DS: DAY_DURATION;
BEGIN SPLIT (DATE, DY, DM, DD, DS); RETURN DD; END;
--|#################################################################################################
--|	FUNCTION MONTH
FUNCTION MONTH (DATE : TIME) RETURN MONTH_NUMBER IS
  DY: YEAR_NUMBER; DM: MONTH_NUMBER; DD: DAY_NUMBER; DS: DAY_DURATION;
BEGIN SPLIT (DATE, DY, DM, DD, DS); RETURN DM; END;
--|#################################################################################################
--|	FUNCTION SECONDS
FUNCTION SECONDS (DATE : TIME) RETURN DAY_DURATION IS
  DY: YEAR_NUMBER; DM: MONTH_NUMBER; DD: DAY_NUMBER; DS: DAY_DURATION;
BEGIN SPLIT (DATE, DY, DM, DD, DS); RETURN DS; END;
--|#################################################################################################

--|#################################################################################################
--|
PROCEDURE SPLIT ( DATE :TIME; YEAR :OUT YEAR_NUMBER; MONTH :OUT MONTH_NUMBER; DAY :OUT DAY_NUMBER; SECONDS :OUT DAY_DURATION ) IS
  DUREE_EN_JOURS	: LONG_LONG_FLOAT	:= LONG_LONG_FLOAT(DATE) / 86400.0;					--| CONVERSION DE L'ECART DE  TEMPS (DATE), DE SECONDES EN JOURS 
  NB_JOURS	: INTEGER	:= INTEGER( DUREE_EN_JOURS-0.5 );					--| NOMBRE ENTIER DE JOURS DANS L'ECART DE TEMPS
  NB_ANNEES	: INTEGER	:= INTEGER( (DUREE_EN_JOURS / 365.25) - 0.5 );				--| NOMBRE ENTIER D'ANNEES DANS L'ECART EN JOURS FRACTIONNAIRES
  NB_JOURS_JAN_FEV	: INTEGER	:= 59;						--| NOMBRE DE JOURS EN JAN..FEV (POUR ANNEE NON BISSEXTILE)
BEGIN
  SECONDS := DURATION( LONG_LONG_FLOAT(DATE) - LONG_LONG_FLOAT(NB_JOURS) * 86400.0 );				--| DUREE FRACTIONNAIRE RESTANTE EN SECONDES UNE FOIS LES JOURS ENLEVES DE L'ECART
  DECLARE
    ANNEE	: INTEGER	:= ANNEE_REF + NB_ANNEES;					--| ANNEE CALCULEE EN AJOUTANT LE NB D'ANNEES DANS L'ECART A L'ANNEE DE REFERENCE
  BEGIN
    YEAR := ANNEE;								--| RENDRE L'ANNEE
    IF ANNEE MOD 4 = 0 THEN NB_JOURS_JAN_FEV := NB_JOURS_JAN_FEV + 1; END IF;					--| SI ELLE EST BISSEXTILE AJOUTER UN JOUR EN JAN..FEV
  END;
  DECLARE
    ORIGINE_MOIS	: INTEGER	:= 1;						--| ORIGINE DES MOIS A PRIORI EN JANVIER
  BEGIN
    NB_JOURS := NB_JOURS - INTEGER( (LONG_LONG_FLOAT(NB_ANNEES) * 365.25) - 0.5 );				--| NOMBRE DE JOURS RESTANTS UNE FOIS RETIRES LES JOURS DES ANNEES DANS L'ECART
    IF NB_JOURS > NB_JOURS_JAN_FEV THEN							--| LE JOUR TOMBE APRES FEVRIER
      ORIGINE_MOIS := 3; NB_JOURS := NB_JOURS - NB_JOURS_JAN_FEV;					--| ON PREND UNE ORIGINE AU MOIS DE MARS (MOIS 3) ET ON ENLEVE LES JOURS DE JANVIER ET FEVRIER
    END IF;
    DECLARE
      K	: INTEGER	:= (128 * NB_JOURS + 71);
      M	: INTEGER	:= K / 3917;						--| DECALAGE DU MOIS PAR RAPPORT A L'ORIGINE
    BEGIN MONTH := M + ORIGINE_MOIS; DAY := (K - 3917 * M) / 128 + 1; END;
  END;
END SPLIT;
--|#################################################################################################
--|	FUNCTION TIME_OF
FUNCTION TIME_OF ( YEAR :YEAR_NUMBER; MONTH :MONTH_NUMBER; DAY :DAY_NUMBER; SECONDS :DAY_DURATION := 0.0 ) RETURN TIME IS
  BISSEXTILE	: BOOLEAN	:= (YEAR MOD 4 = 0);					--| L'ANNEE EST BISSEXTILE SI SON MODULO 4 EST NUL
BEGIN
  DECLARE
    JOURSPARMOIS	: CONSTANT ARRAY(MONTH_NUMBER) OF DAY_NUMBER					--| TABLE POUR VERIFIER LA SOUS CONTRAINTE DES JOURS DE MOIS
		:= (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 );				--| NOMBRE DE JOURS DANS CHAQUE MOIS (NON BISSEXTILE)
  BEGIN
     IF DAY > JOURSPARMOIS(MONTH) AND THEN NOT (DAY = 29 AND MONTH = 2 AND BISSEXTILE) THEN				--| VERIFIER LA SOUS CONTRAINTE SUR DAY
     RAISE TIME_ERROR;
     END IF;
  END;
  DECLARE
    NB_JOURS	: INTEGER	:= DAY - 1 + ((YEAR - ANNEE_REF) * 1461) / 4;				--| NOMBRE DE JOURS PRECEDANT CELUI DATE DANS LE MOIS PLUS NB DE JOURS DANS LES ANNEES
    D_MOIS	: INTEGER	:= MONTH - 1;						--| DECALAGE DU MOIS, JAN EST PRIS COMME MOIS 0
  BEGIN
    IF D_MOIS > 1 THEN							--| MOIS DANS MARS..DECEMBRE
      D_MOIS:= D_MOIS - 2;							--| MARS DEVIENT LE MOIS 0
      IF BISSEXTILE THEN NB_JOURS := NB_JOURS + 60; ELSE NB_JOURS := NB_JOURS + 59; END IF;				--| NB DE JOURS EN JAN..FEV SUIVANT ANNEE BISSEXTILE OU NON
    END IF;
    NB_JOURS := NB_JOURS + (D_MOIS * 3917 + 52) / 128;						--| AJOUTER LE NB DE JOURS DANS LES MOIS A PARTIR DU "MOIS 0"
    RETURN TIME( LONG_LONG_FLOAT(NB_JOURS) * 86400.0 ) + SECONDS;
  END;
END TIME_OF;
--|#################################################################################################
--|
FUNCTION YEAR ( DATE :TIME ) RETURN YEAR_NUMBER IS
  DUREE_EN_JOURS	:LONG_LONG_FLOAT	:= LONG_LONG_FLOAT(DATE) / 86400.0;					--| CONVERSION DE L'ECART DE  TEMPS (DATE), DE SECONDES EN JOURS 
  NB_ANNEES	:INTEGER	:= INTEGER( (DUREE_EN_JOURS / 365.25) - 0.5 );				--| NOMBRE ENTIER D'ANNEES DANS L'ECART EN JOURS FRACTIONNAIRES
BEGIN
   RETURN ANNEE_REF + NB_ANNEES;							--| ANNEE CALCULEE EN AJOUTANT LE NB D'ANNEES DANS L'ECART A L'ANNEE DE REFERENCE
END;
--|#################################################################################################

--|-------------------------------------------------------------------------------------------------
--|	INITIALISATION DU MODULE
--|-------------------------------------------------------------------------------------------------


BEGIN
INITIALISE_ADA_CALENDAR:
  DECLARE
    TYPE OCTET		IS MOD 2**8;
    --|---------------------------------------------------------------------------------------------
    --|	FUNCTION CONTENU_DE_CELLULE						--| LECTURE D'UNE CELLULE DU COMPOSANT HORLOGE CMOS D'UN PC
    FUNCTION CONTENU_DE_CELLULE ( NO :OCTET) RETURN OCTET IS
      VALEUR	:OCTET;
    BEGIN	ASM(							--| ASSEMBLEUR GAS
	"MOVB  %1,     %%AL"	&ASCII.LF & ASCII.HT&				--| CHARGER AL AVEC LE NO DE CELLULE
	"MOV   $0X70,  %%DX"	&ASCII.LF & ASCII.HT&				--| PASSER L'ADRESSE DU REGISTRE NO DE CELLULE DU COMPOSANT RTC CMOS
	"OUT   %%AL,   %%DX"	&ASCII.LF & ASCII.HT&				--| ENVOYER CE NO DE CELLULE SUR LE PORT SELECTION DE CELLULE
	"MOV   $0X71,  %%DX"	&ASCII.LF & ASCII.HT&				--| METTRE EN DX L'ADRESSE DU PORT DATA
	"INB   %%DX,   %%AL"	&ASCII.LF & ASCII.HT&				--| LIRE LA VALEUR DE CELLULE
	"MOVB  %%AL,   %0",							--| METTRE DANS VALEUR
	INPUTS =>	OCTET'ASM_INPUT ("m", NO),					--| INTERFACAGE DE L'ASSEMBLEUR
	OUTPUTS =>	OCTET'ASM_OUTPUT ("=m", VALEUR)
	);
      RETURN VALEUR;
    END;
    --|---------------------------------------------------------------------------------------------

  BEGIN
FREQUENCE_PROCESSEUR:
    DECLARE
      C1, C2: LONG_LONG_FLOAT;
    BEGIN
      WHILE (CONTENU_DE_CELLULE( 10 ) AND 16#80#) = 0 LOOP NULL; END LOOP;					--| ATTENDRE UN DEBUT DE MISE A JOUR COMME REPERE DE DEBUT DE SECONDE
      C1 := COMPTEUR_PROCESSEUR;							--| LIRE LE COMPTEUR EN CE DEBUT DE SECONDE
      WHILE (CONTENU_DE_CELLULE( 10 ) AND 16#80#) = 16#80# LOOP NULL; END LOOP;					--| ATTENDRE LA FIN DE MISE A JOUR DE L'HORLOGE
      WHILE (CONTENU_DE_CELLULE( 10 ) AND 16#80#) = 0 LOOP NULL; END LOOP;					--| ATTENDRE LE DEBUT DE MISE A JOUR SUIVANTE COMME REPERE DE FIN DE SECONDE
      C2 := COMPTEUR_PROCESSEUR;							--| LIRE LE COMPTEUR EN FIN DE SECONDE
      CYCLES_PAR_MUSECONDE := (C2 - C1) * 1.0E-6;						--| DETERMINER LE NOMBRE DE CYCLES PROCESSEUR PAR MICROSECONDE (QUI EST LA RESOLUTION DE "DURATION")
   END FREQUENCE_PROCESSEUR;

HEURE_COMPOSANT_HORLOGE:
    BEGIN
      WHILE (CONTENU_DE_CELLULE( 10 ) AND 16#80#) = 16#80# LOOP NULL; END LOOP;					--| ATTENDRE LA FIN DE MISE A JOUR, ON SUPPOSE ETRE JUSTE APRES LA MESURE DE FREQUENCE PROCESSEUR (COMME CA IL RESTE UNE SECONDE POUR FAIRE NOS AFFAIRES ! )
      DECLARE								--| LIRE LE CONTENU DES CELLULES DE LA CMOS HORLOGE
        SEC_BCD	: OCTET	:= CONTENU_DE_CELLULE( 0 );					--| SECONDES DE L'HEURE CODEES EN BCD
        MIN_BCD	: OCTET	:= CONTENU_DE_CELLULE( 2 );					--| MINUTES DE L'HEURE EN BCD
        HEURE_BCD	: OCTET	:= CONTENU_DE_CELLULE( 4 );					--| HEURE, EN BCD
        JOUR_BCD	: OCTET	:= CONTENU_DE_CELLULE( 7 );					--| JOUR PAREIL
        MOIS_BCD	: OCTET	:= CONTENU_DE_CELLULE( 8 );					--| MOIS IDEM
        ANNEE_BCD	: OCTET	:= CONTENU_DE_CELLULE( 9 );					--| ANNEE
        SIECLE_BCD	: OCTET	:= CONTENU_DE_CELLULE( 16#32# );					--| SIECLE

        FUNCTION INT ( BCD :OCTET ) RETURN INTEGER IS						--| FONCTION DE CONVERSION OCTET BCD EN ENTIER
        BEGIN RETURN INTEGER(BCD/16) * 10 + INTEGER(BCD AND 16#0F#); END;					--| DEUX DIGITS DECIMAUX PAR OCTET

        ANNEE	: YEAR_NUMBER	:= INT( SIECLE_BCD ) * 100 + INT( ANNEE_BCD );
        MOIS	: MONTH_NUMBER	:= INT( MOIS_BCD );
        JOUR	: DAY_NUMBER	:= INT( JOUR_BCD );
        
        FUNCTION LLFLOAT ( BCD :OCTET ) RETURN LONG_LONG_FLOAT IS					--| FONCTION DE CONVERSION BCD EN FLOTTANT
        BEGIN RETURN LONG_LONG_FLOAT(BCD/16) * 10.0 + LONG_LONG_FLOAT(BCD AND 16#0F#); END;
       
        SECONDES	: DAY_DURATION	:= DURATION(						--| LES SECONDES DE LA JOURNÉE CALCULEES AVEC :
		  	LLFLOAT( HEURE_BCD ) * 3600.0				--| LES HEURES PAR 3600
			+ LLFLOAT( MIN_BCD ) * 60.0				--| PLUS LES MINUTES PAR 60
			+ LLFLOAT( SEC_BCD )				--| PLUS LES SECONDES DE LA MINUTE
		);
      BEGIN
        COMPTEUR_A_L_ALLUMAGE := COMPTEUR_PROCESSEUR;						--| MEMORISER LE NOMBRE DE CYCLES DU COMPTEUR AU MOMENT DE L'ELABORATION
        MOMENT_DE_L_ALLUMAGE  := TIME_OF ( ANNEE, MOIS, JOUR, SECONDES );					--| CALCULER LE MOMENT DE L'ELABORATION (SERT DE REFERENCE LOCALE POUR LE COMPTEUR PROCESSEUR)
      END;
    END HEURE_COMPOSANT_HORLOGE;

  END INITIALISE_ADA_CALENDAR;
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END CALENDAR;
