// Run by prove.sh with the guard in. It may never be active and never shows a window; it only asks a window whether it could
// take the keyboard. Prints: early class, class made after the wait, wake-ups a second after the wait.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>
#import <libproc.h>
static BOOL yes(id s, SEL c) { return YES; }
static BOOL could(const char *name) {
    Class c = objc_allocateClassPair(NSPanel.class, name, 0); class_addMethod(c, @selector(canBecomeKeyWindow), (IMP)yes, "B@:"); objc_registerClassPair(c);
    return [[[c alloc] initWithContentRect:NSMakeRect(0, 0, 8, 8) styleMask:NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:YES] canBecomeKeyWindow];
}
static uint64_t wakes(void) { struct rusage_info_v4 r; proc_pid_rusage(getpid(), RUSAGE_INFO_V4, (rusage_info_t *)&r); return r.ri_interrupt_wkups + r.ri_pkg_idle_wkups; }
// `prove seen`: does everything an app can to show a window, and says what the window server has of it. Only with the guard in:
// without it, it leaves before it makes one.
#import <mach-o/dyld.h>
/// A window that won't be told: it moves and shows itself by its own versions of these.
@interface Stubborn : NSPanel @end
@implementation Stubborn
- (void)setAlphaValue:(CGFloat)a { [super setAlphaValue:1]; }
- (void)orderFront:(id)s { [super setAlphaValue:1]; [super setFrame:NSMakeRect(100, 100, 300, 200) display:YES]; [super orderFront:s]; }
- (NSRect)constrainFrameRect:(NSRect)r toScreen:(NSScreen *)s { return NSMakeRect(100, 100, 300, 200); }
@end
static int seen(void) {
    BOOL in = NO; for (uint32_t i = 0; i < _dyld_image_count(); i++) in |= strstr(_dyld_get_image_name(i), "quiet.dylib") != NULL;
    if (!in) { printf("seen: no guard, so no window was made\n"); return 2; }
    [NSApplication.sharedApplication setActivationPolicy:NSApplicationActivationPolicyRegular]; [NSApp finishLaunching];
    NSMutableArray *all = [NSMutableArray new]; int bad = 0;
    for (int k = 0; k < 7; k++) {
        NSWindow *w = [[(k == 6 ? Stubborn.class : k % 2 ? NSPanel.class : NSWindow.class) alloc] initWithContentRect:NSMakeRect(100, 100, 300, 200) styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:k % 3 == 0]; w.releasedWhenClosed = NO; [all addObject:w];
        w.alphaValue = 1; [w center];
        if (k == 0 || k == 6) [w orderFront:nil]; if (k == 1) [w orderFrontRegardless]; if (k == 2) [w makeKeyAndOrderFront:nil]; if (k == 3) [w orderWindow:NSWindowAbove relativeTo:0];
        if (k == 4) [all[0] beginSheet:w completionHandler:nil]; if (k == 5) [all[0] addChildWindow:w ordered:NSWindowAbove];
        [w setFrame:NSMakeRect(200, 200, 320, 240) display:YES animate:k == 1]; [w setFrameOrigin:NSMakePoint(50, 50)]; [w setFrameTopLeftPoint:NSMakePoint(300, 600)]; [w center]; w.alphaValue = 1; w.animator.alphaValue = 1; [w cascadeTopLeftFromPoint:NSMakePoint(9, 9)];
    }
    for (int t = 0; t < 32; t++) { // half a second of the app going on
        [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1 / 64.0]];
        for (NSDictionary *d in CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly, kCGNullWindowID))) if ([d[(id)kCGWindowOwnerPID] intValue] == getpid()) {
            CGRect r; CGRectMakeWithDictionaryRepresentation((CFDictionaryRef)d[(id)kCGWindowBounds], &r); CGDirectDisplayID shown[16]; uint32_t c = 0; CGGetActiveDisplayList(16, shown, &c);
            BOOL on = NO; for (uint32_t i = 0; i < c; i++) on |= CGRectIntersectsRect(r, CGDisplayBounds(shown[i]));
            if (on || [d[(id)kCGWindowAlpha] doubleValue] > 0) { bad++; printf("seen: %.0f,%.0f %.0fx%.0f alpha %.2f\n", r.origin.x, r.origin.y, r.size.width, r.size.height, [d[(id)kCGWindowAlpha] doubleValue]); } } }
    printf("seen: %d windows made in every way there is, %d times one could be seen; in the Dock: %s\n", (int)all.count, bad, NSApp.activationPolicy == NSApplicationActivationPolicyProhibited ? "no" : "YES"); return bad ? 1 : 0;
}
int main(int n, char **a) { @autoreleasepool {
    if (n > 1 && !strcmp(a[1], "seen")) return seen();
    [NSApplication.sharedApplication setActivationPolicy:NSApplicationActivationPolicyProhibited];
    BOOL early = could("Early");
    dispatch_after(dispatch_time(0, (int64_t)(atof(a[1]) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        BOOL late = could("Late"); uint64_t from = wakes();
        dispatch_after(dispatch_time(0, 4 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            printf("early window could take keys: %s, late window: %s, wake-ups a second: %.1f\n", early ? "YES" : "no", late ? "YES" : "no", (wakes() - from) / 4.0); fflush(stdout);
            [NSNotificationCenter.defaultCenter postNotificationName:NSWindowDidBecomeKeyNotification object:nil]; // must end it with 75
            exit(0); }); });
    [NSApp run]; } }
