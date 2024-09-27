--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
--        1         2         3         4         5         6         7         8         9         0         1         2         3         4         5         6
-- COPYRIGHT 2018		|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3	|     HTTP://WWW.GNU.ORG/LICENCES/	|	|
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--|				CALENDAR
PACKAGE CALENDAR IS
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

  TYPE TIME		IS PRIVATE;

  SUBTYPE YEAR_NUMBER	IS INTEGER RANGE 1901..2099;
  SUBTYPE MONTH_NUMBER	IS INTEGER RANGE 1..12;
  SUBTYPE DAY_NUMBER	IS INTEGER RANGE 1..31;

  SUBTYPE DAY_DURATION	IS DURATION RANGE 0.0 .. 86_400.0;

  FUNCTION  CLOCK					RETURN TIME;

  FUNCTION  YEAR		( DATE :TIME )			RETURN YEAR_NUMBER;
  FUNCTION  MONTH		( DATE :TIME )			RETURN MONTH_NUMBER;
  FUNCTION  DAY		( DATE :TIME )			RETURN DAY_NUMBER;
  FUNCTION  SECONDS		( DATE :TIME )			RETURN DAY_DURATION;

  PROCEDURE SPLIT		( DATE :TIME; YEAR :OUT YEAR_NUMBER; MONTH :OUT MONTH_NUMBER;
		  DAY :OUT DAY_NUMBER; SECONDS :OUT DAY_DURATION );

  FUNCTION  TIME_OF		( YEAR :YEAR_NUMBER; MONTH :MONTH_NUMBER;
		  DAY :DAY_NUMBER;
		  SECONDS: DAY_DURATION:= 0.0 )		RETURN TIME;

  FUNCTION  "+"		( LEFT :TIME; RIGHT :DURATION )		RETURN TIME;
  FUNCTION  "+"		( LEFT :DURATION; RIGHT :TIME )		RETURN TIME;
  FUNCTION  "-"		( LEFT :TIME; RIGHT :DURATION )		RETURN TIME;
  FUNCTION  "-"		( LEFT :TIME; RIGHT :TIME )		RETURN DURATION;

  FUNCTION  "<" 		( LEFT, RIGHT :TIME )		RETURN BOOLEAN;
  FUNCTION  "<="		( LEFT, RIGHT :TIME )		RETURN BOOLEAN;
  FUNCTION  ">" 		( LEFT, RIGHT :TIME )		RETURN BOOLEAN;
  FUNCTION  ">="		( LEFT, RIGHT :TIME )		RETURN BOOLEAN;

  TIME_ERROR		:EXCEPTION;

--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
PRIVATE						PRAGMA PAGE;

--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--|	CALENDAR.ADS	PRIVATE
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

  TYPE TIME		IS NEW DURATION;

  PRAGMA INLINE (CLOCK);

  PRAGMA INLINE (YEAR);
  PRAGMA INLINE (MONTH);
  PRAGMA INLINE (DAY);

--  PRAGMA INLINE ("+");
  PRAGMA INLINE ("-");

  PRAGMA INLINE ("<");
  PRAGMA INLINE ("<=");
  PRAGMA INLINE (">");
  PRAGMA INLINE (">=");


--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END CALENDAR;
