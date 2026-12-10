
with SYSTEM, TYPES, MEMORY;
use  SYSTEM, TYPES, MEMORY;
--============================================================================================================
											--| VERSION LINUX x64
	package			ASM_CODE			is

--============================================================================================================

--	POUR LE SYSTEME (LOT 6T : LA COMMUTATION DE TACHES, INIT_TSK_STATE, SWITCH ET PROC_STATE, EST RETIREE AVEC LE MICRO-NOYAU)
  subtype PROCESSOR_STATE		is LONG_LONG;						--| TYPE DU RFLAGS RENOMME POUR EVITER DES CHANGEMENTS SUIVANT PROCESSEUR
  INTERRUPTIONS_ON			: BOOLEAN		:= FALSE;					--| INDICATEUR
  HALTED				: BOOLEAN		:= FALSE;					--| INDICATEUR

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

--============================================================================================================
end	ASM_CODE;
