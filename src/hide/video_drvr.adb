------------------------------------------------------------------------------------------------------------------------
-- SPDX-FileCopyrightText: 2026 VINCENT MORIN, UBO
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with SYSTEM;
--======================================================================================================================

		package body			VIDEO_DRVR		is

--======================================================================================================================

  task SERVICE	is
		entry READ_LINES		( TO :BIT_MAP; SRC, DST :POINT;   NV, NH :POSITIVE_SHORT );		--| LECTURE DE L'ECRAN
		entry WRITE_LINES		( FROM :BIT_MAP; SRC, DST :POINT; NV, NH :POSITIVE_SHORT;		--| ECRITURE A L'ECRAN
	  			 	  MODE :TRANSFER_MODE );
		entry WRITE_MASKED_LINES	( FROM :BIT_MAP; SRC, DST :POINT; NV, NH :POSITIVE_SHORT;		--| ECRITURE A L'ECRAN MASQUEE
	  				  MODE :TRANSFER_MODE; MASK :BIT_MAP );
		entry WRITE_PAT_LINES	( P :PATTERN; DST :POINT; NV, NH :POSITIVE_SHORT;			--| REPORT DE MOTIF
	  				  MODE :TRANSFER_MODE );
		entry WRITE_MASKED_PAT_LINES	( P :PATTERN; DST :POINT; NV, NH :POSITIVE_SHORT;			--| REPORT DE MOTIF MASQUE
					  MODE :TRANSFER_MODE; MASK :BIT_MAP );
		entry TRANSFER_LINES	( SRC_LOC, DST_LOC :POINT; TRSF_HEI, TRSF_WID :POSITIVE_SHORT;
					  MODE :TRANSFER_MODE );
	end SERVICE;



--|---------------------------------------------------------------------------------------------------------------------

	package			FRAME_BUFFER			is

--|---------------------------------------------------------------------------------------------------------------------

    procedure MOVETO		( V, H :NATURAL_SHORT );						--| SE POSITIONNER SUR UN PIXEL
    procedure PIX_NOIR;										--| COLORER LE PIXEL EN NOIR ET PASSAGE AU SUIVANT
    procedure PIX_BLANC;										--| COLORER LE PIXEL EN BLANC ET PASSAGE AU SUIVANT
    procedure INC_X;										--| AVANCER D UN PIXEL SANS ECRIRE
    procedure INC_Y;										--| DESCENDRE A LA LIGNE SUIVANTE PARTANT DU X DE MOVETO PRECEDENT
    function  PIX_PEEK							return BOOLEAN;		--| RETOURNE VRAI SI LE PIXEL EST NOIR (ENCRE) N AVANCE PAS AU SUIVANT
    function  PIX_READ							return BOOLEAN;		--| RETOURNE VRAI SI LE PIXEL EST NOIR (ENCRE) ET AVANCE AU SUIVANT
    procedure OP_OK_REFRESH;										--| PRESENTATION X11 APRES UNE OPERATION


  private
--|---------------------------------------------------------------------------------------------------------------------

    pragma INLINE( MOVETO );										--| CE SONT DE TRES PETITES ROUTINES QUI DOIVENT ALLER VITE
    pragma INLINE( PIX_NOIR );
    pragma INLINE( PIX_BLANC );
    pragma INLINE( INC_X );
    pragma INLINE( INC_Y );
    pragma INLINE( PIX_PEEK );
    pragma INLINE( PIX_READ );

--|---------------------------------------------------------------------------------------------------------------------
  end FRAME_BUFFER;

  package body FRAME_BUFFER is separate;								--| CONTIENT LES INSTRUCTIONS SPECIFIQUES A UNE MACHINE

  use FRAME_BUFFER;


					----------
	procedure				READ_LINES		( TO		:BIT_MAP;
								  SRC, DST 	:POINT;
								  NV, NH		:POSITIVE_SHORT  )
is
begin SERVICE.READ_LINES( TO, SRC, DST, NV, NH );

end	READ_LINES;
	----------


					---------------
	procedure				SERV_READ_LINES		( TO		:BIT_MAP;
								  SRC, DST	:POINT;
								  NV, NH		:POSITIVE_SHORT  )
