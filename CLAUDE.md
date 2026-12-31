# thecore_download_documents — AI Context

## What this is

A Rails gem (Ruby, a Railtie, not an engine) of the Thecore framework with helpers to export data as
CSV and PDF in a simple tabular notation; PDFs can have a header and a footer on every page (Prawn,
`prawn-table`). Since 3.2.0 it depends on no Thecore ATOM (only `rails`, `prawn`, `prawn-table`,
`matrix`, `csv`). Part of the framework documented at https://github.com/gabrieletassoni/thecore/tree/release/3.

## Key files

| File | Purpose |
|---|---|
| `lib/thecore_download_documents.rb` | `ThecoreDownloadDocuments.pdf_table(header, footer, rows, table_headers, filename)` (DejaVu Sans, every cell `to_s`, nil header/footer = `{}`) and `.csv_table(rows, table_headers, filename)` (UTF-8 BOM, a `'` before String cells starting with `= + - @`) |
| `lib/thecore_download_documents/page_rows.rb` | `ThecoreDownloadDocuments::PageRows`: splits a row taller than a page into continuation rows (prawn-table never splits a row and would cut it, #13); a cell that cannot fit any text on a page raises `ArgumentError` naming row and column |
| `lib/thecore_download_documents/fonts/` | DejaVu Sans 2.37 regular and bold (UTF-8 TrueType, #4) and their `LICENSE` |
| `lib/thecore_download_documents/railtie.rb` | Hooks the gem into the host app |
| `test/pdf_table_test.rb`, `test/csv_table_test.rb` | What the two helpers render (the PDF read back with `pdf-reader`, a test-only gem in the Gemfile, through `test/support/pdf_reading.rb`) |
| `test/gem_wiring_test.rb` | What requiring the gem loads and the runtime dependency list |
| `test/dummy_boot_smoke_test.rb` | Asserts the Dummy app boots with the gem on its own database |

## Running tests

Minitest in the Dummy app `test/dummy` (a plain Rails app: no Devise or RailsAdmin), on **PostgreSQL
only**, never SQLite. `test/dummy/config/database.yml` uses `PGHOST`/`PGPORT`/`PGUSER`/`PGPASSWORD`
(default `db`/`5432`/`postgres`/`postgres`); when `DATABASE_URL` is set (the devcontainer points it
at the host app's dev database), `test/dummy/config/boot.rb` keeps its server and credentials but
always uses this gem's own database (`THECORE_DOWNLOAD_DOCUMENTS_TEST_DB` in test, default
`thecore_download_documents_test`), so the tests never touch the host's data.

```bash
bundle install
(cd test/dummy && RAILS_ENV=test bin/rails db:create)
bundle exec rake test
```

## CI and release

The ATOM test standard (thecore docs/GUIDE.md section 4.2.3). `.github/workflows/gempush.yml` is
only a thin caller of the ATOM CI line `atom-ci/v3` (lint, Dummy app tests with the
`.coverage-floor.yml` floor, gem SBOM, brakeman + bundler-audit, blocking licence gate; release and
nightly), never a copy of its jobs. A version in `lib/thecore_download_documents/version.rb` with no
tag yet, pushed to `release/3`, is published to RubyGems only when every job is green, with the SBOM
and the JUnit report on the GitHub release. Lint blocks since the 2026-12-10 freeze in
`.rubocop_todo.yml`: new code adds no offence, old ones are fixed when touched, never by mass
autocorrect. Never bump the version unless a release is intended. Then, in each host app,
`bundle update thecore_download_documents --conservative` and commit `Gemfile.lock` together with
the moved submodule pointer.

Licences: prawn, pdf-core and ttfunk declare `PRAWN`/`Nonstandard`, GPL-2.0, GPL-3.0; their LICENSE
offers GPLv2, GPLv3 or Ruby's terms, so they pass by the ATOM CI line's licence clarification
(`ci/licences.yml`, version ranges included). A prawn, pdf-core or ttfunk version outside those
ranges fails the gate until the range is moved there after re-reading its LICENSE (#1).

The bundled DejaVu fonts are under the Bitstream Vera licence with public-domain DejaVu changes and
Arev glyphs (`lib/thecore_download_documents/fonts/LICENSE`, shipped with them as it requires): a
permissive font licence that allows redistribution inside software. The licence gate reads the
licences of gems, not of files, so the gem stays `MIT`; keep the LICENSE next to the fonts and update
both together.

**prawn 2.4.0 or 2.5.0**: the gemspec's `prawn ~> 2.2` admits both, and the host's bundle decides.
`prawn` 2.5.0 needs `ttfunk` 1.8, which accepts only `bigdecimal` 3, so a host on `bigdecimal` 4 gets
`prawn` 2.4.0. The host apps maintained with this framework stay on 2.4.0 with `bigdecimal` 4 (decided
2026-12-31): don't raise the gemspec's floor to 2.5 until a `ttfunk` release accepts `bigdecimal` 4.

Behaviour inventory: `docs/BEHAVIOUR_INVENTORY.md` (thecore ADR 0013); its Optional integrations
section classifies every guard on a constant outside the gemspec's closure (ADR 0014).

## Security scanning

Configured in the GitHub repository settings, not in files:

- **CodeQL** default setup (Ruby, the Actions workflows, and JavaScript/TypeScript where the gem
  ships any): on every push to `release/3`, on pull requests and weekly. Findings: Security → Code
  scanning.
- **Secret scanning with push protection**: a push containing a recognised secret is rejected. It
  is the only check that blocks anything. If it fires on a real secret, remove it from the commit and
  rotate the secret; never bypass it.
- **Dependabot alerts and security updates**, but no `dependabot.yml`, so no routine version-bump
  pull requests. This gem commits no `Gemfile.lock`, so Dependabot only sees the gemspec and the
  workflow Actions: CVEs in the resolved Ruby dependencies are caught by the ATOM CI line's
  bundler-audit (blocking at release and nightly) and in the host apps' pipelines.
- CodeQL findings never block a release (brakeman and bundler-audit on the ATOM CI line do): GitHub notifies the owner. When one needs work, open a GitHub
  issue (see Agent skills).

## Agent skills

### Issue tracker

Tasks, issues, bugs, tickets and specs for this repository live **only** in its GitHub Issues
(`gabrieletassoni/thecore_download_documents`), handled with the `gh` CLI. See `docs/agents/issue-tracker.md`.

**Mandatory rule.** Whenever a skill or development work creates, reads, updates, comments on,
assigns, blocks or closes a task, issue, bug, ticket or spec (for example /to-tickets, /to-spec,
/triage, /wayfinder, /implement, /diagnosing-bugs, /code-review, closing a piece of work, a bug found
during a session), do it in this repository's GitHub Issues following `docs/agents/issue-tracker.md`.
Never use private tracker, `.scratch/` or local Markdown files as a tracker: private tracker is only for the repositories
on Bancolini's GitLab. `#123` means a GitHub issue number of this repository. If `gh` doesn't work,
stop and say so instead of falling back to another tracker.

### Triage labels

The five canonical triage roles map to GitHub labels with the same name (`needs-triage`,
`needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root, created lazily when the first
term or decision is resolved. See `docs/agents/domain.md`.

### Skills

Matt Pocock's skills come from the `mattpocock-skills` Claude Code plugin installed on the
developer's **host** (`claude plugins install mattpocock-skills`, official marketplace), never
vendored here: no `.agents/skills/`, `.claude/commands/` or `skills-lock.json`. Its `ask-matt` skill
maps how the skills connect.
