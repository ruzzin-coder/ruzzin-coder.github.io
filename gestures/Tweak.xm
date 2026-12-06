#import <UIKit/UIKit.h>

@interface BSPlatform : NSObject
- (NSInteger)homeButtonType;
@end

@interface SBHomeGestureSettings : NSObject
- (void)setHomeGestureEnabled:(BOOL)enabled;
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

// 1. Главный переключатель типа устройства в iOS 15/16 (2 = без кнопки Home, навигация жестами)
%hook BSPlatform
- (NSInteger)homeButtonType {
    return 2;
}
%end

// 2. Включение системных жестов и полоски Home Bar
%hook SBHomeGestureSettings
- (BOOL)isHomeGestureEnabled { return YES; }
- (void)setHomeGestureEnabled:(BOOL)enabled { %orig(YES); }
%end

%hook SBFHomeGrabberSettings
- (BOOL)isEnabled { return YES; }
- (void)setEnabled:(BOOL)enabled { %orig(YES); }
%end

%hook SBPlatformController
- (long long)medusaCapabilities { return 2; }
%end

// 3. Разблокировка свайпом снизу вверх и кнопки Фонарика/Камеры на экране блокировки
%hook CSQuickActionsViewController
+ (BOOL)deviceSupportsButtons { return YES; }
- (BOOL)hasFlashlight { return YES; }
- (BOOL)hasCamera { return YES; }
%end

// 4. Современный статус-бар iPhone X (часы слева, сеть и батарея справа)
%hook _UIStatusBarVisualProvider_iOS
+ (Class)visualProviderSubclassForScreen:(id)screen visualProviderInfo:(id)info {
    Class splitClass = NSClassFromString(@"_UIStatusBarVisualProvider_Split58");
    if (splitClass) return splitClass;
    return %orig;
}
%end

// 5. Нижний отступ клавиатуры как на iPhone X
%hook UIRemoteKeyboardWindow
- (UIEdgeInsets)safeAreaInsets {
    UIEdgeInsets insets = %orig;
    insets.bottom = 34.0;
    return insets;
}
%end

// 6. Нижний отступ Home Bar в приложениях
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
