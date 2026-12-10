#import <UIKit/UIKit.h>

@interface SBHomeGestureSettings : NSObject
- (void)setHomeGestureEnabled:(BOOL)enabled;
- (void)setEdgeDistanceToIgnoreForHomeGesture:(double)dist;
@end

@interface SBFHomeGrabberSettings : NSObject
- (void)setEnabled:(BOOL)enabled;
@end

@interface MTLumaDodgePillView : UIView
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
    NSString *path = @"/var/jb/var/mobile/Library/Preferences/com.ruzzincoder.simplegesturesx.plist";
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:path];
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

// 2. Скрытие полоски (Home Bar) без возврата nil из init
%hook SBFHomeGrabberSettings
- (BOOL)isEnabled { return tweakEnabled ? NO : %orig; }
- (void)setEnabled:(BOOL)enabled { %orig(tweakEnabled ? NO : enabled); }
%end

%hook MTLumaDodgePillView
- (instancetype)initWithFrame:(CGRect)frame {
    self = %orig;
    if (self && tweakEnabled) {
        self.hidden = YES;
        self.alpha = 0.0;
    }
    return self;
}
- (instancetype)initWithFrame:(CGRect)frame settings:(id)settings {
    self = %orig;
    if (self && tweakEnabled) {
        self.hidden = YES;
        self.alpha = 0.0;
    }
    return self;
}
- (instancetype)initWithFrame:(CGRect)frame settings:(id)settings graphicsQuality:(long long)quality {
    self = %orig;
    if (self && tweakEnabled) {
        self.hidden = YES;
        self.alpha = 0.0;
    }
    return self;
}
- (void)setHidden:(BOOL)hidden {
    %orig(tweakEnabled ? YES : hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    %orig(tweakEnabled ? 0.0 : alpha);
}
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

// 4. Режим экрана без кнопки Home (переносит шторку в верхний правый угол)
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
