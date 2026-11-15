# Requirements Document

## Introduction

Superintelligence Kiroween Game is a browser puzzle game built with Flutter Web and an online Supabase backend. The Player controls Everyman, an ordinary hero who confronts WARD, a superintelligence that governs seven fictional Zones. Each Zone externalizes invisible cultural, educational, and legal rules as visible, editable Rule Cards. The core mechanic is rule rewriting: the Player edits the Rules of a Zone so that a Level Goal becomes reachable while WARD pushes back.

The game has seven Levels ordered by the human capability they explore: Creation (Levels 1-2), Speech (Levels 3-4), Movement (Levels 5-6), and a combined Level 7. Everyman grows through Stages 0 to 7 and gains Spirit Gear. Art is drawn in code in a comic-book style with a palette inspired by CaptainDash. The UI is in English, with Simplified Chinese as the secondary language.

Rule evaluation is deterministic and local. A Warden Chat Edge Function calls DeepSeek to give WARD a conversational voice, with guardrails, rate limiting, and a fallback. The game is fully playable when the LLM is unavailable. Deployment is static hosting. Project deliverables include a Markdown project story with LaTeX, a README, and a demo script.

### Scope: 14-Task Outline

1. Scaffold, environment config, i18n, CJK fonts, and title page
2. Pure-Dart Rule Engine and BFS Solver
3. Level JSON format and playable Level 1 with placeholder art
4. Comic art system and layered Everyman hero
5. Supabase migrations, RLS, anonymous auth, progress save with offline fallback, and level map
6. warden-chat Edge Function and client dialogue with fallbacks
7. Level 2 (Atelier Spire)
8. Level 3 (Murmur Hollow)
9. Level 4 (Echo Terrace)
10. Level 5 (Lantern Gate)
11. Level 6 (Cinder Rail)
12. Level 7 (WARD Citadel) and ending
13. Polish, hints, accessibility, and CI solver tests
14. Deployment and project story (README, Project_Story with LaTeX, Demo_Script)

The implementation plan adds a final checkpoint task after these 14; it is not part of the outline.

### Non-Goals

- The Game does not use the Flame engine.
- The Game does not map Zones to real countries or real legal systems.
- The Game has no community layer (sharing, comments, user-generated levels).
- The Game has no leaderboard.
- Secret provisioning (API keys, Supabase service credentials, DeepSeek key) is performed by the user, not by this project's automation.

### Risks

- **LLM unavailability or latency**: DeepSeek may fail or be slow. Mitigation: deterministic engine owns all outcomes; fallback dialogue.
- **Prompt injection or unsafe LLM output**: Player text may try to steer WARD. Mitigation: server-side guardrails and output validation; LLM output never affects Rule evaluation.
- **Cost abuse**: Anonymous users could spam the Edge Function. Mitigation: per-user rate limit.
- **Unsolvable levels**: Hand-authored Levels may have no solution. Mitigation: BFS Solver verification in tests.
- **Secret leakage**: Keys committed or shipped to the client. Mitigation: secrets only in Edge Function environment; repository checks.
- **Flutter Web bundle size and load time**: Mitigation: code-drawn art avoids image assets.
- **Sensitive cultural content**: Mitigation: fictional Zones only.
- **Scope pressure**: 14 tasks with a fixed deadline. Mitigation: deterministic core first, LLM and polish last.

## Glossary

