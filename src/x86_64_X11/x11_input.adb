-- SPDX-License-Identifier: GPL-3.0-or-later
with SYSTEM, TYPES, KALINDA, ASM_CODE;
package body X11_INPUT is
  use TYPES, KALINDA, KALINDA.DRAW, KALINDA.EVENTS;

  -- Ada 83 : pragma INTERFACE, nom externe kx11_next (kalinda_x11.c).
  function KX11_NEXT (X, Y, KEY, CH, MODS : SYSTEM.ADDRESS) return LONG;
  pragma INTERFACE(C, KX11_NEXT);

  -- Les lecteurs peuvent etre appeles par POST_EVENT lui-meme :
  -- pas de rendez-vous avec la tache LISTEN dans ces accesseurs.
  MOUSE_ACTIVE, KEYBOARD_ACTIVE : BOOLEAN := FALSE;
  pragma SHARED(MOUSE_ACTIVE);
  pragma SHARED(KEYBOARD_ACTIVE);
  POS : LONG := 50*1024+50;
  pragma SHARED(POS);
  DOWN : BOOLEAN := FALSE;
  pragma SHARED(DOWN);
  MOD_STATE : LONG := 0;
  pragma SHARED(MOD_STATE);
  WANT_CLOSE : BOOLEAN := FALSE;
  pragma SHARED(WANT_CLOSE);
  -- Quatre scalaires partages (Ada 83), au lieu d'ATOMIC_COMPONENTS.
  -- LISTEN est le seul redacteur ; chaque mot est lu atomiquement.
  K0, K1, K2, K3 : ULONG := 0;
  pragma SHARED(K0);
  pragma SHARED(K1);
  pragma SHARED(K2);
  pragma SHARED(K3);

  function KEY_WORD (N : INTEGER) return ULONG is
  begin
    case N is
      when 0 => return K0;
      when 1 => return K1;
      when 2 => return K2;
      when others => return K3;
    end case;
  end KEY_WORD;

  procedure SET_KEY_WORD (N : INTEGER; V : ULONG) is
  begin
    case N is
      when 0 => K0 := V;
      when 1 => K1 := V;
      when 2 => K2 := V;
      when others => K3 := V;
    end case;
  end SET_KEY_WORD;

  procedure ENABLE_MOUSE (ACTIVE : BOOLEAN) is
  begin MOUSE_ACTIVE := ACTIVE; end ENABLE_MOUSE;

  procedure ENABLE_KEYBOARD (ACTIVE : BOOLEAN) is
  begin KEYBOARD_ACTIVE := ACTIVE; end ENABLE_KEYBOARD;

  function MOUSE_POSITION return POINT is
    P : constant LONG := POS;
  begin
    return (SHORT(P mod 1024), SHORT(P / 1024));
  end MOUSE_POSITION;

  function BUTTON_DOWN return BOOLEAN is
  begin return MOUSE_ACTIVE and DOWN; end BUTTON_DOWN;

  procedure GET_KEYS (KEYS : out KEY_MAP) is
    W : ULONG;
  begin
    if KEYBOARD_ACTIVE then
      for G in 0..3 loop
        W := KEY_WORD(G);
        for K in 0..31 loop
          KEYS(G*32+K) := (W mod 2) /= 0;
          W := W / 2;
        end loop;
      end loop;
    else
      KEYS := (others => FALSE);
    end if;
  end GET_KEYS;

  function CURRENT_MODIFIERS return MODIFIERS is
    M : LONG := MOD_STATE;
    R : MODIFIERS := (others => FALSE);
  begin
    if KEYBOARD_ACTIVE then
      for I in CTRL..ALT_GR loop
        R(I) := (M mod 2) /= 0;
        M := M / 2;
      end loop;
    end if;
    return R;
  end CURRENT_MODIFIERS;

  function CLOSE_REQUESTED return BOOLEAN is
  begin return WANT_CLOSE; end CLOSE_REQUESTED;

  task LISTEN;
  task body LISTEN is
    KIND, X, Y, KEY, CH, MODS : LONG;
    type BUTTON_FLAGS is array (1..3) of BOOLEAN;
    BUTTONS : BUTTON_FLAGS := (others => FALSE);
    type KEY_FLAGS is array (0..255) of BOOLEAN;
    PRESSED : KEY_FLAGS := (others => FALSE);
    type KEY_VALUES is array (0..255) of LONG;
    VALUES : KEY_VALUES := (others => 0);
    STARTED : BOOLEAN := FALSE;

    procedure MOVE_MOUSE (H, V : LONG) is
      P : LONG := V*1024+H;
    begin
      if P /= POS then
        HIDE_CURSOR;
        POS := P;
        SHOW_CURSOR;
        POST_EVENT(MOUSE_MOVE, 0, null);
      end if;
    end MOVE_MOUSE;

    procedure UPDATE_BUTTON is
      B : BOOLEAN := BUTTONS(1) or BUTTONS(2) or BUTTONS(3);
    begin
      if B /= DOWN then
        DOWN := B;
        if B then POST_EVENT(MOUSE_DOWN, 0, null);
        else POST_EVENT(MOUSE_UP, 0, null); end if;
      end if;
    end UPDATE_BUTTON;

    procedure SET_KEY (K : INTEGER; B : BOOLEAN) is
      W, BIT : ULONG;
    begin
      if PRESSED(K) /= B then
        PRESSED(K) := B;
        if K < 128 then
          W := KEY_WORD(K / 32);
          BIT := 2**(K mod 32);
          if B then W := W + BIT; else W := W - BIT; end if;
          SET_KEY_WORD(K / 32, W);
        end if;
      end if;
    end SET_KEY;

    procedure RELEASE_KEYS (NOTIFY : BOOLEAN) is
    begin
      MOD_STATE := 0;
      for K in 0..255 loop
        if PRESSED(K) then
          SET_KEY(K, FALSE);
          if NOTIFY then POST_EVENT(KEY_UP, VALUES(K), null); end if;
        end if;
      end loop;
    end RELEASE_KEYS;

  begin
    loop
      if MOUSE_ACTIVE or KEYBOARD_ACTIVE then STARTED := TRUE; end if;
      exit when STARTED and not ASM_CODE.INTERRUPTIONS_ON and ASM_CODE.HALTED;
      if not MOUSE_ACTIVE then BUTTONS := (others => FALSE); DOWN := FALSE; end if;
      if not KEYBOARD_ACTIVE then RELEASE_KEYS(FALSE); end if;

      -- Une seule tache consomme les evenements, dans l'ordre X11.
      -- Pas d'appel KALINDA tant que le verrou Xlib est detenu.
      for N in 1..64 loop
        KIND := KX11_NEXT(X'ADDRESS, Y'ADDRESS, KEY'ADDRESS, CH'ADDRESS, MODS'ADDRESS);
        exit when KIND = 0;
        if KIND >= 1 and KIND <= 5 then MOD_STATE := MODS; end if;
        case KIND is
          when 1..3 =>
            if MOUSE_ACTIVE then
              MOVE_MOUSE(X,Y);
              if KIND = 2 or KIND = 3 then
                BUTTONS(INTEGER(KEY)) := KIND = 2;
                UPDATE_BUTTON;
              end if;
            end if;
          when 4 =>
            if KEYBOARD_ACTIVE and KEY >= 0 and KEY <= 255 and CH /= 0 then	-- LOT 5E : PAS D'EVENEMENT POUR UNE TOUCHE SANS CARACTERE
                                                                -- (MAJUSCULE, CONTROLE, OPTION... : COMME SUR LE MACINTOSH ; UN NUL S'INSERAIT DANS LES NOMS)
              if PRESSED(INTEGER(KEY)) then
                POST_EVENT(AUTO_KEY, KEY*256+CH, null);
              else
                VALUES(INTEGER(KEY)) := KEY*256+CH;
                SET_KEY(INTEGER(KEY), TRUE);
                POST_EVENT(KEY_DOWN, VALUES(INTEGER(KEY)), null);
              end if;
            end if;
          when 5 =>
            if KEYBOARD_ACTIVE and KEY >= 0 and KEY <= 255 then
              if PRESSED(INTEGER(KEY)) then
                SET_KEY(INTEGER(KEY), FALSE);
                POST_EVENT(KEY_UP, VALUES(INTEGER(KEY)), null);
              end if;
            end if;
          when 6 =>
            RELEASE_KEYS(KEYBOARD_ACTIVE);
            BUTTONS := (others => FALSE);
            if MOUSE_ACTIVE then UPDATE_BUTTON; else DOWN := FALSE; end if;
          when 7 =>
            WANT_CLOSE := TRUE;
          when others => null;
        end case;
      end loop;
      delay 0.01;
    end loop;
  end LISTEN;
end X11_INPUT;
