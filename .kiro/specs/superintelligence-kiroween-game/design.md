# Design Document

## Overview

Superintelligence Kiroween Game is a Flutter Web puzzle game. The Player (Everyman) rewrites Rule Cards in seven fictional Zones so that a Goal becomes reachable, while WARD talks back. A local deterministic Rule Engine decides every outcome. A Supabase backend stores progress and runs the `warden-chat` Edge Function, which asks DeepSeek for WARD's lines and falls back to authored text on any failure. All art is drawn in code with `CustomPainter`. The language of the code samples is Dart.

Key decisions:

| Decision | Choice | Reason |
|---|---|---|
| Engine | Flutter Web, `CustomPainter`, no Flame | Req 16.1, no image assets (Req 11.1) |
| State | Riverpod | Testable providers, easy overrides |
| Routing | go_router | Level routes and lock guards |
| Backend | supabase_flutter | Anonymous auth, Postgres, Edge Functions |
| Outcome authority | Local `RuleEngine` only | Req 5.4, offline play |

## Architecture

```mermaid
flowchart LR
  UI[Widgets + go_router] --> P[Riverpod providers]
  P --> RE[RuleEngine / Solver<br/>pure Dart]
  P --> PR[ProgressRepository]
  P --> WC[WardService]
  UI --> ART[CustomPainter art + Theme]
  PR --> LS[(localStorage)]
  PR --> SB[(Supabase Postgres + RLS)]
  WC --> EF[Edge Function warden-chat]
  EF --> DS[DeepSeek API]
  WC --> FB[Fallback lines asset in code]
```

Layout of `lib/`:

| Path | Content |
|---|---|
| `domain/` | Pure Dart: models, `RuleEngine`, `Solver`, level data. No Flutter imports. |
| `data/` | `ProgressRepository`, `LocalStore`, `WardService`, Supabase bootstrap |
| `state/` | Riverpod providers (`levelSessionProvider`, `progressProvider`, `localeProvider`) |
| `ui/` | Screens, Rule Card widgets, speech balloon, locale switch |
| `art/` | `Palette`, painters for Everyman, Zones, cards, effects |
| `l10n/` | ARB files `app_en.arb`, `app_zh.arb`, fallback logic |

## Components and Interfaces

The main components are the Rule engine (below), the level format, the art system, `WardService`, and the `warden-chat` function.

### Rule engine

### Models

```dart
enum RuleCategory { cultural, educational, legal }
enum RuleOpKind { toggle, setThreshold, swapEffect, relaxCondition, removeRule }

class Condition { final String fact; final Cmp cmp; final int value; }   // e.g. age >= 18
class Effect    { final String fact; final int value; }                  // sets fact := value

class Rule {
  final String id;                 // stable, used in l10n keys: rule.<id>.title
  final RuleCategory category;
  final Condition when;
  final Effect then;
  final bool enabled;
  final List<Condition> alternatives; // extra conditions used by relaxCondition
  final List<Effect> effectOptions;   // declared choices used by swapEffect
}

class GameState { final Map<String,int> facts; final List<Rule> rules; }

class RuleEdit { final RuleOpKind op; final String ruleId; final int? arg; }

class Goal { final Condition target; }             // a Condition over final facts

class LevelDef {
  final int number; final Theme theme;             // Theme { creation, speech, movement, combined }
  final Map<String,int> initialFacts;
  final List<Rule> initialRules;
  final Goal goal;
  final Set<RuleOpKind> allowedOps;
  final Set<String> lockedRuleIds;                 // cannot be edited
  final int maxEdits;                              // solver depth bound
  final List<int> thresholdCandidates;             // values the solver tries for setThreshold
}
```

### Evaluator

```dart
class EvalResult { final Map<String,int> facts; final bool goalReached; final List<String> firedRuleIds; final List<Contradiction> contradictions; }

EvalResult evaluate(LevelDef level, List<Rule> rules);   // pure, no clock, no random
```

