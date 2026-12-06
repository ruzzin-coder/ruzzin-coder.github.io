#import <UIKit/UIKit.h>

@interface CSCoverSheetView : UIView
@end

@interface CSCoverSheetViewController : UIViewController
@end

@interface SBUIPasscodeLockViewBase : UIView
@end

static UIImageView *customLockView = nil;
static BOOL isDeviceUnlocked = NO;

static void updateLockPosition(UIView *containerView) {
    if (!containerView) return;
    
    if (!customLockView) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:19 weight:UIImageSymbolWeightSemibold];
        UIImage *lockImg = [UIImage systemImageNamed:@"lock.fill" withConfiguration:config];
        
        customLockView = [[UIImageView alloc] initWithImage:lockImg];
        customLockView.tintColor = [UIColor whiteColor];
        customLockView.contentMode = UIViewContentModeScaleAspectFit;
        customLockView.userInteractionEnabled = NO;
        customLockView.layer.shadowColor = [UIColor blackColor].CGColor;
        customLockView.layer.shadowOffset = CGSizeMake(0, 1);
        customLockView.layer.shadowOpacity = 0.35;
        customLockView.layer.shadowRadius = 2.0;
    }
    
    if (customLockView.superview != containerView) {
        [customLockView removeFromSuperview];
        [containerView addSubview:customLockView];
    }
    
    [containerView bringSubviewToFront:customLockView];
    
    CGFloat screenWidth = [UIScreen mainScreen].bounds.size.width;
    CGFloat lockSize = 24.0;
    
    if (!isDeviceUnlocked) {
        customLockView.transform = CGAffineTransformIdentity;
        customLockView.frame = CGRectMake((screenWidth - lockSize) / 2.0, 54.0, lockSize, lockSize);
        customLockView.alpha = 1.0;
        customLockView.hidden = NO;
    }
}

%hook CSCoverSheetView
- (void)layoutSubviews {
    %orig;
    updateLockPosition(self);
}

- (void)didMoveToWindow {
    %orig;
    if (self.window) {
        isDeviceUnlocked = NO;
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:19 weight:UIImageSymbolWeightSemibold];
        customLockView.image = [UIImage systemImageNamed:@"lock.fill" withConfiguration:config];
        updateLockPosition(self);
    }
}
%end

%hook SBCoverSheetPrimarySlidingViewController
- (void)viewWillDisappear:(BOOL)animated {
    %orig;
    if (customLockView && !isDeviceUnlocked) {
        isDeviceUnlocked = YES;
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:19 weight:UIImageSymbolWeightSemibold];
        customLockView.image = [UIImage systemImageNamed:@"lock.open.fill" withConfiguration:config];
        
        [UIView animateWithDuration:0.35 delay:0.05 options:UIViewAnimationOptionCurveEaseInOut animations:^{
            customLockView.transform = CGAffineTransformConcat(
                CGAffineTransformMakeScale(0.4, 0.4),
                CGAffineTransformMakeTranslation(0, -28.0)
            );
            customLockView.alpha = 0.0;
        } completion:nil];
    }
}
%end

%hook SBLockScreenManager
- (void)lockUIFromSource:(int)source withOptions:(id)options {
    %orig;
    isDeviceUnlocked = NO;
    if (customLockView) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:19 weight:UIImageSymbolWeightSemibold];
        customLockView.image = [UIImage systemImageNamed:@"lock.fill" withConfiguration:config];
        customLockView.transform = CGAffineTransformIdentity;
        customLockView.alpha = 1.0;
        customLockView.hidden = NO;
    }
}
%end