- **Game**: The Superintelligence Kiroween Game browser application built with Flutter Web.
- **Player**: The human user playing the Game.
- **Everyman**: The hero character controlled by the Player.
- **WARD**: The fictional superintelligence antagonist that governs the Zones.
- **Zone**: A fictional region in which a set of Rules applies. Zones do not correspond to real countries.
- **Rule**: A discrete, editable statement with a defined condition and effect that externalizes an invisible cultural, educational, or legal norm.
- **Rule_Card**: The visual representation of a Rule in the UI.
- **Level**: One of seven puzzles, each with an initial Rule set, a Goal, and a set of allowed Rule edits.
- **Goal**: The target state Everyman must reach in a Level.
- **Rule_Engine**: The local, deterministic component that evaluates Rules against the game state.
- **Solver**: The BFS component that searches Rule edit sequences to determine whether a Level is solvable.
- **Stage**: Everyman's growth level, an integer from 0 to 7.
- **Spirit_Gear**: A cosmetic and thematic item that Everyman gains as Stages advance.
- **Backend**: The Supabase project providing anonymous authentication, the database, and Edge Functions.
- **Progress_Table**: The Supabase table `progress` storing per-user Level and Stage progress.
- **Rules_Table**: The Supabase table `ai_rules` storing Rule edits made by the Player.
- **Turns_Table**: The Supabase table `ai_turns` storing WARD dialogue turns.
- **Rate_Table**: The Supabase table `warden_rate` storing request timestamps per user for Warden_Chat rate limiting. Only the Edge Function accesses it.
- **RLS**: Supabase Row Level Security policies.
- **Warden_Chat**: The Supabase Edge Function named `warden-chat` that calls DeepSeek to produce WARD dialogue.
- **DeepSeek**: The external LLM service used by Warden_Chat.
- **Fallback_Dialogue**: Pre-authored WARD lines used when Warden_Chat is unavailable or rejects output.
- **Locale**: Either English (`en`, primary) or Simplified Chinese (`zh-Hans`, secondary).
- **Project_Story**: A Markdown document with LaTeX formulas describing the project's concept and design.
- **Demo_Script**: A Markdown document with step-by-step instructions for presenting the Game.

## Requirements

### Requirement 1: Rule Rewriting Puzzle

**User Story:** As a Player, I want to rewrite the Rules of a Zone, so that I can make a Goal reachable.

#### Acceptance Criteria

1. THE Game SHALL present each Level as a Zone with a visible list of Rule_Cards and a Goal.
2. WHEN the Player edits a Rule_Card using an allowed edit, THE Rule_Engine SHALL re-evaluate the Zone state and update the Goal status.
3. WHEN the Rule_Engine evaluates the same Rule set and game state twice, THE Rule_Engine SHALL return identical results.
4. IF the Player attempts an edit that the Level does not allow, THEN THE Game SHALL reject the edit and display a message naming the restriction.
5. WHEN the Goal becomes reachable under the current Rules, THE Game SHALL mark the Level as completed.
6. THE Game SHALL provide an undo action that restores the previous Rule set.
7. WHEN the Player requests a hint, THE Game SHALL highlight the Rule_Card targeted by the first edit of the shortest solution computed by the Solver for the current Rule set.
8. THE Game SHALL compute and display hints locally without any request to Warden_Chat or DeepSeek, so that hints remain available when the LLM is unavailable.

### Requirement 2: Seven-Level Progression

**User Story:** As a Player, I want seven distinct Levels, so that I experience a progression through Creation, Speech, and Movement.

#### Acceptance Criteria

1. THE Game SHALL provide seven Levels numbered 1 to 7.
2. THE Game SHALL assign Levels 1 and 2 to the Creation theme, Levels 3 and 4 to the Speech theme, Levels 5 and 6 to the Movement theme, and Level 7 to a combination of all three themes.
3. WHILE a Level is not completed, THE Game SHALL keep every later Level locked.
4. WHEN the Player completes a Level, THE Game SHALL unlock the next Level.
5. WHERE a Level has been completed, THE Game SHALL allow the Player to replay the Level.

### Requirement 3: Fictional Zones and Visible Rules

**User Story:** As a Player, I want Zones that make invisible social rules visible, so that I understand how culture, education, and law shape behavior.

#### Acceptance Criteria

1. THE Game SHALL define each Zone as fictional, with no reference to a real country name or real legal statute.
2. THE Game SHALL express each Zone's cultural, educational, and legal norms as Rule_Cards with a plain-language description in each supported Locale.
3. WHEN the Player selects a Rule_Card, THE Game SHALL display the Rule's condition, effect, and the category (cultural, educational, or legal).

### Requirement 4: Everyman Growth

**User Story:** As a Player, I want Everyman to grow as I progress, so that I feel a sense of advancement.

#### Acceptance Criteria

