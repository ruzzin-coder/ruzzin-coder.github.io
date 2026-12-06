#import <UIKit/UIKit.h>

@interface BSPlatform : NSObject
- (NSInteger)homeButtonType;
@end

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

// 1. Включение навигации жестами без кнопки Home
%hook BSPlatform
- (NSInteger)homeButtonType {
    return 2;
}
%end

// 2. Мгновенные жесты без задержки
%hook SBHomeGestureSettings
- (BOOL)isHomeGestureEnabled { return YES; }
- (void)setHomeGestureEnabled:(BOOL)enabled { %orig(YES); }
- (double)edgeDistanceToIgnoreForHomeGesture { return 0.0; }
- (void)setEdgeDistanceToIgnoreForHomeGesture:(double)dist { %orig(0.0); }
- (BOOL)preventMultipleEdgesAfterAppLaunch { return NO; }
- (double)homeGestureSwipeDelay { return 0.0; }
- (double)minimumYDistanceForHomeOrAppSwitcher { return 10.0; }
%end

%hook SBFHomeGrabberSettings
- (BOOL)isEnabled { return YES; }
- (void)setEnabled:(BOOL)enabled { %orig(YES); }
%end

%hook SBPlatformController
- (long long)medusaCapabilities { return 2; }
%end

%hook UIViewController
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures {
    return UIRectEdgeNone;
}
%end

// 3. Полная блокировка окна и вьюшки красной полосы rdar:45025538
%hook _UIStatusBarRadarView
- (id)initWithFrame:(CGRect)frame { return nil; }
- (void)didMoveToWindow { %orig; self.hidden = YES; self.alpha = 0.0; }
%end

%hook SBStatusBarRadarWindow
- (id)initWithFrame:(CGRect)frame { return nil; }
- (void)setHidden:(BOOL)hidden { %orig(YES); }
%end

%hook UIWindow
- (void)makeKeyAndVisible {
    if ([NSStringFromClass([self class]) containsString:@"Radar"]) {
        self.hidden = YES;
        return;
    }
    %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([NSStringFromClass([self class]) containsString:@"Radar"]) {
        %orig(YES);
        return;
    }
    %orig;
}
- (UIEdgeInsets)safeAreaInsets {
    UIEdgeInsets insets = %orig;
    if (insets.bottom < 20.0 && [UIScreen mainScreen].bounds.size.height == 667.0) {
        insets.bottom = 20.0;
    }
    return insets;
}
%end

// 4. Кнопки Фонарика и Камеры внизу экрана блокировки
%hook CSQuickActionsViewController
+ (BOOL)deviceSupportsButtons { return YES; }
- (BOOL)hasFlashlight { return YES; }
- (BOOL)hasCamera { return YES; }
%end

// 5. Нижний отступ клавиатуры
%hook UIRemoteKeyboardWindow
- (UIEdgeInsets)safeAreaInsets {
    UIEdgeInsets insets = %orig;
    insets.bottom = 34.0;
    return insets;
}
%end

// 6. Скриншот кнопками Питание + Громкость вверх
%hook SBLockHardwareButtonActions
- (BOOL)disablesHomeButtonForScreenshot { return YES; }
%end
