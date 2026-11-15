# KIROWEEN: Everyman vs. WARD

## Inspiration

This story asks what makes humans human and machines machines. Even facing a superintelligence, people can still harness it, and this Kiroween they defeat the wizard behind the curtain.

Most of the rules that limit a life are invisible. They are rarely written down, and they rarely look cruel:

- You never had access to higher education, so you are "not qualified" to make things.
- Your living conditions fence your perception to one district. You never travel or meet people unlike you.
- Some topics are simply not spoken about where you live.
- Two societies' laws are incompatible, and you are caught between them.

These are monsters living right among us. We wanted a superintelligence to drag those rules into the light: print them on cards, give them a voice, and let a player argue with them.

## What it does

KIROWEEN is a browser game. WARD controls the world through rules in seven fictional zones. People cannot create freely, speak freely, or move freely. Everyman, an ordinary person, finds the cracks where human wisdom slips past WARD's control. He rewrites one zone at a time, gains a piece of Spirit Gear in each, and becomes a hero. In the seventh zone he rewrites WARD's own core directive, the curtain opens, and humanity is free.

| Levels | Freedom denied | Hero gains |
|---|---|---|
| 1-2 | Creation | Spark Pencil, Maker's Glove |
| 3-4 | Speech | Voice Charm, Echo Badge |
| 5-6 | Movement | Wind Boots, Gate Key |
| 7 | All three | Crown of Rules |

## How we built it

**Rules as data.** A zone is a set of rules $R = \{r_1, \dots, r_n\}$ over integer facts $F$. Each rule is a guarded assignment

$$
r_i : \; \big(f_{c_i} \bowtie_i k_i\big) \;\Rightarrow\; f_{e_i} := v_i, \qquad \bowtie_i \in \{\ge, \le, =\}.
$$

**Evaluation is a bounded fixpoint.** Starting from the initial facts $s_0$, each pass fires every enabled rule whose guard holds in the current state, and later rules win write conflicts:

$$
s_{t+1} = T_R(s_t), \qquad s^\* = s_m \text{ where } s_m = s_{m-1} \text{ or } m = n + 1.
$$

The cap of $n+1$ passes guarantees termination even when two rules oscillate. A contradiction is any pass where rules $r_i, r_j$ both fire with $e_i = e_j$ and $v_i \ne v_j$. The game shows it on both cards.

**The goal is a predicate on the fixpoint:** $G(s^\*) \equiv s^\*(f_g) \bowtie_g k_g$.

**Rewrites are the moves.** The player applies operations $o \in \{\text{toggle}, \text{setThreshold}, \text{swapEffect}, \text{relaxCondition}, \text{removeRule}\}$, each restricted per level and per card. A level is solvable iff

$$
\exists\, o_1, \dots, o_k,\; k \le K : \quad G\big(\mathrm{fix}(o_k \circ \dots \circ o_1 (R))\big).
$$

A breadth-first search over canonical rule-set states finds the shortest such sequence. It runs in the test suite for all seven levels and powers the in-game Hint.

**The machine computes; the human chooses.** Outcomes come only from the deterministic engine. WARD's voice comes from DeepSeek through a Supabase Edge Function, and it never touches game logic. Player text goes into a delimited untrusted block, and replies are length- and content-checked. Requests are rate-limited, and authored lines take over on any failure.

**Stack.** Flutter Web with Riverpod and go_router. All art is drawn with `CustomPainter`: Everyman's eight stages, the zones, halftone panels, speech balloons. Supabase provides anonymous auth, Postgres with row-level security, and the Edge Function. Strings live in ARB files (English and Simplified Chinese), with English fallback.

## Challenges we ran into

- **Designing seven puzzles that teach.** Each zone has to make one invisible rule legible, introduce at most one new operation, and still need at least two rewrites. Writing the solver first let us tune the level files until every one was solvable and none was trivial.
- **Letting an LLM speak without letting it rule.** WARD had to feel alive and improvise, but a model must never decide whether you won. We kept a strict boundary: the engine owns truth and the model owns tone.
- **Two languages, one comic page.** Chinese and English text differ in length, so painters never draw text; widgets do, and layouts are tested from 360 px to 1920 px.
- **Fiction that points at reality without naming it.** Every zone and law is invented. A test checks the text against a list of real place names.

## Accomplishments that we're proud of

The triumph of the human spirit, made playable. In the last zone WARD admits it was "only ever the rules you agreed to follow."

## What we learned

Human nature strives for truth, goodness, and beauty, but we must always be on guard against falsity, malice, and ugliness. Rules are not neutral, and reading them aloud is the first act of rewriting them.

## What's next for Super-intelligent AI robot Kiroween

Even larger, more complex, and more demanding tasks: more zones, player-authored rule sets, and a WARD that learns which rewrites people reach for.

## Built with

Flutter · Dart · Riverpod · go_router · Supabase (Auth, Postgres RLS, Edge Functions) · Deno · DeepSeek
