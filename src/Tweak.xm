#import <UIKit/UIKit.h>

@interface SBUIProudLockContainerViewController : UIViewController
- (void)setAuthenticated:(BOOL)authenticated;
@end

@interface SBUIProudLockIconView : UIView
- (void)setState:(NSInteger)state animated:(BOOL)animated completion:(id)completion;
@end

// 1. Включаем режим замка Face ID (Pearl) вместо Touch ID (Mesa)
%hook SBUIPasscodeBiometricResource
- (BOOL)hasPearlSupport {
    return YES;
}
- (BOOL)hasMesaSupport {
    return NO;
}
%end

// 2. Разрешаем показ замка на экране блокировки iOS 16
%hook CSCombinedListViewController
- (BOOL)_shouldShowProudLock {
    return YES;
}
%end

%hook CSCoverSheetViewController
- (BOOL)_shouldShowProudLock {
    return YES;
}
%end

// 3. Размещаем замок точно под Dynamic Island и центрируем по ширине экрана
%hook SBUIProudLockContainerViewController
- (void)viewDidLoad {
    %orig;
    self.view.hidden = NO;
    self.view.alpha = 1.0;
}

- (void)viewDidLayoutSubviews {
    %orig;
    self.view.hidden = NO;
    self.view.alpha = 1.0;
    
    CGFloat screenWidth = [UIScreen mainScreen].bounds.size.width;
    CGRect frame = self.view.frame;
    if (frame.size.width == 0 || frame.size.height == 0) {
        frame.size = CGSizeMake(40, 40);
    }
    // Ставим замок ровно по центру под пилюлей Dynamic Island (44 pt от верха)
    frame.origin.x = (screenWidth - frame.size.width) / 2.0;
    frame.origin.y = 44.0;
    self.view.frame = frame;
}

// 4. Анимация при разблокировке: замок открывается и уезжает вверх в Dynamic Island
- (void)setAuthenticated:(BOOL)authenticated {
    %orig;
    if (authenticated) {
        [UIView animateWithDuration:0.35 delay:0.15 options:UIViewAnimationOptionCurveEaseInOut animations:^{
            self.view.transform = CGAffineTransformMakeTranslation(0, -22.0);
            self.view.alpha = 0.0;
        } completion:nil];
    } else {
        self.view.transform = CGAffineTransformIdentity;
        self.view.alpha = 1.0;
    }
}
%end

// 5. Гарантируем видимость самой иконки замка
%hook SBUIProudLockIconView
- (void)layoutSubviews {
    %orig;
    self.hidden = NO;
    self.alpha = 1.0;
}
%end