1. THE Game SHALL start Everyman at Stage 0.
2. WHEN the Player completes a Level, THE Game SHALL advance Everyman by one Stage, up to a maximum of Stage 7.
3. WHEN Everyman reaches a new Stage, THE Game SHALL grant the Spirit_Gear defined for that Stage and render the Spirit_Gear on Everyman.
4. WHEN a Level that was already completed is replayed and completed again, THE Game SHALL keep Everyman's Stage unchanged.

### Requirement 5: WARD Dialogue and Offline Fallback

**User Story:** As a Player, I want WARD to react to my choices, so that the superintelligence feels like a real opponent.

#### Acceptance Criteria

1. WHEN the Player submits a Rule edit, THE Game SHALL request a WARD dialogue line from Warden_Chat.
2. WHEN Warden_Chat returns a valid line within 8 seconds, THE Game SHALL display the line as WARD dialogue.
3. IF Warden_Chat returns an error, times out after 8 seconds, or is unreachable, THEN THE Game SHALL display a Fallback_Dialogue line for the current Level.
4. THE Rule_Engine SHALL determine all Level outcomes without using any output from Warden_Chat.
5. THE Game SHALL remain fully playable from Level 1 to Level 7 with all Warden_Chat requests failing.

### Requirement 6: Level Solvability Verification

**User Story:** As a developer, I want every Level verified solvable, so that no Player is stuck in an impossible puzzle.

#### Acceptance Criteria

1. THE Solver SHALL search the space of allowed Rule edits using breadth-first search and return the shortest edit sequence that reaches the Goal, or report that none exists.
2. WHEN the automated test suite runs, THE Solver SHALL verify that each of the seven Levels has at least one solution.
3. IF the Solver reports that a Level has no solution, THEN THE test suite SHALL fail and identify the Level number.
4. THE Solver SHALL use the same Rule_Engine as the Game for state evaluation.

### Requirement 7: Progress Persistence

**User Story:** As a Player, I want my progress saved, so that I can resume later in the same browser.

#### Acceptance Criteria

1. WHEN the Game starts without an existing session, THE Game SHALL sign the Player in using Supabase anonymous authentication.
2. WHEN the Player completes a Level, THE Game SHALL write the completed Level and Stage to the Progress_Table.
3. WHEN the Game starts with an existing session, THE Game SHALL load progress from the Progress_Table and restore unlocked Levels and Stage.
4. WHEN the Player submits a Rule edit, THE Game SHALL record the edit in the Rules_Table.
5. WHEN a WARD dialogue turn is displayed, THE Game SHALL record the turn in the Turns_Table.
6. IF the Backend is unreachable, THEN THE Game SHALL store progress in local browser storage and continue play.
7. WHEN the Backend becomes reachable after local storage was used, THE Game SHALL synchronize the locally stored progress to the Progress_Table.

### Requirement 8: Data Privacy with RLS

**User Story:** As a Player, I want my data private, so that other users cannot read or change my progress.

#### Acceptance Criteria

1. THE Backend SHALL enable RLS on the Progress_Table, Rules_Table, and Turns_Table.
2. THE Backend SHALL permit a user to select, insert, and update only rows whose owner identifier equals that user's authenticated identifier.
3. IF a request attempts to access a row owned by a different user, THEN THE Backend SHALL deny the request.
4. THE Backend SHALL deny access to the three tables for unauthenticated requests.
5. THE Backend SHALL enable RLS on the Rate_Table with no client-facing policies, so that only the Warden_Chat service role client can read or write it.

### Requirement 9: Guarded LLM Gateway

**User Story:** As a developer, I want a guarded LLM gateway, so that WARD dialogue is safe, bounded, and cost-controlled.

#### Acceptance Criteria

1. THE Warden_Chat SHALL accept requests only from authenticated Backend users.
2. THE Warden_Chat SHALL read the DeepSeek credential from the Edge Function environment.
3. WHEN a request body exceeds 1000 characters of Player-supplied text, THE Warden_Chat SHALL reject the request with a 400 status code.
4. WHEN a user sends more than 10 requests within 60 seconds, THE Warden_Chat SHALL reject further requests in that window with a 429 status code, tracking requests in the Rate_Table.
5. THE Warden_Chat SHALL instruct DeepSeek to stay in the WARD persona and to produce a reply of at most 280 characters.
6. IF the DeepSeek reply exceeds 280 characters or matches a blocked-content check, THEN THE Warden_Chat SHALL return a Fallback_Dialogue line instead.
7. IF DeepSeek returns an error or does not respond within 6 seconds, THEN THE Warden_Chat SHALL return a Fallback_Dialogue line with a fallback indicator.

