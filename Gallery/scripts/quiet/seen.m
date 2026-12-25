// quiet-seen <pid>: 0 if no window of that process could be seen: each is fully transparent or outside every display. Asks the
// window server for its list of windows, never for a picture. Looks for a second, since windows come late.
#import <AppKit/AppKit.h>
int main(int n, char **a) { @autoreleasepool {
    int pid = atoi(a[1]), bad = 0;
    CGDirectDisplayID d[16]; uint32_t c = 0; CGGetActiveDisplayList(16, d, &c);
    for (int turn = 0; turn < 16 && !bad; turn++) {
        NSArray *all = CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly, kCGNullWindowID));
        for (NSDictionary *w in all) {
            if ([w[(id)kCGWindowOwnerPID] intValue] != pid) continue;
            CGRect r; CGRectMakeWithDictionaryRepresentation((CFDictionaryRef)w[(id)kCGWindowBounds], &r); double alpha = [w[(id)kCGWindowAlpha] doubleValue]; BOOL on = NO;
            for (uint32_t i = 0; i < c; i++) on = on || CGRectIntersectsRect(r, CGDisplayBounds(d[i]));
            if (on && alpha > 0) { fprintf(stderr, "seen: a window at %.0f,%.0f, %.0fx%.0f, alpha %.2f\n", r.origin.x, r.origin.y, r.size.width, r.size.height, alpha); bad = 1; }
        }
        usleep(62500);
    }
    return bad; } }
