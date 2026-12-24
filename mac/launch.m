// What Limark.app starts: finds the notes' folders and becomes the Limen
// program, granted those folders and nothing else of the disk.
//
//   Limark            the window. Asks for a folder the first time, and
//                     again when Option is held or all of them are gone.
//   Limark mcp        the MCP server for the folders that are shared
//   Limark --folders  says which are open, a line each
//   Limark --shared   and which are shared
//   Limark --config FILE
//                     says what Claude Desktop's settings, FILE, would be
//                     with that server in them
//
// A Limen program holds only what it is granted as it starts: the folders that
// are open, and those that were, so that it can go back to one. Another it gets
// only from the person, in a panel that is not its own. Beside a window goes a
// second process of this program, --beside, which hears what the window says
// (app/desk.lmn) and keeps it for the next time: how the window looked, and
// which folders are open. It also connects assistants to the MCP server, once a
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
// "open" has the folders that are open, in the order they came, "folders"
// those that were, the last one first, "shared" those that assistants reach,
// and "seen" how the window of each set of them looked, by `set_of`.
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
  for (NSString *name in @[@"open", @"shared"]) {
    NSMutableArray *some = [NSMutableArray array];
    NSArray *was = [v isKindOfClass:NSDictionary.class] ? v[name] : nil;
    // up to version 0.2.0 one folder was open, and assistants reached it
    if (![was isKindOfClass:NSArray.class]) was = folders.count ? @[folders[0]] : @[];
    for (id f in was) if ([f isKindOfClass:NSString.class] && ![some containsObject:f]) [some addObject:f];
    k[name] = some;
  }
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
static NSArray *there(NSArray *all) {
  return [all filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSString *p, NSDictionary *b) { return is_dir(p); }]];
}
static NSString *set_of(NSArray *open) { return [open componentsJoinedByString:@"\n"]; }
// Every note in a folder is read, so not all there is.
static BOOL is_wide(NSString *dir) { return [@[@"/", @"/Users", NSHomeDirectory(), [NSHomeDirectory() stringByAppendingPathComponent:@"Library"]] containsObject:dir]; }
// `open` are the folders that are open from now on, after `was`, and the window
// goes on as it looks; `note` is the one it begins at.
static NSError *turn_to(NSArray *open, NSArray *was, NSString *note) {
  NSMutableDictionary *k = kept();
  NSMutableArray *all = k[@"folders"];
  NSMutableDictionary *seen = k[@"seen"];
  // those that came or went are the last ones
  for (NSArray *some in @[was, open])
    for (NSString *f in some) {
      if ([was containsObject:f] && [open containsObject:f] && [all containsObject:f]) continue;
      [all removeObject:f];
      [all insertObject:f atIndex:0];
    }
  while (all.count > 10) [all removeLastObject];
  k[@"open"] = open;
  id from = seen[set_of(was.count ? was : open)];
  NSMutableDictionary *now = [from isKindOfClass:NSDictionary.class] ? [from mutableCopy] : [NSMutableDictionary dictionary];
  if (note) now[@"open"] = note;
  seen[set_of(open)] = now;
  // sets with a folder that is long gone
  for (NSString *set in seen.allKeys)
    for (NSString *f in [set componentsSeparatedByString:@"\n"])
      if (![all containsObject:f] && ![open containsObject:f]) [seen removeObjectForKey:set];
  return keep(k);
}
// What the window calls the folders: what a link can say, each once.
static NSArray *names_of(NSArray *open) {
  NSMutableArray *names = [NSMutableArray array];
  NSMutableSet *had = [NSMutableSet set];
  for (NSString *f in open) {
    NSString *base = [[f.lastPathComponent componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"\\:[]#|\n"]] componentsJoinedByString:@"-"];
    if ([base hasPrefix:@"."]) base = [@"_" stringByAppendingString:base];
    NSString *name = base;
    for (int n = 2; [had containsObject:name.lowercaseString]; n++) name = [NSString stringWithFormat:@"%@ %d", base, n];
    [had addObject:name.lowercaseString];
    [names addObject:name];
  }
  return names;
}
// How the program is told of them.
static NSArray *homes_of(NSArray *open, NSArray *shared) {
  NSArray *names = names_of(open);
  NSMutableArray *homes = [NSMutableArray array];
  for (NSUInteger i = 0; i < open.count; i++) [homes addObject:@{ @"name": names[i], @"path": open[i], @"shared": @([shared containsObject:open[i]]) }];
  return homes;
}

// ---------- asking for a folder ----------

