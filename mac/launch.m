// What Limark.app starts: finds the notes' folder and becomes the Limen
// program, granted that folder and nothing else of the disk.
//
//   Limark            the window. Asks for the folder the first time, and
//                     again when Option is held or the folder is gone.
//   Limark mcp        the MCP server for the same folder
//   Limark --folder   says which folder it is
//   Limark --config FILE
//                     says what Claude Desktop's settings, FILE, would be
//                     with that server in them
//
// A Limen program holds only what it is granted as it starts, so it can't
// open another folder itself. Beside a window goes a second process of this
// program, --beside, which hears what the window says (app/desk.lmn): it
// keeps how the window looked, asks for a folder, and opens the app again
// with it once the window has closed. It opens only folders that a person
// chose in its panel. It also connects assistants to the MCP server, once a
// person has seen what that changes.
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

// ---------- connecting an assistant ----------

// How an assistant starts the MCP server.
static NSDictionary *server(void) {
  return @{ @"command": NSBundle.mainBundle.executablePath, @"args": @[@"mcp"] };
}
static NSString *written(NSDictionary *d) {
  NSData *j = [NSJSONSerialization dataWithJSONObject:d options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys | NSJSONWritingWithoutEscapingSlashes error:nil];
  return [[[NSString alloc] initWithData:j encoding:NSUTF8StringEncoding] stringByAppendingString:@"\n"];
}
// Settings with the server in them, and all they had; nil when they are not
// what they should be. An entry for Limark, wherever it was then, is made
// anew under its name. `others` is how many more servers there are.
static NSDictionary *connected(NSData *was, NSUInteger *others) {
  NSMutableDictionary *all = [NSMutableDictionary dictionary];
  NSString *text = was ? [[NSString alloc] initWithData:was encoding:NSUTF8StringEncoding] : @"";
  if (!text) return nil;
  if ([text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length) {
    all = [NSJSONSerialization JSONObjectWithData:was options:NSJSONReadingMutableContainers error:nil];
    if (![all isKindOfClass:NSMutableDictionary.class]) return nil;
  }
  NSMutableDictionary *servers = all[@"mcpServers"] ?: [NSMutableDictionary dictionary];
  if (![servers isKindOfClass:NSMutableDictionary.class]) return nil;
  NSString *name = nil;
  for (NSString *n in servers) {
    NSDictionary *v = servers[n];
    if ([v isKindOfClass:NSDictionary.class] && [v[@"command"] isKindOfClass:NSString.class] && [v[@"command"] hasSuffix:@"/Contents/MacOS/Limark"]) name = n;
  }
  if (!name) for (name = @"limark"; servers[name]; name = [name stringByAppendingString:@"-notes"]) {}
  NSMutableDictionary *it = [servers[name] mutableCopy] ?: [NSMutableDictionary dictionary];
  [it addEntriesFromDictionary:server()];
  servers[name] = it;
  all[@"mcpServers"] = servers;
  *others = servers.count - 1;
  return all;
}
static BOOL says(NSString *title, NSString *text, NSString *yes, NSString *no) {
  NSAlert *a = [[NSAlert alloc] init];
  a.messageText = title;
  a.informativeText = text;
  [a addButtonWithTitle:yes];
  if (no) [a addButtonWithTitle:no];
  [NSApp activateIgnoringOtherApps:YES];
  return [a runModal] == NSAlertFirstButtonReturn;
}
static void copied(NSString *s) {
  [NSPasteboard.generalPasteboard clearContents];
  [NSPasteboard.generalPasteboard setString:s forType:NSPasteboardTypeString];
}
static NSString *reach = @"It can read, search, write and move the notes in the folder that Limark had open last. It can\u2019t delete them.";
static int connect_desktop(void) {
  // where a link leads, so that the link stays
  NSString *file = support(@"Claude/claude_desktop_config.json").stringByResolvingSymlinksInPath;
  NSFileManager *m = NSFileManager.defaultManager;
  if (!is_dir(support(@"Claude"))) {
    says(@"Claude Desktop has not been opened on this Mac.", @"Open it once, then connect it here.", @"OK", nil);
    return 1;
  }
  BOOL there = [m fileExistsAtPath:file];
  NSData *was = there ? [NSData dataWithContentsOfFile:file] : nil;
  NSUInteger others = 0;
  NSDictionary *now = there && !was ? nil : connected(was, &others);
  if (!now) {
    says(@"Claude Desktop\u2019s settings can\u2019t be read.", [NSString stringWithFormat:@"%@ is not as it should be, so Limark leaves it alone.", file], @"OK", nil);
    return 1;
  }
  if (was && [now isEqual:[NSJSONSerialization JSONObjectWithData:was options:0 error:nil]]) {
    says(@"Claude Desktop is connected already.", @"If it doesn\u2019t show Limark\u2019s tools, quit it and open it again.", @"OK", nil);
    return 0;
  }
  NSString *kept = others == 0 ? @"" : others == 1 ? @" The server that is there stays." : [NSString stringWithFormat:@" The %lu servers that are there stay.", (unsigned long)others];
  NSString *text = [NSString stringWithFormat:@"%@\n\nLimark adds itself to Claude Desktop\u2019s settings:\n%@\n\n%@%@", reach, file, there ? @"A copy of them as they are now is kept beside them." : @"There are none yet, so it makes them.", kept];
  if (!says(@"Connect Claude Desktop to your notes?", text, @"Connect", @"Cancel")) return 1;
  NSError *e = nil;
  // they may have changed while the question was there
  if (there && ![was isEqual:[NSData dataWithContentsOfFile:file]]) {
    says(@"Claude Desktop\u2019s settings changed just now.", @"Nothing was written. Try again.", @"OK", nil);
    return 1;
  }
  NSNumber *mode = there ? [m attributesOfItemAtPath:file error:nil][NSFilePosixPermissions] : @0600;
  if (there) {
    NSString *copy = [file.stringByDeletingPathExtension stringByAppendingString:@".before-limark.json"];
    [m removeItemAtPath:copy error:nil];
    [m copyItemAtPath:file toPath:copy error:&e];
  }
  if (!e) [[written(now) dataUsingEncoding:NSUTF8StringEncoding] writeToFile:file options:NSDataWritingAtomic error:&e];
  if (e) {
    says(@"Claude Desktop was not connected.", e.localizedDescription, @"OK", nil);
    return 1;
  }
  if (mode) [m setAttributes:@{ NSFilePosixPermissions: mode } ofItemAtPath:file error:nil];
  says(@"Claude Desktop is connected.", @"Quit it and open it again, and it has Limark\u2019s tools.", @"OK", nil);
  return 0;
}
// `which` is desktop, code or other. A process of its own, as choosing is.
static int connect_to(NSString *which) {
  [NSApplication sharedApplication];
  NSApp.activationPolicy = NSApplicationActivationPolicyAccessory;
  NSString *self = NSBundle.mainBundle.executablePath;
  // macOS runs an app that was not moved out of its download from a place
  // that is gone the next time
  if ([self containsString:@"/AppTranslocation/"]) {
    says(@"Move Limark to Applications first.", @"An assistant needs to find it in the same place each time.", @"OK", nil);
    return 1;
  }
  if ([which isEqual:@"desktop"]) return connect_desktop();
  if ([which isEqual:@"code"]) {
    NSString *path = [NSString stringWithFormat:@"'%@'", [self stringByReplacingOccurrencesOfString:@"'" withString:@"'\\''"]];
    NSString *line = [NSString stringWithFormat:@"claude mcp add -s user limark -- %@ mcp", path];
    if (says(@"Connect Claude Code to your notes", [NSString stringWithFormat:@"%@\n\nRun this in Terminal:\n\n%@", reach, line], @"Copy Command", @"Cancel")) copied(line);
    return 0;
  }
  NSString *text = written(@{ @"mcpServers": @{ @"limark": server() } });
  if (says(@"Connect another app to your notes", [NSString stringWithFormat:@"%@\n\nAdd this to the app\u2019s MCP settings:\n\n%@", reach, text], @"Copy", @"Cancel")) copied(text);
  return 0;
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
      } else if ([s hasPrefix:@"connect "]) {
        pid_t child;
        char *args[] = { (char *)self, "--connect", line + 8, NULL };
        if (posix_spawn(&child, self, NULL, NULL, args, environ) == 0) while (waitpid(child, NULL, 0) < 0 && errno == EINTR) {}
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
    if (strcmp(mode, "--connect") == 0) return argc > 2 ? connect_to(@(argv[2])) : 2;
    if (strcmp(mode, "--config") == 0) {
      NSUInteger others;
      NSDictionary *d = argc > 2 ? connected([NSData dataWithContentsOfFile:@(argv[2])], &others) : nil;
      if (d) fputs(written(d).UTF8String, stdout);
      return d ? 0 : 1;
    }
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
