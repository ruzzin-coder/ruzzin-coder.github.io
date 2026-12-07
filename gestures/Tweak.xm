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
- (BOOL)isPresented;
@end

static BOOL tweakEnabled = YES;

static void loadPrefs(void) {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:@"/var/jb/var/mobile/Library/Preferences/com.ruzzincoder.simplegesturesx.plist"];
    if (!prefs) prefs = [NSDictionary dictionaryWithContentsOfFile:@"/var/mobile/Library/Preferences/com.ruzzincoder.simplegesturesx.plist"];
    tweakEnabled = (prefs && prefs[@"enabled"] != nil) ? [prefs[@"enabled"] boolValue] : YES;
}

@interface SGXControlCenterGesture : NSObject
+ (void)handleTopRightPan:(UIScreenEdgePanGestureRecognizer *)gr;
@end

@implementation SGXControlCenterGesture
+ (void)handleTopRightPan:(UIScreenEdgePanGestureRecognizer *)gr {
    if (!tweakEnabled || gr.state != UIGestureRecognizerStateBegan) return;
    CGFloat w = [UIScreen mainScreen].bounds.size.width;
    CGPoint loc = [gr locationInView:nil];
    if (loc.x > w - 105.0) {
        Class ccClass = NSClassFromString(@"SBControlCenterController");
        if (ccClass && [ccClass respondsToSelector:@selector(sharedInstance)]) {
            SBControlCenterController *cc = [ccClass sharedInstance];
            if (cc && [cc respondsToSelector:@selector(presentAnimated:)]) {
                [cc presentAnimated:YES];
            }
        }
    }
}
@end

// 1. Безопасное включение жестов iPhone X без задержки (iOS 15 + iOS 16)
%hook SBHomeGestureSettings
- (BOOL)isHomeGestureEnabled { return tweakEnabled ? YES : %orig; }
- (void)setHomeGestureEnabled:(BOOL)enabled { %orig(tweakEnabled ? YES : enabled); }
- (double)edgeDistanceToIgnoreForHomeGesture { return tweakEnabled ? 0.0 : %orig; }
- (void)setEdgeDistanceToIgnoreForHomeGesture:(double)dist { %orig(tweakEnabled ? 0.0 : dist); }
- (BOOL)preventMultipleEdgesAfterAppLaunch { return tweakEnabled ? NO : %orig; }
%end

%hook SBFHomeGrabberSettings
- (BOOL)isEnabled { return tweakEnabled ? YES : %orig; }
- (void)setEnabled:(BOOL)enabled { %orig(tweakEnabled ? YES : enabled); }
%end

%hook SBPlatformController
- (long long)medusaCapabilities { return tweakEnabled ? 2 : %orig; }
%end

// 2. Убираем шторку Пункта управления снизу и переносим её в правый верхний угол
%hook SBControlCenterController
- (BOOL)_shouldShowControlCenterFromBottomEdge {
    return tweakEnabled ? NO : %orig;
}
- (BOOL)_shouldAllowControlCenterGesture {
    return tweakEnabled ? YES : %orig;
}
- (void)loadView {
    %orig;
    static BOOL gestureAdded = NO;
    if (!gestureAdded) {
        gestureAdded = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            UIWindow *keyWin = nil;
            for (UIWindowScene *scene in [UIApplication sharedApplication].connectedScenes) {
                if (scene.activationState == UISceneActivationStateForegroundActive && [scene isKindOfClass:[UIWindowScene class]]) {
                    keyWin = scene.windows.firstObject;
                    break;
                }
            }
            if (keyWin) {
                UIScreenEdgePanGestureRecognizer *pan = [[UIScreenEdgePanGestureRecognizer alloc] initWithTarget:[SGXControlCenterGesture class] action:@selector(handleTopRightPan:)];
                pan.edges = UIRectEdgeTop;
                [keyWin addGestureRecognizer:pan];
            }
        });
    }
}
%end

// 3. Разблокировка свайпом снизу вверх на экране блокировки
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
