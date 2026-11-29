// Loaded only by the isolated macOS playtest launcher, before Godot shows its window.
#import <AppKit/AppKit.h>
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include "gdextension_interface.h"

// Godot keeps Godot.app's own Dock icon. Draw the project icon on the standard
// macOS tile instead: 824/1024 rounded square, 185.4 corner radius, drop shadow.
static void show_project_icon(void) {
    Dl_info info;
    if (!dladdr((void *)show_project_icon, &info) || info.dli_fname == NULL) {
        return;
    }
    NSString *project = [[[NSString stringWithUTF8String:info.dli_fname]
            stringByDeletingLastPathComponent] stringByDeletingLastPathComponent];
    NSImage *art = [[NSImage alloc] initWithContentsOfFile:[project stringByAppendingPathComponent:@"icon.svg"]];
    if (art == nil) {
        return;
    }
    NSImage *icon = [NSImage imageWithSize:NSMakeSize(1024, 1024) flipped:NO drawingHandler:^BOOL(NSRect bounds) {
        NSBezierPath *tile = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(100, 100, 824, 824)
                xRadius:185.4 yRadius:185.4];
        [NSGraphicsContext saveGraphicsState];
        NSShadow *shadow = [[NSShadow alloc] init];
        shadow.shadowColor = [NSColor colorWithWhite:0 alpha:0.3];
        shadow.shadowOffset = NSMakeSize(0, -10);
        shadow.shadowBlurRadius = 20;
        [shadow set];
        [[NSColor blackColor] setFill];
        [tile fill];
        [NSGraphicsContext restoreGraphicsState];
        NSGradient *glow = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithWhite:0.17 alpha:1]
                endingColor:[NSColor colorWithWhite:0.05 alpha:1]];
        [glow drawInBezierPath:tile angle:-90];
        [art drawInRect:NSMakeRect(212, 212, 600, 600)];
        return YES;
    }];
    NSImageView *view = [NSImageView imageViewWithImage:icon];
    view.frame = NSMakeRect(0, 0, NSApp.dockTile.size.width, NSApp.dockTile.size.height);
    view.imageScaling = NSImageScaleProportionallyUpOrDown;
    NSApp.dockTile.contentView = view;
    [NSApp.dockTile display];
}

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
        // The policy flip above leaves the Dock with a dying tile and a new one for this process. Until it
        // drops the old one (0.3-0.8 s) every tile image, Godot's own app icon included, goes to the old tile.
        // ponytail: fixed delays, the Dock gives no signal; the later ones cover a slow or hovered Dock.
        // The delayed draws run code from this library; keep it mapped even if Godot unloads the extension.
        Dl_info self;
        if (dladdr((void *)initialize, &self) && self.dli_fname != NULL) {
            dlopen(self.dli_fname, RTLD_NOW | RTLD_NOLOAD | RTLD_NODELETE);
        }
        for (NSNumber *seconds in @[@1, @3, @10]) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, seconds.intValue * NSEC_PER_SEC),
                    dispatch_get_main_queue(), ^{ show_project_icon(); });
        }
        for (NSWindow *window in NSApp.windows) {
            if (window.isVisible) {
                [window orderBack:nil];
            }
        }
    }
}

static void deinitialize(void *unused, GDExtensionInitializationLevel level) {}

GDExtensionBool ascend_background_launch(GDExtensionInterfaceGetProcAddress get_proc,
        GDExtensionClassLibraryPtr library, GDExtensionInitialization *init) {
    init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_CORE;
    init->userdata = NULL;
    init->initialize = initialize;
    init->deinitialize = deinitialize;
    return 1;
}
