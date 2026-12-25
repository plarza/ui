import UIKit

extension UIGestureRecognizer {
    /// For a handle in a list in a sheet: when it takes hold, everything round it that drags (the list, the sheet that
    /// would come down) lets go of this touch. Call it from `.began`.
    func ownTouch() {
        var view = self.view
        while let v = view {
            for other in v.gestureRecognizers ?? [] where other !== self && other is UIPanGestureRecognizer && other.isEnabled { other.isEnabled = false; other.isEnabled = true }
            view = v.superview
        }
    }
}