is

  pragma INLINE( SERV_READ_LINES );									--| UTILISE UNE SEULE FOIS DANS L APPEL DE ACCEPT

  type PLAN		is new BITS_PLANE ( TO.BOUNDS.TOP_LEFT.V .. TO.BOUNDS.BOT_RIGHT.V-1 ,			--| TYPE DU PLAN DESTINATION
         					TO.BOUNDS.TOP_LEFT.H .. TO.BOUNDS.BOT_RIGHT.H-1 );
  PLAN_DST		: PLAN;		for PLAN_DST use at TO.BASE_ADDR;				--| PLAN DESTINATION PLAQUE SUR LE BIT PLANE DU BITMAP DESTINATION
  IL			: SHORT		:= DST.V;							--| ON COMMENCE A LA LIGNE DST.V SUR LA DESTINATION
  L_LIMIT			: SHORT		:= DST.V + NV - 1;						--| DERNIÈRE LIGNE DESTINATION A REMPLIR
begin
  MOVETO( SRC.V , SRC.H );										--| SE PLACER SUR LA SOURCE FRAME BUFFER
  loop
    for IK in DST.H .. (DST.H + NH - 1) loop								--| POUR TOUTE POSITION H
      PLAN_DST( IL , IK ) := PIX_READ;									--| LIRE ET AVANCER SUR LE FRAMEBUFFER
    end loop;
    exit when IL >= L_LIMIT;										--| DERNIERE LIGNE FAITE
    IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION ET LA SOURCE
  end loop;

end	SERV_READ_LINES;
	---------------


					-----------
	procedure				WRITE_LINES		( FROM		:BIT_MAP;
								  SRC, DST	:POINT;
								  NV, NH		:POSITIVE_SHORT;
								  MODE		:TRANSFER_MODE )
is
begin SERVICE.WRITE_LINES( FROM, SRC, DST, NV, NH, MODE );

end	WRITE_LINES;
	-----------


					----------------
	procedure				SERV_WRITE_LINES		( FROM		:BIT_MAP;
								  SRC, DST	:POINT;
								  NV, NH		:POSITIVE_SHORT;
								  MODE		:TRANSFER_MODE )
is

  pragma INLINE( SERV_WRITE_LINES );									--| UTILISE UNE SEULE FOIS DANS L APPEL DE ACCEPT

  type PLAN		is new BITS_PLANE ( FROM.BOUNDS.TOP_LEFT.V .. FROM.BOUNDS.BOT_RIGHT.V-1 ,
      					FROM.BOUNDS.TOP_LEFT.H .. FROM.BOUNDS.BOT_RIGHT.H-1 );
  PLAN_SRC		: PLAN;		for PLAN_SRC use at FROM.BASE_ADDR ;
  IL			: SHORT		:= SRC.V;							--| ON COMMENCE A LA LIGNE SRC.V SUR LA SOURCE
  L_LIMIT			: SHORT		:= SRC.V + NV - 1;						--| DERNIÈRE LIGNE SOURCE
begin
  MOVETO( DST.V , DST.H );										--| DANS TOUS LES CAS SE PLACER SUR LA DESTINATION FRAME BUFFER
  case MODE is

  when SRC_COPY	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_SRC( IL, IK ) then PIX_NOIR; else PIX_BLANC; end if;						--| ETAT ENCRAGE COMME LA SOURCE (VRAI->NOIR ; FAUX->BLANC)
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when SRC_OR	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_SRC( IL, IK ) then PIX_NOIR; else INC_X; end if;						--| ENCRER SI SRC ENCRE SINON LAISSER
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when SRC_XOR	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PIX_PEEK xor PLAN_SRC( IL, IK ) then PIX_NOIR; else PIX_BLANC; end if;				--| ENCRER SI SRC OU EXCLUSIF PIX ENCRE
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when SRC_BIC	=>										--| BIT CLEAR
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_SRC( IL, IK ) then PIX_BLANC; else INC_X; end if;						--| EFFACER SI SRC ENCREE
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_COPY	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if not PLAN_SRC( IL, IK ) then PIX_NOIR; else PIX_BLANC; end if;					--| ETAT ENCRAGE COMME NON SOURCE
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_OR	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if not PLAN_SRC( IL, IK ) then PIX_NOIR; else INC_X; end if;						--| ENCRER SI NON SRC
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_XOR	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PIX_PEEK xor not PLAN_SRC( IL, IK ) then PIX_NOIR; else PIX_BLANC; end if;				--| ENCRER SI NON SRC OU EXCLUSIF PIX ENCRE
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_BIC	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if not PLAN_SRC( IL, IK ) then PIX_BLANC; else INC_X; end if;						--| EFFACER SI NON SRC
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  end case;

