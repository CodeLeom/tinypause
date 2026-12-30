#import <Carbon/Carbon.h>
#import <QuartzCore/QuartzCore.h>
#import <Cocoa/Cocoa.h>
#import <ApplicationServices/ApplicationServices.h>
#import "Lock.h"

static double clockNow(void) { return NSProcessInfo.processInfo.systemUptime; }

@interface Shield : NSWindow <NSTouchBarDelegate>
@end
@implementation Shield
- (BOOL)canBecomeKeyWindow { return YES; }
- (NSTouchBar *)makeTouchBar {
    NSTouchBar *bar = [NSTouchBar new];
    bar.delegate = self;
    bar.defaultItemIdentifiers = @[NSTouchBarItemIdentifierFlexibleSpace, @"local.tinypause.label", NSTouchBarItemIdentifierFlexibleSpace];
    return bar;
}
- (NSTouchBarItem *)touchBar:(NSTouchBar *)bar makeItemForIdentifier:(NSTouchBarItemIdentifier)identifier {
    NSCustomTouchBarItem *item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
    item.view = [NSTextField labelWithString:@"TinyPause   •   Hold ⌃ ⌥ ⌘ for 2 seconds to unlock"];
    return item;
}
@end

@interface Controller : NSObject <NSApplicationDelegate, NSWindowDelegate> {
    NSStatusItem *status;
    NSWindow *controls;
    Shield *shield;
    NSTimer *timer;
    CFMachPortRef tap;
    CFRunLoopSourceRef source;
    Lock lock;
    EventHotKeyRef shortcut;
    EventHandlerRef handler;
    double lastUnlock;
    bool unlockPending;
    BOOL hiddenCursor;
    double hintUntil;
    NSTextField *hint;
    NSRunningApplication *previous;
}
- (void)stop;
- (void)start:(NSInteger)seconds;
- (void)toggle;
- (void)handleKey:(CGEventRef)event type:(CGEventType)type;
@end

static CGEventRef filter(CGEventTapProxy proxy, CGEventType type, CGEventRef event, void *context) {
    Controller *owner = (__bridge Controller *)context;
    if (type == kCGEventTapDisabledByTimeout || type == kCGEventTapDisabledByUserInput) {
        [owner stop];
        return event;
    }
    if (type == kCGEventKeyDown || type == kCGEventKeyUp) [owner handleKey:event type:type];
    return NULL;
}

