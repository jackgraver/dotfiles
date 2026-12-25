// A virtual mouse and keyboard for the test compositor, driven over stdin, one
// command a line (dotool can't reach it: a nested compositor reads no real devices):
//   move X Y        put the pointer at X,Y in pixels (argv is the output's size)
//   click           left button down and up
//   down, up        press or let go of the left button, for a drag
//   key super+x     press a combination: modifiers, then a key (esc, enter, up, …)
//   type TEXT       type the rest of the line
// The keyboard sends the standard us keymap and its key codes: the compositor applies
// its own layout to every keyboard, so a custom keymap (wtype's) would match no bind.
#define _GNU_SOURCE
#include <linux/input-event-codes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>
#include <wayland-client.h>
#include <xkbcommon/xkbcommon.h>
#include "wlr-virtual-pointer-unstable-v1-client-protocol.h"
#include "virtual-keyboard-unstable-v1-client-protocol.h"

static struct wl_display *display;
static struct wl_seat *seat;
static struct zwlr_virtual_pointer_manager_v1 *pointers;
static struct zwp_virtual_keyboard_manager_v1 *keyboards;
static struct zwlr_virtual_pointer_v1 *pointer;
static struct zwp_virtual_keyboard_v1 *keyboard;
static struct xkb_keymap *keymap;
static struct xkb_state *state;

static void global(void *data, struct wl_registry *reg, uint32_t name, const char *iface, uint32_t version) {
    if (!strcmp(iface, wl_seat_interface.name))
        seat = wl_registry_bind(reg, name, &wl_seat_interface, 1);
    else if (!strcmp(iface, zwlr_virtual_pointer_manager_v1_interface.name))
        pointers = wl_registry_bind(reg, name, &zwlr_virtual_pointer_manager_v1_interface, 1);
    else if (!strcmp(iface, zwp_virtual_keyboard_manager_v1_interface.name))
        keyboards = wl_registry_bind(reg, name, &zwp_virtual_keyboard_manager_v1_interface, 1);
}
static void global_remove(void *data, struct wl_registry *reg, uint32_t name) {}
static const struct wl_registry_listener listener = { global, global_remove };

static uint32_t now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1000 + t.tv_nsec / 1000000;
}

static void setup_keyboard(void) {
    struct xkb_context *ctx = xkb_context_new(XKB_CONTEXT_NO_FLAGS);
    struct xkb_rule_names names = { .layout = "us" };
    keymap = xkb_keymap_new_from_names(ctx, &names, XKB_KEYMAP_COMPILE_NO_FLAGS);
    state = xkb_state_new(keymap);
    char *text = xkb_keymap_get_as_string(keymap, XKB_KEYMAP_FORMAT_TEXT_V1);
    size_t size = strlen(text) + 1;
    int fd = memfd_create("keymap", MFD_CLOEXEC);
    write(fd, text, size);
    keyboard = zwp_virtual_keyboard_manager_v1_create_virtual_keyboard(keyboards, seat);
    zwp_virtual_keyboard_v1_keymap(keyboard, WL_KEYBOARD_KEYMAP_FORMAT_XKB_V1, fd, size);
    close(fd);
    free(text);
}

// The key (xkb keycode) and shift level that give `sym`, or 0
static xkb_keycode_t find(xkb_keysym_t sym, int *level) {
    for (xkb_keycode_t kc = xkb_keymap_min_keycode(keymap); kc <= xkb_keymap_max_keycode(keymap); kc++)
        for (int l = 0; l < 2; l++) {
            const xkb_keysym_t *syms;
            int n = xkb_keymap_key_get_syms_by_level(keymap, kc, 0, l, &syms);
            if (n > 0 && syms[0] == sym) { *level = l; return kc; }
        }
    return 0;
}

static void send_key(xkb_keycode_t kc, int down) {
    zwp_virtual_keyboard_v1_key(keyboard, now(), kc - 8, down ? WL_KEYBOARD_KEY_STATE_PRESSED : WL_KEYBOARD_KEY_STATE_RELEASED);
    xkb_state_update_key(state, kc, down ? XKB_KEY_DOWN : XKB_KEY_UP);
    zwp_virtual_keyboard_v1_modifiers(keyboard,
        xkb_state_serialize_mods(state, XKB_STATE_MODS_DEPRESSED),
        xkb_state_serialize_mods(state, XKB_STATE_MODS_LATCHED),
        xkb_state_serialize_mods(state, XKB_STATE_MODS_LOCKED),
        xkb_state_serialize_layout(state, XKB_STATE_LAYOUT_EFFECTIVE));
    wl_display_roundtrip(display);
}