end	SERV_WRITE_LINES;
	----------------


				------------------
	procedure			WRITE_MASKED_LINES			( FROM		:BIT_MAP;
								  SRC, DST	:POINT;
								  NV, NH		:POSITIVE_SHORT;
          						  	  MODE		:TRANSFER_MODE;
								  MASK :BIT_MAP )
is
begin SERVICE.WRITE_MASKED_LINES( FROM, SRC, DST, NV, NH, MODE, MASK );

end	WRITE_MASKED_LINES;
	------------------


				-----------------------
	procedure			SERV_WRITE_MASKED_LINES		( FROM		:BIT_MAP;
								  SRC, DST	:POINT;
								  NV, NH		:POSITIVE_SHORT;
          						  	  MODE		:TRANSFER_MODE;
								  MASK		:BIT_MAP )
is

  pragma INLINE( SERV_WRITE_MASKED_LINES );								--| UTILISE UNE SEULE FOIS DANS L APPEL DE ACCEPT

  type PLANBITS_SRC			is new BITS_PLANE ( FROM.BOUNDS.TOP_LEFT.V .. FROM.BOUNDS.BOT_RIGHT.V-1 ,
      						FROM.BOUNDS.TOP_LEFT.H .. FROM.BOUNDS.BOT_RIGHT.H-1 );
  PLAN_SRC			: PLANBITS_SRC;	for PLAN_SRC use at FROM.BASE_ADDR;

  type PLANBITS_MSK			is new BITS_PLANE ( MASK.BOUNDS.TOP_LEFT.V .. MASK.BOUNDS.BOT_RIGHT.V-1 ,
      						MASK.BOUNDS.TOP_LEFT.H .. MASK.BOUNDS.BOT_RIGHT.H-1 );
  PLAN_MSK			: PLANBITS_MSK;	for PLAN_MSK use at MASK.BASE_ADDR;

  IL				: SHORT		:= SRC.V;						--| ON COMMENCE A LA LIGNE SRC.V SUR LA SOURCE
  L_LIMIT				: SHORT		:= SRC.V + NV - 1;					--| DERNIÈRE LIGNE SOURCE