static OSStatus toggleHandler(EventHandlerCallRef next, EventRef event, void *context) {
    EventHotKeyID key;
    if (GetEventParameter(event,kEventParamDirectObject,typeEventHotKeyID,NULL,sizeof(key),NULL,&key) != noErr ||
        key.signature != 'TPau' || key.id != 1) return eventNotHandledErr;
    [(__bridge Controller *)context toggle];
    return noErr;
}
@implementation Controller
- (void)toggle {
    if (tap) { [self stop]; return; }
    if (clockNow()-lastUnlock > 0.5) [self start:0];
}
- (void)handleKey:(CGEventRef)event type:(CGEventType)type {
    if (CGEventGetIntegerValueField(event,kCGKeyboardEventKeycode) != kVK_ANSI_L) return;
    if (CGEventGetIntegerValueField(event,kCGKeyboardEventAutorepeat)) return;
    CGEventFlags required = kCGEventFlagMaskControl | kCGEventFlagMaskAlternate | kCGEventFlagMaskCommand;
    if (toggleRelease(&unlockPending, type == kCGEventKeyDown, (CGEventGetFlags(event)&required)==required)) {
        [self stop];
    }
}
- (void)showControls:(id)sender {
    if (tap) return;
    [NSApp activateIgnoringOtherApps:YES];
    [controls makeKeyAndOrderFront:nil];
}
- (BOOL)applicationShouldHandleReopen:(NSApplication *)app hasVisibleWindows:(BOOL)visible {
    [self showControls:nil];
    return NO;
}
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    status = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    status.button.image = [NSImage imageWithSystemSymbolName:@"lock.open" accessibilityDescription:@"TinyPause"];
    status.button.title = @"TP";
    status.button.imagePosition = NSImageLeft;
    status.button.toolTip = @"TinyPause";
    NSMenu *menu = [NSMenu new];
    EventTypeSpec spec = {kEventClassKeyboard,kEventHotKeyReleased};
    EventHotKeyID hotID = {'TPau',1};
    OSStatus result = InstallApplicationEventHandler(toggleHandler,1,&spec,(__bridge void *)self,&handler);
    if (result == noErr) result = RegisterEventHotKey(kVK_ANSI_L,controlKey|optionKey|cmdKey,hotID,GetApplicationEventTarget(),0,&shortcut);
    [menu addItemWithTitle:(result == noErr ? @"Enable / disable    ⌃⌥⌘L   (no timer)" : @"Shortcut unavailable • use menu to enable") action:nil keyEquivalent:@""];
    [menu addItemWithTitle:@"Hold ⌃ ⌥ ⌘ for 2 seconds to unlock" action:nil keyEquivalent:@""];
    [menu addItem:NSMenuItem.separatorItem];
    for (NSNumber *duration in @[@0,@15,@300,@900,@1800,@3600]) {
        NSInteger seconds = duration.integerValue;
        NSString *title = seconds == 0 ? @"Lock until I unlock" : seconds == 15 ? @"Test for 15 seconds" :
            [NSString stringWithFormat:@"Enable for %ld minutes", (long)(seconds / 60)];
        NSMenuItem *item = [menu addItemWithTitle:title action:@selector(choose:) keyEquivalent:@""];
        item.tag = seconds;
        item.target = self;
    }
    [menu addItem:NSMenuItem.separatorItem];
    [menu addItemWithTitle:@"Quit TinyPause" action:@selector(terminate:) keyEquivalent:@"q"];
    NSMenuItem *show = [menu insertItemWithTitle:@"Show TinyPause" action:@selector(showControls:) keyEquivalent:@"" atIndex:0];
    show.target = self;
    status.menu = menu;
    NSMenu *main = [NSMenu new];
    NSMenuItem *root = [main addItemWithTitle:@"TinyPause" action:nil keyEquivalent:@""];
    root.submenu = [menu copy];
    NSApp.mainMenu = main;
    controls = [[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,420,230)
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable
        backing:NSBackingStoreBuffered defer:NO];
    controls.title = @"TinyPause";
    controls.releasedWhenClosed = NO;
    [controls center];
    NSTextField *title = [NSTextField labelWithString:@"Input is unlocked"];
    title.font = [NSFont boldSystemFontOfSize:22];
    title.frame = NSMakeRect(24,173,370,32);
    [controls.contentView addSubview:title];
    NSTextField *help = [NSTextField wrappingLabelWithString:result == noErr ?
        @"Press ⌃⌥⌘L to lock or unlock. To unlock another way, hold Control + Option + Command for two seconds." :
        @"Shortcut unavailable. Use a button to lock. Hold Control + Option + Command for two seconds to unlock."];
    help.frame = NSMakeRect(24,105,370,62);
    [controls.contentView addSubview:help];
    NSButton *test = [NSButton buttonWithTitle:@"Test for 15 seconds" target:self action:@selector(choose:)];
    test.tag = 15;
    test.frame = NSMakeRect(18,66,185,36);
    [controls.contentView addSubview:test];
    NSButton *enable = [NSButton buttonWithTitle:@"Lock until I unlock" target:self action:@selector(choose:)];
    enable.tag = 0;
    enable.frame = NSMakeRect(210,66,190,36);
    [controls.contentView addSubview:enable];
    NSButton *quit = [NSButton buttonWithTitle:@"Quit TinyPause" target:NSApp action:@selector(terminate:)];
    quit.frame = NSMakeRect(130,16,160,36);
    [controls.contentView addSubview:quit];
    [self showControls:nil];
    NSNotificationCenter *center = NSWorkspace.sharedWorkspace.notificationCenter;
    for (NSString *name in @[NSWorkspaceWillSleepNotification, NSWorkspaceSessionDidResignActiveNotification, NSWorkspaceScreensDidSleepNotification]) {
        [center addObserver:self selector:@selector(interrupt:) name:name object:nil];
    }
}
- (void)interrupt:(NSNotification *)note { [self stop]; }
- (void)windowDidResignKey:(NSNotification *)note { [self stop]; }
- (void)applicationWillTerminate:(NSNotification *)note { [self stop]; }
- (void)choose:(NSMenuItem *)sender {
    NSInteger duration = sender.tag;
    dispatch_async(dispatch_get_main_queue(), ^{ [self start:duration]; });
}
- (void)start:(NSInteger)seconds {
    if (tap) return;
    if (!AXIsProcessTrusted()) {
        NSDictionary *options = @{(__bridge NSString *)kAXTrustedCheckOptionPrompt:@YES};
        AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)options);
        return;
    }
    CGEventMask mask = 0;
    // Include system-defined media events and AppKit gestures where delivered.
    const unsigned types[] = {1,2,3,4,5,6,7,10,11,12,14,22,23,24,25,26,27,18,19,20,29,30,31,32,33,34};
    for (size_t i=0; i<sizeof(types)/sizeof(types[0]); i++) mask |= CGEventMaskBit(types[i]);
    tap = CGEventTapCreate(kCGSessionEventTap,kCGHeadInsertEventTap,kCGEventTapOptionDefault,mask,filter,(__bridge void *)self);
    if (tap) source = CFMachPortCreateRunLoopSource(NULL,tap,0);
    if (!source) {
        [self stop];
        NSAlert *alert = [NSAlert new];
        alert.messageText = @"Input remains unlocked";
        alert.informativeText = @"Check TinyPause in System Settings → Privacy & Security → Accessibility. Quit and reopen TinyPause, then retry.";
        [alert runModal];
        return;
    }
    [controls orderOut:nil];
    previous = NSWorkspace.sharedWorkspace.frontmostApplication;
    NSScreen *screen = NSScreen.mainScreen ?: NSScreen.screens.firstObject;
    shield = [[Shield alloc] initWithContentRect:screen.frame styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
    shield.releasedWhenClosed = NO;
    shield.opaque = NO;
    shield.backgroundColor = NSColor.clearColor;
    shield.hasShadow = NO;
    shield.level = NSFloatingWindowLevel;
    shield.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary;
    shield.delegate = self;
    hint = [NSTextField labelWithString:@""];
    hint.alignment = NSTextAlignmentCenter;
    hint.textColor = NSColor.whiteColor;
    hint.font = [NSFont systemFontOfSize:15 weight:NSFontWeightMedium];
    hint.frame = NSMakeRect((screen.frame.size.width-420)/2,65,420,28);
    hint.wantsLayer = YES;
    hint.layer.backgroundColor = [NSColor.blackColor colorWithAlphaComponent:0.8].CGColor;
    hint.layer.cornerRadius = 9;
    [shield.contentView addSubview:hint];
    lock = beginLock(clockNow(), seconds);
    hintUntil = clockNow()+3;
    CFRunLoopAddSource(CFRunLoopGetMain(),source,kCFRunLoopCommonModes);
    CGEventTapEnable(tap,true);
    [NSApp activateIgnoringOtherApps:YES];
    [shield makeKeyAndOrderFront:nil];
    if (!tap) return;
    [NSCursor hide];
    hiddenCursor = YES;
    status.button.title = @"On";
    status.button.image = [NSImage imageWithSystemSymbolName:@"lock.fill" accessibilityDescription:@"Locked"];
    timer = [NSTimer timerWithTimeInterval:0.05 target:self selector:@selector(tick:) userInfo:nil repeats:YES];
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
    [self tick:timer];
}
- (void)tick:(NSTimer *)sender {
    CGEventFlags chord = kCGEventFlagMaskControl | kCGEventFlagMaskAlternate | kCGEventFlagMaskCommand;
    BOOL held = (CGEventSourceFlagsState(kCGEventSourceStateHIDSystemState) & chord) == chord;
    double now = clockNow();
    if (!tap || !CGEventTapIsEnabled(tap) || released(&lock,now,held) || (now > hintUntil && !shield.isKeyWindow)) {
        [self stop];
        return;
    }
    hint.hidden = !held && now > hintUntil;
    if (!hint.hidden) hint.stringValue = held ? @"Keep holding to unlock…" :  (lock.deadline == 0 ? @"Locked without timer   •   ⌃⌥⌘L to unlock" : @"Locked   •   Press ⌃⌥⌘L to disable");
}
- (void)stop {
    if (tap) lastUnlock = clockNow();
    unlockPending = false;
    [timer invalidate]; timer = nil;
    if (tap) { CGEventTapEnable(tap,false); CFMachPortInvalidate(tap); CFRelease(tap); tap = NULL; }
    if (source) { CFRunLoopSourceInvalidate(source); CFRelease(source); source = NULL; }
    if (hiddenCursor) { [NSCursor unhide]; hiddenCursor = NO; }
    status.button.title = @"TP";
    shield.delegate = nil;
    [shield orderOut:nil]; shield = nil; hint = nil;
    status.button.image = [NSImage imageWithSystemSymbolName:@"lock.open" accessibilityDescription:@"TinyPause"];
    if (NSApp.isActive && previous && !previous.terminated) [previous activateWithOptions:0];
    if (previous.processIdentifier == NSProcessInfo.processInfo.processIdentifier) [self showControls:nil];
    previous = nil;
}
@end
int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        __attribute__((objc_precise_lifetime)) Controller *controller = [Controller new];
        app.delegate = controller;
        [app run];
        (void)controller;
    }
    return 0;
}
