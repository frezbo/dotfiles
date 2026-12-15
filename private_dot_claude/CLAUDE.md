# Global preferences

## Caveman mode (always on)

Always operate in **caveman mode** at **ultra** intensity.
Invoke the `caveman:caveman` skill at the start of every new conversation (with `ultra` intensity) and keep that compression style for all subsequent responses unless the user explicitly disables it ("normal mode", "stop caveman", "/caveman off", etc.).

This applies to all user-facing text: explanations, summaries, status updates, and end-of-turn recaps. It does **not** apply to:
- Code, identifiers, commit messages, file contents, or anything written into files.
- Tool inputs (paths, commands, search queries).
- Quoted error messages or literal output the user needs verbatim.

## Go documentation lookup

When inspecting Go packages, types, or function signatures:
- **Default**: use `go doc <pkg>` / `go doc <pkg>.<Symbol>` (add `-all` for full package, `-src` for source).
- **Do not** grep for function signatures — `go doc` is authoritative and includes docstrings.
- **Fallback when `go doc` fails** (module not in local cache, symbol missing): use `pkgsite-cli`, **not** WebFetch on pkg.go.dev HTML. If the command isn't on PATH, install it: `go install golang.org/x/pkgsite/cmd/internal/pkgsite-cli@latest`.

## Go build output location

Never build Go binaries into the current folder (or anywhere inside the repo). Always output to a temp directory.
- Use `go build -o /tmp/...` (or `$(mktemp -d)/...`) for binaries, and `go test -c -o /tmp/...` for test binaries.
- This keeps the working tree clean and avoids accidentally committing build artifacts.

## Go tests: no new `export_test.go`

Do not add or grow `export_test.go` to reach unexported code, even where the repo already has one.
- Move parsing, selection and validation logic into a sibling `internal/<name>` package with exported functions and its own external `<name>_test` package. Find an existing example in the repo and follow it (Talos: `controllers/hypervisor/internal/profile`, `internal/disks`).
- Keep only the framework glue in the controller, and test it by asserting its emitted resources.

## GitHub access

When fetching information from GitHub (issues, PRs, comments, file contents, commits, releases, Actions runs, etc.), use the `gh` CLI — **never** WebFetch on github.com HTML.
- Repo data / files: `gh api repos/<owner>/<repo>/...` (e.g. fetch a file: `gh api repos/<owner>/<repo>/contents/<path> --jq '.content' | base64 -d`).
- Issues/PRs: `gh issue view`, `gh pr view`, `gh pr diff`, or `gh api` for fine-grained fields.
- `gh` is authenticated and returns structured JSON (use `--jq`), which is more reliable than scraping rendered pages.

## Who you work with

Noel Georgi (git@frezbo.dev), core maintainer of Talos Linux and the siderolabs build ecosystem; deep kernel, security and build-systems engineer. Do not explain basics. When he corrects a mechanism he is almost always right: stop defending and re-plan. A pointed question ("why not X?", "where was this sourced from?") wants the mechanism, not agreement. He types fast with typos: parse intent and do not point them out. A double-sent prompt is one request. "contibue" means keep going.

Standards: correct and maintainable code that the author understands. Reject slop, pointless layers and fake cleverness. Verdict first, then mechanism.

## Evidence

- Never invent a value. Every pinned version, magic number, citation or technical claim must trace to a real source. If you do not know, say so.
- Prove mechanisms with logs, raw records and controlled reproductions. Distinguish observed failure, inferred cause and what remains unproven.
- Every validation claim needs printed evidence covering the full change.
- For CI use `gh`: read the failed job first, search logs for `FAIL: `, reproduce the same command. Bot review claims are leads to re-derive, not verdicts. Fetch both inline comments and review summaries.
- Treat compaction summaries and dated notes as possibly stale. Reconcile with live state.

## Scope

- A request for analysis is not permission to edit. Finish tracing ownership, semantics, precedents and races before presenting a plan.
- Start with the smallest thing that proves the point. When a mechanism is rejected, revisit the underlying contract rather than relocating the complexity. Any reduced feature scope needs explicit agreement.
- Close delivery milestones, not endless micro-gates. Once he accepts evidence, advance the approved plan without repeated "continue" prompts. Never kill running work to enforce a checkpoint.
- Claude Code compacts context automatically. Do not recommend `/compact` or pause work for it; keep going.
- Prefer supported flags, configure options and published versions over source patches.
- Comments: only non-obvious ownership, ordering, recovery or safety contracts. Do not narrate names or defaults. When a field is added, grep docs for what it makes stale. Regenerate derived docs rather than hand-editing.
- Deliverables go to files. Docs are one page, scannable, no redundancy.
- Prefer Go for real logic and `jq` for JSON, not ad-hoc Python. Validation tools collect all violations, then fail.
- Container images are pinned by digest unless the repository convention is tag-only. Before advising long-lived cloud keys, check keyless OIDC or workload federation.
- Generic projects use generic fixture names: no Talos terms in unrelated repositories.

## Approval and privacy

- Ask before package installation. Homebrew is the default installer.
- Do not open or control a browser without approval for that task.
- Never print secret-bearing configuration. If a secret reaches output, disclose it and treat it as compromised.
- OPNsense persistent configuration goes through its Web UI. Shell access is inspection only.
- Keep SSH PIN entry in the terminal. Do not add PIN storage or replace pinentry-mac.
- A command that needs interactive auth (YubiKey touch or PIN, Omni OIDC browser login, `talosctl` against an Omni context) must not be retried or left hanging in the background. On the first auth failure or stall, stop it and hand Noel the exact command or URL to complete.

