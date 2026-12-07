#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

@interface SBFLockScreenDateView : UIView
@end

@interface CSCoverSheetViewController : UIViewController
@end

@interface CSPasscodeViewController : UIViewController
@end

@interface SBUIPasscodeLockViewBase : UIView
- (void)updateStatusText:(NSString *)text subtitle:(NSString *)subtitle animated:(BOOL)animated;
@end

@interface SBUIPasscodeLockViewWithKeypad : SBUIPasscodeLockViewBase
@end

static UIWindow *islandWin = nil;
static UIView *islandPill = nil;
static UIImageView *islandIcon = nil;
static UIVisualEffectView *faceBlurOverlay = nil;
static BOOL isUnlocked = NO;
static NSTimeInterval lastScanTime = 0;

static UIImage *sysIcon(NSString *name, CGFloat pt, UIImageSymbolWeight weight) {
    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:pt weight:weight];
    return [UIImage systemImageNamed:name withConfiguration:cfg];
}

// Создаём окно поверх VisibleIsland (уровень 1000000.0)
static void ensureIslandOverlay(UIWindowScene *scene) {
    CGFloat w = [UIScreen mainScreen].bounds.size.width;
    // Координаты пилюли VisibleIsland по центру вверху (Y = 14 pt, высота 28 pt)
    CGRect pillFrame = CGRectMake((w - 136.0) / 2.0, 14.0, 136.0, 28.0);
    
    if (!islandWin) {
        islandWin = scene ? [[UIWindow alloc] initWithWindowScene:scene] : [[UIWindow alloc] initWithFrame:pillFrame];
        islandWin.frame = pillFrame;
        islandWin.windowLevel = 1000000.0;
        islandWin.backgroundColor = [UIColor clearColor];
        islandWin.userInteractionEnabled = NO;
        
        UIViewController *vc = [[UIViewController alloc] init];
        vc.view.backgroundColor = [UIColor clearColor];
        islandWin.rootViewController = vc;
        
        islandPill = [[UIView alloc] initWithFrame:vc.view.bounds];
        islandPill.backgroundColor = [UIColor clearColor];
        islandPill.layer.cornerRadius = 14.0;
        [vc.view addSubview:islandPill];
        
        // Значок в правой части пилюли VisibleIsland (как на 00:17 видео)
        islandIcon = [[UIImageView alloc] initWithFrame:CGRectMake(136.0 - 24.0, 5.0, 18.0, 18.0)];
        islandIcon.contentMode = UIViewContentModeScaleAspectFit;
        islandIcon.tintColor = [UIColor whiteColor];
        islandIcon.alpha = 0.0;
        [islandPill addSubview:islandIcon];
    }
    islandWin.hidden = NO;
}

// Анимация сканирования Face ID в пилюле острова + надпись Face ID по центру экрана (как на 00:16–00:18)
static void triggerFaceIDScan(UIView *hostView) {
    if (!hostView || isUnlocked || CACurrentMediaTime() - lastScanTime < 1.1) return;
    lastScanTime = CACurrentMediaTime();
    
    ensureIslandOverlay(hostView.window.windowScene);
    
    // 1. Показываем белую иконку Face ID справа в динамическом острове
    islandIcon.image = sysIcon(@"faceid", 13.5, UIImageSymbolWeightSemibold);
    islandIcon.tintColor = [UIColor whiteColor];
    islandIcon.transform = CGAffineTransformMakeScale(0.5, 0.5);
    islandIcon.alpha = 0.0;
    
    [UIView animateWithDuration:0.22 delay:0 usingSpringWithDamping:0.65 initialSpringVelocity:0.8 options:0 animations:^{
        islandIcon.alpha = 1.0;
        islandIcon.transform = CGAffineTransformIdentity;
    } completion:nil];
    
    // Лёгкая пульсация сканирования внутри острова
    CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
    pulse.fromValue = @0.94;
    pulse.toValue = @1.12;
    pulse.duration = 0.35;
    pulse.autoreverses = YES;
    pulse.repeatCount = 2;
    [islandIcon.layer addAnimation:pulse forKey:@"scanPulse"];
    
    // 2. Размытие экрана и надпись «Face ID» по центру перед появлением цифр пароля
    [faceBlurOverlay removeFromSuperview];
    faceBlurOverlay = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark]];
    faceBlurOverlay.frame = hostView.bounds;
    faceBlurOverlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    
    UILabel *lbl = [[UILabel alloc] init];
    lbl.text = @"Face ID";
    lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont systemFontOfSize:21.0 weight:UIFontWeightSemibold];
    lbl.translatesAutoresizingMaskIntoConstraints = NO;
    [faceBlurOverlay.contentView addSubview:lbl];
    
    [NSLayoutConstraint activateConstraints:@[
        [lbl.centerXAnchor constraintEqualToAnchor:faceBlurOverlay.contentView.centerXAnchor],
        [lbl.centerYAnchor constraintEqualToAnchor:faceBlurOverlay.contentView.centerYAnchor constant:-35.0]
    ]];
    
    [hostView addSubview:faceBlurOverlay];
    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.85 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [UIView animateWithDuration:0.22 animations:^{
            faceBlurOverlay.alpha = 0.0;
        } completion:^(BOOL finished) {
            [faceBlurOverlay removeFromSuperview];
        }];
    });
}

