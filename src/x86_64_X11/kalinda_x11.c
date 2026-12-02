/* SPDX-License-Identifier: GPL-3.0-or-later */
/* Thin Xlib ABI adapter. All KALINDA drawing and input dispatch is in Ada. */
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/XKBlib.h>
#include <X11/keysym.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static Display *dpy;
static Window win;
static GC gc;
static Pixmap backing;
static XImage *image;
static Atom wm_delete, wm_protocols;
static unsigned long black, white;
static int width, height, detectable_repeat;
static unsigned alt_mask, altgr_mask;
static int trace;
static unsigned long presents;

static void modifier_masks(void)
{
    XModifierKeymap *map = XGetModifierMapping(dpy);
    alt_mask = Mod1Mask; altgr_mask = Mod5Mask;
    if (!map) return;
    unsigned a = 0, g = 0;
    for (int i = 3; i < 8; ++i)
        for (int j = 0; j < map->max_keypermod; ++j) {
            KeyCode kc = map->modifiermap[i * map->max_keypermod + j];
            if (!kc) continue;
            for (int level = 0; level < 2; ++level) {
                KeySym s = XkbKeycodeToKeysym(dpy, kc, 0, level);
                if (s == XK_Alt_L || s == XK_Alt_R || s == XK_Meta_L || s == XK_Meta_R) a |= 1u << i;
                if (s == XK_ISO_Level3_Shift || s == XK_Mode_switch) g |= 1u << i;
            }
        }
    if (a) alt_mask = a;
    if (g) altgr_mask = g;
    XFreeModifiermap(map);
}

static void repaint(int x, int y, int w, int h)
{
    if (w > 0 && h > 0) {
        XClearArea(dpy, win, x, y, (unsigned)w, (unsigned)h, False);
        XFlush(dpy);
    }
}

int32_t kx11_open(int32_t w, int32_t h)
{
    int32_t result = -1;
    pthread_mutex_lock(&lock);
    if (dpy) { result = (w == width && h == height) ? 0 : -1; goto done; }
    if (w != 1024 || h != 768) goto done;
    /* Must precede all other Xlib calls in the process. */
    if (!XInitThreads()) { fprintf(stderr, "KALINDA: XInitThreads failed\n"); goto done; }
    dpy = XOpenDisplay(NULL);
    if (!dpy) { fprintf(stderr, "KALINDA: cannot open DISPLAY\n"); goto done; }
    int screen = DefaultScreen(dpy);
    trace = getenv("KALINDA_X11_TRACE") != NULL;
    width = w; height = h;
    black = BlackPixel(dpy, screen); white = WhitePixel(dpy, screen);
    win = XCreateSimpleWindow(dpy, RootWindow(dpy, screen), 40, 40,
                              (unsigned)w, (unsigned)h, 0, black, white);
    XStoreName(dpy, win, "KALINDA - ecran");
    XSizeHints hints = {0};
    hints.flags = PMinSize | PMaxSize | PBaseSize;
    hints.min_width = hints.max_width = hints.base_width = w;
    hints.min_height = hints.max_height = hints.base_height = h;
    XSetWMNormalHints(dpy, win, &hints);
    XSelectInput(dpy, win, ExposureMask | StructureNotifyMask | PointerMotionMask |
                 EnterWindowMask | ButtonPressMask | ButtonReleaseMask |
                 KeyPressMask | KeyReleaseMask | FocusChangeMask);
    wm_delete = XInternAtom(dpy, "WM_DELETE_WINDOW", False);
    wm_protocols = XInternAtom(dpy, "WM_PROTOCOLS", False);
    XSetWMProtocols(dpy, win, &wm_delete, 1);
    /* A 1x1 transparent cursor, inherited only by the client window. */
    char empty = 0;
    Pixmap bitmap = XCreateBitmapFromData(dpy, win, &empty, 1, 1);
    XColor color = {0};
    Cursor cursor = XCreatePixmapCursor(dpy, bitmap, bitmap, &color, &color, 0, 0);
    XDefineCursor(dpy, win, cursor);
    XFreeCursor(dpy, cursor); XFreePixmap(dpy, bitmap);
    gc = XCreateGC(dpy, win, 0, NULL);
    image = XCreateImage(dpy, DefaultVisual(dpy, screen), (unsigned)DefaultDepth(dpy, screen),
                         ZPixmap, 0, NULL, (unsigned)w, (unsigned)h, 32, 0);
    if (!image) goto fail;
    image->data = calloc((size_t)image->bytes_per_line, (size_t)h);
    if (!image->data) goto fail;
    for (int y = 0; y < h; ++y)
        for (int x = 0; x < w; ++x) XPutPixel(image, x, y, white);
    /* The server-side pixmap is the window background. Mapping and exposure
       no longer depend on the Ada input task servicing MapNotify/Expose. */
    backing = XCreatePixmap(dpy, win, (unsigned)w, (unsigned)h,
                            (unsigned)DefaultDepth(dpy, screen));
    XPutImage(dpy, backing, gc, image, 0, 0, 0, 0, (unsigned)w, (unsigned)h);
    XSetWindowBackgroundPixmap(dpy, win, backing);
    Bool supported = False;
    detectable_repeat = XkbSetDetectableAutoRepeat(dpy, True, &supported) && supported;
    modifier_masks();
    XMapWindow(dpy, win);
    XFlush(dpy);
    if (trace) fprintf(stderr, "KALINDA X11: open %dx%d\n", w, h);
    result = 0;
    goto done;
fail:
    if (image) { XDestroyImage(image); image = NULL; }
    XCloseDisplay(dpy); dpy = NULL;
done:
    pthread_mutex_unlock(&lock);
    return result;
}

