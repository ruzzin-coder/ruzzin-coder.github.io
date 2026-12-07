#import <UIKit/UIKit.h>

@interface SBHomeGestureSettings : NSObject
- (void)setHomeGestureEnabled:(BOOL)enabled;
- (void)setEdgeDistanceToIgnoreForHomeGesture:(double)dist;
@end

@interface SBFHomeGrabberSettings : NSObject
- (void)setEnabled:(BOOL)enabled;
@end

@interface CSQuickActionsViewController : UIViewController
+ (BOOL)deviceSupportsButtons;
@end

static BOOL tweakEnabled = YES;

static void loadPrefs(void) {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:@"/var/jb/var/mobile/Library/Preferences/com.ruzzincoder.simplegesturesx.plist"];
    if (!prefs) prefs = [NSDictionary dictionaryWithContentsOfFile:@"/var/mobile/Library/Preferences/com.ruzzincoder.simplegesturesx.plist"];
    if (prefs && prefs[@"enabled"] != nil) {
        tweakEnabled = [prefs[@"enabled"] boolValue];
    } else {
        tweakEnabled = YES;
    }
}

// 1. Включаем нативные жесты iPhone X без подмены BSPlatform (часы и уведомления остаются на месте!)
%hook SBHomeGestureSettings
- (BOOL)isHomeGestureEnabled { return tweakEnabled ? YES : %orig; }
- (void)setHomeGestureEnabled:(BOOL)enabled { %orig(tweakEnabled ? YES : enabled); }
- (double)edgeDistanceToIgnoreForHomeGesture { return tweakEnabled ? 0.0 : %orig; }
- (void)setEdgeDistanceToIgnoreForHomeGesture:(double)dist { %orig(tweakEnabled ? 0.0 : dist); }
- (BOOL)preventMultipleEdgesAfterAppLaunch { return tweakEnabled ? NO : %orig; }
- (double)homeGestureSwipeDelay { return tweakEnabled ? 0.0 : %orig; }
- (double)minimumYDistanceForHomeOrAppSwitcher { return tweakEnabled ? 8.0 : %orig; }
%end

%hook SBFHomeGrabberSettings
- (BOOL)isEnabled { return tweakEnabled ? YES : %orig; }
- (void)setEnabled:(BOOL)enabled { %orig(tweakEnabled ? YES : enabled); }
%end

%hook SBPlatformController
- (long long)medusaCapabilities { return tweakEnabled ? 2 : %orig; }
%end

// 2. Разблокировка свайпом вверх и Пункт управления из правого верхнего угла (как в HomeGesture1315)
%hook SBControlCenterController
- (BOOL)_shouldShowControlCenterFromBottomEdge { return tweakEnabled ? NO : %orig; }
- (BOOL)isPresentedFromTopRight { return tweakEnabled ? YES : %orig; }
%end

%hook CSCoverSheetViewController
- (BOOL)_hasHomeButton { return tweakEnabled ? NO : %orig; }
%end

%hook SBDashBoardViewController
- (BOOL)_hasHomeButton { return tweakEnabled ? NO : %orig; }
%end

%hook UIViewController
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures {
    return tweakEnabled ? UIRectEdgeNone : %orig;
}
%end

// 3. Кнопки Фонарика и Камеры внизу экрана блокировки
%hook CSQuickActionsViewController
+ (BOOL)deviceSupportsButtons { return tweakEnabled ? YES : %orig; }
- (BOOL)hasFlashlight { return tweakEnabled ? YES : %orig; }
- (BOOL)hasCamera { return tweakEnabled ? YES : %orig; }
%end

// 4. Скриншот кнопками Питание + Громкость вверх
%hook SBLockHardwareButtonActions
- (BOOL)disablesHomeButtonForScreenshot { return tweakEnabled ? YES : %orig; }
%end

%ctor {
    loadPrefs();
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, (CFNotificationCallback)loadPrefs, CFSTR("com.ruzzincoder.simplegesturesx/ReloadPrefs"), NULL, CFNotificationSuspensionBehaviorCoalesce);
    %init;
}
