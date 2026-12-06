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
static UIImageView *islandLock = nil;
static UIVisualEffectView *faceOverlay = nil;
static BOOL unlocked = NO;
static NSTimeInterval lastPrompt = 0;

static UIImage *getLockImg(NSString *name) {
    return [UIImage systemImageNamed:name withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:12.5 weight:UIImageSymbolWeightSemibold]];
}

@interface SPLTap : NSObject
+ (void)tap;
@end
@implementation SPLTap
+ (void)tap {
    if (unlocked || !islandLock) return;
    [UIView animateWithDuration:0.15 animations:^{
        islandLock.transform = CGAffineTransformMakeScale(1.3, 1.3);
    } completion:^(BOOL f) {
        [UIView animateWithDuration:0.35 delay:0 usingSpringWithDamping:0.45 initialSpringVelocity:0.8 options:0 animations:^{
            islandLock.transform = CGAffineTransformIdentity;
        } completion:nil];
    }];
}
@end

// Окно максимального уровня (1000000.0) — лежит строго поверх черной пилюли VisibleIsland
static void setupVisibleIslandLock(UIWindowScene *scene) {
    CGFloat w = [UIScreen mainScreen].bounds.size.width;
    // Координаты точно по пилюле VisibleIsland на iPhone 7/8 (центр, Y = 14 pt)
    CGRect f = CGRectMake((w - 118.0) / 2.0, 14.0, 118.0, 28.0);
    if (!islandWin) {
        islandWin = scene ? [[UIWindow alloc] initWithWindowScene:scene] : [[UIWindow alloc] initWithFrame:f];
        islandWin.frame = f;
        islandWin.windowLevel = 1000000.0;
        islandWin.backgroundColor = [UIColor clearColor];
        UIViewController *vc = [[UIViewController alloc] init];
        vc.view.backgroundColor = [UIColor clearColor];
        islandWin.rootViewController = vc;
        
        // Белый замочек внутри правой части пилюли VisibleIsland
        islandLock = [[UIImageView alloc] initWithFrame:CGRectMake(118.0 - 22.0, 6.0, 16.0, 16.0)];
        islandLock.image = getLockImg(@"lock.fill");
        islandLock.tintColor = [UIColor whiteColor];
        islandLock.contentMode = UIViewContentModeScaleAspectFit;
        [vc.view addSubview:islandLock];
        
        [vc.view addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[SPLTap class] action:@selector(tap)]];
    }
    if (!unlocked) {
        islandWin.hidden = NO;
        [islandWin makeKeyAndVisible];
        islandLock.hidden = NO;
        islandLock.image = getLockImg(@"lock.fill");
        islandLock.tintColor = [UIColor whiteColor];
        islandLock.alpha = 1.0;
        islandLock.transform = CGAffineTransformIdentity;
    }
}

static void playUnlockAndHideIsland(void) {
    if (!islandWin || unlocked) return;
    unlocked = YES;
    islandLock.image = getLockImg(@"lock.open.fill");
    islandLock.tintColor = [UIColor systemGreenColor];
    [UIView animateWithDuration:0.18 animations:^{
        islandLock.transform = CGAffineTransformMakeScale(1.25, 1.25);
    } completion:^(BOOL f) {
        [UIView animateWithDuration:0.25 delay:0.08 options:0 animations:^{
            islandLock.transform = CGAffineTransformMakeScale(0.3, 0.3);
            islandLock.alpha = 0.0;
        } completion:^(BOOL f2) {
            islandWin.hidden = YES;
            islandLock.transform = CGAffineTransformIdentity;
        }];
    }];
}

static void showFaceID(UIView *v) {
    if (!v || CACurrentMediaTime() - lastPrompt < 1.2) return;
    lastPrompt = CACurrentMediaTime();
    [faceOverlay removeFromSuperview];
    faceOverlay = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark]];
    faceOverlay.frame = v.bounds; faceOverlay.autoresizingMask = 18;
    UIImageView *ico = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"faceid" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:44 weight:UIImageSymbolWeightRegular]]];
    ico.tintColor = [UIColor whiteColor];
    UILabel *lbl = [[UILabel alloc] init];
    lbl.text = @"Face ID"; lbl.textColor = [UIColor whiteColor]; lbl.font = [UIFont systemFontOfSize:22 weight:UIFontWeightSemibold];
    UIStackView *st = [[UIStackView alloc] initWithArrangedSubviews:@[ico, lbl]];
    st.axis = UILayoutConstraintAxisVertical; st.alignment = UIStackViewAlignmentCenter; st.spacing = 12; st.translatesAutoresizingMaskIntoConstraints = NO;
    [faceOverlay.contentView addSubview:st];
    [NSLayoutConstraint activateConstraints:@[
        [st.centerXAnchor constraintEqualToAnchor:faceOverlay.contentView.centerXAnchor],
        [st.centerYAnchor constraintEqualToAnchor:faceOverlay.contentView.centerYAnchor constant:-30]
    ]];
    [v addSubview:faceOverlay];
    CAKeyframeAnimation *sh = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.x"];
    sh.values = @[@0, @-6, @6, @-5, @5, @0]; sh.duration = 0.38; sh.beginTime = CACurrentMediaTime() + 0.35;
    [st.layer addAnimation:sh forKey:@"s"];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.9 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [UIView animateWithDuration:0.2 animations:^{ faceOverlay.alpha = 0; } completion:^(BOOL f) { [faceOverlay removeFromSuperview]; }];
    });
}

%hook SBFLockScreenDateView
- (void)didMoveToWindow { %orig; if (self.window) { unlocked = NO; setupVisibleIslandLock(self.window.windowScene); } }
%end

%hook CSCoverSheetViewController
- (void)viewWillDisappear:(BOOL)a { %orig; playUnlockAndHideIsland(); }
- (void)viewDidDisappear:(BOOL)a { %orig; unlocked = YES; if (islandWin) islandWin.hidden = YES; }
%end

%hook CSPasscodeViewController
- (void)viewWillAppear:(BOOL)a { %orig; if (!unlocked) showFaceID(self.view); }
%end

%hook SBUIPasscodeLockViewWithKeypad
- (void)didMoveToWindow { %orig; if (self.window && !unlocked) showFaceID(self); }
%end

// Замена "Touch ID" на "Face ID" в заголовке код-пароля
%hook UILabel
- (void)setText:(NSString *)t {
    if (t && [t containsString:@"Touch ID"] && [t containsString:@"код"]) {
        t = [t stringByReplacingOccurrencesOfString:@"Touch ID" withString:@"Face ID"];
    }
    %orig(t);
}
%end

%hook SBLockScreenManager
- (void)_finishUIUnlockFromSource:(int)s withOptions:(id)o { playUnlockAndHideIsland(); %orig; }
- (void)lockUIFromSource:(int)s withOptions:(id)o { %orig; unlocked = NO; setupVisibleIslandLock(nil); }
%end
