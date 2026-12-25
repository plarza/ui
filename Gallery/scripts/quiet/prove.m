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
int main(int n, char **a) { @autoreleasepool {
    [NSApplication.sharedApplication setActivationPolicy:NSApplicationActivationPolicyProhibited];
    BOOL early = could("Early");
    dispatch_after(dispatch_time(0, (int64_t)(atof(a[1]) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        BOOL late = could("Late"); uint64_t from = wakes();
        dispatch_after(dispatch_time(0, 4 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            printf("early window could take keys: %s, late window: %s, wake-ups a second: %.1f\n", early ? "YES" : "no", late ? "YES" : "no", (wakes() - from) / 4.0); fflush(stdout);
            [NSNotificationCenter.defaultCenter postNotificationName:NSWindowDidBecomeKeyNotification object:nil]; // must end it with 75
            exit(0); }); });
    [NSApp run]; } }
