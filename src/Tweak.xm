#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

@interface SBFLockScreenDateView : UIView
@end
@interface CSPasscodeViewController : UIViewController
@end
@interface SBUIPasscodeLockViewBase : UIView
- (void)updateStatusText:(NSString *)text subtitle:(NSString *)subtitle animated:(BOOL)animated;
@end
@interface SBUIPasscodeLockViewWithKeypad : SBUIPasscodeLockViewBase
@end

static UIWindow *islandWin = nil;
static UIView *pillView = nil;
static UIImageView *islandLock = nil;
static UIVisualEffectView *faceOverlay = nil;
static BOOL unlocked = NO;
static NSTimeInterval lastPrompt = 0;

static UIImage *getLockImg(NSString *name) {
    return [UIImage systemImageNamed:name withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:13.0 weight:UIImageSymbolWeightSemibold]];
}

@interface SPLTap : NSObject
+ (void)tap;
@end
@implementation SPLTap
+ (void)tap {
    if (unlocked || !pillView) return;
    [UIView animateWithDuration:0.15 animations:^{
        pillView.transform = CGAffineTransformMakeScale(1.08, 1.12);
        islandLock.transform = CGAffineTransformMakeScale(1.25, 1.25);
    } completion:^(BOOL f) {
        [UIView animateWithDuration:0.35 delay:0 usingSpringWithDamping:0.45 initialSpringVelocity:0.8 options:0 animations:^{
            pillView.transform = CGAffineTransformIdentity;
            islandLock.transform = CGAffineTransformIdentity;
        } completion:nil];
    }];
}
@end

static void setupVisibleIslandLock(UIWindowScene *scene) {
    CGFloat w = [UIScreen mainScreen].bounds.size.width;
    CGRect f = CGRectMake((w - 148.0) / 2.0, 10.0, 148.0, 30.0);
    if (!islandWin) {
        islandWin = scene ? [[UIWindow alloc] initWithWindowScene:scene] : [[UIWindow alloc] initWithFrame:f];
        islandWin.frame = f;
        islandWin.windowLevel = UIWindowLevelAlert + 100.0;
        islandWin.backgroundColor = [UIColor clearColor];
        UIViewController *vc = [[UIViewController alloc] init];
        vc.view.backgroundColor = [UIColor clearColor];
        islandWin.rootViewController = vc;
        pillView = [[UIView alloc] initWithFrame:vc.view.bounds];
        pillView.backgroundColor = [UIColor blackColor];
        pillView.layer.cornerRadius = 15.0;
        [vc.view addSubview:pillView];
        islandLock = [[UIImageView alloc] initWithFrame:CGRectMake(148.0 - 26.0, 6.0, 18.0, 18.0)];
        islandLock.image = getLockImg(@"lock.fill");
        islandLock.tintColor = [UIColor whiteColor];
        islandLock.contentMode = UIViewContentModeScaleAspectFit;
        [pillView addSubview:islandLock];
        [vc.view addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[SPLTap class] action:@selector(tap)]];
    }
    if (!unlocked) {
        islandWin.hidden = NO; pillView.hidden = NO; pillView.alpha = 1.0; pillView.transform = CGAffineTransformIdentity;
        islandLock.image = getLockImg(@"lock.fill"); islandLock.tintColor = [UIColor whiteColor]; islandLock.alpha = 1.0; islandLock.transform = CGAffineTransformIdentity;
    }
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

%hook CSPasscodeViewController
- (void)viewWillAppear:(BOOL)a { %orig; if (!unlocked) showFaceID(self.view); }
%end

%hook SBUIPasscodeLockViewWithKeypad
- (void)didMoveToWindow { %orig; if (self.window && !unlocked) showFaceID(self); }
%end

%hook SBUIPasscodeLockViewBase
- (void)updateStatusText:(NSString *)t subtitle:(NSString *)s animated:(BOOL)a {
    if ([t containsString:@"Touch ID"]) t = [t stringByReplacingOccurrencesOfString:@"Touch ID" withString:@"Face ID"];
    %orig(t, s, a);
}
%end

%hook SBLockScreenManager
- (void)_finishUIUnlockFromSource:(int)s withOptions:(id)o {
    if (islandWin && !unlocked) {
        unlocked = YES;
        islandLock.image = getLockImg(@"lock.open.fill");
        islandLock.tintColor = [UIColor systemGreenColor];
        [UIView animateWithDuration:0.22 animations:^{ islandLock.transform = CGAffineTransformMakeScale(1.2, 1.2); }
        completion:^(BOOL f) {
            [UIView animateWithDuration:0.3 delay:0.15 options:0 animations:^{
                pillView.transform = CGAffineTransformMakeScale(0.78, 0.92); pillView.alpha = 0.0; islandLock.alpha = 0.0;
            } completion:^(BOOL f2) { islandWin.hidden = YES; pillView.transform = CGAffineTransformIdentity; }];
        }];
    }
    %orig;
}
- (void)lockUIFromSource:(int)s withOptions:(id)o { %orig; unlocked = NO; setupVisibleIslandLock(nil); }
%end
