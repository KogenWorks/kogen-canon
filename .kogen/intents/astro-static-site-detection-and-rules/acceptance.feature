Feature: kogen-canon gives Astro sites Astro rules instead of Vite rules
  This feature runs the built kogen-canon rules command on fixture folders and
  reads the new rule and check files, their index rows and their source rows.

  Scenario: Every root sign of Astro selects the Astro rules and no Vite entry
    Given astro-static-site-detection-and-rules: these fixture folders with their files:
      | folder          | file             | content                                |
      | dependencies    | package.json     | {"dependencies":{"astro":"^7.0.0"}}    |
      | devDependencies | package.json     | {"devDependencies":{"astro":"latest"}} |
      | config-mjs      | package.json     | {}                                     |
      | config-mjs      | astro.config.mjs | export default {}                      |
      | config-ts       | package.json     | {}                                     |
      | config-ts       | astro.config.ts  | export default {}                      |
      | config-js       | package.json     | {}                                     |
      | config-js       | astro.config.js  | export default {}                      |
      | config-cjs      | astro.config.cjs | module.exports = {}                    |
    And astro-static-site-detection-and-rules: the folder "linked-package" has a symbolic link "package.json" to a file outside it containing '{"dependencies":{"astro":"7.1.0"}}'
    When astro-static-site-detection-and-rules: I run kogen-canon rules on every fixture folder in the phases build, review and doctor
    Then astro-static-site-detection-and-rules: the folders "dependencies, devDependencies, config-mjs, config-ts, config-js, config-cjs, linked-package" print each of these rules once in build and doctor, and as a breach once in review and doctor:
      """
      AS1. Edit authored sources under `src/`, `content/` and `public/`; never hand-edit generated `dist/`, `.astro/` or `.generated/` output, and keep `public/` committed while `dist/` stays ignored.
      AS2. Run `npm run build` after changing content, data, templates or export scripts so `dist/` and generated agent exports (`llms.txt`, `.md`, JSON) are verified together.
      AS3. Post-process built HTML with a structural parser or skip `<pre>`, `<code>`, `<script>`, `<style>` and comments explicitly, and match published filenames exactly instead of by loose prefixes.
      AS4. Locate Chrome or Chromium via `PATH` or an environment override instead of hardcoding `/usr/bin/google-chrome`, and verify rendered pages against built output served over HTTP rather than by reading source files.
      AS5. Invoke Node child processes with `execFileSync(cmd, args)` or `execFile(cmd, args)`, never shell strings.
      """
    And astro-static-site-detection-and-rules: the folders "dependencies, devDependencies, config-mjs, config-ts, config-js, config-cjs, linked-package" print in no phase a "WB" rule, its breach or the recipe "add-vite-page"

  Scenario: Only root Astro evidence replaces the static-site rules
    Given astro-static-site-detection-and-rules: these fixture folders with their files:
      | folder           | file                 | content                                        |
      | empty-object     | package.json         | {}                                             |
      | integration-only | package.json         | {"dependencies":{"@astrojs/sitemap":"^3.0.0"}} |
      | nested-astro     | package.json         | {}                                             |
      | nested-astro     | web/package.json     | {"dependencies":{"astro":"^7.0.0"}}            |
      | nested-astro     | web/astro.config.mjs | export default {}                              |
      | linked-config    | package.json         | {}                                             |
      | astro            | package.json         | {"dependencies":{"astro":"^7.0.0"}}            |
    And astro-static-site-detection-and-rules: the folder "linked-config" has a symbolic link "astro.config.mjs" to a file outside it containing "export default {}"
    When astro-static-site-detection-and-rules: I run kogen-canon rules on every fixture folder in the phases build, review and doctor
    Then astro-static-site-detection-and-rules: the folders "empty-object, integration-only, nested-astro, linked-config" print each of these rules once in build and doctor, and as a breach once in review and doctor:
      """
      WB2. `package.json` has `build` and `serve` scripts, and `tailwindcss` and `@tailwindcss/vite` in devDependencies.
      WB4. Every page is an entry in `build.rollupOptions.input`; links between pages are absolute (`/about.html`).
      WB5. The CSS file is imported by the entry so the built HTML links it.
      WB6. Every visible element is styled; no unstyled `<button>` or `<div>`.
      WB7. Check by loading the page and seeing the behavior; reading source is not proof.
      WB8. Check `static/js/app.js` for an existing handler before adding inline `onclick`.
      WB9. Node child processes use `execFileSync(cmd, args)`, never shell strings.
      """
    And astro-static-site-detection-and-rules: the folders "empty-object, integration-only, nested-astro, linked-config" print in no phase an "AS" rule or its breach
    And astro-static-site-detection-and-rules: the folders "astro" print each of these rules once in build and doctor, and as a breach once in review and doctor:
      """
      AS1. Edit authored sources under `src/`, `content/` and `public/`; never hand-edit generated `dist/`, `.astro/` or `.generated/` output, and keep `public/` committed while `dist/` stays ignored.
      AS2. Run `npm run build` after changing content, data, templates or export scripts so `dist/` and generated agent exports (`llms.txt`, `.md`, JSON) are verified together.
      AS3. Post-process built HTML with a structural parser or skip `<pre>`, `<code>`, `<script>`, `<style>` and comments explicitly, and match published filenames exactly instead of by loose prefixes.
      AS4. Locate Chrome or Chromium via `PATH` or an environment override instead of hardcoding `/usr/bin/google-chrome`, and verify rendered pages against built output served over HTTP rather than by reading source files.
      AS5. Invoke Node child processes with `execFileSync(cmd, args)` or `execFile(cmd, args)`, never shell strings.
      """

  Scenario: Astro rules rank at the static-site place among the stacks
    Given astro-static-site-detection-and-rules: these fixture folders with their files:
      | folder | file         | content                                                                                |
      | mixed  | mix.exs      | defp deps, do: [{:ecto_sql, "~> 3.0"}]                                                 |
      | mixed  | package.json | {"dependencies":{"astro":"^7.0.0"},"devDependencies":{"@cucumber/cucumber":"^11.0.0"}} |
    When astro-static-site-detection-and-rules: I run kogen-canon rules on every fixture folder in the phases build, review and doctor
    Then astro-static-site-detection-and-rules: the build and doctor answers of the folder "mixed" have lines starting with these, in this order:
      """
      EX8.
      AS1.
      AS2.
      AS3.
      AS4.
      AS5.
      Recipe isolate-sandbox-owners:
      CS1.
      AC2.
      """

  Scenario: The file name form prints the Astro rules
    When astro-static-site-detection-and-rules: I run kogen-canon rules for the file name "astro.config.mjs"
    Then astro-static-site-detection-and-rules: the file "rules/astro/build.md" consists of exactly these lines:
      """
      - AS1. Edit authored sources under `src/`, `content/` and `public/`; never hand-edit generated `dist/`, `.astro/` or `.generated/` output, and keep `public/` committed while `dist/` stays ignored.
      - AS2. Run `npm run build` after changing content, data, templates or export scripts so `dist/` and generated agent exports (`llms.txt`, `.md`, JSON) are verified together.
      - AS3. Post-process built HTML with a structural parser or skip `<pre>`, `<code>`, `<script>`, `<style>` and comments explicitly, and match published filenames exactly instead of by loose prefixes.
      - AS4. Locate Chrome or Chromium via `PATH` or an environment override instead of hardcoding `/usr/bin/google-chrome`, and verify rendered pages against built output served over HTTP rather than by reading source files.
      - AS5. Invoke Node child processes with `execFileSync(cmd, args)` or `execFile(cmd, args)`, never shell strings.
      """
    And astro-static-site-detection-and-rules: the answer holds the complete text of "rules/astro/build.md"
    And astro-static-site-detection-and-rules: the answer has no line of "rules/static-site/build.md"

  Scenario: The canon records, checks and documents the Astro stack
    Then astro-static-site-detection-and-rules: the INDEX.tsv row of "rules/astro/build.md" states the file size and has these columns:
      | column                   | value                                                   |
      | stack                    | astro                                                   |
      | globs                    | package.json,astro.config.*,src/**,public/**,scripts/** |
      | keywords                 | Astro,dist,public,llms.txt,build,Chrome,HTML            |
      | kind                     | rules                                                   |
      | check_could_replace      | AS1:none;AS2:none;AS3:none;AS4:none;AS5:none            |
      | model_follows_unprompted | AS1:no;AS2:no;AS3:no;AS4:no;AS5:no                      |
    And astro-static-site-detection-and-rules: the INDEX.tsv row of "checks/astro.md" states the file size and has these columns:
      | column | value  |
      | stack  | astro  |
      | kind   | checks |
    And astro-static-site-detection-and-rules: the file "checks/astro.md" mentions each of these:
      | npm run build         |
      | git check-ignore dist |
      | public/               |
      | tracked               |
      | dist/                 |
      | llms.txt              |
      | source                |
    And astro-static-site-detection-and-rules: the file "checks/astro.md" does not mention "git check-ignore public"
    And astro-static-site-detection-and-rules: SOURCES.md has exactly one row for each rule, naming its source:
      | rule | source                                                       |
      | AS1  | audit-20261224/course-lane/site/package.json                 |
      | AS2  | menu/migrations/expo-react-native.json:19                    |
      | AS3  | scripts/tag_outbound_links.py:42,60                          |
      | AS4  | features/steps/elixir-menu-sponsors-page-20261121__site.js:1 |
      | AS5  | WB9                                                          |
    And astro-static-site-detection-and-rules: the README.md route table row "Astro" mentions each of these:
      | package.json     |
      | dependencies     |
      | devDependencies  |
      | astro.config.mjs |
      | astro.config.ts  |
      | astro.config.js  |
      | astro.config.cjs |
    And astro-static-site-detection-and-rules: the README.md route table row "Static site" mentions each of these:
      | package.json |
      | Astro        |
    And astro-static-site-detection-and-rules: these files have these SHA-256 values:
      | file                                 | sha256                                                           |
      | rules/static-site/build.md           | a3ae752b50071c5aad7aeba6466254345d4304640c494f40aed2af5560ee993b |
      | recipes/static-site/add-vite-page.md | aa73621cb2a80c2f9c9767ccf3d1b41eab4fcbdfc5a61ae98afef66c9b3c925c |
      | checks/static-site.md                | 6ef69bc8e2d983dd95e4539b217e801384a8d15f6aadd827e343ba3099f6983d |
      | rules/phases.tsv                     | ec18b8c0413c73d0b05a7bf1d5ecf384c0462ee816522092dc8cd1c2ace16c3c |
    And astro-static-site-detection-and-rules: the existing Go test TestRulesPhases passes when run alone
