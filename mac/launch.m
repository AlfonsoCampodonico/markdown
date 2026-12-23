// What Limark.app starts: finds the notes' folder and becomes the Limen
// program, granted that folder and nothing else of the disk.
//
//   Limark            the window. Asks for the folder the first time, and
//                     again when Option is held or the folder is gone.
//   Limark mcp        the MCP server for the same folder
//   Limark --folder   says which folder it is
//
// A Limen program holds only what it is granted as it starts, so it can't
// open another folder itself. Beside a window goes a second process of this
// program, --beside, which hears what the window says (app/desk.lmn): it
// keeps how the window looked, asks for a folder, and opens the app again
// with it once the window has closed. It opens only folders that a person
// chose in its panel.
#import <AppKit/AppKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#include <fcntl.h>
#include <spawn.h>
#include <unistd.h>

extern char **environ;

// ---------- what is kept ----------

static NSString *support(NSString *name) {
  return [NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES).firstObject stringByAppendingPathComponent:name];
}
static BOOL is_dir(NSString *p) {
  BOOL dir = NO;
  return p.length && [NSFileManager.defaultManager fileExistsAtPath:p isDirectory:&dir] && dir;
}
// "folders" has those that were open, the last one first, and "seen" how the
// window of each looked.
static NSMutableDictionary *kept(void) {
  NSData *d = [NSData dataWithContentsOfFile:support(@"Limark/state.json")];
  id v = d ? [NSJSONSerialization JSONObjectWithData:d options:NSJSONReadingMutableContainers error:nil] : nil;
  NSMutableDictionary *k = [NSMutableDictionary dictionary];
  NSMutableArray *folders = [NSMutableArray array];
  if ([v isKindOfClass:NSDictionary.class]) {
    if ([v[@"folders"] isKindOfClass:NSArray.class]) for (id f in v[@"folders"]) if ([f isKindOfClass:NSString.class]) [folders addObject:f];
    if ([v[@"seen"] isKindOfClass:NSDictionary.class]) k[@"seen"] = [v[@"seen"] mutableCopy];
  } else {
    // version 0.1.0 was called Markdown, and kept the one folder
    NSString *old = [NSString stringWithContentsOfFile:support(@"Markdown/folder") encoding:NSUTF8StringEncoding error:nil];
    if (old.length) [folders addObject:old];
  }
  k[@"folders"] = folders;
  if (!k[@"seen"]) k[@"seen"] = [NSMutableDictionary dictionary];
  return k;
}
static NSError *keep(NSDictionary *k) {
  NSError *e = nil;
  NSString *to = support(@"Limark/state.json");
  [NSFileManager.defaultManager createDirectoryAtPath:to.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:&e];
  NSData *d = e ? nil : [NSJSONSerialization dataWithJSONObject:k options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:&e];
  if (d) [d writeToFile:to options:NSDataWritingAtomic error:&e];
  return e;
}
static NSString *folder(void) {
  NSString *f = [kept()[@"folders"] firstObject];
  return is_dir(f) ? f : nil;
}
// The folder opens next, at the note when there is one.
static NSError *turn_to(NSString *f, NSString *note) {
  NSMutableDictionary *k = kept();
  NSMutableArray *all = k[@"folders"];
  [all removeObject:f];
  [all insertObject:f atIndex:0];
  while (all.count > 10) { [k[@"seen"] removeObjectForKey:all.lastObject]; [all removeLastObject]; }
  if (note) {
    NSDictionary *was = [k[@"seen"][f] isKindOfClass:NSDictionary.class] ? k[@"seen"][f] : @{};
    NSMutableDictionary *seen = [was mutableCopy];
    seen[@"open"] = note;
    k[@"seen"][f] = seen;
  }
  return keep(k);
}

// ---------- asking for a folder ----------

