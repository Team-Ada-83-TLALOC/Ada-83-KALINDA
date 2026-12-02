------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2010 - 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

separate ( KALINDA )

					-------------
	package body			STANDARD_FILE
					-------------
is

  subtype STANDARD_FILE_TOC	is DISPATCH.TOC ( 0 .. 3 );
  use DISPATCH;


--(0)			-----------
	procedure		SF_PUT_FILE	( WHERE	  :POINT;
					  PROMPT	  :STRING;
					  ORIG_NAME : STRING;
					  DLG_HOOK  :ADDRESS;
 					  REPLY	  :out SF_REPLY )
  is			-----------

    procedure JMP_SF_PUT_FILE( WHERE :POINT; PROMPT :STRING; ORIG_NAME :STRING; DLG_HOOK :ADDRESS; REPLY :out SF_REPLY );
    JMP_TBL	: STANDARD_FILE_TOC;	for JMP_TBL'ADDRESS use ADRS_TOC( NUMERO_UNITE_STANDARD_FILE );
    pragma INTERFACE( ADA, JMP_SF_PUT_FILE );	for JMP_SF_PUT_FILE'ADDRESS use JMP_TBL( 0 );

  begin JMP_SF_PUT_FILE( WHERE, PROMPT, ORIG_NAME, DLG_HOOK, REPLY );

  end	SF_PUT_FILE; 			pragma INLINE( SF_PUT_FILE );
	-----------


--(1)			------------
	procedure		SFP_PUT_FILE	( WHERE		:POINT;
					  PROMPT		:STRING;
					  ORIG_NAME	:STRING;
					  DLG_HOOK	:ADDRESS;
 					  REPLY		:out SF_REPLY;
					  DLG_ID		:SHORT;
					  FILTER_PROC	:ADDRESS )
			------------
  is

    procedure JMP_SFP_PUT_FILE ( WHERE :POINT; PROMPT :STRING; ORIG_NAME : STRING; DLG_HOOK :ADDRESS;
 			 REPLY :out SF_REPLY; DLG_ID :SHORT; FILTER_PROC :ADDRESS );
    JMP_TBL	: STANDARD_FILE_TOC;	for JMP_TBL'ADDRESS use ADRS_TOC( NUMERO_UNITE_STANDARD_FILE );
    pragma INTERFACE( ADA, JMP_SFP_PUT_FILE );	for JMP_SFP_PUT_FILE'ADDRESS use JMP_TBL( 1 );

  begin JMP_SFP_PUT_FILE( WHERE, PROMPT, ORIG_NAME, DLG_HOOK, REPLY, DLG_ID, FILTER_PROC );

  end	SFP_PUT_FILE;			pragma INLINE( SFP_PUT_FILE );
	------------


--(2)			-----------
	procedure		SF_GET_FILE	( WHERE		:POINT;
					  PROMPT		:STRING;
					  FILE_FILTER	:ADDRESS;
					  NUM_TYPES	:SHORT;
 					  TYPE_LIST	:SF_TYPE_LIST; DLG_HOOK :ADDRESS;
 					  REPLY		:out SF_REPLY )
			-----------
  is

    procedure JMP_SF_GET_FILE ( WHERE :POINT; PROMPT :STRING; FILE_FILTER :ADDRESS; NUM_TYPES :SHORT;
 			  TYPE_LIST :SF_TYPE_LIST; DLG_HOOK :ADDRESS; REPLY :out SF_REPLY );
    JMP_TBL	: STANDARD_FILE_TOC;	for JMP_TBL'ADDRESS use ADRS_TOC( NUMERO_UNITE_STANDARD_FILE );
    pragma INTERFACE( ADA, JMP_SF_GET_FILE );	for JMP_SF_GET_FILE'ADDRESS use JMP_TBL( 2 );

  begin JMP_SF_GET_FILE( WHERE, PROMPT, FILE_FILTER, NUM_TYPES, TYPE_LIST, DLG_HOOK, REPLY );

  end	SF_GET_FILE;			pragma INLINE( SF_GET_FILE );
	-----------


--(3)			------------
	procedure		SFP_GET_FILE	( WHERE		:POINT;
					  PROMPT		:STRING;
					  FILE_FILTER	:ADDRESS;
					  NUM_TYPES	:SHORT;
 					  TYPE_LIST	:SF_TYPE_LIST;
					  DLG_HOOK	:ADDRESS;
 					  REPLY		:out SF_REPLY;
					  DLG_ID		:SHORT;
					  FILTER_PROC	:ADDRESS )
			-----------
is

    procedure JMP_SFP_GET_FILE ( WHERE :POINT; PROMPT :STRING; FILE_FILTER :ADDRESS; NUM_TYPES :SHORT;
 			  TYPE_LIST :SF_TYPE_LIST; DLG_HOOK :ADDRESS;
 			  REPLY :OUT SF_REPLY; DLG_ID :SHORT; FILTER_PROC :ADDRESS );
    JMP_TBL	: STANDARD_FILE_TOC;		for JMP_TBL'ADDRESS use ADRS_TOC( NUMERO_UNITE_STANDARD_FILE );
    pragma INTERFACE( ADA, JMP_SFP_GET_FILE );		for JMP_SFP_GET_FILE'ADDRESS use JMP_TBL( 3 );

  begin JMP_SFP_GET_FILE( WHERE, PROMPT, FILE_FILTER, NUM_TYPES, TYPE_LIST, DLG_HOOK, REPLY, DLG_ID, FILTER_PROC );

  end	SFP_GET_FILE;				pragma INLINE( SFP_GET_FILE );
	------------



			----
	package		IMPL
is			----

		--    V I D E
end	IMPL;
	----

	package body	IMPL is separate;


end	STANDARD_FILE;
	-------------

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