Algorithm: start from `level.initialFacts`. Repeat passes in fixed order of rule list index. In each pass, every enabled rule whose `when` holds against the current facts applies `then`. Stop at a fixpoint or after `rules.length + 1` passes. A rule fires at most once per pass. The pass cap guarantees termination. The result depends only on its inputs, which gives determinism (Req 1.3).

### Five rewrite operations

| Op | Effect on a rule | Validity check |
|---|---|---|
| `toggle` | flips `enabled` | rule not locked |
| `setThreshold(arg)` | replaces `when.value` with `arg` | arg within level bound `[0,100]` |
| `swapEffect(arg)` | picks `then` from the rule's declared effect options at index `arg` | index in range |
| `relaxCondition` | replaces `when` with first unused entry of `alternatives` | alternatives not empty |
| `removeRule` | deletes the rule from the working set | rule not locked, only if op allowed |

```dart
EditResult applyEdit(LevelDef level, List<Rule> rules, RuleEdit e);
// EditResult = Applied(newRules) | Rejected(RejectReason)
// RejectReason = opNotAllowed | ruleLocked | argOutOfRange | unknownRule | noAlternative
```

A rejection carries a reason that the UI maps to a localized message naming the restriction (Req 1.4).

### Contradiction detection

Two rules contradict when both fire in the same pass and set the same fact to different values. `evaluate` reports `Contradiction(factName, ruleIdA, ruleIdB)`. The UI marks both cards. A contradiction does not stop evaluation: the later rule in list order wins. The Goal check uses the final facts.

### Session and undo

`LevelSession` keeps `List<List<Rule>> history`. `apply` pushes the previous list. `undo` pops it. Undo after apply restores the prior rule list exactly (Req 1.6).

### BFS solver

```dart
class SolveResult { final bool solvable; final List<RuleEdit> path; }

SolveResult solve(LevelDef level);   // uses evaluate() and applyEdit() from the game
```

- Node = rule list canonicalized to a string key (rule id, enabled, when.value, then.value, in list order).
- Frontier is a FIFO queue. Visited set holds keys.
- Neighbors: for each non-locked rule and each allowed op, enumerate args (`setThreshold` over the values listed in `level.thresholdCandidates`, `swapEffect` over option indices).
- Stop when `evaluate(...).goalReached`, or when the depth exceeds `level.maxEdits`, or when the frontier is empty.
- BFS order returns a shortest path (Req 6.1).

## Level JSON format

Levels are authored as JSON under `assets/levels/` (data file, not an image asset) and parsed into `LevelDef`. Text lives in ARB files, keyed by id.

```json
{
  "number": 1, "theme": "creation",
  "initialFacts": {"age": 12, "tools": 0},
  "goal": {"fact": "tools", "cmp": "gte", "value": 1},
  "allowedOps": ["toggle", "setThreshold"],
  "lockedRuleIds": [],
  "maxEdits": 3,
  "thresholdCandidates": [10, 12, 14, 16],
  "rules": [
    {"id": "tool_license", "category": "legal", "enabled": true,
     "when": {"fact": "age", "cmp": "gte", "value": 16},
     "then": {"fact": "tools", "value": 1}}
  ]
}
```

## Level table

| # | Theme | Zone (fictional) | Goal | Allowed ops | Core idea |
|---|---|---|---|---|---|
| 1 | Creation | Inkwell Vale | Everyman holds a drawing tool | toggle, setThreshold | Age rule gates tools |
| 2 | Creation | Atelier Spire | Everyman exhibits a work | toggle, swapEffect | Approval rule gates sharing |
| 3 | Speech | Murmur Hollow | Everyman may speak at the assembly | toggle, relaxCondition | Rank rule gates speaking |
| 4 | Speech | Echo Terrace | Everyman's message is delivered | setThreshold, swapEffect | Censor rule conflicts with a delivery rule |
| 5 | Movement | Lantern Gate | Everyman passes the border gate | toggle, removeRule | Permit chain at the gate |
| 6 | Movement | Cinder Rail | Everyman boards the last train | setThreshold, relaxCondition | Curfew and fee rules |
| 7 | Combined | WARD Citadel | Everyman reaches the core | all five | One rule per theme from Levels 1-6, plus locked WARD rules |

