--2345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789|
--        1         2         3         4         5         6         7         8         9         0	1	|
-- COPYRIGHT 2023	|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3  HTTP://WWW.GNU.ORG/LICENCES/		|

with TYPES, KALINDA;
--======================================================================================================================

		package			VIDEO_DRVR			is

--======================================================================================================================
use  TYPES, KALINDA.DRAW;

  SCREEN_HEIGHT			: SHORT := 480;
  SCREEN_WIDTH			: SHORT := 640;

  procedure READ_LINES		( TO :BIT_MAP; SRC, DST :POINT; NV, NH :POSITIVE_SHORT );			--| LECTURE DE L'ECRAN
  procedure WRITE_LINES		( FROM :BIT_MAP; SRC, DST :POINT; NV, NH :POSITIVE_SHORT;			--| ECRITURE A L'ECRAN
	  			  MODE :TRANSFER_MODE );
  procedure WRITE_MASKED_LINES	( FROM :BIT_MAP; SRC, DST :POINT; NV, NH :POSITIVE_SHORT;			--| ECRITURE A L'ECRAN MASQUEE
	  			  MODE :TRANSFER_MODE; MASK :BIT_MAP );
  procedure WRITE_PAT_LINES		( P :PATTERN; DST :POINT; NV, NH :POSITIVE_SHORT;				--| REPORT DE MOTIF
	  			  MODE :TRANSFER_MODE );
  procedure WRITE_MASKED_PAT_LINES	( P :PATTERN; DST :POINT; NV, NH :POSITIVE_SHORT;				--| REPORT DE MOTIF MASQUE
				  MODE :TRANSFER_MODE; MASK :BIT_MAP );
  procedure TRANSFER_LINES		( SRC_LOC, DST_LOC :POINT; TRSF_HEI, TRSF_WID :POSITIVE_SHORT;
				  MODE :TRANSFER_MODE );

private

    pragma INLINE( READ_LINES );
    pragma INLINE( WRITE_LINES );
    pragma INLINE( WRITE_MASKED_LINES );
    pragma INLINE( WRITE_PAT_LINES );
    pragma INLINE( WRITE_MASKED_PAT_LINES );
    pragma INLINE( TRANSFER_LINES );
 	  
--======================================================================================================================
end VIDEO_DRVR;