/* Called only at the end of a VIDEO_DRVR.SERVICE drawing transaction.
   Source is a row-major byte array: 0 white, 1 black. XImage is persistent. */
void kx11_present(const uint8_t *pixels, int32_t x0, int32_t y0, int32_t x1, int32_t y1)
{
    pthread_mutex_lock(&lock);
    if (dpy && pixels && x0 >= 0 && y0 >= 0 && x1 < width && y1 < height && x0 <= x1 && y0 <= y1) {
        unsigned long ink = 0;
        for (int y = y0; y <= y1; ++y)
            for (int x = x0; x <= x1; ++x) {
                int p = pixels[y * width + x] != 0;
                if (trace) ink += (unsigned)p;
                XPutPixel(image, x, y, p ? black : white);
            }
        unsigned w = (unsigned)(x1 - x0 + 1), h = (unsigned)(y1 - y0 + 1);
        XPutImage(dpy, backing, gc, image, x0, y0, x0, y0, w, h);
        /* Reassign the background: X11 permits servers to copy its pixmap. */
        XSetWindowBackgroundPixmap(dpy, win, backing);
        repaint(x0, y0, (int)w, (int)h);
        if (trace && ++presents <= 30)
            fprintf(stderr, "KALINDA X11: present #%lu (%d,%d)-(%d,%d) black=%lu\n",
                    presents, x0, y0, x1, y1, ink);
    } else if (trace) {
        fprintf(stderr, "KALINDA X11: invalid present (%d,%d)-(%d,%d)\n",
                x0, y0, x1, y1);
    }
    pthread_mutex_unlock(&lock);
}

static int mods(unsigned state)
{
    return ((state & ControlMask) ? 1 : 0) | ((state & alt_mask) ? 2 : 0) |
           ((state & ShiftMask) ? 4 : 0) | ((state & LockMask) ? 8 : 0) |
           ((state & altgr_mask) ? 16 : 0);
}

static int char_code(KeySym sym, const char *s, int n)
{
    switch (sym) {
    case XK_Left: case XK_KP_Left: return 28;
    case XK_Right: case XK_KP_Right: return 29;
    case XK_Up: case XK_KP_Up: return 30;
    case XK_Down: case XK_KP_Down: return 31;
    case XK_Return: case XK_KP_Enter: return 13;
    case XK_BackSpace: return 8;
    case XK_Delete: case XK_KP_Delete: return 127;
    case XK_Escape: return 27;
    case XK_Tab: case XK_ISO_Left_Tab: case XK_KP_Tab: return 9;
    default: return n == 1 ? (unsigned char)s[0] : 0;
    }
}

