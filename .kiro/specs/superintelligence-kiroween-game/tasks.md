# Implementation Plan: Superintelligence Kiroween Game

## Overview

Dart / Flutter Web, built in 14 tasks. The pure-Dart rule engine and solver come first, then a playable Level 1 with placeholder art, then art, backend, WARD chat, remaining levels, polish, and deployment. Each task ends in something testable or demoable. Tasks marked `*` are optional tests.

User-run steps (the agent never performs these and never writes secret values into any file):
- `supabase login` and `supabase link --project-ref <your-ref>`, then `supabase db push` (Task 5).
- `supabase secrets set DEEPSEEK_API_KEY=<your key>` and `DEEPSEEK_MODEL=<model name>`, then `supabase functions deploy warden-chat` (Task 6).
- Rotate any secret that was ever pasted into chat, committed, or otherwise leaked (DeepSeek key, Supabase service role key) before the first deploy (Task 14).
- Supply `SUPABASE_URL` and `SUPABASE_ANON_KEY` as build-time values; only variable names go in `.env.example`.

## Tasks

- [x] 1. Scaffold, env config, i18n, CJK fonts, title page
  - [x] 1.1 Create the Flutter Web project with Riverpod and go_router; add `lib/` layout (`domain/ data/ state/ ui/ art/ l10n/`)
    - Add `.gitignore` entries for `.env`, `.env.*` (except `.env.example`), `supabase/.env`
    - Add `.env.example` listing `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `DEEPSEEK_API_KEY`, `DEEPSEEK_MODEL` names only
    - Read Supabase values via `String.fromEnvironment`; no Flame dependency
    - _Requirements: 13.1, 13.3, 16.1_
  - [x] 1.2 Add `Palette` theme, `gen_l10n` with `app_en.arb` / `app_zh.arb`, `tr(key)` English fallback, `localeProvider` (saved preference, then browser language, then `en`)
    - Bundle subsetted comic Latin font and Noto Sans SC in `pubspec.yaml`
      - DEVIATION: font download from GitHub was blocked on this machine; the app uses system font stacks plus Flutter Web's CJK fallback font (see README). Bundling a subset under `assets/fonts/` remains open.
    - Build the title page with a language switch that updates text without reload
    - Demo: `flutter run -d chrome` shows the title in both languages
    - _Requirements: 10.1, 10.2, 10.3, 10.5, 11.2, 11.3_
  - [x]* 1.3 Write property test for translation fallback
    - **Property 16: Translation fallback**
    - **Validates: Requirements 10.5**
  - [x]* 1.4 Write property test for locale preference round trip
    - **Property 17: Locale preference round trip**
    - **Validates: Requirements 10.2, 10.3**
  - [x]* 1.5 Write unit and smoke tests: ARB key parity, secrets scan script (`sk-` pattern, `service_role`), `.gitignore` and `.env.example` check
    - _Requirements: 10.1, 13.2, 13.3_

- [x] 2. Pure-Dart rule engine and BFS solver
  - [x] 2.1 Implement models, `evaluate`, `applyEdit` with `RejectReason`, and contradiction detection in `lib/domain/`
    - No Flutter imports; fixed pass order and pass cap
    - _Requirements: 1.2, 1.3, 1.4, 3.3_
  - [x] 2.2 Implement `LevelSession` with history, `apply`, `undo`, and completion flag tied to `goalReached`
    - _Requirements: 1.5, 1.6_
  - [x] 2.3 Implement `solve(LevelDef)` BFS with canonical-key visited set and `maxEdits` bound, using the same `evaluate` and `applyEdit`
    - _Requirements: 6.1, 6.4_
  - [x]* 2.4 Write property test for evaluation determinism
    - **Property 1: Evaluation is deterministic**
    - **Validates: Requirements 1.2, 1.3**
  - [x]* 2.5 Write property test for rejected edits
    - **Property 2: Disallowed edits are rejected without change**
    - **Validates: Requirements 1.4**
  - [x]* 2.6 Write property tests for completion and undo
    - **Property 3: Completion matches the Goal**
    - **Property 4: Undo round trip**
    - **Validates: Requirements 1.5, 1.6**
  - [x]* 2.7 Write property test for solver against brute force
    - **Property 10: Solver finds shortest paths**
    - **Validates: Requirements 6.1, 6.4**
  - [x] 2.8 Write unit tests for edge cases: empty rule list, duplicate thresholds, contradicting rules, each of the five ops
    - _Requirements: 1.2, 1.4_

- [x] 3. Level JSON format and playable Level 1 with placeholder art
  - [x] 3.1 Implement the JSON parser and schema validation for `LevelDef`; author `assets/levels/level1.json` (Inkwell Vale)
    - Add en/zh text keys for Level 1 rules, goal, and 3+ fallback lines
    - _Requirements: 2.1, 3.1, 3.2, 10.1_
  - [x] 3.2 Build the level screen: Rule Card list (flat placeholder boxes), selection detail showing condition, effect, category, edit controls, rejection message, undo, goal status, completed banner
    - Respond to edits synchronously so goal status updates well under 200 ms
    - Demo: Level 1 is playable end to end in the browser
    - _Requirements: 1.1, 1.2, 1.4, 1.5, 1.6, 3.3, 12.3_
  - [x] 3.3 Write the solvability test that loads every `assets/levels/*.json`, runs `solve`, replays the path, and fails naming the level number
    - **Property 11: All seven authored levels are solvable**
    - **Validates: Requirements 6.2, 6.3**
  - [x]* 3.4 Write widget tests: edit updates goal status, rejected edit shows message, undo restores
    - _Requirements: 1.2, 1.4, 1.6_
  - [x]* 3.5 Write unit tests: level JSON schema, every rule id has en and zh text, fictional-name denylist check
    - _Requirements: 3.1, 3.2, 16.2_

- [x] 4. Comic art system and layered hero
  - [x] 4.1 Implement `RuleCardPainter`, `BalloonPainter`, halftone overlay, and `ZonePainter` for Inkwell Vale using only `CustomPainter`; replace placeholder cards
    - _Requirements: 11.1, 11.2, 11.3_
  - [x] 4.2 Implement `EverymanPainter` layered by Stage 0-7 and the shared `const` stage/gear list; show the hero and gear inventory on the level screen
    - Demo: a debug stage slider shows all eight looks
    - _Requirements: 4.1, 4.3, 11.4_
  - [x]* 4.3 Write property test for gear by stage
    - **Property 7: Gear follows stage**
    - **Validates: Requirements 4.3**
  - [ ]* 4.4 Write golden tests: stages 0-7 pairwise distinct; palette tokens used; assert no image assets in `pubspec.yaml`
    - _Requirements: 11.1, 11.4_

- [x] 5. Supabase migrations, RLS, anonymous auth, progress save with offline fallback, level map
  - [x] 5.1 Write `supabase/migrations/` for `progress`, `ai_rules`, `ai_turns`, `warden_rate` with RLS enabled, owner-only select/insert/update policies for `authenticated`, and no `anon` policies
    - User-run: `supabase login`, `supabase link`, `supabase db push`
      - Migration written; NOT yet applied (pooler reported "tenant not found", direct host has no DNS here). Anonymous sign-ins are disabled on the project.
    - _Requirements: 8.1, 8.2, 8.3, 8.4, 8.5_
  - [x] 5.2 Implement Supabase bootstrap with anonymous sign-in, `LocalStore`, and `ProgressRepository`: save completed levels and stage, log rule edits to `ai_rules`, queue failed writes, merge on reconnect (set union, max stage clamped to 7), discard corrupt local JSON
    - _Requirements: 7.1, 7.2, 7.3, 7.4, 7.6, 7.7_
  - [x] 5.3 Build the level map screen and `progressProvider`: sequential locking, replay of completed levels, Stage advance only on first completion, Everyman and gear shown on the map
    - Demo: complete Level 1, reload, progress restored (remote or local)
    - _Requirements: 2.3, 2.4, 2.5, 4.1, 4.2, 4.4, 7.3_
  - [x]* 5.4 Write property tests for unlock rules and stage advance
    - **Property 5: Level lock progression**
    - **Property 6: Stage advance and replay stability**
    - **Validates: Requirements 2.3, 2.4, 2.5, 4.2, 4.4**
  - [x]* 5.5 Write property test for sync merge
    - **Property 12: Sync merge is idempotent and monotone**
    - **Validates: Requirements 7.6, 7.7**
  - [ ]* 5.6 Write RLS integration test against local Supabase: cross-user read/write denied, unauthenticated denied, client access to `warden_rate` denied
    - _Requirements: 8.1, 8.2, 8.3, 8.4, 8.5_

- [x] 6. warden-chat Edge Function and client dialogue with fallbacks
  - [x] 6.1 Implement `supabase/functions/warden-chat` in TypeScript: JWT check, body validation (400 above 1000 chars), rate limit via `warden_rate` (429 above 10 per 60 s), persona prompt with 280-char limit and delimited untrusted player text, 6 s DeepSeek timeout, reply validator, fallback response with `fallback: true`
    - Read `DEEPSEEK_API_KEY` and `DEEPSEEK_MODEL` only from `Deno.env`; never log player text or keys
    - Keep guards as pure exported functions for testing
    - User-run: `supabase secrets set DEEPSEEK_API_KEY=...`, `supabase functions deploy warden-chat`
    - _Requirements: 9.1, 9.2, 9.3, 9.4, 9.5, 9.6, 9.7, 13.2_
  - [x] 6.2 Implement `WardService` (8 s timeout, any error, non-200, or bad shape yields a local fallback line chosen by edit count), the speech-balloon dialogue UI, and `ai_turns` logging; send the current locale
    - Outcomes never read WARD output
    - Demo: with the function undeployed, balloons show fallback lines and Level 1 still completes
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 7.5, 10.4_
  - [x]* 6.3 Write `deno test` property tests for the guards
    - **Property 13: Request size guard**
    - **Property 14: Rate limit window**
    - **Property 15: Reply validation**
    - **Validates: Requirements 9.3, 9.4, 9.6**
  - [x]* 6.4 Write property tests for `WardService`
    - **Property 8: Outcomes ignore WARD output**
    - **Property 9: Fallback on any WARD failure**
    - **Validates: Requirements 5.3, 5.4, 9.7**
  - [ ]* 6.5 Write Edge Function integration tests with a stubbed DeepSeek: 200, 400, 401, 429, timeout fallback
    - _Requirements: 9.1, 9.3, 9.4, 9.7_

- [x] 7. Level 2: Atelier Spire (Creation)
  - [x] 7.1 Add `level2.json` (toggle, swapEffect), zone art, en/zh text, and 3+ fallback lines per locale; register it in the level map
    - Demo: Level 2 unlocks and plays; the solvability test from 3.3 covers it
    - _Requirements: 2.1, 2.2, 3.1, 3.2, 10.1_

- [x] 8. Level 3: Murmur Hollow (Speech)
  - [x] 8.1 Add `level3.json` (toggle, relaxCondition), zone art, en/zh text, fallback lines
    - _Requirements: 2.1, 2.2, 3.1, 3.2, 10.1_

- [x] 9. Level 4: Echo Terrace (Speech)
  - [x] 9.1 Add `level4.json` (setThreshold, swapEffect) with a contradiction between a censor rule and a delivery rule; zone art, en/zh text, fallback lines
    - _Requirements: 1.2, 2.1, 2.2, 3.1, 3.2, 10.1_

- [x] 10. Level 5: Lantern Gate (Movement)
  - [x] 10.1 Add `level5.json` (toggle, removeRule) with a permit chain; zone art, en/zh text, fallback lines
    - _Requirements: 2.1, 2.2, 3.1, 3.2, 10.1_

- [x] 11. Level 6: Cinder Rail (Movement)
  - [x] 11.1 Add `level6.json` (setThreshold, relaxCondition) with curfew and fee rules; zone art, en/zh text, fallback lines
    - _Requirements: 2.1, 2.2, 3.1, 3.2, 10.1_

- [x] 12. Level 7: WARD Citadel and ending
  - [x] 12.1 Add `level7.json` (all five ops, locked WARD rules, one rule per theme), citadel art, en/zh text, fallback lines
    - _Requirements: 2.1, 2.2, 3.1, 3.2, 10.1_
  - [x] 12.2 Build the ending screen shown after Level 7 first completion (Stage 7 hero with Crown of Rules, closing WARD balloon, return to map)
    - Demo: play Levels 1-7 from a fresh session to the ending
    - _Requirements: 4.2, 4.3, 5.5_
  - [x]* 12.3 Write a widget test that fails every WARD request and completes Levels 1-7 by replaying solver paths
    - _Requirements: 5.5, 6.2_

- [x] 13. Polish, hints, accessibility, CI solver tests
  - [x] 13.1 Add a hint action that reveals the first edit of the solver path as a highlighted card (local, no network)
    - _Requirements: 1.7, 1.8, 6.1_
  - [x] 13.2 Make all edit controls operable by mouse, touch, and keyboard (focus order, Enter/Space, visible focus); make layouts responsive from 360 to 1920 px; add semantic labels
    - _Requirements: 12.2, 12.4_
  - [x] 13.3 Add a CI workflow running `flutter analyze`, `flutter test` (including solvability), `deno test`, and the secrets scan; no secrets in the workflow file
    - _Requirements: 6.2, 6.3, 13.2_
  - [ ]* 13.4 Write widget tests at widths 360 and 1920 (no overflow) and keyboard-only completion of Level 1
    - Width tests done (360 and 1920, zh); keyboard-only completion test still open
    - _Requirements: 12.2, 12.4_

- [ ] 14. Deployment and project story
  - [x] 14.1 Write `README.md` (overview, setup, run, test, build, Backend setup, Edge Function deployment, static hosting, and a statement that the user supplies all secrets) and add a single build script or documented `flutter build web --release --dart-define=...` command
    - _Requirements: 13.4, 14.1, 14.2, 14.3, 15.2_
  - [x] 14.2 Write `docs/project-story.md` with LaTeX for the rewrite model (rule set, fixpoint evaluation, goal predicate) and `docs/demo-script.md` covering Levels 1-7 and one fallback dialogue demonstration
    - _Requirements: 15.1, 15.3_
  - [x] 14.3 Add static-host config (for example SPA rewrite file) and a build smoke check
    - User-run before deploy: rotate any leaked secrets, then deploy `build/web`
    - _Requirements: 14.1, 14.2_
  - [ ] 14.4 Run a manual cross-browser check of the deployed build on desktop Chrome, Edge, and Safari: title page, Level 1 play, locale switch, and keyboard edit controls
    - Record the browser versions and results in `README.md`
    - Headless Chrome on macOS checked against a local build; Edge and Safari and the deployed build are still open
    - _Requirements: 12.1_

- [ ] 15. Final checkpoint
  - Ensure all tests pass, ask the user if questions arise.

## Requirement-to-Task Mapping (Requirement 16.4)

| Outline task | Requirements |
|---|---|
| 1 Scaffold, env, i18n, fonts, title | 10.1, 10.2, 10.3, 10.5, 11.2, 11.3, 13.1, 13.3, 16.1 |
| 2 Rule engine and BFS solver | 1.2-1.6, 3.3, 6.1, 6.4 |
| 3 Level JSON and playable Level 1 | 1.1-1.6, 2.1, 3.1-3.3, 6.2, 6.3, 12.3 |
| 4 Comic art and layered hero | 4.1, 4.3, 11.1-11.4 |
| 5 Supabase, RLS, auth, progress, map | 2.3-2.5, 4.1, 4.2, 4.4, 7.1-7.4, 7.6, 7.7, 8.1-8.5 |
| 6 warden-chat and client dialogue | 5.1-5.4, 7.5, 9.1-9.7, 10.4, 13.2 |
| 7-12 Levels 2-7 and ending | 2.1, 2.2, 3.1, 3.2, 4.2, 4.3, 5.5, 10.1 |
| 13 Polish, hints, a11y, CI | 1.7, 1.8, 6.1-6.3, 12.2, 12.4, 13.2 |
| 14 Deployment and story | 12.1, 13.4, 14.1-14.3, 15.1-15.3 |

Requirements 16.1-16.3 are satisfied by tasks 1.1 (no Flame), 3.5 (fictional names), and the absence of community or leaderboard work in every task. Task 15 is the final checkpoint and is not part of the 14-task outline.

## Notes

- Tasks marked `*` are optional and can be skipped for a faster MVP. The solvability test (3.3) is required and covers every level file present.
- Property tests use `glados` (or `dart_check`) with at least 100 iterations, tagged `Feature: superintelligence-kiroween-game, Property N: <title>`.
- Final numeric values in level JSON are tuned until the solver test passes.
- This plan contains no secret values. Never commit keys; the secrets scan in 1.5 and CI enforces this.

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1"] },
    { "id": 1, "tasks": ["1.2", "2.1"] },
    { "id": 2, "tasks": ["1.3", "1.4", "1.5", "2.2", "2.3", "2.8"] },
    { "id": 3, "tasks": ["2.4", "2.5", "2.6", "2.7", "3.1"] },
    { "id": 4, "tasks": ["3.2", "5.1"] },
    { "id": 5, "tasks": ["3.3", "3.4", "3.5", "4.1", "5.2"] },
    { "id": 6, "tasks": ["4.2", "5.5", "5.6", "6.1"] },
    { "id": 7, "tasks": ["4.3", "4.4", "5.3", "6.3", "6.5"] },
    { "id": 8, "tasks": ["5.4", "6.2"] },
    { "id": 9, "tasks": ["6.4", "7.1"] },
    { "id": 10, "tasks": ["8.1"] },
    { "id": 11, "tasks": ["9.1"] },
    { "id": 12, "tasks": ["10.1"] },
    { "id": 13, "tasks": ["11.1"] },
    { "id": 14, "tasks": ["12.1"] },
    { "id": 15, "tasks": ["12.2", "13.1"] },
    { "id": 16, "tasks": ["12.3", "13.2", "13.3"] },
    { "id": 17, "tasks": ["13.4", "14.1"] },
    { "id": 18, "tasks": ["14.2", "14.3"] },
    { "id": 19, "tasks": ["14.4"] }
  ]
}
```
