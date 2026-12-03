#import "HideAppStatusBarRootListController.h"
#import <Preferences/PSSpecifier.h>

static NSString *const kPrefsSuite = @"com.hideappstatusbar.prefs";
static NSString *const kPrefsDir   = @"/var/jb/var/mobile/Library/Preferences";
static NSString *const kPrefsPath  = @"/var/jb/var/mobile/Library/Preferences/com.hideappstatusbar.prefs.plist";

@implementation HideAppStatusBarRootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _specifiers;
}

- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = specifier.properties[@"key"];
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:kPrefsSuite];
    id val = [defaults objectForKey:key];
    if (val != nil) return val;

    NSDictionary *settings = [NSDictionary dictionaryWithContentsOfFile:kPrefsPath];
    if (settings[key] != nil) return settings[key];
    return specifier.properties[@"default"];
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = specifier.properties[@"key"];
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:kPrefsSuite];
    if (value) {
        [defaults setObject:value forKey:key];
    } else {
        [defaults removeObjectForKey:key];
    }
    [defaults synchronize];

    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath:kPrefsDir withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions: @(0755)} error:nil];
    NSMutableDictionary *settings = [NSMutableDictionary dictionaryWithContentsOfFile:kPrefsPath] ?: [NSMutableDictionary dictionary];
    if (value) {
        settings[key] = value;
    } else {
        [settings removeObjectForKey:key];
    }
    [settings writeToFile:kPrefsPath atomically:YES];
    [fm setAttributes:@{NSFilePosixPermissions: @(0644)} ofItemAtPath:kPrefsPath error:nil];

    [self postReloadNotification];
}

- (void)postReloadNotification {
    CFNotificationCenterPostNotification(
        CFNotificationCenterGetDarwinNotifyCenter(),
        CFSTR("com.hideappstatusbar.prefs/reload"),
        NULL,
        NULL,
        true
    );
}

- (void)applyAndReload {
    [self.view endEditing:YES];
    [self postReloadNotification];
}

@end
