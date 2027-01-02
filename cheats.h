// Saiyume: cheats and fast forward, added to GameDriver.h by saiyume.py.
#include <mgba/core/cheats.h>
static int pace = 1;
static unsigned beat;
void gameSetSpeed(int speed) { pace = speed < 1 ? 1 : speed > 4 ? 4 : speed; }
void gameCheatsClear(void) {
  if (!core) return;
  struct mCheatDevice *device = core->cheatDevice(core);
  if (!device) return;
  while (mCheatSetsSize(&device->cheats)) {
    struct mCheatSet *set = *mCheatSetsGetPointer(&device->cheats, mCheatSetsSize(&device->cheats) - 1);
    set->enabled = false;
    mCheatRefresh(device, set);  // Puts patched cartridge bytes back.
    mCheatRemoveSet(device, set);
    mCheatSetDeinit(set);
  }
}
// One cheat, one code per line. Nothing is added unless every line is readable.
bool gameCheatAdd(const char *text) {
  if (!core || !text) return false;
  struct mCheatDevice *device = core->cheatDevice(core);
  if (!device) return false;
  struct mCheatSet *set = device->createSet(device, NULL);
  size_t count = mCheatSetsSize(&device->cheats);
  if (count) set->copyProperties(set, *mCheatSetsGetPointer(&device->cheats, count - 1));
  bool good = true;
  int lines = 0;
  while (*text && good) {
    char line[64];
    size_t n = 0, length = strcspn(text, "\r\n");
    const char *at = text, *end = text + length;
    while (at < end && (*at == ' ' || *at == '\t')) at++;
    while (at < end && n < sizeof line - 1) line[n++] = *at++;
    while (n && (line[n - 1] == ' ' || line[n - 1] == '\t')) n--;
    line[n] = 0;
    good = at == end;
    if (good && n) good = ++lines <= 4096 && mCheatAddLine(set, line, 0);
    text = end;
    while (*text == '\r' || *text == '\n') text++;
  }
  if (!good || !lines) {
    mCheatSetDeinit(set);
    return false;
  }
  mCheatAddSet(device, set);
  return true;
}
