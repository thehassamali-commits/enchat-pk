# Fawad: Chunk 1 (Nov 21-23): Protection Center and Profile

**What I did**
- `ProtectionSettings` with six switches (Meet to connect only, Block screenshots,
  Hide chats when idle, Private keyboard, App lock, Unlock log) and three
  presets (Everyday, Private, Maximum).
- Protection Center screen and Profile screen, with tests for every switch and preset.

**Why**
- One object holds all switches; screens listen and redraw. "Custom" appears when
  the mix matches no preset.

**Security link:** the switches become real in Chunk 5 (SEC-09 to SEC-11).

**Likely viva questions**
1. *How does the screen update when a switch changes?* `ChangeNotifier` calls
   `notifyListeners`, and `Provider` rebuilds the listeners.
2. *How is "Custom" detected?* `currentPreset` returns null when no preset matches.
3. *Do the switches protect anything yet?* No. Real protection starts in Chunk 5.
