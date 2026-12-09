#import <AppKit/AppKit.h>
#import <Foundation/Foundation.h>
#include <signal.h>
#include <unistd.h>

static NSRunningApplication *launchedApp;

static void stopLaunchedApp(void) {
    if (launchedApp == nil || launchedApp.isTerminated) return;
    [launchedApp terminate];
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:2.0];
    while (!launchedApp.isTerminated && deadline.timeIntervalSinceNow > 0) {
        [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
    }
    if (!launchedApp.isTerminated) [launchedApp forceTerminate];
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 2) {
            fprintf(stderr, "usage: check_settings_launch SETTINGS_APP\n");
            return 2;
        }
        NSString *path = [NSString stringWithUTF8String:argv[1]];
        NSURL *url = [NSURL fileURLWithPath:path isDirectory:YES];
        NSString *expected = url.URLByResolvingSymlinksInPath.path.stringByStandardizingPath;
        NSBundle *bundle = [NSBundle bundleWithURL:url];
        if (bundle == nil || bundle.executableURL == nil) {
            fprintf(stderr, "Settings app or its executable is missing\n");
            return 1;
        }

        NSMutableSet<NSNumber *> *existing = [NSMutableSet set];
        for (NSRunningApplication *app in NSWorkspace.sharedWorkspace.runningApplications) {
            [existing addObject:@(app.processIdentifier)];
        }

        NSWorkspaceOpenConfiguration *config = [NSWorkspaceOpenConfiguration configuration];
        config.activates = NO;
        config.hides = YES;
        config.createsNewApplicationInstance = YES;
        __block BOOL finished = NO;
        __block NSError *launchError;
        [NSWorkspace.sharedWorkspace openApplicationAtURL:url
                                           configuration:config
                                       completionHandler:^(NSRunningApplication *app, NSError *error) {
            launchedApp = app;
            launchError = error;
            finished = YES;
        }];

        NSDate *launchDeadline = [NSDate dateWithTimeIntervalSinceNow:15.0];
        while (!finished && launchDeadline.timeIntervalSinceNow > 0) {
            [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
        }
        if (!finished || launchError != nil || launchedApp == nil) {
            fprintf(stderr, "Could not launch the Settings app%s%s\n",
                    launchError ? ": " : "", launchError ? launchError.localizedDescription.UTF8String : "");
            return 1;
        }

        pid_t pid = launchedApp.processIdentifier;
        NSString *actual = launchedApp.bundleURL.URLByResolvingSymlinksInPath.path.stringByStandardizingPath;
        if (pid <= 0 || [existing containsObject:@(pid)] || ![actual isEqualToString:expected]) {
            fprintf(stderr, "Settings launch did not return a new process from the requested bundle\n");
            launchedApp = nil;
            return 1;
        }

        signal(SIGINT, SIG_IGN);
        signal(SIGTERM, SIG_IGN);
        dispatch_source_t intSource = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL, SIGINT, 0, dispatch_get_main_queue());
        dispatch_source_t termSource = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL, SIGTERM, 0, dispatch_get_main_queue());
        void (^interrupt)(void) = ^{ stopLaunchedApp(); exit(130); };
        dispatch_source_set_event_handler(intSource, interrupt);
        dispatch_source_set_event_handler(termSource, interrupt);
        dispatch_resume(intSource);
        dispatch_resume(termSource);

        NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:6.0];
        while (deadline.timeIntervalSinceNow > 0) {
            if (launchedApp.isTerminated || kill(pid, 0) != 0) {
                fprintf(stderr, "Settings exited during startup (pid %d)\n", pid);
                return 1;
            }
            [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
        }
        stopLaunchedApp();
        printf("Settings launch check passed: process remained alive for 6 seconds.\n");
        printf("Visual rendering and physical Control-Space switching were not checked.\n");
        return 0;
    }
}
