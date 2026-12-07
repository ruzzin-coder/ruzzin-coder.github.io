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
static NSTimeInterval lastCCTime = 0;

static void loadPrefs(void) {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:@"/var/jb/var/mobile/Library/Preferences/com.ruzzincoder.simplegesturesx.plist"];
    if (!prefs) prefs = [NSDictionary dictionaryWithContentsOfFile:@"/var/mobile/Library/Preferences/com.ruzzincoder.simplegesturesx.plist"];
    tweakEnabled = (prefs && prefs[@"enabled"] != nil) ? [prefs[@"enabled"] boolValue] : YES;
}

// 1. Мгновенные жесты iPhone X без задержки и БЕЗ сдвига уведомлений (не трогаем medusaCapabilities!)
%hook SBHomeGestureSettings
- (BOOL)isHomeGestureEnabled { return tweakEnabled ? YES : %orig; }
- (void)setHomeGestureEnabled:(BOOL)enabled { %orig(tweakEnabled ? YES : enabled); }
- (double)edgeDistanceToIgnoreForHomeGesture { return tweakEnabled ? 0.0 : %orig; }
- (void)setEdgeDistanceToIgnoreForHomeGesture:(double)dist { %orig(tweakEnabled ? 0.0 : dist); }
- (BOOL)preventMultipleEdgesAfterAppLaunch { return tweakEnabled ? NO : %orig; }
- (double)homeGestureSwipeDelay { return tweakEnabled ? 0.0 : %orig; }
- (double)minimumYDistanceForHomeOrAppSwitcher { return tweakEnabled ? 5.0 : %orig; }
%end

%hook SBFHomeGrabberSettings
- (BOOL)isEnabled { return tweakEnabled ? YES : %orig; }
- (void)setEnabled:(BOOL)enabled { %orig(tweakEnabled ? YES : enabled); }
%end

%hook UIViewController
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures {
    return tweakEnabled ? UIRectEdgeNone : %orig;
}
%end

// 2. Пункт управления из правого верхнего угла + блокировка выезда снизу (без Safe Mode на iOS 15 и 16)
%hook SBControlCenterController
- (BOOL)_shouldShowControlCenterFromBottomEdge {
    return tweakEnabled ? NO : %orig;
}
- (BOOL)_shouldAllowControlCenterGesture {
    return tweakEnabled ? YES : %orig;
}
%end

// Перехватываем верхний свайп в SpringBoard: если тянут справа сверху — открываем Пункт управления вместо шторки уведомлений
%hook UIScreenEdgePanGestureRecognizer
- (void)setState:(UIGestureRecognizerState)state {
    if (tweakEnabled && state == UIGestureRecognizerStateBegan && (self.edges & UIRectEdgeTop)) {
        CGFloat w = [UIScreen mainScreen].bounds.size.width;
        CGPoint loc = [self locationInView:nil];
        if (loc.x > w - 115.0) {
            if (CACurrentMediaTime() - lastCCTime > 0.5) {
                lastCCTime = CACurrentMediaTime();
                Class ccClass = NSClassFromString(@"SBControlCenterController");
                if (ccClass && [ccClass respondsToSelector:@selector(sharedInstance)]) {
                    SBControlCenterController *cc = [ccClass sharedInstance];
                    if (cc && [cc respondsToSelector:@selector(presentAnimated:)]) {
                        dispatch_async(dispatch_get_main_queue(), ^{
                            [cc presentAnimated:YES];
                        });
                    }
                }
            }
            %orig(UIGestureRecognizerStateCancelled);
            return;
        }
    }
    %orig;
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