// In a process of its own: one that has shown a window can't become another
// program that shows one. Says the path that was chosen.
static int choose(void) {
  NSArray *open = there(kept()[@"open"]);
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
  NSString *now = open.firstObject;
  p.directoryURL = now ? [NSURL fileURLWithPath:now].URLByDeletingLastPathComponent : [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
  for (;;) {
    [NSApp activateIgnoringOtherApps:YES];
    if ([p runModal] != NSModalResponseOK) return 1;
    NSString *path = p.URL.URLByResolvingSymlinksInPath.path;
    if (!is_wide(is_dir(path) ? path : path.stringByDeletingLastPathComponent)) {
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
// The folder of a path that was chosen, and the note there if it is one.
static NSString *dir_of(NSString *path) { return is_dir(path) ? path : path.stringByDeletingLastPathComponent; }
static NSString *note_of(NSString *path) { return is_dir(path) ? nil : path; }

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
static NSString *reach(void) {
  NSMutableArray *names = [NSMutableArray array];
  for (NSString *f in there(kept()[@"shared"])) [names addObject:[NSString stringWithFormat:@"\u201c%@\u201d", f.lastPathComponent]];
  return [NSString stringWithFormat:@"It can read, search, write and move the notes in %@, and in folders you share later. It can\u2019t delete them.", [NSListFormatter localizedStringByJoiningStrings:names]];
}
static int connect_desktop(void) {
  // where a link leads, so that the link stays
  NSString *file = support(@"Claude/claude_desktop_config.json").stringByResolvingSymlinksInPath;
  NSFileManager *m = NSFileManager.defaultManager;
  if (!is_dir(support(@"Claude"))) {
    says(@"Claude Desktop has not been opened on this Mac.", @"Open it once, then connect it here.", @"OK", nil);
    return 1;
  }
  BOOL had = [m fileExistsAtPath:file];
  NSData *was = had ? [NSData dataWithContentsOfFile:file] : nil;
  NSUInteger others = 0;
  NSDictionary *now = had && !was ? nil : connected(was, &others);
  if (!now) {
    says(@"Claude Desktop\u2019s settings can\u2019t be read.", [NSString stringWithFormat:@"%@ is not as it should be, so Limark leaves it alone.", file], @"OK", nil);
    return 1;
  }
  if (was && [now isEqual:[NSJSONSerialization JSONObjectWithData:was options:0 error:nil]]) {
    says(@"Claude Desktop is connected already.", @"If it doesn\u2019t show Limark\u2019s tools, quit it and open it again.", @"OK", nil);
    return 0;
  }
  NSString *kept = others == 0 ? @"" : others == 1 ? @" The server that is there stays." : [NSString stringWithFormat:@" The %lu servers that are there stay.", (unsigned long)others];
  NSString *text = [NSString stringWithFormat:@"%@\n\nLimark adds itself to Claude Desktop\u2019s settings:\n%@\n\n%@%@", reach(), file, had ? @"A copy of them as they are now is kept beside them." : @"There are none yet, so it makes them.", kept];
  if (!says(@"Connect Claude Desktop to your notes?", text, @"Connect", @"Cancel")) return 1;
  NSError *e = nil;
  // they may have changed while the question was there
  if (had && ![was isEqual:[NSData dataWithContentsOfFile:file]]) {
    says(@"Claude Desktop\u2019s settings changed just now.", @"Nothing was written. Try again.", @"OK", nil);
    return 1;
  }
  NSNumber *mode = had ? [m attributesOfItemAtPath:file error:nil][NSFilePosixPermissions] : @0600;
  if (had) {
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
    if (says(@"Connect Claude Code to your notes", [NSString stringWithFormat:@"%@\n\nRun this in Terminal:\n\n%@", reach(), line], @"Copy Command", @"Cancel")) copied(line);
    return 0;
  }
  NSString *text = written(@{ @"mcpServers": @{ @"limark": server() } });
  if (says(@"Connect another app to your notes", [NSString stringWithFormat:@"%@\n\nAdd this to the app\u2019s MCP settings:\n\n%@", reach(), text], @"Copy", @"Cancel")) copied(text);
  return 0;
}

// ---------- beside a window ----------

static id parsed(NSString *s) {
  return [NSJSONSerialization JSONObjectWithData:[s dataUsingEncoding:NSUTF8StringEncoding] options:NSJSONReadingFragmentsAllowed error:nil];
}
// The window is process `pid`, whose folders are `open`. What it says comes on
// standard input, which ends when it does.
static int beside(const char *self, pid_t pid, NSArray *open) {
  char *line = NULL;
  size_t room = 0;
  for (ssize_t n; (n = getline(&line, &room, stdin)) > 0;) {
    @autoreleasepool {
      if (line[n - 1] == '\n') line[n - 1] = 0;
      NSString *s = @(line) ?: @"";
      if ([s hasPrefix:@"keep "]) {
        NSDictionary *seen = parsed([s substringFromIndex:5]);
        if (![seen isKindOfClass:NSDictionary.class]) continue;
        NSMutableDictionary *k = kept();
        k[@"seen"][set_of(open)] = seen;
        keep(k);
      } else if ([s hasPrefix:@"open "]) {
        // what the person picked, or closed
        NSArray *all = parsed([s substringFromIndex:5]);
        NSMutableArray *now = [NSMutableArray array];
        if ([all isKindOfClass:NSArray.class])
          for (NSString *f in all) if ([f isKindOfClass:NSString.class] && [f hasPrefix:@"/"] && is_dir(f) && !is_wide(f)) [now addObject:f];
        if (!now.count) continue;
        turn_to(now, open, nil);
        open = now;
      } else if ([s hasPrefix:@"share "] || [s hasPrefix:@"keep-private "]) {
        NSString *f = parsed([s substringFromIndex:[s rangeOfString:@" "].location + 1]);
        NSMutableDictionary *k = kept();
        if (![open containsObject:f]) continue;
        [k[@"shared"] removeObject:f];
        if ([s hasPrefix:@"share "]) [k[@"shared"] addObject:f];
        keep(k);
      } else if ([s hasPrefix:@"connect "]) {
        pid_t child;
        char *args[] = { (char *)self, "--connect", line + 8, NULL };
        if (posix_spawn(&child, self, NULL, NULL, args, environ) == 0) while (waitpid(child, NULL, 0) < 0 && errno == EINTR) {}
        [[NSRunningApplication runningApplicationWithProcessIdentifier:pid] activateWithOptions:0];
      }
    }
  }
  return 0;
}
// Starts that process, and has what is written on standard output go to it.
static void stand_beside(const char *self, NSArray *open) {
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
  char **args = calloc(open.count + 4, sizeof *args);
  int n = 0;
  args[n++] = (char *)self;
  args[n++] = "--beside";
  args[n++] = me;
  for (NSString *f in open) args[n++] = strdup(f.fileSystemRepresentation);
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
    if (strcmp(mode, "--beside") == 0) {
      NSMutableArray *open = [NSMutableArray array];
      for (int i = 3; i < argc; i++) [open addObject:@(argv[i])];
      return open.count ? beside(self, atoi(argv[2]), open) : 2;
    }
    if (strcmp(mode, "--folders") == 0 || strcmp(mode, "--shared") == 0) {
      NSArray *all = there(kept()[strcmp(mode, "--shared") ? @"open" : @"shared"]);
      for (NSString *f in all) puts(f.fileSystemRepresentation);
      return all.count ? 0 : 1;
    }
    BOOL mcp = strcmp(mode, "mcp") == 0;
    BOOL again = (CGEventSourceFlagsState(kCGEventSourceStateCombinedSessionState) & kCGEventFlagMaskAlternate) != 0;
    NSArray *open = there(kept()[mcp ? @"shared" : @"open"]);
    if (!mcp && (again || !open.count)) {
      NSString *path = ask(self);
      NSError *e = path ? turn_to(@[dir_of(path)], @[], note_of(path)) : nil;
      if (e) {
        fprintf(stderr, "Limark: %s\n", e.localizedDescription.UTF8String);
        return 1;
      }
      open = there(kept()[@"open"]);
      if (!open.count) return 0;   // cancelled
    }
    if (!open.count) {
      fputs("Limark: no folder is shared with assistants. Open the app, and share one under File > Assistants.\n", stderr);
      return 1;
    }
    NSMutableArray *args = [NSMutableArray arrayWithObject:program];
    void (^grant)(NSString *) = ^(NSString *s) { [args addObjectsFromArray:@[@"--grant", s]]; };
    for (NSUInteger i = 0; i < open.count; i++) grant([(i ? [NSString stringWithFormat:@"folder=%lu=", (unsigned long)i] : @"fs=") stringByAppendingString:open[i]]);
    NSMutableDictionary *k = kept(), *start = [NSMutableDictionary dictionary];
    NSMutableArray *were = [there(k[@"folders"]) mutableCopy];
    [were removeObjectsInArray:open];
    if (!mcp) for (NSUInteger i = 0; i < were.count; i++) grant([NSString stringWithFormat:@"folder=was%lu=%@", (unsigned long)i, were[i]]);
    if (!mcp) for (NSString *s in @[@"ui=window", @"ui=files", @"ui=clipboard"]) grant(s);
    start[@"open"] = homes_of(open, k[@"shared"]);
    if (!mcp) {
      start[@"folders"] = were;
      start[@"shared"] = k[@"shared"];
      if (k[@"seen"][set_of(open)]) start[@"seen"] = k[@"seen"][set_of(open)];
    }
    NSData *d = [NSJSONSerialization dataWithJSONObject:start options:0 error:nil];
    [args addObjectsFromArray:@[@"--", mcp ? @"mcp" : @"window", [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding]]];
    char **list = calloc(args.count + 1, sizeof *list);
    for (NSUInteger i = 0; i < args.count; i++) list[i] = strdup([args[i] UTF8String]);
    if (!mcp) stand_beside(self, open);
    execv(list[0], list);
    perror("Limark");
    return 1;
  }
}
