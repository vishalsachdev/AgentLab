# AgentLab

Static website for AgentLab — multi-agent AI for education at Gies College of Business, built by students and faculty (not only student-led; Vishal, 2026-11-14).

## Deploy

```bash
scripts/deploy.sh            # commit first; deploys the committed files, purges the CDN, audits
scripts/deploy.sh --dry-run  # export and list only
scripts/deploy.sh --check    # audit the live site only
```

**Never run `wrangler pages deploy .`** (changed 2026-12-12). It uploads the whole folder, including files git ignores. On 2026-12-12 the live site was serving `.claude/settings.local.json`, `.devin/config.local.json`, `AGENTS.md` and three ignored docs; a scan found no tokens in them. `scripts/deploy.sh` exports `HEAD` with `git archive` and deploys only that, so uncommitted and ignored files never ship. Its audit fails if a private path is served. The site answers 200 with its HTML page for any missing path, so the audit judges by content type, with `css/main.css` as the positive control. Tracked files are still public (`CLAUDE.md`, `README.md`, `docs/session-archive.md`, `templates/`, `scripts/`), as they are on GitHub.

**Token for the purge: `CLOUDFLARE_API_TOKEN`, not `CF_API_TOKEN`.** On 2026-12-12 the purge returned 401 with `CF_API_TOKEN` and succeeded with `CLOUDFLARE_API_TOKEN`; both are in `~/.env`. The script uses `CLOUDFLARE_API_TOKEN` for wrangler and the purge. The paragraph below is the 2026-06-02 record and its purge command no longer works as written.

`CF_API_TOKEN` in `~/.env` was rolled 2026-06-02 with the right scopes (Account→Pages:Edit + Account Settings:Read, User→User Details:Read, Zone→DNS:Edit + Cache Purge), so wrangler now uses it directly — no more `env -u CF_API_TOKEN` workaround. (Wrangler still prints a deprecation warning preferring `CLOUDFLARE_API_TOKEN`; harmless. Rename the var in `~/.env` if you want it gone.) To purge the CDN after a deploy: `curl -X POST "https://api.cloudflare.com/client/v4/zones/3d671dada34cb589cc78de7e9153408a/purge_cache" -H "Authorization: Bearer $CF_API_TOKEN" -H "Content-Type: application/json" -d '{"purge_everything":true}'`.

Live at: https://agentlab.illinihunt.org/ (Pages production alias: https://agentlab-8ot.pages.dev/)

**Domain wiring (fixed 2026-06-01):** `agentlab.illinihunt.org` is a **Pages custom domain** on the `agentlab` project, via a proxied `CNAME → agentlab-8ot.pages.dev` (same pattern as `canvas-mcp.illinihunt.org`) plus a null worker route to bypass `illinihunt-reverse-proxy`. `wrangler pages deploy` + this CNAME is the whole serving path.

Why deploys looked "broken" Apr 28–Jun 1: the custom domain used to be attached to a **separate Worker** named `agentlab` (last deployed 2026-04-28), which created a read-only `AAAA 100::` record and *owned the hostname*. Meanwhile the workflow had switched to `wrangler pages deploy` (this repo has no `wrangler.toml`). So every Pages deploy succeeded but went to a project nothing pointed at, while the domain kept serving the frozen Apr-28 Worker copy. Fix was: detach the worker custom domain → replace the `AAAA 100::` with `CNAME → agentlab-8ot.pages.dev` → the Pages custom domain serves current production. The orphaned `agentlab` **worker script** was left in place as a dormant fallback (no domain attached); safe to delete later.

**If a deploy ever stops showing on the live domain again:** confirm `agentlab.illinihunt.org` still resolves via `CNAME → agentlab-8ot.pages.dev` and isn't re-attached to a worker — `curl -s "https://api.cloudflare.com/client/v4/accounts/<acct>/workers/domains?hostname=agentlab.illinihunt.org" -H "Authorization: Bearer $OAUTH"` should return an empty result.

## Hosting

Cloudflare Pages via wrangler (not GitHub Pages — Actions is disabled on this account). Custom domain requires null worker route on `illinihunt.org` zone. See `~/.claude/references/cloudflare-illinihunt.md` for full setup.

## Structure

