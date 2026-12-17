#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#include <spawn.h>
#include <sys/wait.h>

extern char **environ;

@interface ViewController : UIViewController <UIDocumentPickerDelegate>
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIButton *installButton;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = @"RuzzinStore";
    titleLabel.font = [UIFont systemFontOfSize:32 weight:UIFontWeightBold];
    titleLabel.textAlignment = NSTextAlignmentCenter;
    titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:titleLabel];

    UILabel *subLabel = [[UILabel alloc] init];
    subLabel.text = @"Установка IPA без сертификатов через Sileo";
    subLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
    subLabel.textColor = [UIColor secondaryLabelColor];
    subLabel.textAlignment = NSTextAlignmentCenter;
    subLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:subLabel];

    self.installButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.installButton setTitle:@"Выбрать и установить .IPA" forState:UIControlStateNormal];
    self.installButton.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    self.installButton.backgroundColor = [UIColor colorWithRed:0.17 green:0.69 blue:0.74 alpha:1.0];
    [self.installButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.installButton.layer.cornerRadius = 14;
    self.installButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.installButton addTarget:self action:@selector(pickIPA) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.installButton];

    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleLarge];
    self.spinner.translatesAutoresizingMaskIntoConstraints = NO;
    self.spinner.hidesWhenStopped = YES;
    [self.view addSubview:self.spinner];

    self.statusLabel = [[UILabel alloc] init];
    self.statusLabel.text = @"Готов к работе (AppSync + appinst)";
    self.statusLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    self.statusLabel.textColor = [UIColor secondaryLabelColor];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.numberOfLines = 0;
    self.statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.statusLabel];

    [NSLayoutConstraint activateConstraints:@[
        [titleLabel.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [titleLabel.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:60],

        [subLabel.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [subLabel.topAnchor constraintEqualToAnchor:titleLabel.bottomAnchor constant:8],

        [self.installButton.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.installButton.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],
        [self.installButton.widthAnchor constraintEqualToConstant:280],
        [self.installButton.heightAnchor constraintEqualToConstant:52],

        [self.spinner.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.spinner.topAnchor constraintEqualToAnchor:self.installButton.bottomAnchor constant:24],

        [self.statusLabel.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:24],
        [self.statusLabel.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-24],
        [self.statusLabel.topAnchor constraintEqualToAnchor:self.spinner.bottomAnchor constant:12]
    ]];
}

- (void)pickIPA {
    UTType *ipaType = [UTType typeWithFilenameExtension:@"ipa"];
    NSArray *types = ipaType ? @[ipaType, UTTypeArchive] : @[UTTypeData];
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:types asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *fileURL = urls.firstObject;
    if (fileURL) {
        [self installIPAWithPath:fileURL.path];
    }
}

- (void)installIPAWithPath:(NSString *)ipaPath {
    self.installButton.enabled = NO;
    self.installButton.alpha = 0.5;
    [self.spinner startAnimating];
    self.statusLabel.textColor = [UIColor labelColor];
    self.statusLabel.text = [NSString stringWithFormat:@"Установка %@...", ipaPath.lastPathComponent];

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        const char *binPath = "/usr/bin/appinst";
        if ([[NSFileManager defaultManager] fileExistsAtPath:@"/var/jb/usr/bin/appinst"]) {
            binPath = "/var/jb/usr/bin/appinst";
        }

        pid_t pid;
        const char *argv[] = {binPath, [ipaPath UTF8String], NULL};
        int status = -1;
        int spawnResult = posix_spawn(&pid, binPath, NULL, NULL, (char *const *)argv, environ);

        if (spawnResult == 0) {
            waitpid(pid, &status, 0);
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            [self.spinner stopAnimating];
            self.installButton.enabled = YES;
            self.installButton.alpha = 1.0;

            if (spawnResult == 0 && WIFEXITED(status) && WEXITSTATUS(status) == 0) {
                self.statusLabel.textColor = [UIColor systemGreenColor];
                self.statusLabel.text = @"Успешно установлено! Приложение появилось на экране «Домой».";
            } else {
                self.statusLabel.textColor = [UIColor systemRedColor];
                self.statusLabel.text = [NSString stringWithFormat:@"Ошибка установки (код %d). Проверьте AppSync Unified и appinst.", status];
            }
        });
    });
}

@end

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) ViewController *rootVC;
@end

@implementation AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.rootVC = [[ViewController alloc] init];
    self.window.rootViewController = self.rootVC;
    [self.window makeKeyAndVisible];
    return YES;
}

- (BOOL)application:(UIApplication *)app openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey,id> *)options {
    if (url.isFileURL) {
        [self.rootVC installIPAWithPath:url.path];
        return YES;
    }
    return NO;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class]));
    }
}