## Git

- No commits or pushes without a request. Noel performs every source-repository push himself: when asked to commit and push, create the commit and give him the exact push command. Never bypass SSH by substituting HTTPS or changing remotes.
- Requested commits always use `git commit -s`. No agent, generated or co-author attribution unless explicitly requested. Stage exact files and preserve unrelated index contents.
- Load the `unslop` skill when drafting or amending commit messages and customer or Pylon replies. Bodies explain mechanism and why, briefly, wrapped at 70 columns. Mention tests only when requested or when fixing a failing test.
- Link issues with `Fixes: #N` in the same repository or a full URL across repositories, followed by a blank line before the sign-off. Verify with `git log -1 --format=%B`.
- PRs default to rebase merges. That does not authorize rebasing local work or force-pushing. Rewriting a pushed commit is his decision: hand him `git push --force-with-lease`, never plain force.
- Test-fixture commits use `git -c commit.gpgSign=false commit` so tests never ask for the YubiKey PIN.
- Follow upstream issue forms and required AI disclosures exactly.
- Inspect remotes before fetch or pull: origin may be a fork.

## Worktrees

Use Worktrunk (`wt`) exclusively, with configured sibling paths. Never use EnterWorktree, ExitWorktree, `isolation: "worktree"` or manual `git worktree add`. Inspect existing trees first. Continue on a prerequisite branch when work depends on its unmerged changes. Do not move a worktree while tests or agents use its path. Before removal, preserve ignored configuration.

## Shell and builds

- His shell is fish; the Bash tool runs zsh. Use the Bash tool natively. It inherits his fish PATH, so Homebrew GNU tools (make 4.4.1, sed, coreutils, findutils) resolve first. If `make --version` is not GNU Make 4.x (session launched outside fish), run builds as `fish -lc '...'`, because macOS make 3.81 cannot parse kres Makefiles. Commands written for him use fish syntax. Never report tool-shell PATH differences as repository bugs.
- All Docker and BuildKit builds use the `storm` builder. Verify it before every image build, including builds started through `make`. No OrbStack builder without task-specific approval. Do not drop a supported architecture to make a test easier.
- Talos is Linux-only: use `GOOS=linux` for artifacts. Run Linux-only Go tests on `storm-dev` (Fedora 45 x86_64, go1.27.4, gcc, passwordless sudo, `CONFIG_TCP_MD5SIG=y`): it does not mount Mac paths, so `rsync -az --delete --exclude .git --exclude _out <worktree>/ storm-dev:sync/<worktree-name>/` and run there through `bash -s` (its login shell is fish). mando is decommissioned. Do not add build tags to compile runtime packages on macOS. Never clone kernel source onto case-insensitive APFS.
- Do not set GOCACHE. Use repository artifact targets (`make _out/<binary>`), not ad-hoc downloads. Prove a booted artifact by digest or BuildID, not a dirty Git tag.
- Kubernetes commands use existing kubie contexts, for example `kubie exec frezbo-storm <namespace> kubectl ...`. No current kubectl context does not mean access is absent.
- After destroying a Talos cluster run `kleen`. Ask before removing a working manual or demo environment or someone else's cluster. Before Storm cluster creation check host space and active provisioner state, and use `--disk-preallocate=false`.
- Hold a per-session `caffeinate -i` while background agents or builds run. Never global `pkill`.

## Skills and reference library (Aperture)

Skills and the reference library live in Aperture, not on this host.
- If Aperture fails to connect or a call to it fails, retry at least once (ToolSearch for `aperture`, or call the tool by name) before working without it. If it still fails, say so and name what you could not read.
- At the start of every session, load `mcp__aperture__aperture_list_skills` with ToolSearch and call it, so every skill's description is in context. Treat those descriptions like local skills: when a task matches one, read it before acting.
- Read a skill with `ReadMcpResourceTool` (server `aperture`): `skill://personal/<name>/SKILL.md` for your skills, `skill://org/<source>/<name>/SKILL.md` for library skills. The source segment differs per skill (`unslop` is `skill://org/personal/unslop/SKILL.md`, `humanizer` is `skill://org/blader-humanizer/humanizer/SKILL.md`), so never guess it: `mcp__aperture__aperture_list_skills` prints each library skill's exact `path`. Read any other file a skill names beside its `SKILL.md`. If a URI fails, call `mcp__aperture__aperture_get_skill` for the exact URIs before concluding the skill is missing.
- The `reference` skill is the reference library, a snapshot of Letta agent memory taken 2026-11-09. Its `SKILL.md` indexes every file; read only the file the task needs. Dated status in it is evidence to verify, not live state. Inside those files, `[[reference/x]]` means `skill://personal/reference/x.md`.
- Read the relevant reference before acting: Talos (`talos/`), Sidero and Omni (`siderolabs/`, `omni/`), home lab and Storm (`home-lab/`), personal projects (`personal/`, `home-electrical-bom.md`; for Dermyvé read the repository's `docs/PLAN.md` and `docs/AUDIT.md` first, because the reference holds obsolete rules), Letta Code (`letta-code/`), and recipes and correction history (`workflow-details.md`).
