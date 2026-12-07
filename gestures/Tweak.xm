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

%hook SBFHomeGrabberSettings
- (BOOL)isEnabled { return tweakEnabled ? YES : %orig; }
- (void)setEnabled:(BOOL)enabled { %orig(tweakEnabled ? YES : enabled); }
%end

%hook UIViewController
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures {
    return tweakEnabled ? UIRectEdgeNone : %orig;
}
%end

// 2. Уведомления на экране блокировки наверху под часами (убираем съезд в самый низ экрана)
%hook CSCombinedListViewController
- (UIEdgeInsets)_listViewDefaultContentInsets {
    UIEdgeInsets insets = %orig;
    if (tweakEnabled && insets.top > 240.0) {
        insets.top = 185.0;
    }
    return insets;
}
%end

// 3. Шторка Пункта управления: открывается ТОЛЬКО из правого верхнего угла, снизу полностью заблокирована
%hook SBControlCenterController
- (BOOL)_shouldShowControlCenterFromBottomEdge {
    return tweakEnabled ? NO : %orig;
}
- (BOOL)_shouldAllowControlCenterGesture {
    return tweakEnabled ? YES : %orig;
}
%end

%hook UIScreenEdgePanGestureRecognizer
- (void)setState:(UIGestureRecognizerState)state {
    if (tweakEnabled && state == UIGestureRecognizerStateBegan) {
        // Если тянут снизу вверх и это жест Пункта управления — отменяем его (остаётся только выход домой)
        if (self.edges & UIRectEdgeBottom) {
            NSString *delName = NSStringFromClass([self.delegate class]);
            if (delName && [delName containsString:@"ControlCenter"]) {
                %orig(UIGestureRecognizerStateCancelled);
                return;
            }
        }
        // Если тянут сверху справа — открываем Пункт управления вместо Центра уведомлений
        if (self.edges & UIRectEdgeTop) {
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
    }
    %orig;
}
%end

// 4. Кнопки Фонарика и Камеры внизу экрана блокировки
%hook CSQuickActionsViewController
+ (BOOL)deviceSupportsButtons { return tweakEnabled ? YES : %orig; }
- (BOOL)hasFlashlight { return tweakEnabled ? YES : %orig; }
- (BOOL)hasCamera { return tweakEnabled ? YES : %orig; }
%end

// 5. Скриншот кнопками Питание + Громкость вверх
%hook SBLockHardwareButtonActions
- (BOOL)disablesHomeButtonForScreenshot { return tweakEnabled ? YES : %orig; }
%end

%ctor {
    loadPrefs();
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, (CFNotificationCallback)loadPrefs, CFSTR("com.ruzzincoder.simplegesturesx/ReloadPrefs"), NULL, CFNotificationSuspensionBehaviorCoalesce);
    %init;
}
