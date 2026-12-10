# Changelog

## [3.1.0] - 2026-12-10

### Changed
- **On the ATOM test standard** (#2): CI is the thin caller of the ATOM CI line `atom-ci/v3` (lint frozen on 2026-12-10, Dummy app tests on PostgreSQL with a coverage floor, gem SBOM on the GitHub release, bundler-audit, blocking licence gate); `rake test` replaces `bin/test`; the Dummy app is rebuilt on Rails 8.1 and tests cover `pdf_table` and `csv_table`; `docs/BEHAVIOUR_INVENTORY.md` (no optional integrations).
- **The gemspec requires `rails >= 8.1, < 8.2`** and declares `csv`, which the gem requires (a bundled gem since Ruby 3.4). The Gemfile no longer pins `json < 3` (a Rails 7.2 workaround).
- **Licences** (#1): prawn, pdf-core and ttfunk stay; their LICENSE offers GPLv2, GPLv3 or Ruby's terms, so they pass by the ATOM CI line's licence clarification.
