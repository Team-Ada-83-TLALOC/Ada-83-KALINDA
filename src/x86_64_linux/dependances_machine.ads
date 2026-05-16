--234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789|
--        1         2         3         4         5         6         7         8         9         0	|
-- COPYRIGHT 2023	|      VINCENT.MORIN@UNIV-BREST.FR	|      GPL V3  HTTP://WWW.GNU.ORG/LICENCES/	|

with SYSTEM, TYPES;
use  TYPES;
--============================================================================================================
			                  							--| DEPENDANCES_MACHINE (VERSION KALINDA SOUS LINUX)
	package			DEPENDANCES_MACHINE is

--============================================================================================================

  RAM_SIZE		: constant LONG			:= 16 * 1024 * 1024;
  type RAM_BLOCK		is array ( 1..RAM_SIZE ) of UBYTE;
  type ARAM_BLOCK		is access RAM_BLOCK;
  ARAM			: constant ARAM_BLOCK		:= new RAM_BLOCK;			--| ALLOCATION DU BLOC RAM
  RAM_BASE		: constant SYSTEM.ADDRESS		:= ARAM.all'ADDRESS;		--| VARIABLE EXPORTEE POUR MEMORY

--============================================================================================================
end DEPENDANCES_MACHINE;
