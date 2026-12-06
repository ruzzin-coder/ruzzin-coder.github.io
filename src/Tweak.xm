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

static UIImageView *proudLockView = nil;
static UIView *islandTapZone = nil;
static UIView *islandGlowView = nil;
static UIVisualEffectView *faceIDOverlay = nil;
static BOOL isUnlocked = NO;
static NSTimeInterval lastFaceIDPromptTime = 0;

static void animateDynamicIslandPulse(void) {
    if (!proudLockView || isUnlocked) return;
    
    [UIView animateWithDuration:0.15 animations:^{
        proudLockView.transform = CGAffineTransformMakeScale(1.25, 1.25);
    } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.35 delay:0 usingSpringWithDamping:0.45 initialSpringVelocity:0.8 options:0 animations:^{
            proudLockView.transform = CGAffineTransformIdentity;
        } completion:nil];
    }];
    
    if (islandGlowView) {
        islandGlowView.alpha = 0.0;
        islandGlowView.transform = CGAffineTransformMakeScale(0.92, 0.92);
        islandGlowView.hidden = NO;
        
        [UIView animateWithDuration:0.22 animations:^{
            islandGlowView.alpha = 0.85;
            islandGlowView.transform = CGAffineTransformMakeScale(1.06, 1.15);
        } completion:^(BOOL finished) {
            [UIView animateWithDuration:0.3 animations:^{
                islandGlowView.alpha = 0.0;
                islandGlowView.transform = CGAffineTransformIdentity;
            } completion:^(BOOL finished) {
                islandGlowView.hidden = YES;
            }];
        }];
    }
}

@interface SPLIslandTapHandler : NSObject
+ (void)handleTap;
@end

@implementation SPLIslandTapHandler
+ (void)handleTap {
    animateDynamicIslandPulse();
}
@end

static void attachProudLockToDateView(UIView *dateView) {
    if (!dateView || !dateView.superview) return;
    UIView *parent = dateView.superview;
    CGFloat screenWidth = [UIScreen mainScreen].bounds.size.width;
    
    if (!islandGlowView) {
        islandGlowView = [[UIView alloc] initWithFrame:CGRectMake((screenWidth - 116.0) / 2.0, 12.0, 116.0, 30.0)];
        islandGlowView.layer.cornerRadius = 15.0;
        islandGlowView.layer.borderWidth = 1.5;
        islandGlowView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.7].CGColor;
        islandGlowView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.14];
        islandGlowView.userInteractionEnabled = NO;
        islandGlowView.hidden = YES;
    }
    if (islandGlowView.superview != parent) {
        [islandGlowView removeFromSuperview];
        [parent addSubview:islandGlowView];
    }
    
    if (!islandTapZone) {
        islandTapZone = [[UIView alloc] initWithFrame:CGRectMake((screenWidth - 130.0) / 2.0, 8.0, 130.0, 38.0)];
        islandTapZone.backgroundColor = [UIColor clearColor];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:[SPLIslandTapHandler class] action:@selector(handleTap)];
        [islandTapZone addGestureRecognizer:tap];
    }
    if (islandTapZone.superview != parent) {
        [islandTapZone removeFromSuperview];
        [parent addSubview:islandTapZone];
    }
    
    if (!proudLockView) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:14.5 weight:UIImageSymbolWeightSemibold];
        UIImage *lockImg = [UIImage systemImageNamed:@"lock.fill" withConfiguration:config];
        
        proudLockView = [[UIImageView alloc] initWithImage:lockImg];
        proudLockView.tintColor = [UIColor whiteColor];
        proudLockView.contentMode = UIViewContentModeScaleAspectFit;
        proudLockView.userInteractionEnabled = NO;
        
        proudLockView.layer.shadowColor = [UIColor blackColor].CGColor;
        proudLockView.layer.shadowOffset = CGSizeMake(0, 1);
        proudLockView.layer.shadowOpacity = 0.55;
        proudLockView.layer.shadowRadius = 2.0;
    }
    
    if (proudLockView.superview != parent) {
        [proudLockView removeFromSuperview];
        [parent addSubview:proudLockView];
    }
    
    [parent bringSubviewToFront:islandTapZone];
    
    if (!isUnlocked) {
        CGFloat lockSize = 18.0;
        CGFloat centerX = screenWidth / 2.0;
        CGFloat topY = 46.0;
        
        proudLockView.transform = CGAffineTransformIdentity;
        proudLockView.frame = CGRectMake(centerX - (lockSize / 2.0), topY, lockSize, lockSize);
        proudLockView.alpha = 1.0;
        proudLockView.hidden = NO;
    }
}

