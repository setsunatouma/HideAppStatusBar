#import <UIKit/UIKit.h>

@interface _UIStatusBar : UIView
@end

@interface UIStatusBar_Modern : UIView
@end

%group HideAppStatusBar

%hook _UIStatusBar

- (void)didMoveToWindow {
    %orig;
    self.alpha = 0.0;
}

- (void)setAlpha:(CGFloat)alpha {
    %orig(0.0);
}

%end

%hook UIStatusBar_Modern

- (void)didMoveToWindow {
    %orig;
    self.alpha = 0.0;
}

- (void)setAlpha:(CGFloat)alpha {
    %orig(0.0);
}

%end

%end

%ctor {
    NSString *bundleID = [NSBundle mainBundle].bundleIdentifier;
    NSString *bundlePath = [NSBundle mainBundle].bundlePath;

    if (!bundleID || !bundlePath) return;
    if ([bundleID isEqualToString:@"com.apple.springboard"]) return;
    if (![bundlePath hasSuffix:@".app"]) return;

    %init(HideAppStatusBar);
}
