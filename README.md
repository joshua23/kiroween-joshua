# KIROWEEN: Everyman vs. WARD

A browser puzzle game built with Flutter Web and Supabase. WARD, a superintelligence, governs seven fictional zones through rules that are usually invisible: who may create, who may speak, who may move. You play Everyman, an ordinary person who reads those rules, rewrites them, and grows into a comic-book hero.

English first, Simplified Chinese second (EN / 中文 switch on every screen).

## How it plays

Each zone shows WARD's rules as cards: `IF <condition> THEN <effect>`. A local rule engine evaluates them to a fixpoint and checks the zone's goal. You rewrite cards with up to five operations:

| Operation | What it does | First used |
|---|---|---|
| Set threshold | Change the number in a condition | Level 1 |
| Switch on/off | Disable or enable a rule | Level 1 |
| Swap effect | Pick another declared outcome | Level 2 |
| Relax condition | Replace a condition with a looser wording | Level 3 |
| Erase rule | Remove a rule entirely | Level 5 |

Some cards are WARD-sealed and cannot be edited. Contradicting rules are flagged; the later rule wins.

| # | Zone | Freedom denied | The invisible rule made visible |
|---|---|---|---|
| 1 | Inkwell Vale | Creation | Credentials gate who may hold a pen |
| 2 | Atelier Spire | Creation | Your horizon is fenced to your district |
| 3 | Murmur Hollow | Speech | Rank gates the floor; a literal-word filter |
| 4 | Echo Terrace | Speech | Messages must show deference; echo chambers |
| 5 | Lantern Gate | Movement | Two zones' laws contradict each other |
| 6 | Cinder Rail | Movement | Fares, curfews, collective family punishment |
| 7 | WARD Citadel | All three | WARD's own core directive of obedience |

Every level is checked by a BFS solver in the test suite, so all seven are provably solvable. The Hint button shows the solver's next step, computed locally.

WARD talks back through the `warden-chat` Edge Function (DeepSeek). The LLM only narrates; it never decides outcomes. If the function, the network, or DeepSeek fails, authored lines are used and the game stays fully playable.

## Project layout

```
lib/domain/    pure Dart: models, rule engine, session/undo, BFS solver, progress
lib/data/      local storage, Supabase remote, progress repository, WARD service
lib/state/     Riverpod providers
lib/ui/        title, map, level, ending screens
lib/art/       palette and CustomPainter art (Everyman stages 0-7, zones, panels)
lib/l10n/      ARB UI strings (en, zh) and level content text with English fallback
assets/levels/ level1.json … level7.json
supabase/      migration (tables + RLS) and the warden-chat Edge Function
```

No image assets: every character, zone and panel is drawn in code.

## Run

Requires Flutter 3.38+ (Dart 3.10).

```bash
flutter pub get
cp env.json.example env.json   # fill in your project URL and publishable key
flutter run -d chrome --dart-define-from-file=env.json
```

Without `env.json` the game runs in offline mode and saves progress in the browser.

## Test

```bash
flutter analyze
flutter test                                            # engine, solver, all levels, widgets
deno test supabase/functions/warden-chat/guards_test.ts # Edge Function guards
bash scripts/check_secrets.sh                           # no secrets in tracked files
```

## Backend setup (Supabase)

You supply all secrets. Nothing secret belongs in this repository.

1. **Rotate leaked secrets first.** If a database password or `sb_secret_...` key was ever shared in chat or committed, reset it in the Supabase dashboard.
2. **Enable anonymous sign-ins:** Dashboard → Authentication → Sign In / Providers → *Allow anonymous sign-ins*. Without this the client stays in offline mode.
3. **Apply the schema:** either paste `supabase/migrations/20261114000000_init.sql` into Dashboard → SQL Editor and run it, or:
   ```bash
   supabase login
   supabase link --project-ref <your-project-ref>
   supabase db push
   ```
4. **Deploy WARD's voice:**
   ```bash
   supabase secrets set DEEPSEEK_API_KEY=<your key> DEEPSEEK_MODEL=deepseek-chat
   supabase secrets set ALLOWED_ORIGINS=https://<your-site>   # optional, default "*"
   supabase functions deploy warden-chat
   ```
   Check the current model name in the DeepSeek API docs before setting `DEEPSEEK_MODEL`.

Tables: `progress` (one row per player), `ai_rules` (log of rule edits), `ai_turns` (WARD lines shown), `warden_rate` (rate-limit ledger, service role only). RLS is on for all four; players can only read and write their own rows.

`warden-chat` checks the user JWT, rejects bodies over 1000 characters (400), allows 10 requests per user per 60 s (429), treats player text as delimited untrusted data, times out DeepSeek after 6 s, and validates replies (non-empty, ≤ 280 characters, no links or prompt echoes) before returning them.

## Build and deploy

```bash
bash scripts/build_web.sh        # uses env.json if present
```

Upload `build/web` to any static host. `vercel.json` (Vercel) and `web/_redirects` (Netlify) are included. The app uses hash URLs, so deep links work on plain static hosting such as GitHub Pages too.

Chinese text uses the browser's CJK fallback font, which Flutter Web downloads from Google's font CDN on first use. On networks where that CDN is blocked, Chinese may render as boxes; bundling a subsetted Noto Sans SC under `assets/fonts/` fixes this.

## Browser check

| Browser | Result |
|---|---|
| Chrome 14x (headless, macOS) | Title, map, Level 1 render; layout checked at 1440 px |
| Edge, Safari | Not yet checked; run the demo script once in each before submitting |

## Docs

- [Project story](docs/project-story.md)
- [Demo script](docs/demo-script.md)
