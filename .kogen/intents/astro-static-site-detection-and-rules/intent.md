# Give Astro sites their own rules and checks

Slug: astro-static-site-detection-and-rules
Model: not applicable — the change adds stack detection from root files and static prose; there is no state or interaction
Acceptance:
- .kogen/intents/astro-static-site-detection-and-rules/acceptance.feature
- features/steps/astro-static-site-detection-and-rules__rules.js

In kogen-canon every repository with a root `package.json` is routed to `static-site` (`rules.go:286`), whose rules (`WB2`, `WB4`, `WB5`, `WB8`) and `checks/static-site.md` assume Vite and Tailwind v4 (`serve` script, `@tailwindcss/vite`, `build.rollupOptions.input`, `.html` links, `static/js/app.js`, `git check-ignore public`). Live static sites (`stack-menu`, `elixir-menu`, `vibecodingforadults.com`) are Astro 7 sites with `astro.config.mjs`, `src/`, committed `public/`, ignored generated `dist/` and post-build export scripts. After this change they get Astro rules instead of the Vite rules and the recipe add-vite-page.

Dated examples (20–24 December 2026), the sources of the new rules:
- AS1: 24 Dec, `audit-20261224/course-lane/site/package.json` and `.gitignore`: `public/` is tracked static assets and `dist/` and `.astro/` are ignored build output, contradicting `checks/static-site.md` (`git check-ignore public`) and `WB4` (`rollupOptions.input`).
- AS2: 20 Dec, `stack-menu` Review `menu/migrations/expo-react-native.json:19`: edited source data left a stale generated claim until rebuilt and checked together.
- AS3: 23 Dec, `elixir-menu` Review `scripts/tag_outbound_links.py:42,60`: a flat HTML regex failed to skip `<pre>` and `<code>` tags and `startswith(('LICENSE', 'NOTICE'))` matched broader paths than exact filenames.
- AS4: 23 Dec, `elixir-menu` Review `features/steps/elixir-menu-sponsors-page-20261121__site.js:1`: hardcoded `/usr/bin/google-chrome` failed `CANNOT START` on hosts with Chrome at `/usr/local/bin/google-chrome`.
- AS5: carries forward `WB9` (Node child processes without shell strings) since Astro sites stop receiving the Vite `static-site` rules.

## Change

`detectStacks` and `stackOrder` in `rules.go`: parse the root `package.json` (following symlinks as today) and detect stack `astro` when it lists `"astro"` in `dependencies` or `devDependencies`, or when a regular root `astro.config.mjs`, `astro.config.ts`, `astro.config.js` or `astro.config.cjs` exists. When `astro` is detected, do not also add `"static-site"`. Add `"astro"` to `stackOrder` right after `"static-site"`. Update the route table in `README.md`.

Add `rules/astro/build.md` with these lines verbatim, each ending in a newline and nothing else in the file:

```
- AS1. Edit authored sources under `src/`, `content/` and `public/`; never hand-edit generated `dist/`, `.astro/` or `.generated/` output, and keep `public/` committed while `dist/` stays ignored.
- AS2. Run `npm run build` after changing content, data, templates or export scripts so `dist/` and generated agent exports (`llms.txt`, `.md`, JSON) are verified together.
- AS3. Post-process built HTML with a structural parser or skip `<pre>`, `<code>`, `<script>`, `<style>` and comments explicitly, and match published filenames exactly instead of by loose prefixes.
- AS4. Locate Chrome or Chromium via `PATH` or an environment override instead of hardcoding `/usr/bin/google-chrome`, and verify rendered pages against built output served over HTTP rather than by reading source files.
- AS5. Invoke Node child processes with `execFileSync(cmd, args)` or `execFile(cmd, args)`, never shell strings.
```

Add `checks/astro.md` listing `npm run build`, `git check-ignore dist`, verifying `public/` is tracked (the file says `tracked`), and verifying `dist/` and `llms.txt` match source after build (the file says `source`). It does not name `git check-ignore public`.

`INDEX.tsv` gets two rows:
- `rules/astro/build.md`: stack `astro`, globs `package.json,astro.config.*,src/**,public/**,scripts/**`, keywords `Astro,dist,public,llms.txt,build,Chrome,HTML`, exact byte count (as `wc -c` prints it), kind `rules`, check `AS1:none;AS2:none;AS3:none;AS4:none;AS5:none`, model `AS1:no;AS2:no;AS3:no;AS4:no;AS5:no`.
- `checks/astro.md`: stack `astro`, kind `checks`, exact byte count.

`SOURCES.md` gets one table row for each of `AS1` to `AS5`.

