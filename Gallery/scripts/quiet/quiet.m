// Put into any Mac app a test starts (DYLD_INSERT_LIBRARIES): none of its windows can take the keyboard, the app can't
// come to the front, and if either happens anyway it ends at once. With QUIET_MEASURE=1 its timer stops after 8 s, so it
// costs nothing while an app is measured: every new window is still silenced as it's made, and the notices still end it.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>

static BOOL no(id self, SEL _cmd) { return NO; }
static void nothing(id self, SEL _cmd, ...) {}

static void put(Class c, SEL s, IMP with) {
    unsigned n = 0; Method *own = class_copyMethodList(c, &n);
    for (unsigned i = 0; i < n; i++) if (method_getName(own[i]) == s && method_getImplementation(own[i]) != with) method_setImplementation(own[i], with);
    free(own);
}

/// Every kind of window there is, since a subclass may say yes for itself.
static void silence(void) {
    int n = objc_getClassList(NULL, 0); Class *all = (Class *)calloc((size_t)n + 1024, sizeof(Class)); n = objc_getClassList(all, n + 1024);
    for (int i = 0; i < n; i++) {
        Class up = all[i]; while (up && up != NSWindow.class) up = class_getSuperclass(up);
        if (!up) continue;
        put(all[i], @selector(canBecomeKeyWindow), (IMP)no); put(all[i], @selector(canBecomeMainWindow), (IMP)no);
        put(all[i], @selector(makeKeyWindow), (IMP)nothing);
    }
    free(all);
    put(NSApplication.class, @selector(activate), (IMP)nothing); put(NSApplication.class, @selector(activateIgnoringOtherApps:), (IMP)nothing);
    put(NSRunningApplication.class, @selector(activateWithOptions:), (IMP)no);
}

/// A window's own class and all above it, as the window is made: a class that came after the last look is caught here.
static void silenceWindow(id window) {
    for (Class c = object_getClass(window); c; c = class_getSuperclass(c)) {
        put(c, @selector(canBecomeKeyWindow), (IMP)no); put(c, @selector(canBecomeMainWindow), (IMP)no); put(c, @selector(makeKeyWindow), (IMP)nothing);
        if (c == NSWindow.class) break;
    }
}

static void onEveryNewWindow(void) {
    Method m = class_getInstanceMethod(NSWindow.class, @selector(initWithContentRect:styleMask:backing:defer:));
    __block IMP made = NULL;
    made = method_setImplementation(m, imp_implementationWithBlock(^id(id self, NSRect r, NSWindowStyleMask style, NSBackingStoreType b, BOOL later) {
        silenceWindow(self);
        return ((id (*)(id, SEL, NSRect, NSWindowStyleMask, NSBackingStoreType, BOOL))made)(self, @selector(initWithContentRect:styleMask:backing:defer:), r, style, b, later);
    }));
}

static void end(void) { fprintf(stderr, "quiet: this app took the keyboard, so it was ended\n"); _exit(75); }

__attribute__((constructor)) static void quiet(void) {
    silence();
    onEveryNewWindow();
    for (NSString *n in @[NSApplicationDidBecomeActiveNotification, NSWindowDidBecomeKeyNotification])
        [NSNotificationCenter.defaultCenter addObserverForName:n object:nil queue:nil usingBlock:^(NSNotification *x) { end(); }];
    dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_timer(t, DISPATCH_TIME_NOW, NSEC_PER_SEC / 64, 0);
    __block int turns = 0;
    dispatch_source_set_event_handler(t, ^{
        if (turns++ % 16 == 0) silence();
        if (NSApp && (NSApp.isActive || NSApp.keyWindow)) end();
    });
    dispatch_resume(t); CFRetain((__bridge CFTypeRef)t);
    // By the clock, not by turns: on a busy Mac the timer runs slow and would go on into the measurement.
    if (getenv("QUIET_MEASURE")) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 8 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ dispatch_source_cancel(t); });
}