/* kind: 0 none, 1 motion, 2 button press, 3 button release,
   4 key press, 5 key release, 6 focus lost, 7 WM close request.
   Only this function consumes X events. It never waits for one. */
int32_t kx11_next(int32_t *x, int32_t *y, int32_t *key, int32_t *ch, int32_t *modifier)
{
    int32_t kind = 0;
    pthread_mutex_lock(&lock);
    *x = *y = *key = *ch = *modifier = 0;
    if (!dpy) goto done;
    for (int count = 0; count < 64 && XPending(dpy); ++count) {
        XEvent e; XNextEvent(dpy, &e);
        switch (e.type) {
        case MapNotify: break;
        case UnmapNotify: kind = 6; goto done;
        case Expose: break; /* The server repaints the background itself. */
        case MappingNotify: XRefreshKeyboardMapping(&e.xmapping); modifier_masks(); break;
        case EnterNotify:
            if (e.xcrossing.mode != NotifyNormal) break;
            *x = e.xcrossing.x; *y = e.xcrossing.y; *modifier = mods(e.xcrossing.state);
            kind = 1; goto done;
        case MotionNotify:
            *x = e.xmotion.x; *y = e.xmotion.y; *modifier = mods(e.xmotion.state);
            kind = 1; goto done;
        case ButtonPress: case ButtonRelease:
            if (e.xbutton.button < 1 || e.xbutton.button > 3) break;
            *x = e.xbutton.x; *y = e.xbutton.y; *key = (int32_t)e.xbutton.button;
            *modifier = mods(e.xbutton.state);
            kind = e.type == ButtonPress ? 2 : 3; goto done;
        case KeyPress: case KeyRelease: {
            if (!detectable_repeat && e.type == KeyRelease && XEventsQueued(dpy, QueuedAfterReading)) {
                XEvent next; XPeekEvent(dpy, &next);
                if (next.type == KeyPress && next.xkey.keycode == e.xkey.keycode && next.xkey.time == e.xkey.time) break;
            }
            char s[32]; KeySym sym = NoSymbol;
            int n = XLookupString(&e.xkey, s, sizeof s, &sym, NULL);
            *key = (int32_t)e.xkey.keycode; *ch = char_code(sym, s, n);
            unsigned state = e.xkey.state;
            /* X key event state describes the state BEFORE the transition.
               Read XKB state for modifier keys, including lock toggles. */
            if (sym == XK_Shift_L || sym == XK_Shift_R || sym == XK_Control_L || sym == XK_Control_R ||
                sym == XK_Alt_L || sym == XK_Alt_R || sym == XK_Meta_L || sym == XK_Meta_R ||
                sym == XK_Caps_Lock || sym == XK_Shift_Lock || sym == XK_ISO_Level3_Shift || sym == XK_Mode_switch) {
                XkbStateRec ks;
                if (XkbGetState(dpy, XkbUseCoreKbd, &ks) == Success) state = ks.mods;
            }
            *modifier = mods(state);
            kind = e.type == KeyPress ? 4 : 5; goto done;
        }
        case FocusOut:
            if (e.xfocus.mode != NotifyNormal || e.xfocus.detail == NotifyInferior) break;
            kind = 6; goto done;
        case ClientMessage:
            if (e.xclient.message_type == wm_protocols && e.xclient.format == 32 && (Atom)e.xclient.data.l[0] == wm_delete) {
                kind = 7; goto done;
            }
            break;
        }
    }
done:
    if (kind >= 1 && kind <= 3) {
        if (*x < 0) *x = 0;
        if (*x >= width) *x = width - 1;
        if (*y < 0) *y = 0;
        if (*y >= height) *y = height - 1;
    }
    pthread_mutex_unlock(&lock);
    return kind;
}
