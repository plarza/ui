// Put into any Mac app a test starts (DYLD_INSERT_LIBRARIES): none of its windows can take the keyboard, the app can't
// come to the front, and if either happens anyway it ends at once.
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

__attribute__((constructor)) static void quiet(void) {
    silence();
    dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_timer(t, DISPATCH_TIME_NOW, NSEC_PER_SEC / 64, 0);
    __block int turns = 0;
    dispatch_source_set_event_handler(t, ^{
        if (turns++ % 16 == 0) silence();
        if (NSApp && (NSApp.isActive || NSApp.keyWindow)) { fprintf(stderr, "quiet: this app took the keyboard, so it was ended\n"); _exit(75); }
    });
    dispatch_resume(t); CFRetain((__bridge CFTypeRef)t);
}
