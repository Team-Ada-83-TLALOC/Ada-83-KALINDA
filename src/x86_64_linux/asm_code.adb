
with MACHINE_CODE, UNCHECKED_CONVERSION;
use MACHINE_CODE;
--============================================================================================================
											--| VERSION LINUX x64
	package body		ASM_CODE			is

--============================================================================================================

					--------------
	procedure				INIT_TSK_STATE	( STK_SIZE	:SBYTES;
							  STK_LIMIT, CODE   :ADDRESS;
							  STATE		:in out PROC_STATE )
is
begin
  STATE.RSP := OFFSET_ADDRESS( STK_LIMIT, INT( STK_SIZE ) );					--| METTRE RSP EN ADRESSE HAUTE DE PILE (LIMITE DE PILE EST EN BAS, CROISSANCE DE PILE VERS LE BAS)
  STATE.RIP := CODE;									--| FAIRE POINTER LE COMPTEUR PROGRAMME DE L'ETAT PROCESSEUR EN CAUSE SUR LE CODE
  SEMA( STATE.RFLAGS );									--| PRENDRE L'ETAT MACHINE ACTUEL

end	INIT_TSK_STATE;
	----------------------------------------------------------------------------------------------------


					------
	procedure				SWITCH			( SAVE, STATE : ADDRESS )
is
  pragma ADA_95;										--| NECESSAIRE POUR QUE GNAT PRENNE L ASM CORRECTEMENT

begin
  ASM(		"PUSHF"						& ASCII.LF &		--| GARER L'ETAT D'ENTREE
 	      	"PUSH       %%RDI"					& ASCII.LF &		--| GARER RDI SUR LA PILE
 
 		"MOV         %0,         %%RDI"			& ASCII.LF &		--| RDI = @SAVE (BLOC DE SAUVEGARDE DE L'ETAT PROCESSEUR D'ENTREE)
 		"PUSH       %%RAX"					& ASCII.LF &		--| GARER RAX QUI VA SERVIR POUR LE STOCKAGE DE RIP ET DE RFLAGS
 
--|	SAUVEGARDER L'ETAT ACTUEL DU PROCESSEUR
 		"LEA     16(%%RBP),      %%RAX"			& ASCII.LF &		--| RSP AVANT APPEL DE CETTE ROUTINE (LAISSER LES PARAMÈTRES RETIRES PAR L'APPELANT) 
 		"MOV        %%RAX,     0(%%RDI)"			& ASCII.LF &		--| RSP     STOCKE
 		"MOV      8(%%RBP),      %%RAX"			& ASCII.LF &		--| RAMENER RIP DE RETOUR DE CETTE ROUTINE DANS RAX
 		"MOV        %%RAX,     8(%%RDI)"			& ASCII.LF &		--| RIP     STOCKE
 		"MOV     -8(%%RBP),      %%RAX"			& ASCII.LF &		--| RAMENER RFLAGS DANS RAX
 		"MOV        %%RAX,    16(%%RDI)"			& ASCII.LF &		--| RFLAGS STOCKE
 		"MOV      0(%%RBP),      %%RAX"			& ASCII.LF &		--| REPRENDRE RBP
 		"MOV        %%RAX,    24(%%RDI)"			& ASCII.LF &		--| RBP	 STOCKE
 		"POP        %%RAX"					& ASCII.LF &		--| REPRENDRE RAX EMPILE PLUS HAUT
 		"MOV        %%RAX,    32(%%RDI)"			& ASCII.LF &		--| RAX	 STOCKE
 		"MOV        %%RBX,    40(%%RDI)"			& ASCII.LF &		--| RBX	 STOCKE
 		"MOV        %%RCX,    48(%%RDI)"			& ASCII.LF &		--| RCX	 STOCKE
 		"MOV        %%RDX,    56(%%RDI)"			& ASCII.LF &		--| RDX	 STOCKE
 		"MOV        %%RSI,    64(%%RDI)"			& ASCII.LF &		--| RSI	 STOCKE
 		"MOV    -16(%%RBP),      %%RAX"			& ASCII.LF &		--| RAMENER RDI DANS RAX
 		"MOV        %%RAX,    72(%%RDI)"			& ASCII.LF &		--| RDI	 STOCKE
--|	METTRE LE NOUVEL ETAT DU PROCESSEUR
 		"MOV          %1,        %%RDI"			& ASCII.LF &		--| RDI = @STATE
 		"MOV       (%%RDI),      %%RSP"			& ASCII.LF &		--| RSP	 REPRIS
 		"MOV      8(%%RDI),      %%RAX"			& ASCII.LF &		--| RAMENER RIP DANS RAX
 		"PUSH       %%RAX"					& ASCII.LF &		--| RIP	 EMPILE
 		"MOV     16(%%RDI),      %%RAX"			& ASCII.LF &		--| RAMENER RFLAGS DANS RAX
 		"PUSH       %%RAX"					& ASCII.LF &		--| RFLAGS EMPILE
 		"MOV     24(%%RDI),      %%RBP"			& ASCII.LF &		--| RBP	 REPRIS
 		"MOV     32(%%RDI),      %%RAX"			& ASCII.LF &		--| RAX	 REPRIS
 		"MOV     40(%%RDI),      %%RBX"			& ASCII.LF &		--| RBX	 REPRIS
 		"MOV     48(%%RDI),      %%RCX"			& ASCII.LF &		--| RCX	 REPRIS
 		"MOV     56(%%RDI),      %%RDX"			& ASCII.LF &		--| RDX	 REPRIS
 		"MOV     64(%%RDI),      %%RSI"			& ASCII.LF &		--| RSI	 REPRIS
 		"MOV     72(%%RDI),      %%RDI"			& ASCII.LF &		--| RDI	 REPRIS
 		"POPF"						& ASCII.LF &		--| RFLAGS REPRIS
		"RET",									--| RETOUR SUR LE RIP REPRIS
	INPUTS => (	ADDRESS'ASM_INPUT( "r", SAVE  ),
			ADDRESS'ASM_INPUT( "r", STATE )	),
	VOLATILE => TRUE									--| NO OPTIMISATION
  );

end	SWITCH;
	----------------------------------------------------------------------------------------------------
pragma INLINE( switch );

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