# keep going

> **Retired on 2026-12-11.** `keep-going` is no longer developed and gets no more
> releases. Built-in agent loops such as Antigravity's `/goal` cover long-running
> tasks without maintaining Stop hooks across ten separate CLIs. The code and
> releases stay here as they were at 0.25.0.
>
> To remove it from a computer:
>
> ```sh
> keep-going --uninstall --claude --muse --ghost --grok --codex --cursor --copilot --agy --opencode
> sudo pacman -Rns keep-going
> sudo sed -i '\|^Include = /etc/pacman.d/keep-going-.*\.conf$|d' /etc/pacman.conf
> sudo rm -f /etc/pacman.d/keep-going-*.conf
> rm -f ~/.config/omarchy/hooks/pre-refresh-pacman.d/keep-going-*
> rm -rf ~/.local/state/keep-going
> ```

A Stop hook for Codex, Claude Code, Muse Code, Ghost, Grok, Cursor CLI, GitHub
Copilot CLI, and Antigravity, and a native plugin for Pi, Oh My Pi, and
OpenCode, that tells the agent to keep going when work remains.

Jarred Sumner's input, through a day and a half of Claude subagents chasing the
Riemann hypothesis, was mostly variants of "keep going" and "believe in
yourself." This is that, on a hook.

![Three stops: work left, a question only the owner can answer, and a turn
that is done](docs/keep-going.gif)

## How it works

When the agent tries to end a turn, a reviewer model sees the last assistant
message, the owner's request, the agent's message that request answers, and
(after a nudge on Claude Code, Codex, and Pi) what the agent said when it was
nudged, all redacted and truncated. It answers:

- `CONTINUE`: the agent stopped with work in hand (it announced a step and did
  not take it, stopped partway, or asked permission for an obvious next step).
  Answering the latest message is not necessarily finishing the request, which
  may carry forward from earlier turns.
- `STOP`: the request is done, the agent is blocked, it is waiting on something
  only the owner can give (consent to deploy, publish, send, spend, or delete;
  an answer only the owner has; or which reading of their words they meant), or
  it is waiting on work already running that will report back.

