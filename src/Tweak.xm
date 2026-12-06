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

static UIImageView *lockView = nil;
static UIWindow *islandWin = nil;
static UIView *pillView = nil;
static UIVisualEffectView *faceOverlay = nil;
static BOOL unlocked = NO;
static NSTimeInterval lastPrompt = 0;

static UIImage *getLockImg(NSString *name) {
    return [UIImage systemImageNamed:name withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:14.5 weight:UIImageSymbolWeightSemibold]];
}

@interface SPLTap : NSObject
+ (void)tap;
@end
@implementation SPLTap
+ (void)tap {
    if (unlocked) return;
    [UIView animateWithDuration:0.15 animations:^{ lockView.transform = CGAffineTransformMakeScale(1.28, 1.28); }
    completion:^(BOOL f) { [UIView animateWithDuration:0.3 animations:^{ lockView.transform = CGAffineTransformIdentity; }]; }];
    pillView.alpha = 0; pillView.hidden = NO;
    [UIView animateWithDuration:0.2 animations:^{ pillView.alpha = 1; pillView.transform = CGAffineTransformMakeScale(1.12, 1.18); }
    completion:^(BOOL f) { [UIView animateWithDuration:0.25 animations:^{ pillView.alpha = 0; pillView.transform = CGAffineTransformIdentity; }
    completion:^(BOOL f) { pillView.hidden = YES; }]; }];
}
@end

static void setupIsland(UIWindowScene *scene) {
    if (islandWin) return;
    CGFloat w = [UIScreen mainScreen].bounds.size.width;
    CGRect f = CGRectMake((w - 122.0) / 2.0, 10.0, 122.0, 32.0);
    islandWin = scene ? [[UIWindow alloc] initWithWindowScene:scene] : [[UIWindow alloc] initWithFrame:f];
    islandWin.frame = f;
    islandWin.windowLevel = UIWindowLevelAlert + 50.0;
    islandWin.backgroundColor = [UIColor clearColor];
    UIViewController *vc = [[UIViewController alloc] init];
    vc.view.backgroundColor = [UIColor clearColor];
    islandWin.rootViewController = vc;
    pillView = [[UIView alloc] initWithFrame:vc.view.bounds];
    pillView.backgroundColor = [UIColor blackColor];
    pillView.layer.cornerRadius = 16.0;
    pillView.layer.borderWidth = 1.5;
    pillView.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.75].CGColor;
    pillView.hidden = YES;
    [vc.view addSubview:pillView];
    [vc.view addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:[SPLTap class] action:@selector(tap)]];
    islandWin.hidden = NO;
}

static void updateLock(UIView *dateView) {
    if (!dateView || !dateView.superview) return;
    if (dateView.window && dateView.window.windowScene) setupIsland(dateView.window.windowScene);
    if (!lockView) {
        lockView = [[UIImageView alloc] initWithImage:getLockImg(@"lock.fill")];
        lockView.tintColor = [UIColor whiteColor];
        lockView.contentMode = UIViewContentModeScaleAspectFit;
        lockView.layer.shadowOpacity = 0.55;
        lockView.layer.shadowRadius = 2.0;
        lockView.layer.shadowOffset = CGSizeMake(0, 1);
    }
    if (lockView.superview != dateView.superview) {
        [lockView removeFromSuperview];
        [dateView.superview addSubview:lockView];
    }
    if (!unlocked) {
        CGFloat w = [UIScreen mainScreen].bounds.size.width;
        lockView.transform = CGAffineTransformIdentity;
        lockView.frame = CGRectMake((w - 18.0) / 2.0, 46.0, 18.0, 18.0);
        lockView.alpha = 1.0;
        lockView.hidden = NO;
        if (islandWin) islandWin.hidden = NO;
    }
}

static void showFaceID(UIView *v) {
    if (!v || CACurrentMediaTime() - lastPrompt < 1.2) return;
    lastPrompt = CACurrentMediaTime();
    [faceOverlay removeFromSuperview];
    faceOverlay = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark]];
    faceOverlay.frame = v.bounds;
    faceOverlay.autoresizingMask = 18;
    UIImageView *ico = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"faceid" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:44 weight:UIImageSymbolWeightRegular]]];
    ico.tintColor = [UIColor whiteColor];
    UILabel *lbl = [[UILabel alloc] init];
    lbl.text = @"Face ID"; lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont systemFontOfSize:22 weight:UIFontWeightSemibold];
    UIStackView *st = [[UIStackView alloc] initWithArrangedSubviews:@[ico, lbl]];
    st.axis = UILayoutConstraintAxisVertical; st.alignment = UIStackViewAlignmentCenter; st.spacing = 12;
    st.translatesAutoresizingMaskIntoConstraints = NO;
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
- (void)layoutSubviews { %orig; updateLock(self); }
- (void)didMoveToWindow { %orig; if (self.window) { unlocked = NO; lockView.image = getLockImg(@"lock.fill"); updateLock(self); } }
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
    if (lockView && !unlocked) {
        unlocked = YES; lockView.image = getLockImg(@"lock.open.fill");
        pillView.alpha = 1; pillView.hidden = NO;
        [UIView animateWithDuration:0.35 animations:^{
            lockView.transform = CGAffineTransformConcat(CGAffineTransformMakeScale(0.3, 0.3), CGAffineTransformMakeTranslation(0, -24));
            lockView.alpha = 0; pillView.transform = CGAffineTransformMakeScale(1.18, 1.22); pillView.alpha = 0;
        } completion:^(BOOL f) { lockView.hidden = YES; pillView.hidden = YES; pillView.transform = CGAffineTransformIdentity; islandWin.hidden = YES; }];
    }
    %orig;
}
- (void)lockUIFromSource:(int)s withOptions:(id)o {
    %orig; unlocked = NO; islandWin.hidden = NO;
    if (lockView) { lockView.image = getLockImg(@"lock.fill"); lockView.transform = CGAffineTransformIdentity; lockView.alpha = 1; lockView.hidden = NO; }
}
%end
