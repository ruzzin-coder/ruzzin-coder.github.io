#import <UIKit/UIKit.h>

@interface SBUIProudLockContainerViewController : UIViewController
@end

%hook SBUIPasscodeBiometricResource
- (BOOL)hasPearlSupport {
    return YES;
}
%end

%hook CSCombinedListViewController
- (BOOL)_shouldShowProudLock {
    return YES;
}
%end

%hook SBUIProudLockContainerViewController
- (void)viewDidLoad {
    %orig;
    self.view.hidden = NO;
}
%end