// Анимация успешной разблокировки: зелёная галочка в острове (как на 00:22)
static void playSuccessUnlockAnimation(void) {
    if (isUnlocked) return;
    isUnlocked = YES;
    
    if (islandWin && islandIcon) {
        [islandIcon.layer removeAllAnimations];
        islandIcon.image = sysIcon(@"checkmark.circle.fill", 14.5, UIImageSymbolWeightBold);
        islandIcon.tintColor = [UIColor systemGreenColor];
        islandIcon.alpha = 1.0;
        islandIcon.transform = CGAffineTransformMakeScale(0.6, 0.6);
        
        [UIView animateWithDuration:0.22 delay:0 usingSpringWithDamping:0.55 initialSpringVelocity:0.9 options:0 animations:^{
            islandIcon.transform = CGAffineTransformMakeScale(1.18, 1.18);
        } completion:^(BOOL f) {
            [UIView animateWithDuration:0.28 delay:0.18 options:0 animations:^{
                islandIcon.alpha = 0.0;
                islandIcon.transform = CGAffineTransformMakeScale(0.4, 0.4);
            } completion:^(BOOL f2) {
                islandWin.hidden = YES;
                islandIcon.transform = CGAffineTransformIdentity;
            }];
        }];
    }
}

%hook SBFLockScreenDateView
- (void)didMoveToWindow {
    %orig;
    if (self.window) {
        isUnlocked = NO;
        ensureIslandOverlay(self.window.windowScene);
        if (islandIcon) islandIcon.alpha = 0.0;
    }
}
%end

%hook CSPasscodeViewController
- (void)viewWillAppear:(BOOL)animated {
    %orig;
    if (!isUnlocked) triggerFaceIDScan(self.view);
}
%end

%hook SBUIPasscodeLockViewWithKeypad
- (void)didMoveToWindow {
    %orig;
    if (self.window && !isUnlocked) triggerFaceIDScan(self);
}
%end

%hook UILabel
- (void)setText:(NSString *)text {
    if (text && [text containsString:@"Touch ID"] && [text containsString:@"код"]) {
        text = [text stringByReplacingOccurrencesOfString:@"Touch ID" withString:@"Face ID"];
    }
    %orig(text);
}
%end

%hook CSCoverSheetViewController
- (void)viewWillDisappear:(BOOL)animated {
    %orig;
    playSuccessUnlockAnimation();
}
- (void)viewDidDisappear:(BOOL)animated {
    %orig;
    isUnlocked = YES;
    if (islandWin) islandWin.hidden = YES;
}
%end

%hook SBLockScreenManager
- (void)_finishUIUnlockFromSource:(int)source withOptions:(id)options {
    playSuccessUnlockAnimation();
    %orig;
}
- (void)lockUIFromSource:(int)source withOptions:(id)options {
    %orig;
    isUnlocked = NO;
    if (islandIcon) islandIcon.alpha = 0.0;
}
%end
