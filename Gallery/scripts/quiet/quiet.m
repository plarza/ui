// Put into any Mac app a test starts (DYLD_INSERT_LIBRARIES): none of its windows can be seen, each is fully transparent and
// stands outside every display from before it's ordered in; none can take the keyboard, the app can't come to the front and
// has no place in the Dock. If one takes the keyboard (75) or could be seen (76) anyway, the app ends at once.
// Pictures: the app draws itself, nothing is captured. QUIET_SHOTS="file.png|width|height;…", QUIET_WAIT seconds before the
// first (2); then it ends. A sheet that's open is what's drawn. No width: as large as it is.
// Buttons: QUIET_PRESS="Settings;Done" presses these by name from inside the app, one after another, before the pictures;
// with QUIET_PICTURES=<folder> it draws itself after each. No pointer and no keyboard take part.
// With QUIET_MEASURE=1 its timer stops after 8 s, so it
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

// MARK: Out of sight

/// Farther than any display can stand.
static NSPoint away(void) { return NSMakePoint(-65536, -65536); }
static BOOL onScreen(NSRect r) { for (NSScreen *s in NSScreen.screens) if (NSIntersectsRect(r, s.frame)) return YES; return NO; }

static void (*setAlpha)(id, SEL, CGFloat), (*setOrigin)(id, SEL, NSPoint);
static void hide(NSWindow *w) {
    if (w.alphaValue != 0) setAlpha(w, @selector(setAlphaValue:), 0);
    if (onScreen(w.frame)) setOrigin(w, @selector(setFrameOrigin:), away());
}
static NSRect out(NSRect r) { r.origin = away(); return r; }

/// In NSWindow and in every subclass with a version of its own. `make` gets the old one; NSWindow's is what comes back.
static IMP wrap(SEL s, id (^make)(IMP old)) {
    IMP base = NULL; int n = objc_getClassList(NULL, 0); Class *all = (Class *)calloc((size_t)n + 1024, sizeof(Class)); n = objc_getClassList(all, n + 1024);
    for (int i = 0; i < n; i++) {
        Class up = all[i]; while (up && up != NSWindow.class) up = class_getSuperclass(up);
        if (!up) continue;
        unsigned k = 0; Method *own = class_copyMethodList(all[i], &k);
        for (unsigned j = 0; j < k; j++) if (method_getName(own[j]) == s) {
            IMP old = method_getImplementation(own[j]); if (all[i] == NSWindow.class) base = old;
            method_setImplementation(own[j], imp_implementationWithBlock(make(old)));
        }
        free(own);
    }
    free(all); return base;
}

