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

// 1. Включаем навигацию без кнопки Home (жесты iPhone X + Пункт управления сверху справа)
%hook BSPlatform
- (NSInteger)homeButtonType {
    return 2;
}
%end

// 2. Статус-бар в стиле iPad (часы слева, сеть и батарея справа — не вызывает rdar:45025538 на экранах без чёлки!)
%hook _UIStatusBarVisualProvider_iOS
+ (Class)visualProviderSubclassForScreen:(id)screen visualProviderInfo:(id)info {
    Class padClass = NSClassFromString(@"_UIStatusBarVisualProvider_Pad_ForcedNoRegion");
    if (!padClass) padClass = NSClassFromString(@"_UIStatusBarVisualProvider_Pad");
    if (padClass) return padClass;
    return %orig;
}
%end

// 3. Мгновенные жесты HomeGesture1315 без задержки срабатывания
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

// 4. Кнопки Фонарика и Камеры внизу экрана блокировки
%hook CSQuickActionsViewController
+ (BOOL)deviceSupportsButtons { return YES; }
- (BOOL)hasFlashlight { return YES; }
- (BOOL)hasCamera { return YES; }
%end

// 5. Нижний отступ клавиатуры и полоски Home Bar в приложениях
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

// 6. Скриншот кнопками Питание + Громкость вверх (как в HomeGesture1315)
%hook SBLockHardwareButtonActions
- (BOOL)disablesHomeButtonForScreenshot { return YES; }
%end