The results: an Astro folder prints `AS1.` to `AS5.` in `--phase build` and `--phase doctor`, `Breach: AS1.` to `Breach: AS5.` in `--phase review`, and none of `WB2` to `WB9` or `Recipe add-vite-page`. `kogen-canon rules astro.config.mjs` prints the text of `AS1.` to `AS5.`. A folder whose `package.json` is an empty object and has no `astro.config.*` still prints `WB2` and `WB4` to `WB9` and no Astro rule. `go test ./...` passes.

The file name form of `kogen-canon rules` matches names only, so with the requested globs a name such as `package.json` or one under `src/` prints both the static-site and the Astro rule files.

Unchanged: `rules/static-site/build.md`, `recipes/static-site/add-vite-page.md`, `checks/static-site.md`, `rules/phases.tsv`. Earlier Intents are history.

## Decisions
- kogen-canon rules detects stack astro when the root package.json, followed through a symbolic link as today, lists "astro" in dependencies or devDependencies at any version, or when a regular root astro.config.mjs, astro.config.ts, astro.config.js or astro.config.cjs exists, with or without a package.json (decision: D1, round 1) (evidence: rules.go) (source: request)
- When astro is detected, do NOT also add static-site; static-site detection stays unchanged for a root package.json repository without Astro, including one whose package.json is not valid JSON (decision: D2, round 1) (evidence: rules.go; rules_test.go) (source: request)
- Only the root decides Astro: a nested package.json or astro.config file, a symbolic-link astro.config file and another package such as @astrojs/sitemap do not select it (decision: D3, round 1) (evidence: rules.go) (source: request)
- stackOrder gets "astro" right after "static-site", and in README.md the stack order sentence does the same, the route table gets a row Astro naming the evidence and the Static site row says it applies without Astro (decision: D4, round 1) (evidence: rules.go; README.md) (source: request)
- rules/astro/build.md holds exactly the five lines AS1 to AS5 quoted in this Intent; rules/phases.tsv gets no row, so review prints each rule whole after Breach: (decision: D5, round 1) (evidence: rules.go; rules/phases.tsv) (source: request)
- checks/astro.md has one bullet per check in the style of checks/static-site.md: npm run build succeeds, git check-ignore dist, public/ is tracked, and dist/ and llms.txt match the source after the build (decision: D6, round 1) (evidence: checks/static-site.md) (source: request)
- The INDEX.tsv row of checks/astro.md has stack astro, kind checks, the exact byte count, globs package.json,.github/**, keywords build,astro,checks and - in both check columns, like the other checks rows (decision: D7, round 1) (evidence: INDEX.tsv) (source: request)
- Each SOURCES.md row of AS1 to AS5 names its dated example from this Intent (decision: D8, round 1) (evidence: SOURCES.md) (source: request)
- rules/static-site/build.md, recipes/static-site/add-vite-page.md, checks/static-site.md and rules/phases.tsv stay unchanged (decision: D9, round 1) (evidence: rules/static-site/build.md; checks/static-site.md; rules/phases.tsv) (source: request)

## Source comparison
- Addressed: Need 1 (detection, order, route table) and acceptance 1; scenarios "Every root sign of Astro selects the Astro rules and no Vite entry", "Only root Astro evidence replaces the static-site rules" and "Astro rules rank at the static-site place among the stacks".
- Addressed: acceptance 2; scenario "Only root Astro evidence replaces the static-site rules".
- Addressed: Need 2 and acceptance 3; scenario "The file name form prints the Astro rules".
- Addressed: Need 3, Need 4, acceptance 4 and the unchanged files; scenario "The canon records, checks and documents the Astro stack".
- Addressed: acceptance 5; the last step of that scenario and the configured go-test check.
- Addressed: AS1 to AS5 dated examples; the SOURCES.md rows and the rule lines.

## Tests
- A root astro dependency or config file selects the Astro rules and no static-site entry: "Every root sign of Astro selects the Astro rules and no Vite entry" (scenario)
- Only root evidence selects Astro and other package.json repositories keep static-site: "Only root Astro evidence replaces the static-site rules" (scenario)
- Detection by dependencies, devDependencies and each config name, without static-site: a table-driven TestRulesAstro in rules_test.go (integration)
- Astro ranks after static-site and before ecto: "Astro rules rank at the static-site place among the stacks" (scenario)
- The file name form prints the Astro rule file: "The file name form prints the Astro rules" (scenario)
- The index, check file, sources, route table and unchanged files: "The canon records, checks and documents the Astro stack" (scenario)
- Static-site, symlink and unreadable-file behavior stays: the tests in rules_test.go and recipe_routing_test.go (existing)

## Feasibility
- none