static xkb_keysym_t keysym(const char *name) {
    static const char *alias[][2] = {
        { "super", "Super_L" }, { "shift", "Shift_L" }, { "ctrl", "Control_L" }, { "alt", "Alt_L" },
        { "esc", "Escape" }, { "enter", "Return" }, { "delete", "Delete" }, { "backspace", "BackSpace" },
    };
    for (size_t i = 0; i < sizeof alias / sizeof *alias; i++)
        if (!strcasecmp(name, alias[i][0])) name = alias[i][1];
    return xkb_keysym_from_name(name, XKB_KEYSYM_CASE_INSENSITIVE);
}

static void key_combo(char *combo) {
    xkb_keycode_t held[8];
    int n = 0, level;
    for (char *part = strtok(combo, "+"); part && n < 8; part = strtok(NULL, "+")) {
        xkb_keycode_t kc = find(keysym(part), &level);
        if (!kc) { fprintf(stderr, "vinput: no key %s\n", part); break; }
        send_key(kc, 1);
        held[n++] = kc;
    }
    while (n--) send_key(held[n], 0);
}

static void type_text(const char *text) {
    xkb_keycode_t shift = find(XKB_KEY_Shift_L, &(int){0});
    for (const char *c = text; *c; c++) {
        int level;
        xkb_keycode_t kc = find(xkb_utf32_to_keysym((unsigned char)*c), &level);
        if (!kc) { fprintf(stderr, "vinput: can't type %c\n", *c); continue; }
        if (level) send_key(shift, 1);
        send_key(kc, 1);
        send_key(kc, 0);
        if (level) send_key(shift, 0);
    }
}

int main(int argc, char **argv) {
    if (argc != 3) { fprintf(stderr, "usage: vinput WIDTH HEIGHT\n"); return 64; }
    uint32_t w = atoi(argv[1]), h = atoi(argv[2]);
    display = wl_display_connect(NULL);
    if (!display) { fprintf(stderr, "vinput: no wayland display\n"); return 1; }
    wl_registry_add_listener(wl_display_get_registry(display), &listener, NULL);
    wl_display_roundtrip(display);
    if (!pointers || !keyboards) { fprintf(stderr, "vinput: no virtual pointer/keyboard support\n"); return 1; }
    pointer = zwlr_virtual_pointer_manager_v1_create_virtual_pointer(pointers, seat);
    setup_keyboard();
    wl_display_roundtrip(display);

    char line[1024];
    while (fgets(line, sizeof line, stdin)) {
        line[strcspn(line, "\n")] = 0;
        double x, y;
        if (sscanf(line, "move %lf %lf", &x, &y) == 2) {
            zwlr_virtual_pointer_v1_motion_absolute(pointer, now(), (uint32_t)x, (uint32_t)y, w, h);
            zwlr_virtual_pointer_v1_frame(pointer);
        } else if (!strcmp(line, "click")) {
            zwlr_virtual_pointer_v1_button(pointer, now(), BTN_LEFT, WL_POINTER_BUTTON_STATE_PRESSED);
            zwlr_virtual_pointer_v1_frame(pointer);
            zwlr_virtual_pointer_v1_button(pointer, now(), BTN_LEFT, WL_POINTER_BUTTON_STATE_RELEASED);
            zwlr_virtual_pointer_v1_frame(pointer);
        } else if (!strcmp(line, "down") || !strcmp(line, "up")) {
            zwlr_virtual_pointer_v1_button(pointer, now(), BTN_LEFT,
                line[0] == 'd' ? WL_POINTER_BUTTON_STATE_PRESSED : WL_POINTER_BUTTON_STATE_RELEASED);
            zwlr_virtual_pointer_v1_frame(pointer);
        } else if (!strncmp(line, "key ", 4)) {
            key_combo(line + 4);
        } else if (!strncmp(line, "type ", 5)) {
            type_text(line + 5);
        } else {
            fprintf(stderr, "vinput: unknown command %s\n", line);
        }
        wl_display_roundtrip(display);
        // One line out per command done: the caller waits for it
        printf("ok\n");
        fflush(stdout);
    }
    return 0;
}