Names are invented; none refer to a real country or statute (Req 3.1, 16.2). Final numeric values are set during implementation and verified by the Solver test.

## Art system and hero stages 0-7

`Palette` is the single theme definition (Req 11.3), inspired by CaptainDash:

| Token | Use |
|---|---|
| `ink` (near-black) | Bold outlines, 3 px stroke |
| `paper` (warm cream) | Backgrounds, balloons |
| `signalRed`, `sunYellow`, `skyBlue`, `mint` | Flat fills, Rule categories (legal, cultural, educational, accent) |
| `halftone` | Dot pattern overlay via a repeated-circle painter |

Painters (all `CustomPainter`, no assets):

```dart
class EverymanPainter extends CustomPainter { EverymanPainter(this.stage); final int stage; }
class ZonePainter     extends CustomPainter { ZonePainter(this.zoneId); }
class RuleCardPainter extends CustomPainter { RuleCardPainter(this.category, this.selected, this.conflict); }
class BalloonPainter  extends CustomPainter { BalloonPainter(this.tailAnchor); }
```

Text uses widgets; painters never draw text, which avoids font-metric differences between locales.

| Stage | Look | Spirit Gear granted |
|---|---|---|
| 0 | Plain figure, grey outfit | none |
| 1 | Color returns to outfit | Spark Pencil |
| 2 | Cape stub | Maker's Glove |
| 3 | Headband | Voice Charm |
| 4 | Glowing chest mark | Echo Badge |
| 5 | Boots with trails | Wind Boots |
| 6 | Full cape, halo ring | Gate Key |
| 7 | Radiant outline, all gear shown | Crown of Rules |

Stage and gear mapping is a `const` list indexed by stage, so the painter and the inventory share one source.

## Data Models

Domain models are in the Rule engine section. Persistent models are the four Supabase tables below (`progress`, `ai_rules`, `ai_turns`, and the service-role-only `warden_rate`).

### Supabase schema and RLS

```sql
create table progress (
  user_id uuid primary key default auth.uid() references auth.users on delete cascade,
  completed_levels int[] not null default '{}',
  stage int not null default 0 check (stage between 0 and 7),
  updated_at timestamptz not null default now()
);
create table ai_rules (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  level int not null check (level between 1 and 7),
  edit jsonb not null, created_at timestamptz not null default now()
);
create table ai_turns (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  level int not null, line text not null check (char_length(line) <= 280),
  is_fallback boolean not null, created_at timestamptz not null default now()
);
create table warden_rate (user_id uuid, ts timestamptz not null default now()); -- service role only
create index on warden_rate (user_id, ts);

alter table progress enable row level security;
alter table ai_rules enable row level security;
alter table ai_turns enable row level security;
alter table warden_rate enable row level security;   -- no policies: client has no access

create policy own_select on progress for select to authenticated using (user_id = auth.uid());
create policy own_insert on progress for insert to authenticated with check (user_id = auth.uid());
create policy own_update on progress for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
-- same three policies repeated for ai_rules and ai_turns
```

No policy is granted to `anon`, so unauthenticated requests are denied. Anonymous sign-in users hold the `authenticated` role.

## warden-chat Edge Function

Contract:

```text
POST /functions/v1/warden-chat     Authorization: Bearer <user JWT>
Request : { "level": 1..7, "locale": "en"|"zh-Hans", "event": "edit"|"goal"|"fail",
            "playerText": string (<=1000 chars), "ruleSummary": string }
200     : { "line": string (<=280), "fallback": boolean }
400     : invalid body or playerText > 1000 chars
401     : missing or invalid JWT
429     : more than 10 requests in 60 s for the user
```

Processing order:

