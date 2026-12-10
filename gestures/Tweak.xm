#import <UIKit/UIKit.h>

@interface SBHomeGestureSettings : NSObject
- (void)setHomeGestureEnabled:(BOOL)enabled;
- (void)setEdgeDistanceToIgnoreForHomeGesture:(double)dist;
@end

@interface SBFHomeGrabberSettings : NSObject
- (void)setEnabled:(BOOL)enabled;
@end

@interface SBFHomeGrabberView : UIView
@end

@interface MTLumaDodgePillView : UIView
@end

@interface MTLumaDodgePillSettings : NSObject
- (void)setHeight:(double)height;
- (void)setMinWidth:(double)width;
- (void)setMaxWidth:(double)width;
@end

@interface CSQuickActionsViewController : UIViewController
+ (BOOL)deviceSupportsButtons;
@end

@interface SBControlCenterController : NSObject
+ (instancetype)sharedInstance;
- (void)presentAnimated:(BOOL)animated;
@end

static BOOL tweakEnabled = YES;

static void loadPrefs(void) {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:@"/var/jb/var/mobile/Library/Preferences/com.ruzzincoder.simplegesturesx.plist"];
    if (!prefs) prefs = [NSDictionary dictionaryWithContentsOfFile:@"/var/mobile/Library/Preferences/com.ruzzincoder.simplegesturesx.plist"];
    tweakEnabled = (prefs && prefs[@"enabled"] != nil) ? [prefs[@"enabled"] boolValue] : YES;
}

// 1. Мгновенные жесты iPhone X без задержки
%hook SBHomeGestureSettings
- (BOOL)isHomeGestureEnabled { return tweakEnabled ? YES : %orig; }
- (void)setHomeGestureEnabled:(BOOL)enabled { %orig(tweakEnabled ? YES : enabled); }
- (double)edgeDistanceToIgnoreForHomeGesture { return tweakEnabled ? 0.0 : %orig; }
- (void)setEdgeDistanceToIgnoreForHomeGesture:(double)dist { %orig(tweakEnabled ? 0.0 : dist); }
- (BOOL)preventMultipleEdgesAfterAppLaunch { return tweakEnabled ? NO : %orig; }
- (double)homeGestureSwipeDelay { return tweakEnabled ? 0.0 : %orig; }
- (double)minimumYDistanceForHomeOrAppSwitcher { return tweakEnabled ? 5.0 : %orig; }
%end

%hook UIViewController
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures {
    return tweakEnabled ? UIRectEdgeNone : %orig;
}
%end

// 2. Полное скрытие нижней полоски (Home Bar) везде
%hook SBFHomeGrabberSettings
- (BOOL)isEnabled { return tweakEnabled ? NO : %orig; }
- (void)setEnabled:(BOOL)enabled { %orig(tweakEnabled ? NO : enabled); }
%end

%hook SBFHomeGrabberView
- (void)layoutSubviews {
    %orig;
    if (tweakEnabled) {
        self.hidden = YES;
        self.alpha = 0.0;
    }
}
%end

%hook MTLumaDodgePillView
- (void)didMoveToWindow {
    %orig;
    if (tweakEnabled) {
        self.hidden = YES;
        self.alpha = 0.0;
    }
}

- (void)setAlpha:(CGFloat)alpha {
    %orig(tweakEnabled ? 0.0 : alpha);
}

- (void)setHidden:(BOOL)hidden {
    %orig(tweakEnabled ? YES : hidden);
}
%end

%hook MTLumaDodgePillSettings
- (double)height { return tweakEnabled ? 0.0 : %orig; }
- (void)setHeight:(double)height { %orig(tweakEnabled ? 0.0 : height); }
- (double)minWidth { return tweakEnabled ? 0.0 : %orig; }
- (void)setMinWidth:(double)width { %orig(tweakEnabled ? 0.0 : width); }
- (double)maxWidth { return tweakEnabled ? 0.0 : %orig; }
- (void)setMaxWidth:(double)width { %orig(tweakEnabled ? 0.0 : width); }
%end

// 3. Уведомления на экране блокировки наверху под часами
%hook CSCombinedListViewController
- (UIEdgeInsets)_listViewDefaultContentInsets {
    UIEdgeInsets insets = %orig;
    if (tweakEnabled && insets.top > 240.0) {
        insets.top = 185.0;
    }
    return insets;
}
%end

// 4. Режим экрана без кнопки Home (переносит шторку в верхний правый угол без Safe Mode)
%hook BSPlatform
- (NSInteger)homeButtonType {
    return tweakEnabled ? 2 : %orig;
}
%end

// 5. Блокировка открытия Пункта управления снизу и вызов сверху справа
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

%hook SBSystemGestureManager
- (BOOL)isGestureWithTypeAllowed:(unsigned long long)type {
    if (tweakEnabled && (type >= 14 && type <= 18)) {
        return NO;
    }
    return %orig;
}
%end

// 6. Кнопки Фонарика и Камеры внизу экрана блокировки
%hook CSQuickActionsViewController
+ (BOOL)deviceSupportsButtons { return tweakEnabled ? YES : %orig; }
- (BOOL)hasFlashlight { return tweakEnabled ? YES : %orig; }
- (BOOL)hasCamera { return tweakEnabled ? YES : %orig; }
%end

// 7. Скриншот кнопками Питание + Громкость вверх
%hook SBLockHardwareButtonActions
- (BOOL)disablesHomeButtonForScreenshot { return tweakEnabled ? YES : %orig; }
%end

%ctor {
    loadPrefs();
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, (CFNotificationCallback)loadPrefs, CFSTR("com.ruzzincoder.simplegesturesx/ReloadPrefs"), NULL, CFNotificationSuspensionBehaviorCoalesce);
    %init;
}