After a nudge, further progress can earn another; repeating the same promise
or an already-explained blocker does not. The carried-forward requests and
the previous nudge come from a reviewer prompt
[Will Brown posted](https://x.com/willcb).

`CONTINUE` blocks the stop with a fixed line ("Keep going." and three
variations, rotated). The reviewer only decides; a reviewer that wrote its own
line ended up arguing with an agent that had read far more than it. The one
sentence it gives for its verdict goes to the audit log, never to the agent.

On Claude Code, whose stop lists the background work still running, a main
agent that stops beside running work is let through with no wait and no
review: it is woken when that work reports back.

Everything else lets the stop through: a missing binary, a timeout, an
unparseable verdict, a bare completion token (`Done.`) with no owner prompt to
weigh it against, or (on Claude Code, Codex, and Pi, which show where the last
nudge fell) a stop after a nudge with no tool call in between, since the agent
weighed the nudge and holds.

At most 100 continuations per owner turn; past the cap the stop is accepted
unreviewed. The count is a tally per session and turn under
`$XDG_STATE_HOME/keep-going` (the ghost home for Ghost); Claude Code, whose
stop names no turn, counts from its transcript, and Pi from the session
branch. Subagents on Claude Code and Muse are reviewed on the same terms, each
with its own count, except that waiting on running work does not end a
subagent's turn: its stop ends its run, and nothing it waits on will wake it.

On Codex, Claude Code, and Grok a fresh main-agent stop waits fifteen seconds
first; an owner message landing in the transcript meanwhile lets the stop
through.

## Install

CLI hooks need Node.js 22+ and the host CLI (`codex`, `claude`, `muse`,
`ghostd` with `hook-complete`, `grok`, `cursor-agent`, `copilot`, `agy`,
or `opencode`). The Pi extension needs Pi 0.84.2+.

```bash
# Pi — then /reload or start a new session
pi install git:github.com/ferdousbhai/keep-going

# Codex — then start a new session
codex plugin marketplace add ferdousbhai/keep-going
codex plugin add keep-going@keep-going
# or, without the marketplace, a hook in ~/.codex/hooks.json:
npx --yes github:ferdousbhai/keep-going --codex

# Claude Code — Stop and SubagentStop
claude plugin marketplace add ferdousbhai/keep-going
claude plugin install keep-going@keep-going

# Oh My Pi — loads this package's omp extension, not Pi's
omp plugin install github:ferdousbhai/keep-going

# Muse Code, Ghost, Grok Build, Cursor CLI, Copilot CLI, Antigravity, OpenCode,
# or Claude Code without the plugin — macOS and other Linux
npx --yes github:ferdousbhai/keep-going --muse   # --ghost, --grok, --cursor, --copilot, --agy, --opencode, --claude, --all
```

On Omarchy and other Arch Linux systems, install the signed package instead
and register hosts with its `keep-going` command:

```bash
curl -fsSLO https://github.com/ferdousbhai/keep-going/releases/download/v0.25.0/install.sh
sudo bash -c 'f=$(mktemp) && trap "rm -f $f" EXIT && cp install.sh "$f" && echo "78caffc1c15657ffd583fb9a3eed860d47b20fc9432303ca8869e2b6757cab10  $f" | sha256sum -c && bash "$f"'
keep-going --ghost --claude --codex   # as yourself; any host flags above
```

The second line has root copy the installer to a file only root can write,
check that copy against the SHA-256 this page was written for, and run that
same copy, so nothing unchecked runs as root.

Hooks then run `keep-going hook <host>` with no hardcoded path, so updates
arrive with `omarchy update` (or `pacman -Syu`) instead of another `npx` run,
and synced settings work on any computer with the package installed. The
installer runs `keep-going --migrate` to re-point hooks from an earlier `npx`
or path-based package install while keeping `--audit-log`; hooks linked to a
checkout are left alone.

Codex has two routes. The marketplace plugin is the one to use on a single
computer. `--codex` writes the hook into `~/.codex/hooks.json` instead, which
is the one to use if you carry your settings between computers: see below.
With both registered, the plugin's copy stands down and a stop is reviewed
once (update the plugin to 0.24.0 or later for that: `codex plugin marketplace
upgrade keep-going`).

### On a second computer

What it takes for keep-going to work on another computer that received your
settings (a dotfiles repository, Omacloud):

| Host | What to do there |
|---|---|
| Pi | Nothing. Pi fetches the package named in its settings the first time it starts. |
| Claude Code, Muse, Ghost, Grok, Cursor, Copilot, Antigravity (registered with `keep-going`) | Install the package; the synced hook works as soon as `keep-going` is installed, and lets stops through until then. |
| Codex, with `--codex` | The same: install the package. `hooks.json` arrived with the settings. |
| Codex, with the marketplace plugin only | Run `codex plugin marketplace upgrade keep-going`. Codex's config names the plugin, but Codex doesn't fetch it by itself, and reviews nothing until you do. |
| OpenCode | Run `keep-going --opencode`: its plugin is a file in OpenCode's own folder. |

A hook registered by `npx` or `--link` names a path on the computer it was
registered on, so register again on each one.

One route per host otherwise: a plugin and an `npx` hook together review every stop
twice. `--all` covers Claude Code, Muse, Ghost, and Grok. Grok also runs
`~/.claude/settings.json` hooks, so `--claude` alone covers it; with both
installed, the Claude copy stands down on Grok. Inside a Ghost turn (`GHOST`
in the environment, or for Muse a Ghost conversation directory), every other
copy stands down and Ghost reviews through its own `session_stop` hook.

Installs track `main`. To pin, use a tag: `--ref v0.25.0` for Codex,
`#v0.25.0` for `npx`, `@v0.25.0` for Pi. The Claude plugin moves only on
`claude plugin update`. There is no npm package.

Installer flags:

- `--link` registers this checkout instead of a copy; switching either way
  replaces the registration.
- `--audit-log [PATH]` writes `KEEP_GOING_AUDIT_LOG` into each hook command, for
  Muse, which passes a hook no environment; reinstalling without it drops it.
  With no path it is `audit.jsonl` in keep-going's state directory, and the
  command still names no path.
- `--status` shows each host's registration, missing events, other hooks on
  the same stop, and double reviews.
- `--uninstall` with host flags removes them; the Claude plugin goes with
  `claude plugin uninstall keep-going`.

## Hosts

- **Cursor CLI** sends neither the reply nor the request at stop, so the hook
  also runs on `beforeSubmitPrompt` and `afterAgentResponse` to note them, and
  answers a stop with `followup_message`. Its run of Claude's settings hooks
  stands down. Cursor caps follow-ups at 5 a loop.
- **Copilot CLI** reads the turn from its `events.jsonl`; the block reason is
  sent as the next prompt, and Copilot ends a turn after 8 blocks in a row.
- **Antigravity** reads the turn from its transcript and answers
  `{"decision":"continue"}`; the nudge arrives as a system message.
- **OpenCode** has no stop hook: the plugin
  (`~/.config/opencode/plugins/keep-going.js`) reviews when a session goes idle
  (on 2.x, when a run succeeds) and sends the nudge as the next message, so a
  one-shot `opencode run`, which exits at that point, never continues. The one
  file loads on OpenCode 1.x (its `server` entry) and 2.x (its `setup` entry).
- **Oh My Pi** blocks on its `session_stop` hook.
- **Pi** reviews only a normal final text response; tool turns, aborted
  responses, and turns with queued messages are left alone. `CONTINUE` queues
  one visible follow-up. `/keep-going on|off|status` controls the session;
  `off` also cancels a review in progress. Escape cancels the review with the
  run; new input, a model change, or session navigation discards an in-flight
  verdict. A persisted marker prevents double reviews, even with two copies of
  the extension loaded.

Not supported: Crush (its only hook runs before a tool call), Ori's own agent
(`ori code`, no documented turn-end hook; `ori claude`, `ori codex`, and the
other launchers run the real CLI and its hook), and Hermes and OpenClaw, which
can only queue a follow-up message or revise a turn a few times.

## Reviewers

Claude Code reviews on its latest Sonnet (`--model sonnet`) and Codex on the
newest Luna in the catalog Codex serves the signed-in account (`codex debug
models`), falling back to the session's model when it lists none: a verdict
needs no frontier model, and both come with the plan the host already runs on.
The rest review on the host's own model: Pi on its active model, with Pi's
authentication; Ghost through `ghostd hook-complete`; Muse and Grok, whose
reviewers run without the owner's config, on their CLI's built-in default;
every other host on its CLI's configured default. Thinking is as low as the host allows: `low` on Codex,
Claude, and Grok; Pi off where the model's catalog allows it, else its lowest
listed level; every other host at its CLI's default.

Reviewers run without tools where the host allows: Codex with its shell in a
read-only sandbox; Muse, which has no such switch, without web tools in a
scratch directory; Cursor in ask mode and Antigravity in plan mode, read-only
in a scratch directory; OpenCode and Oh My Pi with their own tools in a scratch
directory, since OpenCode's free tier refuses a reduced tool set and Oh My Pi's
switch is unconfirmed.

No reviewer re-enters keep-going: Codex runs with hooks disabled, Claude in
safe mode, Grok in single-prompt mode, Cursor in print mode, OpenCode 1.x with
`--pure`, Oh My Pi with `--no-extensions`, and Muse under a config overlay with
no settings (a non-default `XDG_CONFIG_HOME` is unreachable from a hook, so its
review fails open). Copilot, Antigravity, Ghost, and OpenCode 2.x (which has no
`--pure`; its reviewer runs `--standalone`, off the owner's background service)
run the owner's own CLI, whose hooks cannot be switched off for one run, so
`KEEP_GOING_REVIEWING` marks the reviewer's process and its stop goes
unreviewed.

## Environment variables

| Variable | Default |
| --- | --- |
| `KEEP_GOING_QUIET_MS` | `15000`; the wait before a fresh stop is reviewed; `0` reviews at once |
| `KEEP_GOING_AUDIT_LOG` | unset; a path, or `1` for `audit.jsonl` in `$XDG_STATE_HOME/keep-going`, appends one JSON line per decision, with the reviewer's reason, its raw text, and how the stop was decided |

## Privacy

At each stop the hook reads the owner's last request and the agent's last
message from the host's transcript, redacts and truncates them, and pipes them
to the reviewer: the owner's own installed CLI, signed in as the owner, so the
text goes only to the model provider that CLI already talks to. keep-going runs
no server and sends nothing anywhere else. On disk it keeps only a per-turn
continuation count under `$XDG_STATE_HOME/keep-going`, keyed by session id and
a digest of the prompt, never the prompt itself, plus the audit log if
`KEEP_GOING_AUDIT_LOG` is set. Under Cursor CLI, which sends neither text at
stop, it also keeps each conversation's latest prompt and its two latest
replies there (mode 0600), overwritten every turn.

## Development

`npm run check` builds the bundles and runs the unit tests; `npm run test:pi`
runs end-to-end tests against an installed Pi with a mock provider.

`node scripts/eval.mjs` labels the stops in your Claude Code transcripts by what
happened next (a nudge the agent acted on or declined, a stop you answered with
"continue" or "yes", or a stop made while background work it launched was still
running), and `--replay N` re-reviews N of each with the current prompt so a
prompt change can be measured before it ships. It reads only your local
transcripts and sends them to `claude`, as the hook does. To try the Pi
extension: `npm run build`, `pi install /absolute/path/to/keep-going`,
`/reload`; install one source, not both.
