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
- (double)minimumYDistanceForHomeOrAppSwitcher { return tweakEnabled ? 8.0 : %orig; }
%end

%hook SBFHomeGrabberSettings
- (BOOL)isEnabled { return tweakEnabled ? YES : %orig; }
- (void)setEnabled:(BOOL)enabled { %orig(tweakEnabled ? YES : enabled); }
%end

%hook SBPlatformController
- (long long)medusaCapabilities { return tweakEnabled ? 2 : %orig; }
%end

// 2. Пункт управления из правого верхнего угла + блокировка нижнего вызова
%hook SBControlCenterController
- (BOOL)_shouldShowControlCenterFromBottomEdge { return tweakEnabled ? NO : %orig; }
- (BOOL)_shouldAllowControlCenterGesture { return tweakEnabled ? YES : %orig; }
%end

%hook SBSystemGestureManager
- (BOOL)isGestureWithTypeAllowed:(unsigned long long)type {
    if (tweakEnabled && (type == 15 || type == 16)) {
        return NO;
    }
    return %orig;
}
%end

// Надёжный перехват свайпа вниз в правом верхнем углу для открытия Пункта управления
%hook UIWindow
- (void)sendEvent:(UIEvent *)event {
    %orig;
    if (!tweakEnabled || event.type != UIEventTypeTouches) return;
    UITouch *touch = [[event allTouches] anyObject];
    if (touch.phase == UITouchPhaseMoved) {
        CGPoint start = [touch previousLocationInView:self];
        CGPoint curr = [touch locationInView:self];
        CGFloat w = [UIScreen mainScreen].bounds.size.width;
        if (start.x > w - 95.0 && start.y < 38.0 && (curr.y - start.y) > 12.0) {
            SBControlCenterController *cc = [%c(SBControlCenterController) sharedInstance];
            if (cc) [cc presentAnimated:YES];
        }
    }
}
%end

%hook UIViewController
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures {
    return tweakEnabled ? UIRectEdgeNone : %orig;
}
%end

// 3. Кнопки Фонарика и Камеры внизу экрана блокировки (уведомления остаются наверху под часами!)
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
