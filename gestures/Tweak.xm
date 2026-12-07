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

@interface SBFLockScreenDateView : UIView
@end

@interface SBDockView : UIView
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

// 3. Центрируем часы и дату на экране блокировки (убираем сдвиг влево)
%hook SBFLockScreenDateView
- (void)layoutSubviews {
    %orig;
    CGFloat w = [UIScreen mainScreen].bounds.size.width;
    if (self.superview) {
        CGRect f = self.frame;
        f.origin.x = (w - f.size.width) / 2.0;
        if (f.origin.y < 54.0) f.origin.y = 58.0;
        self.frame = f;
    }
}
%end

// 4. Возвращаем уведомления на экране блокировки на штатное место под часами (а не у самого низа)
%hook CSCombinedListViewController
- (UIEdgeInsets)_listViewDefaultContentInsets {
    UIEdgeInsets insets = %orig;
    if (insets.top > 250.0) insets.top = 180.0;
    return insets;
}
%end

// 5. Убираем пилюлю «Поиск» на рабочем столе — возвращаем обычные точки страниц как на iPhone 8
%hook SBRootFolderView
- (BOOL)isSearchPillEnabled {
    return NO;
}
%end

%hook SBHSearchPillView
- (void)didMoveToWindow {
    %orig;
    self.hidden = YES;
    self.alpha = 0.0;
}
%end

// 6. Штатная сетка иконок 4.7" и плоский Dock на всю ширину экрана как на iPhone 8
%hook SBHDefaultIconListLayoutProvider
- (unsigned long long)screenType {
    return 2;
}
%end

%hook SBDockView
- (void)layoutSubviews {
    %orig;
    CGFloat w = [UIScreen mainScreen].bounds.size.width;
    for (UIView *sub in self.subviews) {
        if (sub.frame.size.width > 250.0) {
            CGRect f = sub.frame;
            f.origin.x = 0.0;
            f.size.width = w;
            f.size.height = self.bounds.size.height;
            sub.frame = f;
            sub.layer.cornerRadius = 0.0;
        }
    }
}
%end

// 7. Мгновенные жесты без задержки (обнуляем все таймеры ожидания свайпа)
%hook SBHomeGestureSettings
- (BOOL)isHomeGestureEnabled { return YES; }
- (void)setHomeGestureEnabled:(BOOL)enabled { %orig(YES); }
- (double)edgeDistanceToIgnoreForHomeGesture { return 0.0; }
- (void)setEdgeDistanceToIgnoreForHomeGesture:(double)dist { %orig(0.0); }
- (BOOL)preventMultipleEdgesAfterAppLaunch { return NO; }
- (double)homeGestureSwipeDelay { return 0.0; }
- (double)minimumYDistanceForHomeOrAppSwitcher { return 5.0; }
- (double)cardFlyInDelay { return 0.0; }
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

// 8. Кнопки Фонарика и Камеры внизу экрана блокировки
%hook CSQuickActionsViewController
+ (BOOL)deviceSupportsButtons { return YES; }
- (BOOL)hasFlashlight { return YES; }
- (BOOL)hasCamera { return YES; }
%end

// 9. Нижний отступ только для клавиатуры
%hook UIRemoteKeyboardWindow
- (UIEdgeInsets)safeAreaInsets {
    UIEdgeInsets insets = %orig;
    insets.bottom = 34.0;
    return insets;
}
%end

// 10. Скриншот кнопками Питание + Громкость вверх
%hook SBLockHardwareButtonActions
- (BOOL)disablesHomeButtonForScreenshot { return YES; }
%end