### Requirement 10: Localization

**User Story:** As a Player, I want the Game in English or Simplified Chinese, so that I can play in my preferred language.

#### Acceptance Criteria

1. THE Game SHALL provide all UI text, Rule_Card descriptions, Level text, and Fallback_Dialogue in English and Simplified Chinese.
2. WHEN the Game starts, THE Game SHALL select English unless the browser language is Simplified Chinese or the Player has saved a Locale preference.
3. WHEN the Player changes the Locale, THE Game SHALL update all visible text without reloading the page and save the preference.
4. WHEN the Locale is Simplified Chinese, THE Game SHALL request WARD dialogue in Simplified Chinese from Warden_Chat.
5. IF a translation key is missing in the selected Locale, THEN THE Game SHALL display the English text.

### Requirement 11: Comic-Book Visual Style

**User Story:** As a Player, I want a distinctive comic-book look, so that the Game feels cohesive and memorable.

#### Acceptance Criteria

1. THE Game SHALL render characters, Zones, Rule_Cards, and effects using Flutter drawing code without raster or vector image asset files.
2. THE Game SHALL apply a comic-book style with bold outlines, halftone or flat color fills, and speech-balloon dialogue.
3. THE Game SHALL derive its palette from a single shared theme definition inspired by CaptainDash.
4. THE Game SHALL render each Stage 0 to 7 of Everyman with a visually distinct appearance.

### Requirement 12: Browser Performance and Compatibility

**User Story:** As a Player, I want the Game to run smoothly in a browser, so that I can play without installation.

#### Acceptance Criteria

1. THE Game SHALL run in current desktop versions of Chrome, Edge, and Safari.
2. THE Game SHALL render at a layout width between 360 and 1920 logical pixels without clipped or overlapping controls.
3. THE Game SHALL respond to Rule edit input by updating the visible Goal status within 200 milliseconds.
4. THE Game SHALL support mouse, touch, and keyboard operation of all Rule edit controls.

### Requirement 13: Secrets Handling

**User Story:** As a project owner, I want secrets kept out of the client and repository, so that credentials are not exposed.

#### Acceptance Criteria

1. THE Game client build SHALL contain only the Supabase project URL and the Supabase anonymous public key as Backend credentials.
2. THE repository SHALL exclude the DeepSeek credential and Supabase service role key from all tracked files.
3. THE repository SHALL provide a `.gitignore` entry and an example environment file listing required variable names without values.
4. THE README SHALL document that the user supplies and configures all secrets.

### Requirement 14: Static Deployment

**User Story:** As a project owner, I want a static deployment, so that the Game can be shared by a URL.

#### Acceptance Criteria

1. THE Game SHALL build to a static Flutter Web bundle with a single documented build command.
2. THE Game SHALL be deployable to a static hosting service without a custom application server.
3. THE README SHALL document the build, Backend setup, Edge Function deployment, and static hosting steps.

### Requirement 15: Project Documentation

**User Story:** As a judge or reader, I want project documentation, so that I can understand and demo the Game.

#### Acceptance Criteria

1. THE repository SHALL contain a Project_Story in Markdown that uses LaTeX for at least one formal expression of the rule-rewriting model.
2. THE repository SHALL contain a README with project overview, setup, run, test, and deployment instructions.
3. THE repository SHALL contain a Demo_Script listing the ordered steps to present Levels 1 to 7, including one demonstration of the Fallback_Dialogue.

### Requirement 16: Scope Boundaries

**User Story:** As a project owner, I want the scope bounded, so that the project is completed on time.

#### Acceptance Criteria

1. THE Game SHALL be implemented with Flutter widgets and custom painting without the Flame engine.
2. THE Game SHALL use only fictional Zone names and fictional Rule content.
3. THE Game SHALL exclude community features and leaderboards.
4. THE project plan SHALL map each of the 14 outline tasks to at least one requirement in this document.
