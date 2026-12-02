-- SPDX-License-Identifier: GPL-3.0-or-later
-- FRAME_BUFFER : version X11, plan logique noir et blanc en RAM.
with SYSTEM, TYPES;
separate (VIDEO_DRVR)
package body FRAME_BUFFER is

  W : constant INTEGER := 1024;
  H : constant INTEGER := 768;
  type PIXELS is array (0 .. H*W-1) of UBYTE;
  pragma PACK(PIXELS);
  for PIXELS'SIZE use H*W*8;
  BUFFER : PIXELS := (others => 0);

  X, Y, X_START : INTEGER := 0;
  X_MIN : INTEGER := W;
  Y_MIN : INTEGER := H;
  X_MAX, Y_MAX : INTEGER := -1;

  -- Ada 83 : pragma INTERFACE ; GNAT donne au sous-programme le nom externe
  -- de son nom Ada en minuscules, ici kx11_open et kx11_present (kalinda_x11.c).
  function KX11_OPEN (WIDTH, HEIGHT : LONG) return LONG;
  pragma INTERFACE(C, KX11_OPEN);
  procedure KX11_PRESENT (A : SYSTEM.ADDRESS; X0, Y0, X1, Y1 : LONG);
  pragma INTERFACE(C, KX11_PRESENT);

  procedure MOVETO (V, H : NATURAL_SHORT) is
  begin
    X := INTEGER(H); Y := INTEGER(V); X_START := X;
  end MOVETO;

  procedure PUT_PIXEL (P : UBYTE) is
    I : INTEGER;
  begin
    if X >= 0 and X < W and Y >= 0 and Y < H then
      I := Y*W+X;
      if BUFFER(I) /= P then
        BUFFER(I) := P;
        if X < X_MIN then X_MIN := X; end if;
        if X > X_MAX then X_MAX := X; end if;
        if Y < Y_MIN then Y_MIN := Y; end if;
        if Y > Y_MAX then Y_MAX := Y; end if;
      end if;
    end if;
    X := X+1;
  end PUT_PIXEL;

  procedure PIX_NOIR is
  begin PUT_PIXEL(1); end PIX_NOIR;

  procedure PIX_BLANC is
  begin PUT_PIXEL(0); end PIX_BLANC;

  procedure INC_X is
  begin X := X+1; end INC_X;

  procedure INC_Y is
  begin Y := Y+1; X := X_START; end INC_Y;

  function PIX_PEEK return BOOLEAN is
  begin
    if X >= 0 and X < W and Y >= 0 and Y < H then
      return BUFFER(Y*W+X) /= 0;
    end if;
    return FALSE;
  end PIX_PEEK;

  function PIX_READ return BOOLEAN is
    P : BOOLEAN := PIX_PEEK;
  begin X := X+1; return P; end PIX_READ;

  procedure OP_OK_REFRESH is
  begin
    if X_MAX >= X_MIN and Y_MAX >= Y_MIN then
      KX11_PRESENT(BUFFER'ADDRESS, LONG(X_MIN), LONG(Y_MIN),
                LONG(X_MAX), LONG(Y_MAX));
      X_MIN := W; Y_MIN := H; X_MAX := -1; Y_MAX := -1;
    end if;
  end OP_OK_REFRESH;

begin
  if INTEGER(SCREEN_WIDTH) /= W or INTEGER(SCREEN_HEIGHT) /= H then
    raise PROGRAM_ERROR;
  end if;
  if KX11_OPEN(LONG(W), LONG(H)) /= 0 then
    raise PROGRAM_ERROR;
  end if;
end FRAME_BUFFER;