static void triggerFaceIDPromptOnView(UIView *targetView) {
    if (!targetView) return;
    
    NSTimeInterval now = CACurrentMediaTime();
    if (now - lastFaceIDPromptTime < 1.2) return;
    lastFaceIDPromptTime = now;
    
    if (faceIDOverlay) {
        [faceIDOverlay removeFromSuperview];
        faceIDOverlay = nil;
    }
    
    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark];
    faceIDOverlay = [[UIVisualEffectView alloc] initWithEffect:blur];
    faceIDOverlay.frame = targetView.bounds;
    faceIDOverlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    faceIDOverlay.userInteractionEnabled = YES;
    
    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentCenter;
    stack.spacing = 12.0;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    
    UIImageSymbolConfiguration *iconConfig = [UIImageSymbolConfiguration configurationWithPointSize:44 weight:UIImageSymbolWeightRegular];
    UIImageView *faceIcon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"faceid" withConfiguration:iconConfig]];
    faceIcon.tintColor = [UIColor whiteColor];
    
    UILabel *label = [[UILabel alloc] init];
    label.text = @"Face ID";
    label.textColor = [UIColor whiteColor];
    label.font = [UIFont systemFontOfSize:22.0 weight:UIFontWeightSemibold];
    label.textAlignment = NSTextAlignmentCenter;
    
    [stack addArrangedSubview:faceIcon];
    [stack addArrangedSubview:label];
    [faceIDOverlay.contentView addSubview:stack];
    
    [NSLayoutConstraint activateConstraints:@[
        [stack.centerXAnchor constraintEqualToAnchor:faceIDOverlay.contentView.centerXAnchor],
        [stack.centerYAnchor constraintEqualToAnchor:faceIDOverlay.contentView.centerYAnchor constant:-30.0]
    ]];
    
    [targetView addSubview:faceIDOverlay];
    
    CAKeyframeAnimation *shake = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.x"];
    shake.values = @[@0, @-6, @6, @-5, @5, @0];
    shake.duration = 0.38;
    shake.beginTime = CACurrentMediaTime() + 0.35;
    [stack.layer addAnimation:shake forKey:@"shake"];
    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.9 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [UIView animateWithDuration:0.22 animations:^{
            faceIDOverlay.alpha = 0.0;
        } completion:^(BOOL finished) {
            [faceIDOverlay removeFromSuperview];
            faceIDOverlay = nil;
        }];
    });
}

%hook SBFLockScreenDateView
- (void)layoutSubviews {
    %orig;
    attachProudLockToDateView(self);
}

- (void)didMoveToWindow {
    %orig;
    if (self.window) {
        isUnlocked = NO;
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:14.5 weight:UIImageSymbolWeightSemibold];
        proudLockView.image = [UIImage systemImageNamed:@"lock.fill" withConfiguration:config];
        attachProudLockToDateView(self);
    }
}
%end

%hook CSPasscodeViewController
- (void)viewWillAppear:(BOOL)animated {
    %orig;
    if (!isUnlocked) {
        triggerFaceIDPromptOnView(self.view);
    }
}
%end

%hook SBUIPasscodeLockViewWithKeypad
- (void)didMoveToWindow {
    %orig;
    if (self.window && !isUnlocked) {
        triggerFaceIDPromptOnView(self);
    }
}
%end

