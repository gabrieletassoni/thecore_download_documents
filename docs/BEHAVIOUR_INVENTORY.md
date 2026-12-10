# Behaviour inventory: thecore_download_documents

- **ATOM**: thecore_download_documents, release line 3 (3.1.0)
- **Last full audit**: none
- **Seams**: `ThecoreDownloadDocuments.pdf_table` (not drafted) · `ThecoreDownloadDocuments.csv_table` (not drafted)

The functional description of this ATOM and its test backlog (thecore ADR 0013). Entries are
drafted and confirmed seam by seam with the `behaviour-inventory` skill (thecore-skills plugin);
only `confirmed` entries drive `/tdd`, and test names start with the entry id (prefix `DLD-`, to
confirm with the first draft). Inventory, tests and code change in the same commit.

## Optional integrations

Every guard on a constant outside the gemspec's dependency closure, classified at the ATOM test
standard adoption (#2, 2026-12-10) per thecore ADR 0014: there is none. The gem requires
`thecore_ui_rails_admin`, `matrix`, `prawn`, `prawn/table` and `csv` unconditionally, all in its
gemspec.

| guard | seam | kind | action |
| --- | --- | --- | --- |
