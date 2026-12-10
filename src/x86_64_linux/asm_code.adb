
with MACHINE_CODE, UNCHECKED_CONVERSION;
use MACHINE_CODE;
--============================================================================================================
											--| VERSION LINUX x64
	package body		ASM_CODE			is

--============================================================================================================

--|###########################################################################################################
--|	FUNCTION PROC_WAIT;			
procedure PROC_WAIT is
--____________________________________________________________________________________________________________
begin
  -- HALT REVEIL SUR IT
  null;
end PROC_WAIT;
pragma INLINE ( PROC_WAIT );							--| POUR DEUX INSTRUCTIONS ASM !
--____________________________________________________________________________________________________________



					----
	procedure				SEMA			( STATE :out PROCESSOR_STATE )
is
  pragma ADA_95;										--| NECESSAIRE POUR QUE GNAT PRENNE L ASM CORRECTEMENT (LOT 6T : ETAIT DANS SWITCH,
											--| RETIREE ; IL VAUT POUR LA SUITE DU FICHIER)

begin
  ASM(		"PUSHF"						& ASCII.LF &		--| EMPILER RFLAGS
		"POP     %0",								--| DEPILER RFLAGS DANS STATE
	OUTPUTS  => PROCESSOR_STATE'ASM_OUTPUT( "=A", STATE ),					--| INTERFACAGE DE L'ASM : VERS LA VARIABLE DE SORTIE STATE
	VOLATILE => TRUE									--| NO OPTIMISATION
  );

end	SEMA;
	----------------------------------------------------------------------------------------------------
pragma INLINE( SEMA );									--| POUR DEUX INSTRUCTIONS ASM


					----
	procedure				REMA			( STATE :PROCESSOR_STATE )
is
begin
  ASM(		"PUSH   %0"					& ASCII.LF &		--| EMPILER
		"POPF"		,							--| RESTAURER L'ETAT MACHINE
	INPUTS   => PROCESSOR_STATE'ASM_INPUT( "A", STATE ),					--| INTERFACAGE DE L'ASM : LA VARIABLE STATE
	VOLATILE => TRUE									--| NO OPTIMISATION
  );

end	REMA;
	----------------------------------------------------------------------------------------------------
pragma INLINE( REMA );									--| POUR DEUX INSTRUCTIONS ASM


					----
	procedure				ALIT				is		--| AUTORISE LES INTERRUPTIONS

begin
  INTERRUPTIONS_ON := TRUE;
--  ASM(		"STI"	,								--| AUTORISE LES INTERRUPTIONS
--	VOLATILE => TRUE									--| NO OPTIMISATION
--  );
end	ALIT;
	----------------------------------------------------------------------------------------------------
pragma INLINE ( ALIT );


					----
	procedure				SLIT				is		--| STOPPE LES INTERRUPTIONS

begin
  INTERRUPTIONS_ON := FALSE;
--  ASM(		"CLI"	,								--| COUPER LES INTERRUPTIONS
--	VOLATILE => TRUE									--| NO OPTIMISATION
--  );
end	SLIT;
	----------------------------------------------------------------------------------------------------
pragma INLINE ( SLIT );


--|###########################################################################################################
--|	PROCEDURE INB
procedure INB ( PORT :SHORT; B :out BYTE ) is						--| ECRITURE D'UN OCTET AU PORT

--____________________________________________________________________________________________________________
begin
  null;
end;
pragma INLINE ( INB );
--____________________________________________________________________________________________________________


--|###########################################################################################################
--|	PROCEDURE INB
procedure INB ( PORT :SHORT; B :out UBYTE ) is						--| ECRITURE D'UN OCTET AU PORT
begin
  null;
end;
pragma INLINE ( INB );
--____________________________________________________________________________________________________________


--|###########################################################################################################
--|	PROCEDURE OUTB
procedure OUTB ( PORT :SHORT; B :BYTE ) is						--| LECTURE D'UN OCTET SUR LE PORT

--____________________________________________________________________________________________________________
begin
  null;
end;
pragma INLINE ( OUTB );
--____________________________________________________________________________________________________________


--|###########################################################################################################
--|	PROCEDURE OUTB
procedure OUTB ( PORT :SHORT; B :UBYTE ) is						--| LECTURE D'UN OCTET SUR LE PORT
begin
  null;
end;
pragma INLINE ( OUTB );



--|###########################################################################################################
--|	PROCEDURE BIP
procedure BIP ( FREQ, MSEC :NATURAL ) is						--| EMISSION D UN BIP

--____________________________________________________________________________________________________________
begin
  null;
end BIP;
--____________________________________________________________________________________________________________


--|###########################################################################################################
--|	PROCEDURE SET_IT
procedure SET_IT ( IT_NUMBER :UBYTE; IT_VECTOR :SYSTEM.ADDRESS ) is					--| INSTALLE UNE ROUTINE DE POINT D'ENTREE IT_VECTOR POUR L'INTERRUPTION NUMERO IT_NUMBER

--____________________________________________________________________________________________________________
begin
  null;
end SET_IT;
--____________________________________________________________________________________________________________


--|###########################################################################################################

	procedure		NULL_IT		is						--| ROUTINE VIDE POUR INTERRUPTION

--____________________________________________________________________________________________________________
begin
  null;
end NULL_IT;
--____________________________________________________________________________________________________________


--|###########################################################################################################

	procedure		WAIT		( MILLISECONDES :NATURAL ) is				--| ATTENTE ACTIVE

--____________________________________________________________________________________________________________
begin
  null;
end WAIT;
--____________________________________________________________________________________________________________

--============================================================================================================
end ASM_CODE;