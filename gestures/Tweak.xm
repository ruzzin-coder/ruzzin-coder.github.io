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

@interface _UIStatusBarVisualProvider_iOS : NSObject
+ (Class)visualProviderSubclassForScreen:(id)screen visualProviderInfo:(id)info;
@end

// 1. Навигация жестами без кнопки Home и Пункт управления сверху справа
%hook BSPlatform
- (NSInteger)homeButtonType {
    return 2;
}
%end

// 2. Возвращаем часы слева, сеть, Wi-Fi и батарею справа (статус-бар iPhone X)
%hook _UIStatusBarVisualProvider_iOS
+ (Class)visualProviderSubclassForScreen:(id)screen visualProviderInfo:(id)info {
    Class splitClass = NSClassFromString(@"_UIStatusBarVisualProvider_Split58");
    if (splitClass) return splitClass;
    return %orig;
}
%end

// 3. Мгновенные жесты без задержки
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

// 4. Удаляем красную подложку и текст rdar:45025538, не трогая часы и батарею
%hook UIView
- (void)layoutSubviews {
    %orig;
    if (self.frame.origin.y <= 15.0 && self.frame.size.width >= 300.0 && self.frame.size.height > 10.0 && self.frame.size.height <= 46.0) {
        if (self.backgroundColor) {
            CGFloat r = 0, g = 0, b = 0, a = 0;
            if ([self.backgroundColor getRed:&r green:&g blue:&b alpha:&a]) {
                if (r > 0.65 && g < 0.4 && b < 0.4 && a > 0.1) {
                    self.backgroundColor = [UIColor clearColor];
                    self.hidden = YES;
                }
            }
        }
    }
}
%end

%hook UILabel
- (void)setText:(NSString *)text {
    %orig;
    if (text && [text containsString:@"rdar:"]) {
        self.hidden = YES;
        if (self.superview) self.superview.hidden = YES;
    }
}
%end

// 5. Кнопки Фонарика и Камеры внизу экрана блокировки
%hook CSQuickActionsViewController
+ (BOOL)deviceSupportsButtons { return YES; }
- (BOOL)hasFlashlight { return YES; }
- (BOOL)hasCamera { return YES; }
%end

// 6. Нижний отступ клавиатуры и Home Bar в приложениях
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

// 7. Скриншот кнопками Питание + Громкость вверх
%hook SBLockHardwareButtonActions
- (BOOL)disablesHomeButtonForScreenshot { return YES; }
%end
