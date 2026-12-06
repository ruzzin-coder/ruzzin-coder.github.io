#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

@interface SBFLockScreenDateView : UIView
@end

@interface CSPasscodeViewController : UIViewController
@end

@interface SBUIPasscodeLockViewBase : UIView
@property (nonatomic, copy) NSString *unlockDestination;
- (void)updateStatusText:(NSString *)text subtitle:(NSString *)subtitle animated:(BOOL)animated;
@end

static UIImageView *proudLockView = nil;
static UIVisualEffectView *faceIDOverlay = nil;
static BOOL isUnlocked = NO;

static UIWindow *getActiveKeyWindow(void) {
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive && [scene isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *windowScene = (UIWindowScene *)scene;
            for (UIWindow *w in windowScene.windows) {
                if (w.isKeyWindow) return w;
            }
            if (windowScene.windows.count > 0) return windowScene.windows.firstObject;
        }
    }
    return nil;
}

// 1. Размещение аккуратного замка ровно между Dynamic Island и строкой даты
static void attachProudLockToDateView(UIView *dateView) {
    if (!dateView || !dateView.superview) return;
    UIView *parent = dateView.superview;
    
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
    
    if (!isUnlocked) {
        CGFloat lockSize = 18.0;
        CGFloat centerX = CGRectGetMidX(dateView.frame);
        // Ставим строго под пилюлей Dynamic Island (46 pt от верха экрана)
        CGFloat topY = 46.0;
        
        proudLockView.transform = CGAffineTransformIdentity;
        proudLockView.frame = CGRectMake(centerX - (lockSize / 2.0), topY, lockSize, lockSize);
        proudLockView.alpha = 1.0;
        proudLockView.hidden = NO;
    }
}

// 2. Показ экрана сканирования "Face ID" при открытии окна код-пароля (нажатии кнопки Домой)
static void triggerFaceIDPromptOnPasscode(UIView *passcodeContainerView) {
    if (!passcodeContainerView) return;
    
    // Убираем старый оверлей, если остался
    if (faceIDOverlay) {
        [faceIDOverlay removeFromSuperview];
        faceIDOverlay = nil;
    }
    
    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark];
    faceIDOverlay = [[UIVisualEffectView alloc] initWithEffect:blur];
    faceIDOverlay.frame = passcodeContainerView.bounds;
    faceIDOverlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    faceIDOverlay.userInteractionEnabled = YES; // Блокируем случайные нажатия цифр во время сканирования
    
    // Иконка Face ID + крупная надпись "Face ID" по центру (как на iPhone с Face ID)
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
    
    [passcodeContainerView addSubview:faceIDOverlay];
    
    // Анимация "неудачного распознавания" (лёгкое покачивание иконки Face ID)
    CAKeyframeAnimation *shake = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.x"];
    shake.values = @[@0, @-6, @6, @-5, @5, @0];
    shake.duration = 0.38;
    shake.beginTime = CACurrentMediaTime() + 0.35;
    [stack.layer addAnimation:shake forKey:@"shake"];
    
    // Через 0.9 секунды плавно растворяем экран "Face ID" и открываем ввод код-пароля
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

// 3. Перехват открытия экрана ввода код-пароля (работает при нажатии кнопки Home на iPhone 8)
%hook CSPasscodeViewController
- (void)viewWillAppear:(BOOL)animated {
    %orig;
    if (!isUnlocked) {
        triggerFaceIDPromptOnPasscode(self.view);
    }
}
%end

// 4. Замена системного текста "Touch ID или код-пароль" на "Face ID или код-пароль"
%hook SBUIPasscodeLockViewBase
- (void)updateStatusText:(NSString *)text subtitle:(NSString *)subtitle animated:(BOOL)animated {
    if ([text containsString:@"Touch ID"]) {
        text = [text stringByReplacingOccurrencesOfString:@"Touch ID" withString:@"Face ID"];
    }
    %orig(text, subtitle, animated);
}
%end

// 5. Анимация открытия замка и улёта внутрь Dynamic Island при разблокировке
%hook SBLockScreenManager
- (void)_finishUIUnlockFromSource:(int)source withOptions:(id)options {
    if (proudLockView && !isUnlocked) {
        isUnlocked = YES;
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:14.5 weight:UIImageSymbolWeightSemibold];
        proudLockView.image = [UIImage systemImageNamed:@"lock.open.fill" withConfiguration:config];
        
        [UIView animateWithDuration:0.32 delay:0.0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
            proudLockView.transform = CGAffineTransformConcat(
                CGAffineTransformMakeScale(0.35, 0.35),
                CGAffineTransformMakeTranslation(0, -22.0)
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
    if (proudLockView) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:14.5 weight:UIImageSymbolWeightSemibold];
        proudLockView.image = [UIImage systemImageNamed:@"lock.fill" withConfiguration:config];
        proudLockView.transform = CGAffineTransformIdentity;
        proudLockView.alpha = 1.0;
        proudLockView.hidden = NO;
    }
}
%end
