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

// 1. Возвращаем жесты iPhone X и Пункт управления из правого верхнего угла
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

// 3. Скрываем красную полосу rdar:45025538 по тексту и по координатам в самом верху экрана
%hook UILabel
- (void)setText:(NSString *)text {
    %orig;
    if (text && [text containsString:@"rdar:"]) {
        self.hidden = YES;
        self.alpha = 0.0;
        if (self.superview) {
            self.superview.hidden = YES;
            self.superview.alpha = 0.0;
            if (self.superview.superview && self.superview.superview.frame.size.height <= 45.0) {
                self.superview.superview.hidden = YES;
                self.superview.superview.alpha = 0.0;
            }
        }
    }
}
%end

%hook UIView
- (void)setBackgroundColor:(UIColor *)color {
    if (color && self.frame.origin.y == 0 && self.frame.size.width >= 300.0 && self.frame.size.height > 15.0 && self.frame.size.height <= 44.0) {
        CGFloat r = 0, g = 0, b = 0, a = 0;
        if ([color getRed:&r green:&g blue:&b alpha:&a]) {
            if (r > 0.7 && g < 0.35 && b < 0.35) {
                %orig([UIColor clearColor]);
                self.hidden = YES;
                return;
            }
        }
    }
    %orig;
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