// In a process of its own: one that has shown a window can't become another
// program that shows one. Says the path that was chosen.
static int choose(void) {
  [NSApplication sharedApplication];
  NSApp.activationPolicy = NSApplicationActivationPolicyAccessory;
  NSOpenPanel *p = [NSOpenPanel openPanel];
  p.canChooseDirectories = YES;
  p.canCreateDirectories = YES;
  NSMutableArray *kinds = [NSMutableArray array];
  for (NSString *end in @[@"md", @"markdown"]) {
    UTType *t = [UTType typeWithFilenameExtension:end];
    if (t) [kinds addObject:t];
  }
  p.allowedContentTypes = kinds;
  p.message = @"Choose a folder of notes, or make a new one. A Markdown file opens with the folder it is in.";
  p.prompt = @"Open";
  NSString *now = folder();
  p.directoryURL = now ? [NSURL fileURLWithPath:now].URLByDeletingLastPathComponent : [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
  for (;;) {
    [NSApp activateIgnoringOtherApps:YES];
    if ([p runModal] != NSModalResponseOK) return 1;
    NSString *path = p.URL.URLByResolvingSymlinksInPath.path;
    NSString *dir = is_dir(path) ? path : path.stringByDeletingLastPathComponent;
    // every note in the folder is read, so not all there is
    if (![@[@"/", @"/Users", NSHomeDirectory(), [NSHomeDirectory() stringByAppendingPathComponent:@"Library"]] containsObject:dir]) {
      puts(path.fileSystemRepresentation);
      return 0;
    }
    NSAlert *a = [[NSAlert alloc] init];
    a.messageText = @"That folder has more than notes in it.";
    a.informativeText = @"Limark reads every Markdown file in the folder it opens. Choose one inside it.";
    [a runModal];
  }
}
// The path a person chose, or nil.
static NSString *ask(const char *self) {
  int ends[2];
  if (pipe(ends)) return nil;
  posix_spawn_file_actions_t to;
  posix_spawn_file_actions_init(&to);
  posix_spawn_file_actions_adddup2(&to, ends[1], 1);
  posix_spawn_file_actions_addclose(&to, ends[0]);
  posix_spawn_file_actions_addclose(&to, ends[1]);
  pid_t child;
  char *args[] = { (char *)self, "--choose", NULL };
  int failed = posix_spawn(&child, self, &to, NULL, args, environ);
  posix_spawn_file_actions_destroy(&to);
  close(ends[1]);
  NSData *d = failed ? nil : [[[NSFileHandle alloc] initWithFileDescriptor:ends[0]] readDataToEndOfFile];
  close(ends[0]);
  int status = 1;
  if (!failed) while (waitpid(child, &status, 0) < 0 && errno == EINTR) {}
  NSString *s = [[NSString alloc] initWithData:d ?: [NSData data] encoding:NSUTF8StringEncoding];
  return !failed && status == 0 && s.length > 1 ? [s substringToIndex:s.length - 1] : nil;
}
static NSError *turn_to_path(NSString *path) {
  return is_dir(path) ? turn_to(path, nil) : turn_to(path.stringByDeletingLastPathComponent, path.lastPathComponent);
}

// ---------- beside a window ----------

static id parsed(NSString *s) {
  return [NSJSONSerialization JSONObjectWithData:[s dataUsingEncoding:NSUTF8StringEncoding] options:NSJSONReadingFragmentsAllowed error:nil];
}
// The window is process `pid`, whose folder is `home`. What it says comes on
// standard input, which ends when it does.
static int beside(const char *self, pid_t pid, NSString *home) {
  NSString *next = nil;
  char *line = NULL;
  size_t room = 0;
  for (ssize_t n; (n = getline(&line, &room, stdin)) > 0;) {
    @autoreleasepool {
      if (line[n - 1] == '\n') line[n - 1] = 0;
      NSString *s = @(line) ?: @"";
      NSString *to = nil;
      if ([s hasPrefix:@"keep "]) {
        NSDictionary *seen = parsed([s substringFromIndex:5]);
        if (![seen isKindOfClass:NSDictionary.class]) continue;
        NSMutableDictionary *k = kept();
        k[@"seen"][home] = seen;
        keep(k);
      } else if ([s hasPrefix:@"go "]) {
        to = parsed([s substringFromIndex:3]);
        // one that was chosen before
        if (![to isKindOfClass:NSString.class] || ![kept()[@"folders"] containsObject:to] || !is_dir(to)) to = nil;
      } else if ([s isEqual:@"choose"]) {
        to = ask(self);
        [[NSRunningApplication runningApplicationWithProcessIdentifier:pid] activateWithOptions:0];
      }
      if (!to || [to isEqual:home]) continue;
      // it writes what waits, and goes
      if ([[NSRunningApplication runningApplicationWithProcessIdentifier:pid] terminate]) next = to;
    }
  }
  if (!next || turn_to_path(next)) return 0;
  NSWorkspaceOpenConfiguration *how = [NSWorkspaceOpenConfiguration configuration];
  how.createsNewApplicationInstance = YES;
  dispatch_semaphore_t done = dispatch_semaphore_create(0);
  __block BOOL failed = NO;
  [NSWorkspace.sharedWorkspace openApplicationAtURL:NSBundle.mainBundle.bundleURL configuration:how completionHandler:^(NSRunningApplication *a, NSError *e) {
    failed = e != nil;
    dispatch_semaphore_signal(done);
  }];
  dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_SEC));
  return failed;
}
// Starts that process, and has what is written on standard output go to it.
static void stand_beside(const char *self, NSString *home) {
  int ends[2];
  if (pipe(ends)) return;
  fcntl(ends[1], F_SETFD, FD_CLOEXEC);
  posix_spawn_file_actions_t to;
  posix_spawn_file_actions_init(&to);
  posix_spawn_file_actions_adddup2(&to, ends[0], 0);
  posix_spawn_file_actions_addclose(&to, ends[0]);
  char me[24];
  snprintf(me, sizeof me, "%d", getpid());
  pid_t child;
  char *args[] = { (char *)self, "--beside", me, (char *)home.fileSystemRepresentation, NULL };
  if (posix_spawn(&child, self, &to, NULL, args, environ) == 0) dup2(ends[1], 1);
  posix_spawn_file_actions_destroy(&to);
  close(ends[0]);
  close(ends[1]);
}

