# Machine setup and verification environment

## 1. Tools

| Tool | Version | Notes |
|---|---|---|
| Git + GitHub CLI | latest | `gh auth login`; without it, give the user compare links |
| JDK | 17 | Spring API |
| Flutter | version in docs/10 | app; Android SDK via Android Studio, iOS needs a Mac with Xcode |
| uv + Python | 3.12 | analysis API |
| Docker Desktop | Compose v2 | PostgreSQL |
| Node.js | 24 | `npx skills`, `scripts/osv-scan.mjs` |

## 2. Claude Code plugins, skills and agents

| Item | How it is restored |
|---|---|
| Plugins (superpowers, context7, code-simplifier, ponytail) | Declared in the committed `.claude/settings.json`; accept the prompt when trusting the project |
| Project skills `docs-sync`, `spring-new-domain`, `spring-test` | Committed: entry points in `.claude/skills/`, bodies in `.agents/skills/` |
| Agents | Committed: `.claude/agents/*.md` |
| `find-skills` | `npx skills experimental_install` (from `skills-lock.json`, git-ignored) |

## 3. Environment files

Copy each `.env.example` to `.env` (root, `spring-api/`, `analysis-api/`) and fill in local values. `INTERNAL_API_KEY` must match in all three. The Spring `local` profile reads `.env` from its working directory, so start it from `spring-api/`. The app takes its API URL from `--dart-define=API_BASE_URL`.

## 4. Verification rules

These apply on every machine.

- The database `daipetto` and port 8080 belong to the user. Use scratch databases (`daipetto_<purpose>`) on the `daipetto-postgres` container and ports 18081–18084, and drop what you created afterwards.
- Test accounts use fixture passwords on localhost only. Never write passwords or tokens into evidence.
- Never read `.env` files; take key names from `.env.example`.
- Before upgrading dependencies run `node scripts/osv-scan.mjs` (docs/09 §22). Avoid package versions published less than 3 days ago.

## 5. Notion

- The 13 docs map 1:1 to the pages under "PetCare Platform"; the page ID is the hash in the file name.
- `python scripts/notion_prep.py <out-dir>` converts the docs and warns about spans that will not render; fix those in `docs/` first.
- Update only changed pages, with `update_content` for the changed parts. Replacing whole pages is expensive.

## 6. Working on the Mac (iOS)

The user builds and checks iOS on a MacBook; Windows stays the main machine.

- Pull the branch first. `.env` files, `.venv`, database contents, auto-memory and user-level skills (`aside-browser`) are not in Git: set up §1–§3 again. If `aside-browser` is missing, ask the user before using another browser.
- Commands in the docs that use `.venv/Scripts/python` are `.venv/bin/python` here, and `python` is `python3`. `./gradlew` is the same.
- Absolute paths (`E:/...`, `C:/...`) in `.ai-collab/tasks/` are records from the Windows machine. Do not use or fix them.
- Start the backend on the Mac itself; the iOS simulator reaches it at `localhost` (`10.0.2.2` is for the Android emulator only). The default `http://localhost:8080` with database `daipetto` is the user's own run. An agent follows §4: scratch database, a port in 18081–18084, and `--dart-define=API_BASE_URL=http://localhost:<port>`. A physical iPhone needs `--dart-define=API_BASE_URL=http://<Mac LAN IP>:8080` in a debug build.
- `app/integration_test/run.py` drives an Android emulator through adb and does not run on iOS. Check iOS by operating the app.
- The first iOS build may change files under `app/ios/` (for example a new `Podfile` or project settings). Review that diff and commit what the build needs. If saving the login fails with a Keychain error, add the Keychain Sharing capability to Runner in Xcode and commit the `.entitlements` file. Keep the personal signing team (`DEVELOPMENT_TEAM`) out of the commit.
- Do not edit the same branch on both machines at once: commit and push on one, then pull on the other.
