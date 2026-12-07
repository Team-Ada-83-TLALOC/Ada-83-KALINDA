--        ESSAI_TEXTE_AUX               ROUTINES DU BANC ESSAI_TEXTE APPELEES PAR TEXT_EDIT (LOT 6G)

          package body	ESSAI_TEXTE_AUX	is

  function  BLANCS_SEULS	  ( TEXTE :TOOL_UTILS.STRING_HDL; POSITION :TEXT_EDIT.INSERT_POS ) return BOOLEAN is
    C			  : constant CHARACTER	  := TEXTE.all.all.T( POSITION + 1 );
  begin
    return C = ' ' or C = ASCII.CR;
  end BLANCS_SEULS;

  function  BOUCLE_DE_CLIC	  return BOOLEAN is
  begin
    TOURS := TOURS + 1;
    return TOURS < ARRET;
  end BOUCLE_DE_CLIC;

end	ESSAI_TEXTE_AUX;
