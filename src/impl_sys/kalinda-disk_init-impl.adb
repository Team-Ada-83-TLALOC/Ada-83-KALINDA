with SYSTEM, KALINDA, FLOPPY_DRVR;
separate( KALINDA.DISK_INIT )
--======================================================================================================================

		package body			IMPL			is

--======================================================================================================================
  use SYSTEM, TYPES, FLOPPY_DRVR, DEVICES, DRAW, TOOL_UTILS, DIALOGS;

  procedure DI_LOAD;										--| (0)
  procedure DI_UNLOAD;										--| (1)
  procedure DI_BADMOUNT		( WHERE :POINT; P :PERIPHERAL );					--| (2)
  procedure DI_FORMAT		( P :PERIPHERAL );							--| (3)
  procedure DI_VERIFY		( P :PERIPHERAL );							--| (4)
  procedure DI_ZERO			( P :PERIPHERAL; VOL_NAME :STRING  );					--| (5)


  DISK_INIT_TOC		: constant DISPATCH.TOC ( 0..5 ) := (						--| TABLE DE SAUT
			-- 0  A  1
			DI_LOAD'ADDRESS,			DI_UNLOAD'ADDRESS,
			DI_BADMOUNT'ADDRESS,		DI_FORMAT'ADDRESS,
			DI_VERIFY'ADDRESS,			DI_ZERO'ADDRESS
			);

     
--______________________________________________________________________________________________________________________

procedure DI_LOAD is
begin
  COULD_DIALOG( -2 ) ;										--| DIALOGUE STAT OK CANCEL
  COULD_DIALOG( -3 ) ;										--| DIALOGUE STAT EDIT OK

end	DI_LOAD;


--______________________________________________________________________________________________________________________

procedure DI_UNLOAD is
begin
  FREE_DIALOG( -2 ) ;										--| DIALOGUE STAT OK CANCEL
  FREE_DIALOG( -3 ) ;										--| DIALOGUE STAT EDIT OK

end	DI_UNLOAD;


--______________________________________________________________________________________________________________________

		procedure			DI_BADMOUNT			( WHERE :POINT; P :PERIPHERAL ) is

  ILLISIBLE_STR	: constant STRING	:= "Ce disque est illisible :" & ASCII.CR & "voulez-vous l'initialiser ?";	--| MESSAGE (RETOUR A LA LIGNE : LE "?"
												--| SEUL SUR LA SECONDE LIGNE SINON)
  NOMMER_STR	: constant STRING	:= "Veuillez nommer le volume :";					--| MESSAGE
  DLG		: DIALOG;										--| POUR LES DIALOGUES
  ITEM		: ITEM_NUM;
  ICN_DSK		: ICON_HDL		:= GET_ICON ( TOOL_UTILS.DISK_ICON_ID );			--| LA RESSOURCE ICON PARTAGEE : NE PAS LA DETRUIRE (LA DETRUIRE
												--| BROUILLAIT ENSUITE TOUTES LES ICONES DE DISQUE)
begin
  PARAM_TEXT( ILLISIBLE_STR );									--| CHAINE MESSAGE
  DLG := GET_NEW_DIALOG( -2 );									--| DIALOGUE TEXTE EDIT OK
  SET_DIALOG_ICON( DLG, ICN_DSK );									--| LOT 6S : L'ICONE EST CELLE DU DIALOGUE, RETRACEE AVEC LUI
  DRAW_DIALOG( DLG );										--| DESSINER LE DIALOGUE
  ITEM := MODAL_DIALOG( DLG );									--| PISTER LA REPONSE
  DISPOSE_DIALOG      ( DLG );									--| FINI AVEC CE DIALOGUE

  if ITEM /= CANCEL then

    PARAM_TEXT( NOMMER_STR );										--| CHAINE MESSAGE
    DLG := GET_NEW_DIALOG( -3 );									--| DIALOGUE TEXTE EDIT OK
    SET_DIALOG_ICON( DLG, ICN_DSK );									--| LOT 6S : L'ICONE EST CELLE DU DIALOGUE, RETRACEE AVEC LUI
    DRAW_DIALOG( DLG );										--| DESSINER LE DIALOGUE
    ITEM := MODAL_DIALOG( DLG );									--| PISTER LA REPONSE
    declare
      ITEM_TYP		: ITEM_TYPE;
      ENABLED		: BOOLEAN;
      ITEM		: MEMORY.HDL;
      BOX			: RECT;
      TEXT		: STR255;
    begin
      GET_D_ITEM( DLG, 2, ITEM_TYP, ENABLED, ITEM, BOX );
      GET_I_TEXT( ITEM, TEXT );
      DISPOSE_DIALOG( DLG );										--| FINI AVEC CE DIALOGUE
      DI_ZERO( P, TEXT.S( 1 .. NATURAL( TEXT.LEN ) ) );							--| INITIALISER
    end;
  end if;

end	DI_BADMOUNT;


--______________________________________________________________________________________________________________________

		procedure			DI_FORMAT			( P :PERIPHERAL ) is
begin
  DEVICES.CONTROL_DRIVER( P, CMD_FORMAT, NULL_ADDRESS );

end	DI_FORMAT;


--______________________________________________________________________________________________________________________

		procedure			DI_VERIFY			( P :PERIPHERAL ) is
begin
  null;

end	DI_VERIFY;


--______________________________________________________________________________________________________________________

		procedure			DI_ZERO			( P :PERIPHERAL; VOL_NAME :STRING ) is
begin
  FILES.FORMAT( P, VOL_NAME );

end	DI_ZERO;


begin
  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_DISK_INIT ) := DISK_INIT_TOC'ADDRESS;				--| PORTER L'ADRESSE DE TOC DISK_INIT DANS LA TABLE DES TOCS DU SYSTEME 
  end if;
--======================================================================================================================
end	IMPL;
