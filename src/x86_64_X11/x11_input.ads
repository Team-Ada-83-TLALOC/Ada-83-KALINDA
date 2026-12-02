-- SPDX-License-Identifier: GPL-3.0-or-later
-- Interface interne commune aux deux pilotes X11.
with KALINDA;
package X11_INPUT is
  procedure ENABLE_MOUSE (ACTIVE : BOOLEAN);
  procedure ENABLE_KEYBOARD (ACTIVE : BOOLEAN);
  function MOUSE_POSITION return KALINDA.DRAW.POINT;
  function BUTTON_DOWN return BOOLEAN;
  procedure GET_KEYS (KEYS : out KALINDA.EVENTS.KEY_MAP);
  function CURRENT_MODIFIERS return KALINDA.EVENTS.MODIFIERS;
  function CLOSE_REQUESTED return BOOLEAN;
end X11_INPUT;
