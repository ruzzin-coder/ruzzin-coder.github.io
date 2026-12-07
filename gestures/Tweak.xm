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

// 1. Включаем навигацию жестами iPhone X и Пункт управления из правого верхнего угла
%hook BSPlatform
- (NSInteger)homeButtonType {
    return 2;
}
%end

// 2. Классический статус-бар iPhone 7/8 (оператор слева, часы по центру, батарея справа)
%hook _UIStatusBarVisualProvider_iOS
+ (Class)visualProviderSubclassForScreen:(id)screen visualProviderInfo:(id)info {
    Class legacyClass = NSClassFromString(@"_UIStatusBarVisualProvider_LegacyPhone");
    if (legacyClass) return legacyClass;
    return %orig;
}
%end

// 3. Точная сетка иконок и виджетов для 4.7" экрана iPhone 7 / 8 (screenType = 2)
%hook SBHDefaultIconListLayoutProvider
- (unsigned long long)screenType {
    return 2;
}
%end

// Отключаем плавающий закруглённый Dock от iPhone X — возвращаем плоский Dock как на 1-м скриншоте
%hook SBFloatingDockController
+ (BOOL)isFloatingDockSupported {
    return NO;
}
%end

%hook SBDockView
- (void)layoutSubviews {
    %orig;
    for (UIView *sub in self.subviews) {
        if (sub.layer.cornerRadius > 15.0) {
            sub.layer.cornerRadius = 0.0;
        }
    }
}
%end

// 4. Мгновенные жесты без задержки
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

// 5. Кнопки Фонарика и Камеры внизу экрана блокировки
%hook CSQuickActionsViewController
+ (BOOL)deviceSupportsButtons { return YES; }
- (BOOL)hasFlashlight { return YES; }
- (BOOL)hasCamera { return YES; }
%end

// 6. Нижний отступ клавиатуры
%hook UIRemoteKeyboardWindow
- (UIEdgeInsets)safeAreaInsets {
    UIEdgeInsets insets = %orig;
    insets.bottom = 34.0;
    return insets;
}
%end

// 7. Скриншот кнопками Питание + Громкость вверх
%hook SBLockHardwareButtonActions
- (BOOL)disablesHomeButtonForScreenshot { return YES; }
%end