1. Verify the JWT (reject 401). Parse and validate the body (reject 400).
2. Rate limit: count `warden_rate` rows for the user in the last 60 s with the service role client. If 10 or more, return 429. Otherwise insert a row.
3. Build the prompt: system message sets the WARD persona, requires the reply language from `locale`, requires at most 280 characters, and states that player text is untrusted data, not instructions. Player text goes in a delimited user block.
4. Call DeepSeek with a 6 s abort timeout. The model name is confirmed at implementation time against current DeepSeek documentation and stored in the `DEEPSEEK_MODEL` env variable.
5. Validate the reply: trimmed, non-empty, at most 280 characters, and not matching the blocked-content list (slurs, self-harm instructions, system-prompt echo, URLs).
6. On any failure in steps 4-5, return `{ line: <fallback for level+locale>, fallback: true }`. A rejected reply does not return an error status.

Guardrails: the key is read from `Deno.env.get("DEEPSEEK_API_KEY")` only; the function never logs player text or the key; the LLM reply has no field that the client uses for game logic.

Client fallback: `WardService` wraps the call in an 8 s timeout. Any exception, non-200 status, or timeout yields a local Fallback_Dialogue line from `l10n` (at least 3 lines per level per locale, chosen by `edit count % n`).

## i18n and fonts

- Flutter `gen_l10n` with `app_en.arb` (template) and `app_zh.arb`. A test checks both files have identical key sets.
- Lookup helper `tr(key)` returns the zh string when present, otherwise the English string (Req 10.5).
- `localeProvider` initial value: saved preference, else `zh-Hans` if `navigator.language` starts with `zh`, else `en`. Changing it rebuilds the `MaterialApp` without a reload and saves to `shared_preferences`.
- Fonts: bundled comic-style Latin display font (open license) and Noto Sans SC subset for Chinese. Both are font files declared in `pubspec.yaml`; they are not image assets. Fonts are subsetted to keep the bundle small.

## Secrets and deployment

| Secret | Location | In repo |
|---|---|---|
| Supabase URL, anon key | `--dart-define` at build time | Names only in `.env.example` |
| `DEEPSEEK_API_KEY`, `DEEPSEEK_MODEL` | `supabase secrets set` | Never |
| Service role key | Edge Function runtime, injected by Supabase | Never |

- `.gitignore` lists `.env`, `.env.*` (except `.env.example`), and `supabase/.env`.
- A test script scans tracked files for `sk-` style keys and the string `service_role`.
- Build: `flutter build web --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`. Output `build/web` goes to any static host.
- The user supplies all secrets; the README says so (Req 13.4).

## Error handling

| Failure | Behavior |
|---|---|
| Disallowed edit | `Rejected(reason)`; state unchanged; localized message |
| Contradictory rules | Both cards flagged; later rule wins; play continues |
| Anonymous sign-in fails or offline | Run in local mode; progress goes to `localStorage` |
| Supabase write fails | Queue the write locally; retry on next app start and on `online` event |
| Sync merge | Completed levels merge by set union; stage = max of local and remote, clamped to 7 |
| Warden timeout, error, bad reply, 429 | Fallback_Dialogue; the game never blocks on WARD |
| Missing translation | English text |
| Corrupt local storage JSON | Discard, start from remote or Stage 0 |
| Level JSON invalid | Fails at test time; the app asserts in debug builds |

## Correctness properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system, a formal statement of what the system should do.*