begin
  MOVETO( DST.V , DST.H );										--| DANS TOUS LES CAS SE PLACER SUR LA DESTINATION FRAME BUFFER
  case MODE is

  when SRC_COPY	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if PLAN_SRC( IL, IK ) then PIX_NOIR; else PIX_BLANC; end if;					--| ETAT ENCRAGE COMME LA SOURCE (VRAI->NOIR ; FAUX->BLANC)
        else
	INC_X;											--| NE PAS OUBLIER D AVANCER SI L ON A PAS ECRIT !
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when SRC_OR	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if PLAN_SRC( IL, IK ) then PIX_NOIR; else INC_X; end if;						--| ENCRER SI SRC ENCRE SINON LAISSER (LOT 6E : L'AVANCE MANQUAIT)
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when SRC_XOR	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if PIX_PEEK xor PLAN_SRC( IL, IK ) then PIX_NOIR; else PIX_BLANC; end if;				--| ENCRER SI SRC OU EXCLUSIF PIX ENCRE
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when SRC_BIC	=>										--| BIT CLEAR
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if PLAN_SRC( IL, IK ) then PIX_BLANC; else INC_X; end if;						--| EFFACER SI SRC ENCREE (LOT 6E : L'AVANCE MANQUAIT)
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_COPY	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if not PLAN_SRC( IL, IK ) then PIX_NOIR; else PIX_BLANC; end if;					--| ETAT ENCRAGE COMME NON SOURCE
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_OR	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if not PLAN_SRC( IL, IK ) then PIX_NOIR; else INC_X; end if;					--| ENCRER SI NON SRC (LOT 6E : L'AVANCE MANQUAIT)
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_XOR	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if PIX_PEEK xor not PLAN_SRC( IL, IK ) then PIX_NOIR; else PIX_BLANC; end if;				--| ENCRER SI NON SRC OU EXCLUSIF PIX ENCRE
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_BIC	=>
    loop
      for IK in SRC.H .. (SRC.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if not PLAN_SRC( IL, IK ) then PIX_BLANC; else INC_X; end if;					--| EFFACER SI NON SRC (LOT 6E : L'AVANCE MANQUAIT)
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  end case;

end	SERV_WRITE_MASKED_LINES;
	-----------------------


					---------------
	procedure				WRITE_PAT_LINES			( P	:PATTERN;
									  DST	:POINT;
									  NV, NH	:POSITIVE_SHORT;
									  MODE	:TRANSFER_MODE )
is

begin SERVICE.WRITE_PAT_LINES( P, DST, NV, NH, MODE );

end	WRITE_PAT_LINES;
	---------------


					--------------------
	procedure				SERV_WRITE_PAT_LINES		( P	:PATTERN;
									  DST	:POINT;
									  NV, NH	:POSITIVE_SHORT;
									  MODE	:TRANSFER_MODE )
is

  pragma INLINE( SERV_WRITE_PAT_LINES );								--| UTILISE UNE SEULE FOIS DANS L APPEL DE ACCEPT

  IL		: SHORT		:= DST.V;								--| ON COMMENCE A LA LIGNE DST.V SUR LA DESTINATION
  L_LIMIT		: SHORT		:= DST.V + NV - 1;							--| DERNIÈRE LIGNE A ENCRER
begin
  MOVETO( DST.V , DST.H );										--| DANS TOUS LES CAS SE PLACER SUR LA DESTINATION FRAME BUFFER
  case MODE is

  when SRC_COPY	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if P( IL mod 8, IK mod 8 ) then PIX_NOIR; else PIX_BLANC; end if;					--| ETAT ENCRAGE COMME LE MOTIF
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when SRC_OR	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if P( IL mod 8, IK mod 8 ) then PIX_NOIR; else INC_X; end if;						--| ENCRER SI SRC ENCRE SINON LAISSER
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when SRC_XOR	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PIX_PEEK xor P( IL mod 8, IK mod 8 ) then PIX_NOIR; else PIX_BLANC; end if;				--| ENCRER SI SRC OU EXCLUSIF PIX ENCRE
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when SRC_BIC	=>										--| BIT CLEAR
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if P( IL mod 8, IK mod 8 ) then PIX_BLANC; else INC_X; end if;					--| EFFACER SI SRC ENCREE
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_COPY	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if not P( IL mod 8, IK mod 8 ) then PIX_NOIR; else PIX_BLANC; end if;					--| ETAT ENCRAGE COMME NON SOURCE
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_OR	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if not P( IL mod 8, IK mod 8 ) then PIX_NOIR; else INC_X; end if;					--| ENCRER SI NON SRC
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_XOR	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PIX_PEEK xor not P( IL mod 8, IK mod 8 ) then PIX_NOIR; else PIX_BLANC; end if;			--| ENCRER SI NON SRC OU EXCLUSIF PIX ENCRE
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_BIC	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
          if not P( IL mod 8, IK mod 8 ) then PIX_BLANC; else INC_X; end if;					--| EFFACER SI NON SRC (LOT 6C : LE MODULO 8 MANQUAIT)
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  end case;

end	SERV_WRITE_PAT_LINES;
	--------------------


				----------------------
	procedure			WRITE_MASKED_PAT_LINES			( P	:PATTERN;
									  DST	:POINT;
									  NV, NH	:POSITIVE_SHORT;
									  MODE	:TRANSFER_MODE;
									  MASK	:BIT_MAP )
is

begin SERVICE.WRITE_MASKED_PAT_LINES( P, DST, NV, NH, MODE, MASK );

end	WRITE_MASKED_PAT_LINES;
	----------------------


				---------------------------
	procedure			SERV_WRITE_MASKED_PAT_LINES			( P	:PATTERN;
									  DST	:POINT;
									  NV, NH	:POSITIVE_SHORT;
									  MODE	:TRANSFER_MODE;
									  MASK	:BIT_MAP )
is

  pragma INLINE( SERV_WRITE_MASKED_PAT_LINES );								--| UTILISE UNE SEULE FOIS DANS L APPEL DE ACCEPT

  type PLANBITS_MSK	is new BITS_PLANE ( MASK.BOUNDS.TOP_LEFT.V .. MASK.BOUNDS.BOT_RIGHT.V-1 ,
      				MASK.BOUNDS.TOP_LEFT.H .. MASK.BOUNDS.BOT_RIGHT.H-1 );
  PLAN_MSK		: PLANBITS_MSK;	for PLAN_MSK use at MASK.BASE_ADDR;
  IL			: SHORT		:= DST.V;							--| ON COMMENCE A LA LIGNE DST.V SUR LA DESTINATION
  L_LIMIT			: SHORT		:= DST.V + NV - 1;						--| DERNIÈRE LIGNE A ENCRER
begin
  MOVETO( DST.V , DST.H );										--| DANS TOUS LES CAS SE PLACER SUR LA DESTINATION FRAME BUFFER
  case MODE is

  when SRC_COPY	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if P( IL mod 8, IK mod 8 ) then PIX_NOIR; else PIX_BLANC; end if;					--| ETAT ENCRAGE COMME LE MOTIF
        else
	INC_X;											--| NE PAS OUBLIER D AVANCER SI L ON A PAS ECRIT !
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when SRC_OR	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if P( IL mod 8, IK mod 8 ) then PIX_NOIR; else INC_X; end if;					--| ENCRER SI SRC ENCRE SINON LAISSER (LOT 6E : L'AVANCE MANQUAIT)
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when SRC_XOR	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if PIX_PEEK xor P( IL mod 8, IK mod 8 ) then PIX_NOIR; else PIX_BLANC; end if;				--| ENCRER SI SRC OU EXCLUSIF PIX ENCRE
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when SRC_BIC	=>										--| BIT CLEAR
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if P( IL mod 8, IK mod 8 ) then PIX_BLANC; else INC_X; end if;					--| EFFACER SI SRC ENCREE (LOT 6E : L'AVANCE MANQUAIT)
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_COPY	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if not P( IL mod 8, IK mod 8 ) then PIX_NOIR; else PIX_BLANC; end if;					--| ETAT ENCRAGE COMME NON SOURCE
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_OR	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if not P( IL mod 8, IK mod 8 ) then PIX_NOIR; else INC_X; end if;					--| ENCRER SI NON SRC (LOT 6E : L'AVANCE MANQUAIT)
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_XOR	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if PIX_PEEK xor not P( IL mod 8, IK mod 8 ) then PIX_NOIR; else PIX_BLANC; end if;			--| ENCRER SI NON SRC OU EXCLUSIF PIX ENCRE
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  when NOT_SRC_BIC	=>
    loop
      for IK in DST.H .. (DST.H + NH - 1) loop								--| SUR LES ELEMENTS DE LA LIGNE SOURCE
        if PLAN_MSK( IL, IK ) then									--| SI MSK
          if not P( IL mod 8, IK mod 8 ) then PIX_BLANC; else INC_X; end if;					--| EFFACER SI NON SRC (LOT 6E : L'AVANCE MANQUAIT)
        else
	INC_X;
        end if;
      end loop;
      exit when IL >= L_LIMIT;									--| DERNIERE LIGNE FAITE
      IL := IL + 1; INC_Y;										--| SINON LIGNE SUIVANTE SUR LA DESTINATION
    end loop;

  end case;

end	SERV_WRITE_MASKED_PAT_LINES;
	---------------------------


				--------------
	procedure			TRANSFER_LINES			( SRC_LOC, DST_LOC	 :POINT;
								  TRSF_HEI, TRSF_WID :POSITIVE_SHORT;
								  MODE		 :TRANSFER_MODE )
is

begin SERVICE.TRANSFER_LINES	( SRC_LOC, DST_LOC, TRSF_HEI, TRSF_WID, MODE );

end	TRANSFER_LINES;
	--------------


				-------------------
	procedure			SERV_TRANSFER_LINES			( SRC_LOC, DST_LOC	 :POINT;
								  TRSF_HEI, TRSF_WID :POSITIVE_SHORT;
								  MODE		 :TRANSFER_MODE )
is												--| RECOPIER UN RECTANGLE DE L'ECRAN EN UN AUTRE LIEU DE L'ECRAN
												--| (SCROLL_RECT, COPY_BITS ECRAN VERS ECRAN) ; SEUL SRC_COPY EST
  pragma INLINE( SERV_TRANSFER_LINES );									--| EMPLOYE. C'ETAIT UN BOUCHON : RIEN NE DEFILAIT
  LIGNE			: array ( 1 .. TRSF_WID ) of BOOLEAN;						--| UNE LIGNE SOURCE, LUE EN ENTIER AVANT D'ECRIRE
  PREMIERE		: SHORT		:= 0;							--| (RECOUVREMENT HORIZONTAL)
  PAS			: SHORT		:= 1;
  L			: SHORT;
begin
  if DST_LOC.V > SRC_LOC.V then									--| DESCENTE : LES LIGNES DU BAS D'ABORD, POUR NE PAS
    PREMIERE := TRSF_HEI - 1;										--| LIRE UNE LIGNE DEJA RECOUVERTE (RECOUVREMENT VERTICAL)
    PAS      := -1;
  end if;
  for N in 0 .. TRSF_HEI - 1 loop
    L := PREMIERE + PAS * N;
    MOVETO( SRC_LOC.V + L, SRC_LOC.H );
    for K in LIGNE'RANGE loop
      LIGNE( K ) := PIX_READ;
    end loop;
    MOVETO( DST_LOC.V + L, DST_LOC.H );
    for K in LIGNE'RANGE loop
      if LIGNE( K ) then PIX_NOIR; else PIX_BLANC; end if;
    end loop;
  end loop;

end	SERV_TRANSFER_LINES;
	-------------------


			-------
	task body		SERVICE

is
  begin
    loop
    begin												--| LE SERVEUR SURVIT AUX EXCEPTIONS DE SES CORPS D'ACCEPT
    select
      accept READ_LINES( TO :BIT_MAP; SRC, DST :POINT; NV, NH :POSITIVE_SHORT ) do
        SERV_READ_LINES( TO, SRC, DST, NV, NH );
      end;
    or
      accept WRITE_LINES( FROM :BIT_MAP; SRC, DST :POINT; NV, NH :POSITIVE_SHORT; MODE :TRANSFER_MODE ) do
        SERV_WRITE_LINES( FROM, SRC, DST, NV, NH, MODE );
        FRAME_BUFFER.OP_OK_REFRESH;
      end;
    or
      accept WRITE_MASKED_LINES( FROM :BIT_MAP; SRC, DST :POINT; NV, NH :POSITIVE_SHORT; MODE :TRANSFER_MODE; MASK :BIT_MAP ) do
        SERV_WRITE_MASKED_LINES( FROM, SRC, DST, NV, NH, MODE, MASK );
        FRAME_BUFFER.OP_OK_REFRESH;
      end;
    or
      accept WRITE_PAT_LINES( P :PATTERN; DST :POINT; NV, NH :POSITIVE_SHORT; MODE :TRANSFER_MODE ) do
        SERV_WRITE_PAT_LINES( P, DST, NV, NH, MODE );
        FRAME_BUFFER.OP_OK_REFRESH;
      end;
    or
      accept WRITE_MASKED_PAT_LINES( P :PATTERN; DST :POINT; NV, NH :POSITIVE_SHORT; MODE :TRANSFER_MODE; MASK :BIT_MAP ) do
        SERV_WRITE_MASKED_PAT_LINES( P, DST, NV, NH, MODE, MASK );
        FRAME_BUFFER.OP_OK_REFRESH;
      end;
    or
      accept TRANSFER_LINES( SRC_LOC, DST_LOC :POINT; TRSF_HEI, TRSF_WID :POSITIVE_SHORT; MODE :TRANSFER_MODE ) do
        SERV_TRANSFER_LINES( SRC_LOC, DST_LOC, TRSF_HEI, TRSF_WID, MODE );
        FRAME_BUFFER.OP_OK_REFRESH;
      end;
    or
      terminate;											--| ARRET DU SYSTEME : PLUS AUCUN APPELANT POSSIBLE
    end select;
    exception
      when others => null;										--| L'EXCEPTION A AUSSI ETE TRANSMISE A L'APPELANT ; LE SERVEUR CONTINUE
    end;
    end loop;

  end	SERVICE;

--======================================================================================================================
end	VIDEO_DRVR;

------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2
