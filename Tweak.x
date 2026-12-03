#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <dlfcn.h>

static NSString *const kPrefsSuite = @"com.hideappstatusbar.prefs";
static NSString *const kPrefsPath  = @"/var/jb/var/mobile/Library/Preferences/com.hideappstatusbar.prefs.plist";

@interface STUIStatusBar : UIView
@end

@interface _UIStatusBar : UIView
@end

@interface UIStatusBar_Modern : UIView
@end

@interface UIStatusBarWindow : UIWindow
@end

@interface SBMainDisplaySceneLayoutStatusBarView : UIView
- (void)_addStatusBarIfNeeded;
@end

@interface SBApplication : NSObject
- (NSString *)bundleIdentifier;
@end

static BOOL gEnabled = YES;
static BOOL gHideOnSpringBoard = NO;
static NSSet<NSString *> *gOnlyBundles = nil;
static NSSet<NSString *> *gExcludeBundles = nil;

static NSHashTable<UIView *> *trackedStatusBars(void) {
    static NSHashTable<UIView *> *table;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        table = [NSHashTable weakObjectsHashTable];
    });
    return table;
}

static NSSet<NSString *> *parseBundleIDs(NSString *raw) {
    if (![raw isKindOfClass:[NSString class]] || raw.length == 0) return nil;
    NSCharacterSet *seps = [NSCharacterSet characterSetWithCharactersInString:@",，;；\n\r\t "];
    NSArray<NSString *> *parts = [raw componentsSeparatedByCharactersInSet:seps];
    NSMutableSet<NSString *> *set = [NSMutableSet set];
    for (NSString *item in parts) {
        NSString *trimmed = [item stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (trimmed.length > 0) {
            [set addObject:trimmed];
        }
    }
    return set.count > 0 ? [set copy] : nil;
}

static id readPrefObject(NSString *key, NSUserDefaults *defaults, NSDictionary *plist) {
    id val = [defaults objectForKey:key];
    if (val != nil) return val;
    return plist[key];
}

static void loadPrefs(void) {
    CFPreferencesAppSynchronize((__bridge CFStringRef)kPrefsSuite);
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:kPrefsSuite];
    NSDictionary *plist = [NSDictionary dictionaryWithContentsOfFile:kPrefsPath];

    id enabledObj = readPrefObject(@"enabled", defaults, plist);
    id hideSBObj  = readPrefObject(@"hideOnSpringBoard", defaults, plist);
    id onlyObj    = readPrefObject(@"onlyBundles", defaults, plist);
    id excludeObj = readPrefObject(@"excludeBundles", defaults, plist);

    gEnabled = enabledObj ? [enabledObj boolValue] : YES;
    gHideOnSpringBoard = hideSBObj ? [hideSBObj boolValue] : NO;
    gOnlyBundles = parseBundleIDs(onlyObj);
    gExcludeBundles = parseBundleIDs(excludeObj);
}

static BOOL isInsideAppSceneStatusBar(UIView *view) {
    Class sceneBarCls = objc_getClass("SBMainDisplaySceneLayoutStatusBarView");
    if (!sceneBarCls) return NO;
    UIView *cur = view;
    while (cur) {
        if ([cur isKindOfClass:sceneBarCls]) return YES;
        cur = cur.superview;
    }
    return NO;
}

static NSString *frontMostAppBundleID(void) {
    @try {
        UIApplication *app = [UIApplication sharedApplication];
        SEL sel = NSSelectorFromString(@"_accessibilityFrontMostApplication");
        if ([app respondsToSelector:sel]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
            id frontApp = [app performSelector:sel];
#pragma clang diagnostic pop
            if (frontApp && [frontApp respondsToSelector:@selector(bundleIdentifier)]) {
                return [(SBApplication *)frontApp bundleIdentifier];
            }
        }
    } @catch (NSException *e) {
    }
    return nil;
}

static BOOL shouldHideForBundleID(NSString *bid) {
    if (!gEnabled) return NO;
    if (gOnlyBundles.count > 0) {
        return bid.length > 0 && [gOnlyBundles containsObject:bid];
    }
    if (gExcludeBundles.count > 0 && bid.length > 0 && [gExcludeBundles containsObject:bid]) {
        return NO;
    }
    return YES;
}

static BOOL shouldHideForView(UIView *view) {
    if (!gEnabled) return NO;
    NSString *bid = [NSBundle mainBundle].bundleIdentifier ?: @"";
    if ([bid isEqualToString:@"com.apple.springboard"]) {
        if (isInsideAppSceneStatusBar(view)) {
            if (gOnlyBundles.count == 0 && gExcludeBundles.count == 0) {
                return YES;
            }
            return shouldHideForBundleID(frontMostAppBundleID());
        }
        return gHideOnSpringBoard;
    }
    return shouldHideForBundleID(bid);
}