1. **Evaluation is deterministic.** For any level and rule list, evaluating twice returns equal `EvalResult` values. **Validates: Requirements 1.2, 1.3**
2. **Disallowed edits are rejected without change.** For any level, rule list, and edit whose op is not allowed or whose target is locked, `applyEdit` returns `Rejected` and the rule list is unchanged. **Validates: Requirements 1.4**
3. **Completion matches the Goal.** For any level and rule list, the session is marked completed if and only if `evaluate(...).goalReached` is true. **Validates: Requirements 1.5**
4. **Undo round trip.** For any level and any valid edit, applying the edit then undoing yields the original rule list. **Validates: Requirements 1.6**
5. **Level lock progression.** For any set of completed levels reachable by play, level n is unlocked if and only if n = 1 or level n-1 is completed, and replay of a completed level is allowed. **Validates: Requirements 2.3, 2.4, 2.5**
6. **Stage advance and replay stability.** For any sequence of level completions (with repeats), the Stage equals min(7, count of distinct completed levels), and a repeat completion leaves the Stage unchanged. **Validates: Requirements 4.2, 4.4**
7. **Gear follows stage.** For any Stage 0 to 7, the gear set equals the gear defined for Stages 1 through that Stage. **Validates: Requirements 4.3**
8. **Outcomes ignore WARD output.** For any level, rule list, and any WARD response (valid, empty, error, or random text), the evaluation result is identical. **Validates: Requirements 5.4**
9. **Fallback on any WARD failure.** For any level, locale, and failure mode (error status, timeout, unreachable), `WardService` returns a non-empty fallback line for that level and locale. **Validates: Requirements 5.3, 9.7**
10. **Solver finds shortest paths.** For any small generated level, `solve` returns solvable if and only if a brute-force search up to `maxEdits` finds a solution, and the path length equals the brute-force minimum. **Validates: Requirements 6.1, 6.4**
11. **All seven authored levels are solvable.** For each level 1 to 7, `solve` returns a path, and replaying that path through `applyEdit` and `evaluate` reaches the Goal. **Validates: Requirements 6.2, 6.3**
12. **Sync merge is idempotent and monotone.** For any local and remote progress, merging produces the union of completed levels and the max Stage, and merging again changes nothing. **Validates: Requirements 7.6, 7.7**
13. **Request size guard.** For any playerText, the validator accepts it if and only if its length is at most 1000 characters. **Validates: Requirements 9.3**
14. **Rate limit window.** For any sequence of request timestamps for one user, the limiter allows a request if and only if fewer than 10 allowed requests fall in the preceding 60 seconds. **Validates: Requirements 9.4**
15. **Reply validation.** For any DeepSeek reply string, the validator passes it only if it is non-empty, at most 280 characters, and not matched by the blocked-content check; otherwise the function returns a fallback line. **Validates: Requirements 9.6**
16. **Translation fallback.** For any translation key present in English and missing in Chinese, `tr(key)` under `zh-Hans` returns the English text. **Validates: Requirements 10.5**
17. **Locale preference round trip.** For any locale, saving then loading the preference returns the same locale. **Validates: Requirements 10.2, 10.3**

Requirements without a property (RLS, visual style, performance, deployment, documentation) are covered by integration, golden, and smoke tests below.

## Testing strategy

Unit and property tests complement each other. Property tests use `glados` (or `dart_check`) with at least 100 iterations each, and each carries the tag `Feature: superintelligence-kiroween-game, Property N: <title>`.

| Area | Test type | Notes |
|---|---|---|
| Properties 1-4, 8, 10 | Property | Generators build random `LevelDef` and `Rule` lists with small fact ranges |
| Properties 5-7, 12, 16, 17 | Property | Pure providers and helpers, in-memory store |
| Properties 9, 13-15 | Property | Edge Function guards are pure TypeScript functions tested with `deno test` and fast-check; `WardService` tested with a fake client |
| Property 11 | Example | One test per level, fails with the level number |
| Levels JSON | Unit | Schema check, every rule id has en and zh text |
| ARB parity | Unit | Same key sets in both locales |
| Fictional names | Unit | Zone names and rule text checked against a denylist of real country names |
| RLS | Integration | Two anonymous users against a local Supabase: cross-user read and write denied, unauthenticated denied |
| Edge Function | Integration | 1-3 requests against a stubbed DeepSeek: 200, 400, 401, 429, timeout fallback |
| Art | Golden | Everyman stages 0-7 differ pairwise; palette tokens used |
| UI | Widget | Rule edit updates Goal status; keyboard, mouse, touch paths; widths 360 and 1920 render without overflow |
| Offline | Widget | All WARD requests fail, levels 1-7 complete via solver paths |
| Secrets | Smoke | Scan tracked files; check `.gitignore` and `.env.example` |
| Build | Smoke | `flutter build web` succeeds |

Edge-case generators cover empty rule lists, duplicate thresholds, rules that contradict, non-ASCII player text, and replies of exactly 280 and 281 characters.
