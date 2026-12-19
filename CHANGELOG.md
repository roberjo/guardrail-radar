# Changelog

Format loosely follows [Keep a Changelog](https://keepachangelog.com/). This
project has no versioned releases yet — entries are dated instead, tracking
the project's pre-launch planning and scaffolding.

## Unreleased

### Fixed — scheduled workflows can commit to protected `main` again
- `daily-ingest` and `weekly-review-packet` failed with GH006 because `main`
  requires the `pytest` check and `git-auto-commit-action` pushes untested
  commits. `scripts/commit_and_push.sh` now pushes the commit to a temporary
  branch, runs `test.yml` on it, and moves `main` to it only after it passes.

### Added — per-issue permalink pages, a pipeline-status dashboard, and a social-share image
- Direct user request: "more functionality including admin tasks, and
  linkable past issues that can be used in social media marketing." Asked
  a clarifying question on "admin tasks" first, since this site is
  currently 100% static (GitHub Pages, no server, no database, no auth —
  a deliberate zero-cost design choice, project plan §7) and different
  readings of "admin" implied very different costs; user chose a
  read-only ops dashboard needing no new infrastructure over an
  authenticated content/curation panel.
- **Every issue now has its own standalone, shareable page**
  (`site/issues/<iso-week>.html`) — before this, the only referenceable
  url for any issue was the homepage itself, which has no per-issue
  title or description, so a link shared on LinkedIn/HN/Slack always
  produced the same generic preview card regardless of which issue was
  meant. Each page gets its own `<title>`, canonical url, and Open
  Graph/Twitter Card tags (`summary_large_image`), with `subject`
  (already written as one punchy sentence for the Beehiiv send) doing
  double duty as the social description via a new `_meta_description`
  fallback chain (subject → intro → a generic per-week line, never
  empty). `SITE_BASE_URL` is the real, confirmed GitHub Pages url
  (checked via `gh api repos/roberjo/guardrail-radar/pages`, not
  guessed) — required for `og:url`/canonical to resolve correctly on a
  crawler that doesn't share the page's own relative-path context.
- **The homepage no longer inlines full issue content.** Each archive
  entry is now a short teaser (`_render_homepage_teaser_html`: heading
  linking to the issue's own page, a subject/intro-derived description,
  an "N items across N sources — ..." summary line, "Read the full issue
  →") — the rich TOC/item rendering that used to live there moved to the
  new standalone pages, unchanged in behavior. This also fixes a real,
  if secondary, problem: the homepage would otherwise grow without bound
  as issues accumulate. The idempotent `<!-- week:X --> / <!-- /week:X -->`
  marker mechanism protecting against re-render duplication (see the
  entry below on the reviewer-agent-found bug) is unchanged — only the
  content it wraps got smaller.
- **`site/og-image.png`** — a static, real (not placeholder) 1200×630
  branded social-share image, built by rendering an HTML card (brand
  mark, wordmark, tagline) through an actual browser and screenshotting
  it at exact dimensions, not hand-drawn or guessed at. Referenced by
  every issue page's `og:image`/`twitter:image`. A per-issue custom
  image is a real future enhancement, out of scope for what "linkable
  past issues" needed.
- **`site/status.html`** — a read-only, unauthenticated pipeline-status
  dashboard: recent runs of all three GitHub Actions workflows, the
  latest `daily-ingest.yml` run's per-connector job health (which of
  hn/github/lobsters/producthunt succeeded), and the latest
  `digest/verification/<iso-week>.json`'s clear/flagged/blocked counts.
  Pure client-side JavaScript against the public, unauthenticated GitHub
  REST API — no backend, no secrets, no new infrastructure, consistent
  with the project's zero-server design. Verified against the real,
  live repo (not just mocked data) before considering it done — actual
  workflow runs, actual connector job names, actual verification counts
  for 2026-W34 all rendered correctly. Linked from the homepage footer.
- `pipeline/render.py`: `render_final_digest` now returns
  `(digest_path, site_path, issue_page_path)` — a breaking signature
  change for any caller, updated in `main()`. New `ISSUE_PAGE_CSS`,
  `BRAND_MARK_SVG`, `SITE_BASE_URL` constants; new
  `_render_issue_page_html`, `_render_homepage_teaser_html`,
  `_teaser_summary_line`, `_meta_description` functions; `_update_site_archive`
  simplified to take a pre-rendered teaser block instead of separate
  item/intro/toc arguments. `site/index.html`'s `<style>` pruned of the
  full-content rules that moved to `ISSUE_PAGE_CSS` (no shared stylesheet
  file exists in this project — the two are kept in sync by eye, same
  tradeoff already accepted elsewhere here). 170 tests total (up from
  166; several rewritten to check `issue_page_path` instead of
  `site_path` for full content, new tests for OG tags, the homepage
  teaser, and meta-description fallback), ruff and mypy clean.
  `docs/technical-spec.md` §14 updated. Verified live in a real browser
  (a local `python -m http.server` against `site/`, not just string
  assertions) before shipping — homepage teaser, issue page rendering,
  hue-band colors, and the status dashboard's live GitHub API calls all
  confirmed working end-to-end. Retrofitted `digest/draft/2026-W34.json`'s
  existing content through the new pipeline (no content changes) and
  re-ran `weekly-verify-and-publish.yml`.

### Added — brand mark, favicon, and a design-critique pass across the pipeline and site
- Asked for a brutal graphic-design/content-marketing critique of the live
  W34 issue (layout, fonts, readability, hooks, punchiness, professionalism)
  before asking to implement every finding. Full list of findings and fixes:
  - **Headline hierarchy was backwards.** Every item led with its raw
    scraped source title (jargon-dense, often carrying platform metadata
    like "Show HN:") and demoted the hand-written `hook` — the actual
    reason to care — to a subordinate line underneath. `pipeline/render.py`
    now renders `hook` as the item's headline (linked to `url`) in both
    `digest/<iso-week>.md` and `site/index.html`; the cleaned title becomes
    a small secondary caption. An item with no `hook` falls back to the
    title as its own headline, unchanged. The table of contents follows
    the same precedence (hook, falling back to cleaned title).
  - **Color semantics fought the reading order.** The red-to-green hue
    gradient assigned hue bands using the same `CATEGORY_ORDER` that also
    controls reading order (`notable, breaking, field_notes, new_product`
    — notable reads first, per an earlier deliberate "lead with your best
    hook" decision). That meant `notable` (a curiosity item) owned the
    alarm-red end of the gradient while `breaking` (an actual incident)
    rendered in a calmer amber — a real mismatch for an audience where red
    specifically reads as "incident." New `HUE_BAND_ORDER` (`breaking,
    notable, field_notes, new_product`) now controls hue-band assignment
    separately from `CATEGORY_ORDER`'s reading order — `breaking` owns the
    hottest hue regardless of where it falls in reading order. Reading
    order itself is unchanged.
  - **Source-platform metadata leaked into headlines.** `Show HN:`/
    `Ask HN:`/`Tell HN:` are HN's own submission-type metadata, not part of
    the author's title, and rendering it verbatim reads as "this was
    scraped," not curated. New `_clean_display_title` strips it for
    display everywhere (TOC, headline/caption, markdown heading); the
    underlying `title` used for citation matching is untouched.
  - **Redundant stats line cut.** "In this issue: N items across N
    sources — ..." (`_issue_stats_line`) repeated, almost verbatim, what
    the table of contents already conveys better, with working links, one
    scroll below it. Removed entirely, not just hidden.
  - **No subject line existed anywhere in the pipeline.** Nothing produced
    the text for the email platform's subject field, leaving it improvised
    at send time, disconnected from drafting/verification. New required
    `subject` field on `digest/draft/<iso-week>.json`, surfaced as a
    clearly-labeled line at the top of `digest/<iso-week>.md` (above the
    issue's own heading) for the manual paste-and-send step — not rendered
    on `site/index.html`, since a subject line is an email-only concept.
  - **Excerpt placement broke the reading flow.** The collapsible source
    excerpt rendered between the hook and the note, interrupting the one
    flow that mattered. Moved to after the note, in both outputs (the
    markdown version stays always-visible; `<details>` can't be relied on
    to survive a paste into Beehiiv).
  - **Zero visual texture.** The page was pure text top to bottom. Each
    category badge now carries a small inline-SVG icon (`CATEGORY_ICON_SVG`
    in `pipeline/render.py`) that inherits the item's own hue via
    `currentColor` — no separate color wiring needed.
  - **No subscribe path anywhere on the site** — verified by grepping the
    shipped HTML, not assumed. `site/index.html`'s masthead gained a
    styled `.subscribe-btn` CTA, but it ships commented out: no Beehiiv
    publication exists yet (`docs/project-plan.md` §11), and a link to a
    guessed or placeholder URL on a live public page is worse than no link.
  - **No credibility signal.** Added a one-line byline ("Curated by John B.
    Roberts.") to the masthead — the project's own marketing plan leans on
    that credibility, but none of it reached the actual page.
  - **No brand mark.** Designed and published an exploratory logo — a
    radar sweep (a fading eight-slice trail, not a flat wedge, so it reads
    as "sweeping" even completely static) held inside four monitoring
    brackets, the visual shorthand security/trading-floor instruments use
    for "actively watched, kept in bounds." Colored across the site's own
    red-to-green scoring gradient, so the mark and the newsletter's scoring
    system are visually the same idea. Typography is IBM Plex Sans/Mono,
    not the Inter/Space Grotesk default. Approved and wired into
    `site/index.html`'s masthead (inline SVG, static) and `site/favicon.svg`
    (browser-tab icon, with a dark backing plate for tab-contrast
    consistency and a simplified 1-wedge treatment — the full 8-slice trail
    doesn't resolve at 16px).
  - **Not fixed**: the reading-order-vs-urgency tension itself (`notable`
    leads, not `breaking`) was flagged but deliberately left as-is — it's a
    real trade-off from an earlier explicit decision, not a bug, and
    changing it needs its own decision rather than folding into a design
    pass.
- `pipeline/render.py`: `_hotness_order` now takes a separate
  `HUE_BAND_ORDER`; `_clean_display_title` added; `_issue_stats_line` and
  `_CATEGORY_STAT_WORDS` removed entirely (not deprecated); `_load_draft`
  now returns `(subject, intro, items)`; `_render_archive_item_html`
  restructured for the headline flip and excerpt reposition;
  `CATEGORY_ICON_SVG` added. `tests/test_render.py`: 2 tests removed
  (tested the deleted stats line), 8 new/rewritten (headline hierarchy,
  title cleanup, hue-band decoupling, subject line rendering) — 166 tests
  total, all passing; ruff and mypy clean. Retrofitted the live
  `digest/draft/2026-W34.json` (added `subject`, trimmed `intro` to 2
  sentences per the same critique, fixed a scrape-artifact typo in one
  title) and re-ran `weekly-verify-and-publish.yml` against it.
  `docs/technical-spec.md` §12.2/§14 and `docs/editorial-guidelines.md`
  updated; `.claude/skills/draft-digest/SKILL.md` and its
  `references/draft-schema.md` updated for the `subject` field and title
  hygiene.

### Decided — 2026-08-23: publishing platform is Beehiiv
- Resolved the open decision in `docs/project-plan.md` §11 (Substack vs.
  Beehiiv). Rather than relying only on generic platform comparisons,
  checked which platform newsletters closest to Guardrail Radar's actual
  format actually use: tl;dr sec, TLDR/TLDR AI, and The Neuron — all
  curated-digest newsletters with short per-item practitioner commentary,
  the same structure this project's `render.py` produces — run on Beehiiv.
  The comparable Substack examples found (Ben's Bites, The Pragmatic
  Engineer) are either a named competitor this project's own audience
  section says to avoid resembling, or a different format (single-author
  long-form essay) than a curated digest.
- Trade-off accepted knowingly: gives up Substack's Notes-driven organic
  discovery network — a real asset for small/niche newsletters — in
  exchange for a closer format fit, free segmentation/analytics/API access
  on Beehiiv's Launch (free) tier, and a 2,500-active-subscriber free cap
  well above the 6-month, 500–1,000-subscriber target in the project plan.
  Growth per §5 already leans on LinkedIn/HN/the repo rather than
  platform-native discovery, so the Notes trade-off costs less here than it
  would for a single-author essay newsletter.
- Updated every reference in `docs/project-plan.md` (§4.1, §6.1, §7, §11),
  `docs/technical-spec.md` (§15.2-adjacent flow diagram, the collapsible-
  excerpt rationale, the notify.py rationale, §16.3-adjacent verification
  summary), and `docs/weekly-runbook.md`'s loop table from "Substack/
  Beehiiv" to Beehiiv specifically. No code changed — this is a platform
  choice, not a pipeline behavior; the manual paste-and-send step (§15.3)
  is unaffected either way, since neither platform exposes a free publish
  API.

### Changed — continuous red-to-green hotness gradient, not 4 fixed colors
- Direct user follow-up: even the just-shipped 4-color category system
  was too coarse — the user wants "a true gradient value from red hot to
  cool green" for both category and individual items within a category,
  so the whole issue visibly flows from best hook to least, not in 4
  discrete steps. Confirmed the hue path explicitly: red -> orange ->
  yellow -> green.
- Every colored element (category badge + its dot, the item hook's
  callout, the item's own left-border, and the matching TOC group/link)
  now reads its color from one per-item CSS custom property, `--hot-hue`,
  via `hsl(var(--hot-hue) var(--hot-s) var(--hot-l))` — replacing the
  per-category CSS classes from the previous change entirely.
- `_hotness_order` (`pipeline/render.py`) computes the hue: category
  still sets the coarse band (unchanged `CATEGORY_ORDER`, still the
  dominant, editorially-judged signal — deliberately not asking the
  drafting step to hand-assign a numeric hotness to every item, which
  would add subjective, hard-to-calibrate busywork to every future
  issue), and each item's real `cluster_score` — already computed by
  `pipeline/score.py`, already used to rank it into `data/ranked/
  <iso-week>.json`, nothing new drafted — places it within that band.
  Items are now sorted by that same score within their category too
  (previously just draft order), so "best hook first" actually holds
  within a category, not only category-to-category.
  `field_notes` items are no longer hard-coded to one neutral gray —
  they fall wherever their band naturally lands on the same gradient as
  everything else.
- 2 new/updated tests in `tests/test_render.py`, including one that sets
  distinct real `cluster_score` values on two same-category items to
  prove the intra-category ordering and hue both follow score, not
  original draft order. `docs/technical-spec.md` §14 updated.
  Retrofitted the live issue by re-running `weekly-verify-and-publish.yml`
  against the unchanged draft.

### Changed — reading order is now hottest-to-coldest, not urgency-first
- Direct user request: lead with the most interesting item (`notable`),
  not the most urgent one (`breaking`) — and put routine `new_product`
  launches last, since they're "usually boring." `CATEGORY_ORDER` changed
  from `breaking, new_product, notable, field_notes` to `notable,
  breaking, field_notes, new_product`. `field_notes`' position wasn't
  specified by the request; placed third (more engaging than a routine
  launch, less urgent than breaking) as a judgment call, easy to move.
- Compared against the same three newsletters from the earlier format
  audit: TLDR, tl;dr sec, and The Batch all lead with the day's biggest
  or most urgent story — the inverted-pyramid convention borrowed from
  journalism. This request follows a different, equally real convention
  instead: engagement-first newsletters (Morning Brew is the standard
  example) deliberately open with whatever's most compelling that day to
  hook the reader immediately, saving lower-engagement routine content
  for once momentum is established — a known email-marketing principle
  ("lead with your best hook"), not unique to Guardrail Radar.
- This is a real, user-facing ordering change, not just a relabel: the
  table of contents already grouped by category, but the actual item
  bodies below it stayed in whatever order the draft happened to list
  them in — so the TOC could promise "Notable first" while the reader
  scrolled straight into a `new_product` item instead. `render_final_
  digest` now sorts `draft` by category rank once, right after loading
  it (stable sort — items keep their relative order within a category),
  so both the TOC and the item bodies follow the same order. The
  "in this issue" stats-line breakdown inherits the same order as a
  side effect, which is itself an improvement (was arbitrary before).
- 2 new/updated tests in `tests/test_render.py`, including one that
  deliberately drafts items in the *reverse* of the new order to prove
  the body gets re-sorted, not just the TOC. `docs/technical-spec.md`
  §14 and `docs/editorial-guidelines.md` updated. Retrofitted the live
  issue by re-running `weekly-verify-and-publish.yml` against the
  unchanged draft.

### Changed — 4-color category system across badges, TOC, and item hooks
- Direct user feedback: the just-shipped category badges, TOC, and item
  summary text still needed work for readability and at-a-glance
  understanding. The previous pass only distinguished `breaking` from
  "everything else" (all 3 other categories shared one neutral badge
  style) — not enough to tell `new_product`/`notable`/`field_notes` apart
  without reading the label text.
- All 4 categories now get their own color, applied consistently across
  every place category already appeared, so the page reads as one color
  system instead of an isolated badge:
  - **Badge**: colored dot + tinted background + colored text, one style
    per category (new `.category-badge.{category}` CSS, replacing the
    old binary `breaking`/`other` split).
  - **TOC**: each group gets a left-border stripe and heading color
    matching its badge color, plus an item count (`Breaking News (2)`) —
    previously every TOC heading was the same amber regardless of
    category.
  - **Item hook**: now a colored callout (tinted background + left
    border in the category color) instead of a bare bold sentence — a
    clearer visual tier between the title and the plain-paragraph note,
    especially now that the excerpt sits collapsed between them.
  - **Item itself**: a left-border color stripe on the whole `<li>`, so
    the color registers scrolling past it even before reading the badge.
  - **Markdown digest** (no color available): `BREAKING` renders
    bold+uppercase; the other three categories stay in quiet inline
    code — the same "one category pops, the rest recede" rule translated
    to plain text.
- New `--notable`/`--notable-soft`, `--amber-soft`, `--breaking-soft`,
  `--field-soft` CSS tokens (light + dark). 6 new/updated tests in
  `tests/test_render.py`. Retrofitted the live issue by re-running
  `weekly-verify-and-publish.yml` against the unchanged draft.

### Added — format-audit improvements: read-time, per-item category badge, collapsible excerpt, issue stats
- Published a format-audit artifact comparing Guardrail Radar's structure
  against three real, currently-live newsletters (TLDR, tl;dr sec, The
  Batch — fetched live, not recalled). Conclusion: Guardrail Radar's
  per-item depth is a deliberate strength (matches tl;dr sec/The Batch,
  not TLDR's headline-only style) — what was missing was the scanning
  affordances the deep newsletters keep alongside their depth. User asked
  to implement the recommendations.
- All four additions are pure `render.py` computation or rendering
  changes — no new drafted field, so `verify.py` and the draft schema are
  unaffected:
  - **Read-time estimate** per item (`_read_time_minutes`), derived from
    existing `hook`/`excerpt`/`note` word count.
  - **Category badge on every item**, not just the TOC — `category`
    already existed per item but was previously invisible outside the
    table of contents. `breaking` gets its own color (new `--breaking`
    CSS token, light+dark); the other three categories deliberately share
    one neutral badge style so urgency stays a rare, trustworthy signal.
  - **Collapsible excerpt** on `site/index.html` only (`<details>`) —
    hook and note stay always-visible; `digest/<iso-week>.md` keeps the
    excerpt always-visible too, since `<details>` isn't reliable through
    a Substack/Beehiiv paste.
  - **"In this issue" stats line** (`_issue_stats_line`) — item count,
    distinct source count, category breakdown — computed from data
    already loaded for other purposes.
- Skipped three audit recommendations that aren't real code tasks yet:
  a Reader Q&A recurring slot (needs actual subscribers), testing the
  Substack/Beehiiv paste rendering (no platform chosen yet), and a
  sponsor-content visual convention (no sponsor content exists to
  demonstrate it against).
- 6 new tests in `tests/test_render.py`; `docs/technical-spec.md` §14
  updated. Retrofitted the live `digest/2026-W34.md`/`site/index.html`
  by re-running `weekly-verify-and-publish.yml` against the unchanged
  draft — no draft content changed, only how it renders.

### Added — table of contents, grouped by category
- Direct user request: the newsletter needed a table of contents, with
  items grouped by area/category and criticality (breaking news, new
  products, wow-factor, etc.), not a flat list. Added a required
  `category` field per item — `breaking | new_product | notable |
  field_notes` — deliberately separate from `franchise` (the recurring
  column format: Vendor Watch, Policy Corner, Reader Q&A); the two
  answer different questions and don't have to line up. Confirmed the
  category set and definitions with the user before implementing, since
  it's a taxonomy every future issue will reuse.
- `pipeline/render.py` builds one TOC block per issue in a fixed display
  order (breaking, new_product, notable, field_notes), omitting any
  category with no items that week rather than showing it empty. The
  markdown digest gets a grouped, readable (non-linked) list; `site/
  index.html` gets a real `<nav class="toc">` with working anchor
  links — each item's `<li>` now carries a stable `id="item-<cluster_id>"`
  for the TOC to jump to. New `.toc`/`.toc-group` CSS. `verify.py`
  doesn't check `category` — it's a classification, not a factual claim.
  Updated `docs/technical-spec.md` §12.2, `docs/editorial-guidelines.md`,
  the `draft-digest` skill and its `draft-schema.md` reference,
  `tests/test_render.py` (2 new tests, 2 existing tests fixed for the
  changed HTML structure), and retrofitted the live
  `digest/draft/2026-W34.json` with a category for each of its 7 items.

### Added — per-item `hook`: a one-sentence, plain-English reason to care
- User feedback on the W34 refresh: readers need to know why an item is
  worth their time — what's cool or useful about it — in plain English,
  before the longer, more skeptical `note` kicks in. `digest/draft/
  <iso-week>.json` items gained a required `hook` field, rendered
  immediately after the title and before the excerpt/note, in both
  `digest/<iso-week>.md` (bold line) and `site/index.html` (new
  `.item-hook` CSS class). Like `intro`, it isn't checked against the
  excerpt by `pipeline/verify.py` — it's a one-line framing, not a
  specific factual claim — but it must still be grounded only in the
  excerpt, usually as a tight paraphrase of the excerpt's own stated
  pitch. Updated `docs/technical-spec.md` §12.2, the `draft-digest` skill
  and its `draft-schema.md` reference, `tests/test_render.py` (3 new
  tests), and retrofitted the live `digest/draft/2026-W34.json` with a
  hook for each of its 7 items before re-publishing.

### Fixed — HN connector left raw HTML entities/tags in captured excerpts
- Found on the live site while reviewing the W34 refresh: the Hands item's
  excerpt showed the literal text `&#x2F;` instead of `/` (e.g. "CDP&#x2F;
  automation flags"). Root cause: `pipeline/excerpt.py`'s `capture_excerpt`
  used its `fallback_text` argument verbatim (just `.strip()`) instead of
  stripping it through BeautifulSoup like `hn_comment_fallback` already
  did — and HN's Algolia API returns `story_text` as raw HTML, literal
  `<p>` tags and HN's own `/` -> `&#x2F;` entity encoding included, not
  plain text. Left undecoded, `pipeline/render.py`'s `html.escape()` then
  double-escaped the leading `&` into `&amp;`, so a reader saw the literal
  entity string instead of `/`. Fixed by running `fallback_text` through
  the same `BeautifulSoup(...).get_text(" ", strip=True)` stripping —
  a safe no-op for the other 4 connectors, whose fallback text is already
  plain. Regression test added; verified the fix against the exact string
  captured from the real Hands item before shipping.

### Fixed — weekly-review-packet.yml computed the wrong ISO week
- Found by inspection while explaining the weekly cadence, before it ever
  shipped a broken packet for real: `pipeline.dedup`/`score`/`filter`
  defaulted to `iso_week_str()` = "now" when run with no `--iso-week`, and
  `weekly-review-packet.yml`'s cron fires Monday 13:00 UTC. Under ISO
  rules Monday is day 1 of a *new* week, so the scheduled run would have
  computed the week that had just started an hour earlier — not the week
  `daily-ingest.yml` spent the prior 7 days filling, which by Monday
  afternoon already belongs to the *previous* ISO week number. Every real
  run so far was a same-day manual `workflow_dispatch`, where "now" always
  happened to be the right week by coincidence, so this never surfaced.
- Added `--iso-week` to `pipeline/dedup.py` and `pipeline/score.py`
  (matching the flag `pipeline/render.py`/`verify.py` already had;
  `pipeline/filter.py` also gained it). `weekly-review-packet.yml` now
  computes yesterday's (Sunday's) ISO week explicitly in a `week` step and
  passes it to every stage — `dedup`, `score`, `filter`, `render
  --target review-packet`, and `notify` — instead of letting each one
  default to "now". Verified the CLI wiring end-to-end locally
  (`python -m pipeline.dedup --iso-week 2026-W34` etc.), then discarded
  the regenerated `data/ranked/`/`data/interim/` output rather than
  commit it — real pipeline output only ships from an actual CI run.

### Changed — 2026-08-23: loosened the relevance filter's AND-requirement
- User asked why nothing outside Product Hunt was ever clearing the
  relevance bar. Investigated against the real, current day's pull
  (345 items: 50 GitHub, 111 HN, 5 Lobsters, 179 Product Hunt): 49/111 HN
  items mentioned a `core_terms` AI-coding tool (Copilot, Cursor, Claude
  Code, ...) but **zero** also mentioned a `context_terms` fintech/
  compliance word in the same title+excerpt text — same for GitHub (5
  core hits, 9 context hits, 0 overlap). The `core AND context` rule is a
  poor fit for how HN/GitHub titles are actually phrased: they're terse
  and rarely spell out the regulated-industry angle explicitly even when
  the story is a genuinely good fit (e.g. a Copilot CVE, or a self-hosted
  AI trading OS that keeps credentials off a vendor's cloud). The
  existing "hot story" bypass (2+ core terms, top-decile velocity) didn't
  help either — HN's engagement metric runs orders of magnitude cooler
  than Product Hunt's vote counts on a given day, so the 4 HN items that
  did hit 2+ core terms had velocity scores of 0.001–0.067 against a 4.79
  top-decile threshold.
- `pipeline/filter.py`: `passes_filter` now accepts a single `core_terms`
  hit (was 2+) gated by `_velocity_threshold`'s default percentile, which
  moved from top-decile (0.1) to top-quartile (0.25) — `core AND context`
  is still an automatic, velocity-independent pass. Simulated against the
  real pull above before committing: old rule passed 4 items (all
  Product Hunt); new rule passes 25 (4 GitHub, 15 HN, 6 Product Hunt).
  Recorded here per `config/keywords.yml`'s own instruction not to
  hand-edit outside a quarterly review without a reason on file. This is
  a filter/ranking change, not an editorial one — the human curator in
  `draft-digest` still decides what actually ships, so a broader ranked
  pool only changes what material is available to choose from.

### Added — issue intro (connective narrative at the top of each issue)
- Real user feedback on the first live issue: three isolated per-item
  summaries with no frame or synthesis read as a bare link list, not a
  newsletter — "no introductory narrative, no fun jokes, no substance
  beyond summarizing three products." Investigated the content side
  separately: re-ran `dedup`/`score`/`filter` against that week's real
  345-item pull and confirmed only 4 clusters (all Product Hunt) passed
  the relevance filter — a genuine single-day, single-source data
  characteristic, not a drafting failure, and not something to paper
  over by inventing content.
- `digest/draft/<iso-week>.json` schema changed from a bare array to
  `{"intro": ..., "items": [...]}` — `intro` is a short connective
  narrative for the whole issue, optional (empty string is valid),
  voice is "dry wit, still professional" per the user's explicit choice.
  It is not a per-item factual claim, so `pipeline/verify.py` does not
  check it against any excerpt or claims ledger, but it still must not
  invent specifics not grounded in the items it introduces.
  `pipeline/render.py` renders it once, at the top of the issue, in both
  `digest/<iso-week>.md` and `site/index.html` (new `.issue-intro` CSS
  rule). Updated `docs/technical-spec.md` §12.2,
  `docs/editorial-guidelines.md` (Voice, Formats), the `draft-digest`
  skill and its `draft-schema.md` reference, and all fixture data in
  `tests/test_render.py` (3 new tests). Migrated the real, already-shipped
  `digest/draft/2026-W34.json` to the new schema with an actual intro
  written from its 3 real items' excerpts — including being upfront in
  the intro itself about the single-source week, rather than hiding it.

### Fixed — public site was missing the actual newsletter content
- `site/index.html` rendered only a bare linked title per item — the
  excerpt and the drafted "why this matters" note (the entire point of the
  newsletter) went into `digest/<iso-week>.md` but never reached the
  public page, despite `docs/technical-spec.md` §14 saying the site gets
  "the same content." Present since the pipeline was first built; not
  caught by any test, because no test asserted this content reached the
  site specifically — found by the user looking at the real deployed page
  after the first real issue went live. `_render_archive_item_html` now
  renders each item's excerpt (as a blockquote), note, a franchise-tag
  badge for non-weekly franchises, and a primary-source link when present
  — matching `digest/<iso-week>.md`'s structure. Six new tests assert this
  content actually reaches `site/index.html`, not just the digest file.
- That fix required touching the idempotent-replace logic again: items now
  nest their own `<blockquote>`/`<p>` markup, so the existing `</ul></li>`
  structural terminator (from the earlier duplication fix) could match an
  inner tag sequence instead of the block's real end. Replaced with a
  matched pair of `<!-- week:<iso-week> -->` / `<!-- /week:<iso-week> -->`
  HTML-comment markers, which can't be confused with structural HTML at
  any nesting depth. Verified locally in a real browser (screenshot-level
  check, not just HTML-string assertions) before shipping, and added a
  regression test that re-renders three times with rich nested content to
  confirm the boundary detection still holds.

### Fixed — non-fast-forward push race between weekly-verify-and-publish.yml's two jobs
- With both prior bugs fixed, `verify` passed clean for real — but
  `render-and-deploy`'s own commit push was then rejected: `! [rejected]
  main -> main (non-fast-forward)`. Checked the actual commit history
  before assuming a cause: no other author pushed in that window, so this
  wasn't a collision with the other concurrent session — it was the same
  workflow run's own two jobs racing each other on `main` roughly 10
  seconds apart (`render-and-deploy`'s checkout landed just behind
  `verify`'s own commit-and-push a moment earlier). Added `git pull
  --rebase origin main` immediately before `render-and-deploy`'s commit
  step, rather than trust a job-start checkout stays current through
  everything that job does before it pushes. That fix's first real run
  then failed differently: "cannot pull with rebase: you have unstaged
  changes" — `pipeline.render` had already written uncommitted digest/site
  changes to the working tree earlier in the same job, and a plain
  `git pull --rebase` refuses to run against a dirty tree at all. Added
  `--autostash` so the pull stashes those uncommitted changes, rebases,
  and reapplies them before the commit step runs.

### Fixed — two real verify.py bugs, found on the pipeline's first real drafted issue
- **False-positive claim flags on verbatim quotes.** Drafted `digest/draft/
  2026-W34.json` (three source-grounded items) and ran real verification —
  3 of 9 claims got flagged as "unsupported" despite `supported_by` being
  an exact, verbatim substring of the stored excerpt. Root cause:
  `_fuzzy_contains`'s sliding window padded every comparison chunk with a
  fixed +20 characters. Since `SequenceMatcher.ratio() = 2*M/(len(a)+len(b))`,
  that padding mathematically caps the achievable ratio for a perfect match
  (~0.836 for a 51-character claim) *below* the 0.85 threshold, regardless
  of match quality — and shorter, more precisely quoted claims were
  paradoxically the ones most likely to get wrongly flagged. Fixed with an
  exact-substring short-circuit before any fuzzy scoring, and a window
  sized to the claim itself instead of claim-length-plus-a-constant.
- **False `blocked` on bot-protected but real links.** All three drafted
  items link to producthunt.com, which 403s every automated request —
  confirmed live with `curl`, default headers and a full realistic browser
  header set alike — serving a Cloudflare "Just a moment..." JS challenge
  (`cf-mitigated: challenge`). No HTTP-only client can ever pass that, so
  treating it as a confirmed-dead link would have permanently hard-blocked
  every Product Hunt-sourced item, forever. `check_link` now returns a
  three-state status (`ok`/`dead`/`unverifiable`) instead of a bool;
  bot-challenge signatures downgrade an entry to `flagged` rather than
  `blocked`. Verified this doesn't just paper over real failures: a plain
  403 with no Cloudflare signature is still `dead`. Closed the loop
  properly rather than just trusting the theory — used Claude-in-Chrome to
  actually load all three producthunt.com URLs in a real browser (which
  passes the JS challenge fine) and confirmed each page's title matches
  the drafted item exactly, then marked all three `approved: true` in the
  draft with that reasoning, per the documented flagged-claim process.

### Changed — Gmail SMTP replaced with a GitHub Issue
- `pipeline/notify.py` no longer sends email at all. A Gmail app password is
  real setup friction (2FA prerequisite, a Google-account-specific manual
  step) for a notification GitHub can already deliver for free. It now
  opens a GitHub Issue — "Review packet ready: `<iso-week>`" with the
  candidate count and a link to the review packet — using the `GITHUB_TOKEN`
  every Actions run already gets, gated by an explicit `issues: write`
  permission on the job (no repo secret to configure at all). GitHub's own
  notification system pings the repo owner exactly the way the SMTP step
  used to. Idempotent the same way the site archive fix was: searches for
  an existing open issue with this week's exact title before opening a new
  one, so a re-run never duplicates the notification. Confirmed against the
  real API (opened and closed a real test issue on the live repo) before
  adopting it, not assumed. `GMAIL_ADDRESS`/`GMAIL_APP_PASSWORD`/
  `MAINTAINER_EMAIL` are gone from `.env.example`, the secrets table, and
  the workflow; `docs/project-plan.md`'s cost table and `docs/weekly-
  runbook.md` updated to match.

### Changed — GitHub star velocity replaced with log-scaled total stars
- Found on the same real run above: with a valid `GH_SEARCH_TOKEN`, every
  one of 49 stargazers-endpoint calls returned `404`, not the `401` seen
  earlier without a token. Isolated it live with a separate, fully-scoped
  token: `repos/torvalds/linux/stargazers` and
  `repos/octocat/Hello-World/stargazers` both `404`; `repos/roberjo/
  guardrail-radar/stargazers` (a repo that token's own account owns)
  succeeds. This is GitHub restricting third-party stargazer-timestamp
  enumeration outright, not a scope or auth problem — no token, however
  broadly scoped, gets `stars_last_7d` for a repo the token holder doesn't
  own. The original §7.3 design (`stars_last_7d` via `starred_at`
  timestamps) is no longer achievable through this API.
  `connectors/github.py` now uses `raw_score = int(math.log1p
  (stargazers_count) * 100)` — the search endpoint already returns total
  star count for free, so this also removes the 49 now-always-failing
  per-repo calls entirely. The log scale matters, not just the fallback
  metric choice: total stars for a popular repo can be in the hundreds of
  thousands, versus HN points or Reddit ups typically in the dozens to
  low thousands — feeding that raw into the shared velocity formula
  (`pipeline/score.py`) would let one popular repo's routine push swamp
  every other source's ranking. The log scale keeps it monotonic (more
  stars still ranks higher) while compressing it into a comparable
  magnitude (250,000 stars → ~1,151, not 250,000). Raw `total_stars` is
  still kept in `source_meta` for reference. `docs/technical-spec.md` §7.3
  updated to match; this is a real, permanent capability loss, not a bug
  to route around later.

### Fixed — first real daily-ingest.yml run, found by actually running it
- All four active connectors (hn, github, lobsters, producthunt) succeeded
  and pulled real data (6,274 lines across 4 files) on the first live run
  against real GitHub Actions infrastructure with real credentials — but
  the `commit` job's push back to the repo 403'd: `git-auto-commit-action`
  built the commit locally, then failed with "Permission to
  roberjo/guardrail-radar.git denied to github-actions[bot]". Neither
  `daily-ingest.yml` nor `weekly-review-packet.yml` declared a `permissions:`
  block, so their default `GITHUB_TOKEN` was read-only — only
  `weekly-verify-and-publish.yml` had one, added earlier this session and
  never actually exercised until now. Both now declare `contents: write`,
  scoped to just the job that commits (the connector matrix itself never
  needs write access). Confirmed by re-running daily-ingest.yml for real
  after the fix — see the next entry for the result.

### Changed — Reddit deferred
- Reddit script-app creation is currently blocked for the project's Reddit
  account, ruling out the OAuth path `connectors/reddit.py` was built
  against. Before deferring, tried the common fallback of Reddit's public
  `.json` endpoints (no auth) — both `www.reddit.com` and `old.reddit.com`
  return `403` with an explicit "blocked by network security" page,
  regardless of User-Agent. Confirmed this isn't a local-network fluke by
  pushing a temporary `workflow_dispatch` probe and running it for real on
  a GitHub Actions runner: same `403`s from that IP range too, meaning
  Reddit is blocking the shared runner IPs outright, not just this one
  sandbox. `reddit` removed from `daily-ingest.yml`'s connector matrix
  (four connectors run daily now: hn, github, lobsters, producthunt) so it
  isn't a guaranteed-failing scheduled job — `connectors/reddit.py` and its
  test coverage are otherwise untouched, and re-adding it is a one-line
  matrix change once a working credential path exists. Consistent with the
  architecture's own design: each connector is isolated specifically so one
  source being unavailable doesn't block the rest (`docs/technical-spec.md`
  §3).

### Added — mypy, made real
- A concurrent session's changelog entry claimed "ruff and mypy clean on
  touched files," but mypy wasn't installed, configured, or run anywhere in
  the repo — an unreproducible claim. Running it turned up two genuine
  findings, not just type-checker noise: `connectors/github.py` passed a
  possibly-`None` `html_url` straight into `NormalizedItem`/
  `capture_excerpt` (both require `str`) with no guard — now skipped with a
  logged warning instead of risking an `AttributeError` deep inside
  `canonicalize_url` on the rare response missing that field, consistent
  with the project's existing skip-and-log pattern for malformed data.
  `pipeline/excerpt.py`'s `<meta>`-tag extraction relied on BeautifulSoup's
  `.find()` possibly returning a `NavigableString` (no `.get()`) or a
  multi-valued attribute (`list[str]`, not `str`) — neither happens for a
  real `<meta>` tag in practice, but a new `_meta_content` helper narrows
  both explicitly rather than assuming it. `mypy`, `types-requests`,
  `types-PyYAML`, `types-beautifulsoup4` added to `requirements-dev.txt`,
  config in `pyproject.toml`, and `mypy connectors pipeline` now runs in
  `test.yml` — the claim is enforced in CI, not just asserted in prose.

### Fixed
- `connectors/github.py`'s `_readme_first_paragraph` used `.lstrip("#")` on
  a heading line, returning the bare title text ("Project Title") as if it
  were the README's first paragraph — since virtually every README opens
  with a `# Title` heading, this meant the fallback excerpt was the repo
  name repeated, not a description, on effectively every repo. Found by a
  test using a realistic "heading, then badge, then real paragraph" shape;
  now headings are skipped entirely rather than stripped-and-kept.

### Reconciled with concurrent work
- Another session was independently improving `connectors/reddit.py` and
  `connectors/producthunt.py` at the same time (this repo has no git yet,
  so no branch isolation between us) — real, complementary improvements:
  `raw_json=1` on Reddit listing requests (avoids double-HTML-escaped
  entities), filtering `[removed]`/`[deleted]` selftext so it's never used
  as excerpt fallback text (directly on-mission for the anti-hallucination
  design — a removed post's body is not a real excerpt), a proper
  comment-fallback for Reddit link posts, and switching Product Hunt to
  per-topic server-side GraphQL queries instead of unfiltered
  client-side filtering. Their own test additions covered these; I only
  needed to remove two of my own now-stale assertions in
  `tests/test_reddit.py` that conflicted with the corrected behavior.

### Fixed (found by a third independent `reviewer` agent pass, closing the citation/URL-scoping gaps left by the second pass)
- `pipeline/verify.py`'s citation check confirmed a cited `cluster_id`
  existed but never confirmed the draft entry's own `url` actually matched
  that cluster's `url` — an entry could cite a real, valid `cluster_id`
  (passing the citation check) while its own headline/link pointed at a
  different story than the one its claims were checked against. Now blocks
  on a mismatch. Per §12.2, `title` is the one field a human is expected to
  lightly edit during drafting, so only `url` is enforced strictly.
- `pipeline/verify.py`'s `primary_source_url` link-check was gated to only
  `vendor_watch`/`policy_corner` franchises, so any other franchise could
  carry an arbitrary, never-link-checked `primary_source_url` into the
  published digest. Per §13.1 ("every url and primary_source_url in the
  draft" gets link-checked), the check now runs for any franchise where the
  field is present; the *requirement* that it be present at all stays
  scoped to those two franchises, per §13.4.
- `pipeline/render.py` had no scheme restriction on the URL it renders
  (`entry.get("url") or cluster.get("url", "")`), so a human overriding a
  blocked entry with `approved: true` could fall through to an unchecked
  `cluster.get("url")` and, in principle, put a non-http(s)-scheme URL into
  a clickable archive link — `html.escape()` neutralizes markup but not
  URL schemes. Now restricted to `http`/`https`; anything else renders the
  title as plain text with a stderr warning instead of a link.
- `pipeline/render.py` interpolated `entry['primary_source_url']` into the
  final digest unescaped, unlike every other piece of third-party-sourced
  text in the same function — now passed through the existing `_md_escape`.
- `pipeline/render.py`'s review-packet markdown links escaped the title but
  not the URL, so a `)` in a URL could prematurely close the markdown link
  and leak trailing URL text as stray content. URLs are now defensively
  percent-encoded for `)` before being placed in a link target.
- Total suite: 127 tests, all passing; ruff and mypy clean on touched files.

### Fixed (found by a second independent `reviewer` agent pass over `pipeline/`)
- `pipeline/verify.py`'s claims-ledger check — the core anti-hallucination
  gate — only ever confirmed a claim's `supported_by` quote existed
  somewhere in the excerpt; it never checked that the claim's own `text`
  was actually grounded in that quote. A real, verbatim excerpt quote could
  be paired with an unrelated or contradictory `text` and still pass as
  `clear`. Compounded by `_fuzzy_contains`'s pure character-similarity
  match, which scored a quote with a single digit swapped (e.g. "20%" for
  "80%") at ~0.99 against the real excerpt — well past the 0.5 threshold.
  Fixed with a raised match bar for `supported_by`-vs-excerpt, an explicit
  check that any numeric tokens in `supported_by` appear verbatim in the
  excerpt, and a term-overlap check between `claim["text"]` and
  `supported_by` so a claim about a different subject than its own citation
  is now flagged. Regression tests added for both failure modes.
- `pipeline/filter.py` + `pipeline/score.py` — the cluster representative
  (the item whose title/url/source get published for a cross-source story)
  was never actually chosen by engagement. `score.py` assigns one uniform
  `cluster_score` to every item in a cluster, so `filter.py`'s
  best-scoring-item comparison never fired past the first item in list
  order — which came from an alphabetical glob of `data/raw/*/*.json`
  (`github` < `hn` < `lobsters` < `producthunt` < `reddit`). A low-engagement
  GitHub listing would always win over a substantive HN/Reddit discussion of
  the same story. Existing tests didn't catch this because they hand-set
  differing `cluster_score` values per item within a cluster — something
  `score.py` could never actually produce. Fixed by using each item's
  individual `item_score` (already computed, just never consumed) for the
  representative-selection comparison; `cluster_score` is unchanged for
  final ranking. New test runs real `score_items` output through
  `filter_and_rank` to confirm the higher-engagement item now wins
  regardless of source name.
- `pipeline/dedup.py` and `pipeline/score.py` had no per-item fault
  isolation — a single malformed item from any one connector (missing
  `title`, unparsable `posted_at`) raised an uncaught `KeyError`/`ValueError`
  that aborted clustering/scoring for the entire week's batch across all
  five sources. Now skipped with a stderr warning, matching the connectors'
  own failure-logging convention.
- `pipeline/notify.py` silently reported "0 candidates ranked" and still
  sent the "review packet ready" email when `data/ranked/<iso-week>.json`
  didn't exist (e.g. a wrong `--iso-week` or an earlier crashed stage),
  pointing the maintainer at a review packet that was never generated.
  Now raises `FileNotFoundError` instead of sending a misleading email.
- Total suite: 122 tests, all passing; ruff and mypy clean on touched files.

### Added — test coverage for previously-untested modules
- `tests/test_hn.py`, `tests/test_lobsters.py`, `tests/test_github.py` —
  the three no-auth connectors were only ever live/manually tested, not
  covered by the permanent suite. Includes a regression test for the
  GitHub star+json-needs-auth bug (already fixed) degrading gracefully
  rather than crashing.
- `tests/test_render.py` (12 tests) — including a permanent regression test
  for the site-archive idempotency bug below: renders the same week three
  times and asserts exactly one well-formed archive entry results. Also
  covers the review-packet/final-digest content, the refuse-to-render-while-
  blocked gate, the approved-override path, and HTML/Markdown escaping of
  untrusted titles and URLs.
- `tests/test_io_utils.py` (5 tests) and `tests/test_notify.py` (2 tests) —
  closed the last remaining zero-coverage modules; `notify` is tested with
  `smtplib.SMTP_SSL` mocked, confirming it only ever addresses the
  maintainer (no Cc/Bcc, no subscriber recipient).
- Total suite: 84 tests, all passing; lint and compile clean.

### Fixed (found by an independent `reviewer` agent pass, each confirmed by reproduction)
- `pipeline/render.py`'s site-archive update duplicated a week's `<li>` on
  every re-run instead of replacing it — confirmed by actually re-running
  `render --target final-digest` twice against the same week. Fixed with a
  `data-week` attribute per entry and a targeted find-and-replace; the first
  fix attempt used a regex that stopped at the first *inner* story's `</li>`
  instead of the block's own close, corrupting the HTML on a second run —
  caught by re-reproducing the same scenario after the fix, not assumed
  correct. Verified clean after three consecutive re-renders of the same
  week, parsed with BeautifulSoup to confirm valid structure, and confirmed
  two different weeks coexist correctly.
- `.github/workflows/daily-ingest.yml` uploaded each connector's artifact as
  `raw-<source>` but the layout requires `data/raw/<source>/`, not
  `data/raw/raw-<source>/` — `actions/download-artifact` extracts by
  artifact name, so the name now matches `matrix.source` exactly.
- `.github/workflows/weekly-verify-and-publish.yml` ran `pipeline.verify`
  twice (once bare, once with `--assert-clear`) — doubled live link-check
  traffic against every URL in the draft for no reason, and meant the
  committed verification file only reflected whichever run happened to run
  last. Now a single `--assert-clear` run.
- Same workflow: the commit step for `digest/verification/**` had no
  `if: always()`, so on the one run that matters most for a human to see
  (something got blocked, `pipeline.verify` exits non-zero) the step after
  it — the one that commits the verification results — was silently skipped
  by GitHub Actions' default failed-step behavior.
- `connectors/producthunt.py`'s excerpt fallback joined the *entire*
  description, not "the first paragraph" per §8.2 — could crowd out the
  tagline or cut off mid-sentence once truncated to 1000 chars.
- `pytest` was in `requirements.txt`, meaning all three scheduled/production
  workflows installed it, not just `test.yml`. Split into
  `requirements-dev.txt` (adds `pytest`, `ruff`); `test.yml` and local-dev
  docs updated accordingly.
- `connectors/reddit.py` and `connectors/producthunt.py`'s docstrings
  claimed mocked-test coverage in `tests/test_reddit.py` /
  `tests/test_producthunt.py` — neither file existed. Both now do (14 new
  tests covering the pure helpers and `fetch_items` end-to-end against a
  mocked Session, including Reddit's dedup-across-listings and Product
  Hunt's pagination and topic filter).

### Implemented
- All five connectors (`connectors/hn.py`, `reddit.py`, `github.py`,
  `lobsters.py`, `producthunt.py`) and the full `pipeline/` (`schema`,
  `excerpt`, `dedup`, `score`, `filter`, `verify`, `render`, `notify`),
  replacing the earlier stubs.
- `pipeline/io_utils.py` — shared JSON/date helpers, added to avoid five
  connectors re-deriving the same logic (not in the original §4 sketch).
- `data/interim/<iso-week>.json` — the shared working file between
  `pipeline.dedup`, `pipeline.score`, and `pipeline.filter` (§9).
- Real unit tests for `schema`, `dedup`, `score`, `filter`, `excerpt`, and
  `verify` (51 tests), replacing the stub test files. All network calls in
  tests are mocked — no live requests in CI.
- SSRF hardening in `pipeline/excerpt.py` and `pipeline/verify.py`: both
  resolve the target hostname and refuse private/loopback/link-local
  addresses before making a request, since both fetch arbitrary third-party
  URLs sourced from Reddit/HN/GitHub/etc.
- HTML/Markdown escaping of third-party titles and excerpts in
  `pipeline/render.py` — this content is untrusted input.

### Verified by live testing
- `connectors/hn.py` and `connectors/lobsters.py` against the real APIs
  (no auth required) — excerpt capture succeeded for ~97% of a live HN pull
  (86 ok / 21 partial / 3 none out of 110 items).
- `connectors/github.py` against the real API, unauthenticated.
- The full draft → verify → render loop, using a synthetic fixture with one
  clean entry and three deliberate failures (missing primary source for
  `vendor_watch`, a dead link paired with a fabricated statistic, and an
  invented citation not present in `data/ranked`) — `pipeline/verify.py`
  correctly caught all three, and `pipeline/render.py` correctly refused to
  render the final digest until they were resolved.
- `connectors/reddit.py` and `connectors/producthunt.py` are implemented per
  spec but require credentials this environment doesn't have — verified via
  mocked unit tests only, not a live run. Confirm against real credentials
  before the first production week.

### Fixed (found via the live-test loop above)
- GitHub's `star+json` media type 401s even for public repos when
  unauthenticated — `connectors/github.py` now skips `stars_last_7d` lookups
  entirely (rather than failing per-repo) when `GH_SEARCH_TOKEN` isn't set.
- `BeautifulSoup.get_text(strip=True)` was concatenating words across inline
  tags with no separator (`"a <i>real</i> comment"` → `"arealcomment"`) in
  both `pipeline/excerpt.py`'s paragraph fallback and its HN comment
  fallback — now uses `get_text(" ", strip=True)`.

### Added
- Full repository scaffold matching `docs/technical-spec.md`: `connectors/`,
  `pipeline/`, `config/`, `data/`, `digest/`, `site/`, `tests/`, and the
  three GitHub Actions workflows — all as stubs/placeholders pending the
  build described in the spec's §19 build order.
- `README.md`, `LICENSE` (MIT), `CONTRIBUTING.md`, `.gitignore`,
  `.env.example`.
- `docs/weekly-runbook.md` — the single-page operational loop tying the
  three `.claude/skills/` and the three workflows together.
- `docs/editorial-guidelines.md` — standalone voice/format/integrity
  reference, consolidating what was previously scattered across the project
  plan and the skill files.
- `.claude/skills/draft-digest`, `.claude/skills/verify-and-ship-digest`,
  `.claude/skills/tune-scoring` — structured guidance for the three
  recurring human-in-the-loop steps in the pipeline.
- `.github/ISSUE_TEMPLATE/connector-broken.md`.

### Changed
- Moved `research-pipeline-spec.md` and `guardrail-radar-project-plan.md` to
  `docs/technical-spec.md` and `docs/project-plan.md`, keeping the root
  focused on entry-point files (`README.md`, `LICENSE`, etc.).
- `docs/technical-spec.md` revised to Rev. 2: added excerpt capture (§6), a
  review-packet/draft handoff (§12), an automated verification stage
  (§13), and `pipeline/notify.py` as the module behind the repurposed
  internal-notification email step (§15.2). See the spec's own revision
  note for the full list.

## Earlier (pre-changelog)
- Initial technical build spec drafted (`research-pipeline-spec.md`, since
  moved — see above).
- Full project plan drafted (`guardrail-radar-project-plan.md`, since
  moved — see above): audience, business plan, marketing, finance, legal,
  risk, and roadmap.
