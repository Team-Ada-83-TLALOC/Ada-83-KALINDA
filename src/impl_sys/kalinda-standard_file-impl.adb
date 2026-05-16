--	Vincent MORIN		Universite de Bretagne Occidentale		2018-2025	Licence CC BY-SA 4.0
--	1	2	3	4	5	6	7	8	9	10	11	12


separate( KALINDA.STANDARD_FILE )

--======================================================================================================================

		package body			IMPL

--======================================================================================================================
is

  use DRAW, DIALOGS;


	procedure		SF_PUT_FILE	( WHERE		:POINT;
					  PROMPT		:STRING;
					  ORIG_NAME	:STRING;
					  DLG_HOOK	:ADDRESS;
       					  REPLY		:out SF_REPLY
					);
	procedure		SFP_PUT_FILE	( WHERE		:POINT;
					  PROMPT		:STRING;
					  ORIG_NAME	:STRING;
					  DLG_HOOK	:ADDRESS;
          				  REPLY		:out SF_REPLY;
         					  DLG_ID		:SHORT;
					  FILTER_PROC	:ADDRESS
					);
	procedure		SF_GET_FILE	( WHERE		:POINT;
					  PROMPT		:STRING;
					  FILE_FILTER	:ADDRESS;
					  NUM_TYPES	:SHORT;
          				  TYPE_LIST	:SF_TYPE_LIST;
					  DLG_HOOK	:ADDRESS;
          				  REPLY		:out SF_REPLY
					);
	procedure		SFP_GET_FILE	( WHERE		:POINT;
					  PROMPT		:STRING;
					  FILE_FILTER	:ADDRESS;
					  NUM_TYPES	:SHORT;
          				  TYPE_LIST	:SF_TYPE_LIST;
					  DLG_HOOK	:ADDRESS;
          				  REPLY		:out SF_REPLY;
					  DLG_ID		:SHORT;
					  FILTER_PROC	:ADDRESS
					);


  STANDARD_FILE_TOC		:constant DISPATCH.TOC ( 0 .. 3 ) := (						--| TABLE DE SAUT
			--  0  A  3
			SF_PUT_FILE'ADDRESS,		SFP_PUT_FILE'ADDRESS,
			SF_GET_FILE'ADDRESS,		SFP_GET_FILE'ADDRESS
			);


  TEMP		: SF_REPLY := (	GOOD	=> TRUE,
				COPY	=> TRUE,
				F_TYPE	=> ( '!', '!', '!', '!' ),
				V_REF_NUM	=> 0,
				VERSION	=> 0,
				F_NAME	=> (OTHERS => ' ')
			);


			-----------
	procedure		SF_PUT_FILE	( WHERE		:POINT;
					  PROMPT		:STRING;
					  ORIG_NAME	:STRING;
					  DLG_HOOK	:ADDRESS;
       					  REPLY		:out SF_REPLY )
			-----------
is
begin
  REPLY := TEMP;

end	SF_PUT_FILE;
	-----------


			------------
	procedure		SFP_PUT_FILE	( WHERE		:POINT;
					  PROMPT		:STRING;
					  ORIG_NAME	:STRING;
					  DLG_HOOK	:ADDRESS;
          				  REPLY		:out SF_REPLY;
         					  DLG_ID		:SHORT;
					  FILTER_PROC	:ADDRESS )
			------------
is
begin
  REPLY := TEMP;

end	SFP_PUT_FILE;
	------------


			-----------
	procedure		SF_GET_FILE	( WHERE		:POINT;
					  PROMPT		:STRING;
					  FILE_FILTER	:ADDRESS;
					  NUM_TYPES	:SHORT;
          				  TYPE_LIST	:SF_TYPE_LIST;
					  DLG_HOOK	:ADDRESS;
          				  REPLY		:out SF_REPLY )
			-----------
is
begin
  REPLY := TEMP;

end	SF_GET_FILE;
	-----------


			------------
	procedure		SFP_GET_FILE	( WHERE		:POINT;
					  PROMPT		:STRING;
					  FILE_FILTER	:ADDRESS;
					  NUM_TYPES	:SHORT;
          				  TYPE_LIST	:SF_TYPE_LIST;
					  DLG_HOOK	:ADDRESS;
          				  REPLY		:out SF_REPLY;
					  DLG_ID		:SHORT;
					  FILTER_PROC	:ADDRESS )
			------------
is
begin
  REPLY := TEMP;

end	SFP_GET_FILE;
	------------


begin
 if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_STANDARD_FILE ) := STANDARD_FILE_TOC'ADDRESS;
 end if;
--======================================================================================================================
end	IMPL;
	----
