# Hassam: daily log

## Days 4-5 (Nov 17): Git setup and Flutter skeleton

**What we did**
- Created the private GitHub repository and one branch per member.
- Created the Flutter project (Android only) and added `go_router`.
- Built the shared skeleton: theme colours from Figma, routes for all ten
  screens, a bottom tab bar, and stub screens with owners named.
- Added CI (`flutter analyze` and `flutter test` on every push) and Dependabot.

**Why**
- One folder per feature means the team rarely edits the same file.
- CI catches a broken push straight away.

**Security link:** SEC-19 (dependency updates) started with Dependabot.

**Likely viva questions**
1. *Why does each member have a branch?* So unfinished work never breaks `main`,
   and a pull request lets a teammate check it first.
2. *What does CI do?* It runs the analyzer and the tests on GitHub on every push.
3. *Why go_router?* All routes live in one file and the bottom tabs keep their state.

## Chunk 1 (Nov 21-23): foundation, validation, backend start

_(Hassam writes this entry when the chunk is done. See HASSAM_chunk1.md.)_
