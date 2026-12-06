#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

@interface SBFLockScreenDateView : UIView
@end

@interface SBLockScreenManager : NSObject
- (void)setPasscodeVisible:(BOOL)visible animated:(BOOL)animated;
@end

static UIImageView *proudLockView = nil;
static UIVisualEffectView *faceIDOverlay = nil;
static BOOL isUnlocked = NO;
static BOOL isShowingFaceIDPrompt = NO;

// Безопасный поиск активного окна без устаревших методов (для iOS 14.5 – 16)
static UIWindow *getActiveKeyWindow(void) {
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive && [scene isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *windowScene = (UIWindowScene *)scene;
            for (UIWindow *w in windowScene.windows) {
                if (w.isKeyWindow) {
                    return w;
                }
            }
            if (windowScene.windows.count > 0) {
                return windowScene.windows.firstObject;
            }
        }
    }
    return nil;
}

static void attachProudLockToDateView(UIView *dateView) {
    if (!dateView || !dateView.superview) return;
    UIView *parent = dateView.superview;
    
    if (!proudLockView) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:16.5 weight:UIImageSymbolWeightMedium];
        UIImage *lockImg = [UIImage systemImageNamed:@"lock.fill" withConfiguration:config];
        
        proudLockView = [[UIImageView alloc] initWithImage:lockImg];
        proudLockView.tintColor = [UIColor whiteColor];
        proudLockView.contentMode = UIViewContentModeScaleAspectFit;
        proudLockView.userInteractionEnabled = NO;
        
        proudLockView.layer.shadowColor = [UIColor blackColor].CGColor;
        proudLockView.layer.shadowOffset = CGSizeMake(0, 1);
        proudLockView.layer.shadowOpacity = 0.45;
        proudLockView.layer.shadowRadius = 2.0;
    }
    
    if (proudLockView.superview != parent) {
        [proudLockView removeFromSuperview];
        [parent addSubview:proudLockView];
    }
    
    if (!isUnlocked) {
        CGFloat lockSize = 20.0;
        CGFloat centerX = CGRectGetMidX(dateView.frame);
        CGFloat topY = CGRectGetMinY(dateView.frame) - 24.0;
        if (topY < 52.0) {
            topY = 52.0;
        }
        
        proudLockView.transform = CGAffineTransformIdentity;
        proudLockView.frame = CGRectMake(centerX - (lockSize / 2.0), topY, lockSize, lockSize);
        proudLockView.alpha = 1.0;
        proudLockView.hidden = NO;
    }
}

static void showFaceIDScanOverlay(UIWindow *window, void (^completion)(void)) {
    if (!window) {
        if (completion) completion();
        return;
    }
    
    if (!faceIDOverlay) {
        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
        faceIDOverlay = [[UIVisualEffectView alloc] initWithEffect:blur];
        faceIDOverlay.frame = window.bounds;
        faceIDOverlay.userInteractionEnabled = NO;
        
        UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 200, 40)];
        label.center = CGPointMake(faceIDOverlay.bounds.size.width / 2.0, faceIDOverlay.bounds.size.height / 2.0 - 20.0);
        label.text = @"Face ID";
        label.textColor = [UIColor whiteColor];
        label.font = [UIFont systemFontOfSize:22.0 weight:UIFontWeightSemibold];
        label.textAlignment = NSTextAlignmentCenter;
        [faceIDOverlay.contentView addSubview:label];
    }
    
    faceIDOverlay.frame = window.bounds;
    faceIDOverlay.alpha = 0.0;
    [window addSubview:faceIDOverlay];
    
    [UIView animateWithDuration:0.18 animations:^{
        faceIDOverlay.alpha = 1.0;
    }];
    
    if (proudLockView && !proudLockView.hidden) {
        CAKeyframeAnimation *shake = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.x"];
        shake.values = @[@0, @-5, @5, @-4, @4, @0];
        shake.duration = 0.4;
        shake.beginTime = CACurrentMediaTime() + 0.35;
        [proudLockView.layer addAnimation:shake forKey:@"shake"];
    }
    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.85 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [UIView animateWithDuration:0.2 animations:^{
            faceIDOverlay.alpha = 0.0;
        } completion:^(BOOL finished) {
            [faceIDOverlay removeFromSuperview];
            if (completion) completion();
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
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:16.5 weight:UIImageSymbolWeightMedium];
        proudLockView.image = [UIImage systemImageNamed:@"lock.fill" withConfiguration:config];
        attachProudLockToDateView(self);
    }
}
%end

%hook SBLockScreenManager
- (void)setPasscodeVisible:(BOOL)visible animated:(BOOL)animated {
    if (visible && !isUnlocked && !isShowingFaceIDPrompt) {
        isShowingFaceIDPrompt = YES;
        UIWindow *keyWindow = getActiveKeyWindow();
        showFaceIDScanOverlay(keyWindow, ^{
            %orig(YES, animated);
            isShowingFaceIDPrompt = NO;
        });
        return;
    }
    %orig;
}

- (void)_finishUIUnlockFromSource:(int)source withOptions:(id)options {
    if (proudLockView && !isUnlocked) {
        isUnlocked = YES;
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:16.5 weight:UIImageSymbolWeightMedium];
        proudLockView.image = [UIImage systemImageNamed:@"lock.open.fill" withConfiguration:config];
        
        [UIView animateWithDuration:0.32 delay:0.0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
            proudLockView.transform = CGAffineTransformConcat(
                CGAffineTransformMakeScale(0.4, 0.4),
                CGAffineTransformMakeTranslation(0, -24.0)
            );
            proudLockView.alpha = 0.0;
        } completion:^(BOOL finished) {
            proudLockView.hidden = YES;
        }];
    }
    %orig;
}

- (void)lockUIFromSource:(int)source withOptions:(id)options {
    %orig;
    isUnlocked = NO;
    isShowingFaceIDPrompt = NO;
    if (proudLockView) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:16.5 weight:UIImageSymbolWeightMedium];
        proudLockView.image = [UIImage systemImageNamed:@"lock.fill" withConfiguration:config];
        proudLockView.transform = CGAffineTransformIdentity;
        proudLockView.alpha = 1.0;
        proudLockView.hidden = NO;
    }
}
%end
