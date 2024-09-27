
with SYSTEM, TYPES, MEMORY;
use  SYSTEM, TYPES, MEMORY;
--============================================================================================================
											--| VERSION LINUX x64
	package			ASM_CODE			is

--============================================================================================================

--	POUR LE NOYAU
  type PROC_STATE			is private;						--| ETAT DU PROCESSEUR, SPECIFIQUE DE LA MACHINE (REGISTRES)
  NO_PROC_STATE			: constant PROC_STATE;

  subtype PROCESSOR_STATE		is LONG_LONG;						--| TYPE DU RFLAGS RENOMME POUR EVITER DES CHANGEMENTS SUIVANT PROCESSEUR

  INTERRUPTIONS_ON			: BOOLEAN		:= FALSE;					--| INDICATEUR
  HALTED				: BOOLEAN		:= FALSE;					--| INDICATEUR

  procedure INIT_TSK_STATE		( STK_SIZE :SBYTES; STK_LIMIT, CODE :ADDRESS;			--| ETAT PROCESSEUR INITIAL D'UNE NOUVELLE TÂCHE
				  STATE :in out PROC_STATE );	
  procedure SWITCH			( SAVE, STATE :ADDRESS );					--| COMMUTATION D'ETAT PROCESSEUR (POUR COMMUTATION DE TÂCHE)
  procedure PROC_WAIT;
--  PROCEDURE SET_TRAP		( DISPATCH :ADDRESS );					--| POSITIONNE L'ADRESSE DE LA TABLE DES APPELS SYSTEME

  procedure SEMA			( STATE :out PROCESSOR_STATE );				--| SAUVE L'ETAT MACHINE SUR LA PILE
  procedure REMA			( STATE :PROCESSOR_STATE );					--| RESTAURE L'ETAT MACHINE DE LA PILE
  procedure ALIT;										--| STOPPE LES INTERRUPTIONS
  procedure SLIT;										--| STOPPE LES INTERRUPTIONS

--	POUR LES PILOTES
  procedure INB			( PORT :SHORT; B :out BYTE );					--| LECTURE D'UN OCTET AU PORT
  procedure INB			( PORT :SHORT; B :out UBYTE );				--| LECTURE D'UN CODE OCTET AU PORT
  procedure OUTB			( PORT :SHORT; B :BYTE );					--| ECRITURE D'UN OCTET SUR LE PORT
  procedure OUTB			( PORT :SHORT; B :UBYTE );					--| ECRITURE D'UN CODE OCTET SUR LE PORT
  procedure BIP			( FREQ, MSEC :NATURAL );					--| EMISSION D UN BIP DE FREQUENCE (HZ) PENDANT MILLI SEC
  procedure SET_IT			( IT_NUMBER :UBYTE; IT_VECTOR :SYSTEM.ADDRESS );			--| INSTALLE UNE ROUTINE DE POINT D'ENTREE IT_VECTOR POUR L'INTERRUPTION NUMERO IT_NUMBER
  procedure WAIT			( MILLISECONDES :NATURAL );					--| ATTENTE ACTIVE
  procedure NULL_IT;									--| ROUTINE INTERRUPTION VIDE POUR INITIALISATIONS

--|-----------------------------------------------------------------------------------------------------------
private						pragma PAGE;

   
--|-----------------------------------------------------------------------------------------------------------
--|	ASM_CODE.ADS	PRIVATE
--|-----------------------------------------------------------------------------------------------------------

  type PROC_STATE		is record								--| ETAT PROCESSEUR, ICI POUR LINUX
			  RSP	: ADDRESS;
			  RIP	: ADDRESS;
			  RFLAGS	: PROCESSOR_STATE;
			  RBP	: ADDRESS;
			  RAX	: ADDRESS;
			  RBX	: ADDRESS;
			  RCX	: ADDRESS;
			  RDX	: ADDRESS;
			  RSI	: ADDRESS;
			  RDI	: ADDRESS;
			end record;

  INUTILE		: PROCESSOR_STATE;
  NO_PROC_STATE	: constant PROC_STATE	:= (INUTILE'ADDRESS, INUTILE'ADDRESS,
					    INUTILE	, INUTILE'ADDRESS,
					    INUTILE'ADDRESS, INUTILE'ADDRESS,
					    INUTILE'ADDRESS, INUTILE'ADDRESS,
					    INUTILE'ADDRESS, INUTILE'ADDRESS
					   );
   
--============================================================================================================
end	ASM_CODE;