static void outOfSight(void) {
    SEL alpha = @selector(setAlphaValue:), origin = @selector(setFrameOrigin:), top = @selector(setFrameTopLeftPoint:), frame = @selector(setFrame:display:), slow = @selector(setFrame:display:animate:), order = @selector(orderWindow:relativeTo:), anyway = @selector(orderFrontRegardless);
    setAlpha = (void *)wrap(alpha, ^id(IMP old) { return ^(id w, CGFloat a) { ((void (*)(id, SEL, CGFloat))old)(w, alpha, 0); }; });
    setOrigin = (void *)wrap(origin, ^id(IMP old) { return ^(id w, NSPoint p) { ((void (*)(id, SEL, NSPoint))old)(w, origin, away()); }; });
    wrap(top, ^id(IMP old) { return ^(id w, NSPoint p) { ((void (*)(id, SEL, NSPoint))old)(w, top, away()); }; });
    wrap(frame, ^id(IMP old) { return ^(id w, NSRect r, BOOL now) { ((void (*)(id, SEL, NSRect, BOOL))old)(w, frame, out(r), now); }; });
    wrap(slow, ^id(IMP old) { return ^(id w, NSRect r, BOOL now, BOOL moves) { ((void (*)(id, SEL, NSRect, BOOL, BOOL))old)(w, slow, out(r), now, NO); }; });
    // The system would push a window back onto a display.
    wrap(@selector(constrainFrameRect:toScreen:), ^id(IMP old) { return ^NSRect(id w, NSRect r, NSScreen *s) { return out(r); }; });
    // An app that knows it's covered stops drawing: this one goes on, for its pictures.
    wrap(@selector(occlusionState), ^id(IMP old) { return ^NSWindowOcclusionState(id w) { return NSWindowOcclusionStateVisible; }; });
    for (NSString *name in @[@"orderFront:", @"orderBack:", @"makeKeyAndOrderFront:"]) {
        SEL s = NSSelectorFromString(name);
        wrap(s, ^id(IMP old) { return ^(NSWindow *w, id from) { hide(w); ((void (*)(id, SEL, id))old)(w, s, from); hide(w); }; });
    }
    wrap(anyway, ^id(IMP old) { return ^(NSWindow *w) { hide(w); ((void (*)(id, SEL))old)(w, anyway); hide(w); }; });
    wrap(order, ^id(IMP old) { return ^(NSWindow *w, NSWindowOrderingMode m, NSInteger other) { hide(w); ((void (*)(id, SEL, NSWindowOrderingMode, NSInteger))old)(w, order, m, other); hide(w); }; });
    for (NSString *n in @[NSWindowDidMoveNotification, NSWindowDidResizeNotification, NSWindowDidChangeScreenNotification, NSWindowWillBeginSheetNotification])
        [NSNotificationCenter.defaultCenter addObserverForName:n object:nil queue:nil usingBlock:^(NSNotification *x) { hide(x.object); }];
}

/// A program in the background from its first moment: no place in the Dock, and never the next app in front when another ends.
static void background(void) {
    NSMutableDictionary *info = (NSMutableDictionary *)NSBundle.mainBundle.infoDictionary;
    if ([info isKindOfClass:NSMutableDictionary.class]) info[@"LSBackgroundOnly"] = @YES;
    __block BOOL (*policy)(id, SEL, NSApplicationActivationPolicy) = NULL;
    SEL s = @selector(setActivationPolicy:);
    policy = (BOOL (*)(id, SEL, NSApplicationActivationPolicy))method_setImplementation(class_getInstanceMethod(NSApplication.class, s), imp_implementationWithBlock(^BOOL(id a, NSApplicationActivationPolicy p) { return policy(a, s, NSApplicationActivationPolicyProhibited); }));
}

// MARK: Pressed by name

static id named(id e, NSString *name, int deep) {
    if (deep > 64) return nil;
    for (NSString *key in @[@"accessibilityLabel", @"accessibilityTitle", @"accessibilityIdentifier"])
        if ([e respondsToSelector:NSSelectorFromString(key)] && [[e valueForKey:key] isKindOfClass:NSString.class] && [[e valueForKey:key] hasPrefix:name] && [e respondsToSelector:@selector(accessibilityPerformPress)]) return e;
    if (![e respondsToSelector:@selector(accessibilityChildren)]) return nil;
    for (id c in [e accessibilityChildren]) { id hit = named(c, name, deep + 1); if (hit) return hit; }
    return nil;
}

// MARK: Pictures of itself