- `index.html` — Homepage with project showcase and latest news
- `projects.html` — All 20 projects with stats and tech tags
- Project detail pages: `venturebot.html`, `uniquick.html`, `pathshaper.html`, `canvas-mcp.html`, `illiniclaw.html`, `programos.html`, `giesclaw.html`, `inquiring-agents.html`, `cognitive-swarm.html`, `mindforum.html`, `hackclaw.html`, `text-2-sql.html`, `gieschat.html`, `project-claw.html`, `agent-docs.html`, `figures-as-interfaces.html`, `harvest-classifier.html`, `skills-sh.html`, `gies-ai-skills.html`, `anidoodle-studio.html`
- `team.html` — Current team (Spring 2026) + semester timeline
- `news.html` — News grid with filter buttons
- `news-posts/` — Individual news article pages
- `css/main.css` — Design system (navy `#13294B` + orange `#ff6900`)
- `js/main.js` — Mobile nav, back-to-top, news filters
- `assets/` — IlliniClaw logo SVG

## Adding or significantly updating a project

When a project is **added** (or changes significantly enough to announce — a launch, major feature, going live), update the whole surface, not just one file. Checklist:

1. **Detail page** — `<project>.html` (copy an existing one like `canvas-mcp.html` as the template).
2. **Cards** — add a card on `index.html` (homepage showcase) AND `projects.html`. The `projects.html` card's primary button links to the detail page ("Project Details" / "Learn More").
3. **News post** — `news-posts/YYYY-MM-<slug>-launch.html` (copy a recent post as the template). Always file a news item for a new project or a significant update.
4. **News listing** — add a `news-card` to the top of the grid in `news.html` (newest first).
5. **Homepage "Latest from AgentLab"** — feature the new post; keep it to 3 cards (drop the oldest).
6. **Footer "Projects" list** — add the project to the footer on **every** page (the list must stay in sync across all `*.html`, including `news-posts/*`).
7. **Deploy** — commit, run `scripts/deploy.sh` (see Deploy section; it deploys committed files only, purges the CDN and audits), then push.

## Design System

Navy (`--navy: #13294B`) + orange (`--orange: #ff6900`). Hero sections use navy background with `radial-gradient` orange accent. Cards use borders, not heavy shadows. Buttons are rounded-rect (8px), not pill-shaped.

## Session Log

### 2026-11-14
- Completed: ProgramOS page + 2 cards reframed for any project / knowledge system (`cb8650f`; repo/code work belongs to the programos session, w7K). Added 5 projects with pages, cards and one news post: Figures as Interfaces, Harvest Classifier, Skills.sh Tracker, Gies AI Skills (private repo, no GitHub link), Anidoodle Studio (credits anidoodle, Apache-2.0). Hero now "built by students and faculty". IlliniClaw updated to the Fall 2026 Telegram deployment, all usage stats dropped. UX P1 fixes: navy mobile menu button, stats wrap at 375px, text-safe orange `--orange-text` #c2410c. Footer synced on all 39 pages (`015b27b`). Deleted the `cloudflare/workers-autoconfig` branch and the duplicate cloudflare memory.
- Next: UX P2 items (focus styles, skip link, `<main>`, vague link text, dead "Partnerships" news filter, "Spring 2026" team section, meta descriptions); VentureBots "25 students" figure; a public example video for Anidoodle Studio (all MediaSpace entries need sign-in); control's reply on more candidate projects. Note (corrected 2026-12-12): the old command deployed the whole folder, ignored files included; `scripts/deploy.sh` now deploys tracked files only. Tracked `CLAUDE.md` and `docs/session-archive.md` are still served publicly (the repo is public on GitHub too), so keep secrets out.

*Older entries archived to `docs/session-archive.md`.*

## ⚠️ Two figures on the public site are wrong — do not reuse them

Caught 2026-08-21 while assembling evidence for a college report.

1. **"36 active students and 97+ hours of engagement"** (BADM 554 WhatsApp bot).
   The **36 is real** — message #1 delivered to 36/36 students. **The 97 hours is not student
   engagement.** It is *Vishal's own Claude Code usage* across 109 development sessions, taken
   from `badm554-bot/articles/2026-03-05-insights-feedback-loop.md` and conflated with student
   activity on `projects.html:180`. Publishing it as engagement would misrepresent a build metric
   as a learning-outcome metric. The bot itself was a **Spring 2026 pilot and is now dormant**
   (last real activity March 2026).

2. **"25 students, summer pilot"** (VentureBots) is **self-reported site copy**
   (`projects.html:51`, `.claude/project-config.md:159`), not instrumented, and the pages
   disagree on whether the pilot was summer 2025 or current. Attribute it as a self-reported
   figure or drop it.

**Figure 1 removed from the site 2026-11-14** (cards, `illiniclaw.html`, the March news post; all usage stats dropped on Vishal's call). Also outdated: the bot is not dormant; since 2026-09 BADM 554 runs two Telegram bots (WhatsApp retired 2026-09-27). **Figure 2 still stands; fix it when convenient** — as long as it stands, anyone citing this lab in good
faith will repeat the error.
