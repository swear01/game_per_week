// Loaded only by the isolated macOS playtest launcher, before Godot shows its window.
#import <AppKit/AppKit.h>
#include <stdio.h>
#include <stdlib.h>
#include "gdextension_interface.h"

static void initialize(void *unused, GDExtensionInitializationLevel level) {
    if (NSApp == nil) {
        if (level == GDEXTENSION_INITIALIZATION_CORE) {
            if (![NSProcessInfo.processInfo.arguments containsObject:@"--headless"]) {
                fputs("Cannot guard focus before the macOS application exists.\n", stderr);
                exit(EXIT_FAILURE);
            }
            puts("Ascend background launch guard loaded");
        }
        return;
    }

    if (level == GDEXTENSION_INITIALIZATION_CORE) {
        // Godot requests app activation before it checks the window's no-focus flag.
        if (![NSApp setActivationPolicy:NSApplicationActivationPolicyProhibited]) {
            fputs("Cannot start Ascend without activating it.\n", stderr);
            exit(EXIT_FAILURE);
        }
    } else if (level == GDEXTENSION_INITIALIZATION_SCENE) {
        // The initial window now exists. Restore normal keyboard and Dock behavior.
        if (![NSApp setActivationPolicy:NSApplicationActivationPolicyRegular]) {
            fputs("Cannot restore normal Ascend window interaction.\n", stderr);
            exit(EXIT_FAILURE);
        }
        for (NSWindow *window in NSApp.windows) {
            if (window.isVisible) {
                [window orderBack:nil];
            }
        }
    }
}

static void deinitialize(void *unused, GDExtensionInitializationLevel level) {}

GDExtensionBool vanish_background_launch(GDExtensionInterfaceGetProcAddress get_proc,
        GDExtensionClassLibraryPtr library, GDExtensionInitialization *init) {
    init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_CORE;
    init->userdata = NULL;
    init->initialize = initialize;
    init->deinitialize = deinitialize;
    return 1;
}