static void applyStatusBarVisibility(UIView *view) {
    if (!view || ![NSThread isMainThread]) return;
    [trackedStatusBars() addObject:view];
    if (shouldHideForView(view)) {
        if (!view.hidden) view.hidden = YES;
        if (view.alpha != 0.0) view.alpha = 0.0;
    }
}

static void refreshAllTrackedBars(void) {
    loadPrefs();
    for (UIView *view in [trackedStatusBars() allObjects]) {
        BOOL hide = shouldHideForView(view);
        view.hidden = hide;
        view.alpha = hide ? 0.0 : 1.0;
    }
}

static void reloadCallback(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    dispatch_async(dispatch_get_main_queue(), ^{
        refreshAllTrackedBars();
    });
}

%group STUIGroup
%hook STUIStatusBar

- (void)didMoveToWindow {
    %orig;
    applyStatusBarVisibility(self);
}

- (void)layoutSubviews {
    %orig;
    applyStatusBarVisibility(self);
}

- (void)setHidden:(BOOL)hidden {
    if (shouldHideForView(self)) {
        %orig(YES);
        return;
    }
    %orig;
}

- (void)setAlpha:(CGFloat)alpha {
    if (shouldHideForView(self)) {
        %orig(0.0);
        return;
    }
    %orig;
}

%end
%end

%group ModernGroup
%hook UIStatusBar_Modern

- (void)didMoveToWindow {
    %orig;
    applyStatusBarVisibility(self);
}

- (void)layoutSubviews {
    %orig;
    applyStatusBarVisibility(self);
}

- (void)setHidden:(BOOL)hidden {
    if (shouldHideForView(self)) {
        %orig(YES);
        return;
    }
    %orig;
}

- (void)setAlpha:(CGFloat)alpha {
    if (shouldHideForView(self)) {
        %orig(0.0);
        return;
    }
    %orig;
}

%end
%end

%group LegacyGroup
%hook _UIStatusBar

- (void)didMoveToWindow {
    %orig;
    applyStatusBarVisibility(self);
}

- (void)layoutSubviews {
    %orig;
    applyStatusBarVisibility(self);
}

- (void)setHidden:(BOOL)hidden {
    if (shouldHideForView(self)) {
        %orig(YES);
        return;
    }
    %orig;
}

- (void)setAlpha:(CGFloat)alpha {
    if (shouldHideForView(self)) {
        %orig(0.0);
        return;
    }
    %orig;
}

%end
%end

%group WindowGroup
%hook UIStatusBarWindow

- (void)didMoveToWindow {
    %orig;
    applyStatusBarVisibility(self);
}

- (void)layoutSubviews {
    %orig;
    applyStatusBarVisibility(self);
}

- (void)setHidden:(BOOL)hidden {
    if (shouldHideForView(self)) {
        %orig(YES);
        return;
    }
    %orig;
}

- (void)setAlpha:(CGFloat)alpha {
    if (shouldHideForView(self)) {
        %orig(0.0);
        return;
    }
    %orig;
}

%end
%end

%group SBSceneBarGroup
%hook SBMainDisplaySceneLayoutStatusBarView

- (void)_addStatusBarIfNeeded {
    %orig;
    applyStatusBarVisibility(self);
}

- (void)didMoveToWindow {
    %orig;
    applyStatusBarVisibility(self);
}

- (void)layoutSubviews {
    %orig;
    applyStatusBarVisibility(self);
}

- (void)setHidden:(BOOL)hidden {
    if (shouldHideForView(self)) {
        %orig(YES);
        return;
    }
    %orig;
}

- (void)setAlpha:(CGFloat)alpha {
    if (shouldHideForView(self)) {
        %orig(0.0);
        return;
    }
    %orig;
}

%end
%end

%ctor {
    loadPrefs();
    dlopen("/System/Library/PrivateFrameworks/SystemStatusUI.framework/SystemStatusUI", RTLD_NOW);

    if (objc_getClass("STUIStatusBar")) {
        %init(STUIGroup);
    }
    if (objc_getClass("UIStatusBar_Modern")) {
        %init(ModernGroup);
    }
    if (objc_getClass("_UIStatusBar")) {
        %init(LegacyGroup);
    }
    if (objc_getClass("UIStatusBarWindow")) {
        %init(WindowGroup);
    }
    if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.springboard"] &&
        objc_getClass("SBMainDisplaySceneLayoutStatusBarView")) {
        %init(SBSceneBarGroup);
    }

    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        reloadCallback,
        CFSTR("com.hideappstatusbar.prefs/reload"),
        NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately
    );
}
