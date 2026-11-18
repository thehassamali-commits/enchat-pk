# enchat.pk project report

## Days 4-5 (Nov 17): Git setup and Flutter skeleton

**What we did**
- Created the private GitHub repository and one branch per member.
- Created the Flutter project (Android only), added `go_router` for navigation.
- Built the shared skeleton: theme colours from Figma, routes for all ten screens,
  a bottom tab bar, and a stub screen for each screen with its owner named.
- Added CI (runs `flutter analyze` and `flutter test` on every push) and Dependabot.

**Why**
- One folder per feature means Abdullah and Fawad rarely edit the same file.
- CI means a broken push shows up straight away.

**Security link**
- SEC-19 (dependency updates) started with Dependabot. SEC-02 (no secrets in Git) follows next.

**Likely viva questions**
1. *Why does each member have a branch?* So half-finished work never breaks `main`,
   and a pull request lets a teammate check it first.
2. *What does CI do?* It runs the analyzer and the tests on GitHub every time code
   is pushed, so a broken change is caught early.
3. *Why go_router?* It keeps all routes in one file and handles the bottom tabs
   while keeping each tab's screen state.