%hook SBUIPasscodeLockViewBase
- (void)updateStatusText:(NSString *)text subtitle:(NSString *)subtitle animated:(BOOL)animated {
    if ([text containsString:@"Touch ID"]) {
        text = [text stringByReplacingOccurrencesOfString:@"Touch ID" withString:@"Face ID"];
    }
    %orig(text, subtitle, animated);
}
%end

%hook SBLockScreenManager
- (void)_finishUIUnlockFromSource:(int)source withOptions:(id)options {
    if (proudLockView && !isUnlocked) {
        isUnlocked = YES;
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:14.5 weight:UIImageSymbolWeightSemibold];
        proudLockView.image = [UIImage systemImageNamed:@"lock.open.fill" withConfiguration:config];
        
        if (islandGlowView) {
            islandGlowView.alpha = 0.9;
            islandGlowView.hidden = NO;
        }
        
        [UIView animateWithDuration:0.35 delay:0.0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
            proudLockView.transform = CGAffineTransformConcat(
                CGAffineTransformMakeScale(0.3, 0.3),
                CGAffineTransformMakeTranslation(0, -24.0)
            );
            proudLockView.alpha = 0.0;
            
            if (islandGlowView) {
                islandGlowView.transform = CGAffineTransformMakeScale(1.12, 1.2);
                islandGlowView.alpha = 0.0;
            }
        } completion:^(BOOL finished) {
            proudLockView.hidden = YES;
            if (islandGlowView) {
                islandGlowView.hidden = YES;
                islandGlowView.transform = CGAffineTransformIdentity;
            }
        }];
    }
    %orig;
}

- (void)lockUIFromSource:(int)source withOptions:(id)options {
    %orig;
    isUnlocked = NO;
    if (proudLockView) {
%hook SBUIPasscodeLockViewBase
- (void)updateStatusText:(NSString *)text subtitle:(NSString *)subtitle animated:(BOOL)animated {
    if ([text containsString:@"Touch ID"]) {
        text = [text stringByReplacingOccurrencesOfString:@"Touch ID" withString:@"Face ID"];
    }
    %orig(text, subtitle, animated);
}
%end

%hook SBLockScreenManager
- (void)_finishUIUnlockFromSource:(int)source withOptions:(id)options {
    if (proudLockView && !isUnlocked) {
        isUnlocked = YES;
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:14.5 weight:UIImageSymbolWeightSemibold];
        proudLockView.image = [UIImage systemImageNamed:@"lock.open.fill" withConfiguration:config];
        
        if (islandGlowView) {
            islandGlowView.alpha = 0.9;
            islandGlowView.hidden = NO;
        }
        
        [UIView animateWithDuration:0.35 delay:0.0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
            proudLockView.transform = CGAffineTransformConcat(
                CGAffineTransformMakeScale(0.3, 0.3),
                CGAffineTransformMakeTranslation(0, -24.0)
            );
            proudLockView.alpha = 0.0;
            
            if (islandGlowView) {
                islandGlowView.transform = CGAffineTransformMakeScale(1.12, 1.2);
                islandGlowView.alpha = 0.0;
            }
        } completion:^(BOOL finished) {
            proudLockView.hidden = YES;
            if (islandGlowView) {
                islandGlowView.hidden = YES;
                islandGlowView.transform = CGAffineTransformIdentity;
            }
        }];
    }
    %orig;
}

- (void)lockUIFromSource:(int)source withOptions:(id)options {
    %orig;
    isUnlocked = NO;
    if (proudLockView) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:14.5 weight:UIImageSymbolWeightSemibold];
        proudLockView.image = [UIImage systemImageNamed:@"lock.fill" withConfiguration:config];
        proudLockView.transform = CGAffineTransformIdentity;
        proudLockView.alpha = 1.0;
        proudLockView.hidden = NO;
    }
}
%end
