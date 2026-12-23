// What Markdown.app starts: finds the notes' folder and becomes the Limen
// program, granted that folder and nothing else of the disk.
//
//   Markdown            the window. Asks for the folder the first time, and
//                       again when Option is held or the folder is gone.
//   Markdown mcp        the MCP server for the same folder
//   Markdown --folder   says which folder it is
//
// A Limen program holds only what it is granted as it starts, so it can't
// ask for a folder itself.
#import <AppKit/AppKit.h>
#include <spawn.h>
#include <unistd.h>

extern char **environ;

static NSString *kept(void) {
  NSString *support = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES).firstObject;
  return [support stringByAppendingPathComponent:@"Markdown/folder"];
}

static NSString *folder(void) {
  NSString *f = [NSString stringWithContentsOfFile:kept() encoding:NSUTF8StringEncoding error:nil];
  BOOL dir = NO;
  return f.length && [NSFileManager.defaultManager fileExistsAtPath:f isDirectory:&dir] && dir ? f : nil;
}

// In a process of its own: one that has shown a window can't become another
// program that shows one.
static int choose(void) {
  [NSApplication sharedApplication];
  NSApp.activationPolicy = NSApplicationActivationPolicyAccessory;
  NSOpenPanel *p = [NSOpenPanel openPanel];
  p.canChooseFiles = NO;
  p.canChooseDirectories = YES;
  p.canCreateDirectories = YES;
  p.message = @"Choose the folder that holds your notes, or make a new one.";
  p.prompt = @"Use This Folder";
  NSString *now = folder();
  p.directoryURL = now ? [NSURL fileURLWithPath:now] : [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
  [NSApp activateIgnoringOtherApps:YES];
  if ([p runModal] != NSModalResponseOK) return 1;
  NSString *f = p.URL.URLByResolvingSymlinksInPath.path, *to = kept();
  NSError *e = nil;
  [NSFileManager.defaultManager createDirectoryAtPath:to.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:&e];
  if (!e) [f writeToFile:to atomically:YES encoding:NSUTF8StringEncoding error:&e];
  if (e) { [[NSAlert alertWithError:e] runModal]; return 1; }
  return 0;
}

static int ask(const char *self) {
  pid_t child;
  int status = 1;
  char *args[] = { (char *)self, "--choose", NULL };
  if (posix_spawn(&child, self, NULL, NULL, args, environ) != 0) return 1;
  while (waitpid(child, &status, 0) < 0 && errno == EINTR) {}
  return WIFEXITED(status) ? WEXITSTATUS(status) : 1;
}

int main(int argc, char **argv) {
  @autoreleasepool {
    const char *self = NSBundle.mainBundle.executablePath.fileSystemRepresentation;
    NSString *program = [NSBundle.mainBundle.executablePath.stringByDeletingLastPathComponent stringByAppendingPathComponent:@"markdown-notes"];
    const char *mode = argc > 1 ? argv[1] : "";
    if (strcmp(mode, "--choose") == 0) return choose();
    if (strcmp(mode, "--folder") == 0) {
      NSString *f = folder();
      if (f) puts(f.fileSystemRepresentation);
      return f ? 0 : 1;
    }
    BOOL mcp = strcmp(mode, "mcp") == 0;
    BOOL again = (CGEventSourceFlagsState(kCGEventSourceStateCombinedSessionState) & kCGEventFlagMaskAlternate) != 0;
    if (!mcp && (again || !folder()) && ask(self) != 0 && !folder()) return 0;   // cancelled
    NSString *f = folder();
    if (!f) {
      fputs("Markdown: open the app once to choose the notes' folder\n", stderr);
      return 1;
    }
    char *grant = strdup([@"fs=" stringByAppendingString:f].fileSystemRepresentation), *name = strdup(program.fileSystemRepresentation);
    if (mcp) execl(name, name, "--grant", grant, "--", "mcp", NULL);
    else execl(name, name, "--grant", grant, "--grant", "ui=window", "--grant", "ui=files", "--grant", "ui=clipboard", NULL);
    perror("Markdown");
    return 1;
  }
}