static NSWindow *front(void) {
    NSWindow *best = nil;
    for (NSWindow *w in NSApp.windows) if (w.isVisible && !w.sheetParent && w.contentView && w.frame.size.width > 100 && (!best || w.frame.size.width * w.frame.size.height > best.frame.size.width * best.frame.size.height)) best = w;
    return best;
}
static void draw(NSWindow *w, NSString *to) {
    NSView *v = (w.attachedSheet ?: w).contentView; NSSize z = v.bounds.size;
    // At twice its size, as on his display: outside them all there's none to say so.
    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:(NSInteger)(z.width * 2) pixelsHigh:(NSInteger)(z.height * 2) bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    rep.size = z; [v cacheDisplayInRect:v.bounds toBitmapImageRep:rep];
    [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:to atomically:YES];
}
static void press(NSArray<NSString *> *left, dispatch_block_t then) {
    if (!left.count) { then(); return; }
    id hit = nil; for (NSWindow *w in NSApp.windows) if ((hit = named(w, left[0], 0))) break;
    fprintf(stderr, "quiet: %s %s\n", hit && [hit accessibilityPerformPress] ? "pressed" : "didn't find", left[0].UTF8String);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        const char *to = getenv("QUIET_PICTURES"); if (to && front()) draw(front(), [NSString stringWithFormat:@"%s/%@.png", to, left[0]]);
        press([left subarrayWithRange:NSMakeRange(1, left.count - 1)], then);
    });
}
static void shoot(NSArray<NSString *> *left) {
    if (!left.count) { fflush(stdout); _exit(0); }
    NSArray<NSString *> *p = [left[0] componentsSeparatedByString:@"|"]; NSWindow *w = front();
    if (!w) { fprintf(stderr, "quiet: there's no window to draw\n"); _exit(74); }
    if (p.count == 3) [w setContentSize:NSMakeSize(p[1].doubleValue, p[2].doubleValue)];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        draw(w, p[0]);
        shoot([left subarrayWithRange:NSMakeRange(1, left.count - 1)]);
    });
}

static void onEveryNewWindow(void) {
    Method m = class_getInstanceMethod(NSWindow.class, @selector(initWithContentRect:styleMask:backing:defer:));
    __block IMP made = NULL;
    made = method_setImplementation(m, imp_implementationWithBlock(^id(id self, NSRect r, NSWindowStyleMask style, NSBackingStoreType b, BOOL later) {
        silenceWindow(self);
        r.origin = away();
        id w = ((id (*)(id, SEL, NSRect, NSWindowStyleMask, NSBackingStoreType, BOOL))made)(self, @selector(initWithContentRect:styleMask:backing:defer:), r, style, b, later);
        if (w) setAlpha(w, @selector(setAlphaValue:), 0);
        return w;
    }));
}

static void end(void) { fprintf(stderr, "quiet: this app took the keyboard, so it was ended\n"); _exit(75); }
static void look(void) { for (NSWindow *w in NSApp.windows) if (w.isVisible && (w.alphaValue != 0 || onScreen(w.frame))) { fprintf(stderr, "quiet: a window could be seen (%s, alpha %g), so it was ended\n", NSStringFromRect(w.frame).UTF8String, w.alphaValue); _exit(76); } }

__attribute__((constructor)) static void quiet(void) {
    silence();
    outOfSight();
    onEveryNewWindow();
    background();
    [NSNotificationCenter.defaultCenter addObserverForName:NSApplicationDidFinishLaunchingNotification object:nil queue:nil usingBlock:^(NSNotification *x) {
        const char *list = getenv("QUIET_SHOTS"), *wait = getenv("QUIET_WAIT"), *names = getenv("QUIET_PRESS"); if (!list && !names) return;
        if (names) [NSApp setValue:@YES forKey:@"accessibilityEnhancedUserInterface"];
        NSArray *shots = list ? [@(list) componentsSeparatedByString:@";"] : @[], *presses = names ? [@(names) componentsSeparatedByString:@";"] : @[];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((wait ? atof(wait) : 2) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ press(presses, ^{ if (list) shoot(shots); }); });
    }];
    for (NSString *n in @[NSApplicationDidBecomeActiveNotification, NSWindowDidBecomeKeyNotification])
        [NSNotificationCenter.defaultCenter addObserverForName:n object:nil queue:nil usingBlock:^(NSNotification *x) { end(); }];
    dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_timer(t, DISPATCH_TIME_NOW, NSEC_PER_SEC / 64, 0);
    __block int turns = 0;
    dispatch_source_set_event_handler(t, ^{
        if (turns++ % 16 == 0) silence();
        if (NSApp && (NSApp.isActive || NSApp.keyWindow)) end();
        if (NSApp) look();
    });
    dispatch_resume(t); CFRetain((__bridge CFTypeRef)t);
    // By the clock, not by turns: on a busy Mac the timer runs slow and would go on into the measurement.
    if (getenv("QUIET_MEASURE")) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 8 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ dispatch_source_cancel(t); });
}