int main(int argc, char **argv) {
  @autoreleasepool {
    const char *self = NSBundle.mainBundle.executablePath.fileSystemRepresentation;
    NSString *program = [NSBundle.mainBundle.executablePath.stringByDeletingLastPathComponent stringByAppendingPathComponent:@"limark-notes"];
    const char *mode = argc > 1 ? argv[1] : "";
    if (strcmp(mode, "--choose") == 0) return choose();
    if (strcmp(mode, "--beside") == 0) return argc > 3 ? beside(self, atoi(argv[2]), @(argv[3])) : 2;
    if (strcmp(mode, "--folder") == 0) {
      NSString *f = folder();
      if (f) puts(f.fileSystemRepresentation);
      return f ? 0 : 1;
    }
    BOOL mcp = strcmp(mode, "mcp") == 0;
    BOOL again = (CGEventSourceFlagsState(kCGEventSourceStateCombinedSessionState) & kCGEventFlagMaskAlternate) != 0;
    if (!mcp && (again || !folder())) {
      NSString *path = ask(self);
      NSError *e = path ? turn_to_path(path) : nil;
      if (e) {
        fprintf(stderr, "Limark: %s\n", e.localizedDescription.UTF8String);
        return 1;
      }
      if (!folder()) return 0;   // cancelled
    }
    NSString *f = folder();
    if (!f) {
      fputs("Limark: open the app once to choose the notes' folder\n", stderr);
      return 1;
    }
    char *grant = strdup([@"fs=" stringByAppendingString:f].fileSystemRepresentation), *name = strdup(program.fileSystemRepresentation);
    if (mcp) execl(name, name, "--grant", grant, "--", "mcp", NULL);
    else {
      NSMutableDictionary *k = kept(), *start = [NSMutableDictionary dictionary];
      start[@"folder"] = f;
      start[@"folders"] = [k[@"folders"] filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSString *p, NSDictionary *b) { return is_dir(p); }]];
      if (k[@"seen"][f]) start[@"seen"] = k[@"seen"][f];
      NSData *d = [NSJSONSerialization dataWithJSONObject:start options:0 error:nil];
      char *how = strdup([[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding].UTF8String);
      stand_beside(self, f);
      execl(name, name, "--grant", grant, "--grant", "ui=window", "--grant", "ui=files", "--grant", "ui=clipboard", "--", "window", how, NULL);
    }
    perror("Limark");
    return 1;
  }
}
