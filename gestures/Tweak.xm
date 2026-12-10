#import <UIKit/UIKit.h>

@interface SBHomeGestureSettings : NSObject
- (BOOL)isHomeGestureEnabled;
- (void)setHomeGestureEnabled:(BOOL)enabled;
- (double)edgeDistanceToIgnoreForHomeGesture;
- (void)setEdgeDistanceToIgnoreForHomeGesture:(double)dist;
- (BOOL)preventMultipleEdgesAfterAppLaunch;
- (double)homeGestureSwipeDelay;
- (double)minimumYDistanceForHomeOrAppSwitcher;
@end

@interface SBFHomeGrabberSettings : NSObject
- (BOOL)isEnabled;
- (void)setEnabled:(BOOL)enabled;
@end

@interface CSCombinedListViewController : UIViewController
- (UIEdgeInsets)_listViewDefaultContentInsets;
@end

@interface BSPlatform : NSObject
- (NSInteger)homeButtonType;
@end

@interface SBControlCenterController : NSObject
+ (instancetype)sharedInstance;
- (BOOL)_shouldShowControlCenterFromBottomEdge;
- (BOOL)_canShowControlCenterFromBottomEdge;
- (BOOL)allowGestureForContentBelow:(id)arg1;
- (unsigned long long)presentingEdge;
- (void)presentAnimated:(BOOL)animated;
@end

@interface CSQuickActionsViewController : UIViewController
+ (BOOL)deviceSupportsButtons;
- (BOOL)hasFlashlight;
- (BOOL)hasCamera;
@end

@interface SBLockHardwareButtonActions : NSObject
- (BOOL)disablesHomeButtonForScreenshot;
@end

static BOOL tweakEnabled = YES;
static NSString *const kPrefsPathRootless = @"/var/jb/var/mobile/Library/Preferences/com.ruzzincoder.simplegesturesx.plist";
static NSString *const kPrefsPathLegacy = @"/var/mobile/Library/Preferences/com.ruzzincoder.simplegesturesx.plist";
static CFStringRef const kReloadNotification = CFSTR("com.ruzzincoder.simplegesturesx/ReloadPrefs");

static void loadPrefs(void) {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:kPrefsPathRootless];
    if (!prefs) {
        prefs = [NSDictionary dictionaryWithContentsOfFile:kPrefsPathLegacy];
    }
    id enabledValue = prefs[@"enabled"];
    tweakEnabled = enabledValue ? [enabledValue boolValue] : YES;
}

// 1. Жесты iPhone X без задержки
%hook SBHomeGestureSettings
- (BOOL)isHomeGestureEnabled {
    return tweakEnabled ? YES : %orig;
}

- (void)setHomeGestureEnabled:(BOOL)enabled {
    %orig(tweakEnabled ? YES : enabled);
}

- (double)edgeDistanceToIgnoreForHomeGesture {
    return tweakEnabled ? 0.0 : %orig;
}

- (void)setEdgeDistanceToIgnoreForHomeGesture:(double)dist {
    %orig(tweakEnabled ? 0.0 : dist);
}

- (BOOL)preventMultipleEdgesAfterAppLaunch {
    return tweakEnabled ? NO : %orig;
}

- (double)homeGestureSwipeDelay {
    return tweakEnabled ? 0.0 : %orig;
}

- (double)minimumYDistanceForHomeOrAppSwitcher {
    return tweakEnabled ? 5.0 : %orig;
}
%end

// 2. Отключение Home Grabber через настройки
%hook SBFHomeGrabberSettings
- (BOOL)isEnabled {
    return tweakEnabled ? NO : %orig;
}

- (void)setEnabled:(BOOL)enabled {
    %orig(tweakEnabled ? NO : enabled);
}
%end

// 3. Уведомления на экране блокировки под часами
%hook CSCombinedListViewController
- (UIEdgeInsets)_listViewDefaultContentInsets {
    UIEdgeInsets insets = %orig;
    if (tweakEnabled && insets.top > 240.0) {
        insets.top = 185.0;
    }
    return insets;
}
%end

// 4. Режим экрана без кнопки Home
%hook BSPlatform
- (NSInteger)homeButtonType {
    return tweakEnabled ? 2 : %orig;
}
%end

// 5. Открытие Пункта управления сверху справа вместо снизу
%hook SBControlCenterController
- (BOOL)_shouldShowControlCenterFromBottomEdge {
    return tweakEnabled ? NO : %orig;
}

- (BOOL)_canShowControlCenterFromBottomEdge {
    return tweakEnabled ? NO : %orig;
}

- (BOOL)allowGestureForContentBelow:(id)arg1 {
    return tweakEnabled ? NO : %orig;
}

- (unsigned long long)presentingEdge {
    return tweakEnabled ? UIRectEdgeTop : %orig;
}
%end

// 6. Кнопки фонарика и камеры на экране блокировки
%hook CSQuickActionsViewController
+ (BOOL)deviceSupportsButtons {
    return tweakEnabled ? YES : %orig;
}

- (BOOL)hasFlashlight {
    return tweakEnabled ? YES : %orig;
}

- (BOOL)hasCamera {
    return tweakEnabled ? YES : %orig;
}
%end

// 7. Скриншот кнопками Питание + Громкость вверх
%hook SBLockHardwareButtonActions
- (BOOL)disablesHomeButtonForScreenshot {
    return tweakEnabled ? YES : %orig;
}
%end

static void prefsReloadCallback(CFNotificationCenterRef center,
                              void *observer,
                              CFStringRef name,
                              const void *object,
                              CFDictionaryRef userInfo) {
    loadPrefs();
}

%ctor {
    loadPrefs();
    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        prefsReloadCallback,
        kReloadNotification,
        NULL,
        CFNotificationSuspensionBehaviorCoalesce
    );
    %init;
}
