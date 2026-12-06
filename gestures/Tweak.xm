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
- (void)setAutoHideTime:(double)time;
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

// 2. Мгновенные жесты без задержки срабатывания у нижнего края
%hook SBHomeGestureSettings
- (BOOL)isHomeGestureEnabled { return YES; }
- (void)setHomeGestureEnabled:(BOOL)enabled { %orig(YES); }
- (double)edgeDistanceToIgnoreForHomeGesture { return 0.0; }
- (void)setEdgeDistanceToIgnoreForHomeGesture:(double)dist { %orig(0.0); }
- (BOOL)preventMultipleEdgesAfterAppLaunch { return NO; }
%end

%hook SBFHomeGrabberSettings
- (BOOL)isEnabled { return YES; }
- (void)setEnabled:(BOOL)enabled { %orig(YES); }
%end

%hook SBPlatformController
- (long long)medusaCapabilities { return 2; }
%end

// Отключаем задержку первого свайпа в полноэкранных приложениях
%hook UIViewController
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures {
    return UIRectEdgeNone;
}
%end

// 3. Полное удаление красной полосы rdar:45025538 наверху экрана
%hook _UIStatusBarRadarItem
- (id)viewForIdentifier:(id)identifier {
    return nil;
}
%end

%hook UILabel
- (void)didMoveToWindow {
    %orig;
    if (self.text && [self.text containsString:@"rdar:"]) {
        self.hidden = YES;
        if (self.superview && self.superview.frame.size.height <= 40.0) {
            self.superview.hidden = YES;
        }
    }
}
%end

// 4. Кнопки Фонарика и Камеры внизу экрана блокировки
%hook CSQuickActionsViewController
+ (BOOL)deviceSupportsButtons { return YES; }
- (BOOL)hasFlashlight { return YES; }
- (BOOL)hasCamera { return YES; }
%end

// 5. Нижний отступ клавиатуры и Home Bar в приложениях
%hook UIRemoteKeyboardWindow
- (UIEdgeInsets)safeAreaInsets {
    UIEdgeInsets insets = %orig;
    insets.bottom = 34.0;
    return insets;
}
%end

%hook UIWindow
- (UIEdgeInsets)safeAreaInsets {
    UIEdgeInsets insets = %orig;
    if (insets.bottom < 20.0 && [UIScreen mainScreen].bounds.size.height == 667.0) {
        insets.bottom = 20.0;
    }
    return insets;
}
%end

// 6. Скриншот кнопками Питание + Громкость вверх
%hook SBLockHardwareButtonActions
- (BOOL)disablesHomeButtonForScreenshot { return YES; }
%end
