# Content implementation report

Completed 2026-11-06. Scope: original Chinese resources, research provenance, offline validator, and content tests only. No commits created.

- `Shared/Resources/practices.json`: exactly 18 practices, three each for hands / feet / sound / sight / breath / emotion. Durations 20–60 seconds; 3–4 timed steps per practice with exact sums. Stable ASCII IDs, original invitations of at most 16 Unicode code points, distinct purposes, contexts, evidence notes, and closings.
- `Shared/Resources/sources.json`: eight references; three book inspirations, three related research papers, WHO guidance, and NCCIH guidance. Full books were not read. Public author/publisher summaries are separated from research evidence and original adaptation. No author approval, page citations, clinical outcomes, or guaranteed calm are claimed.
- `docs/research.md`: verification depth and primary links, 10-minute Norris / 15-lesson Lindsay dose boundaries, Schumer publication bias, linked-edition year distinctions, and candid disclosure that the WHO full-guide download returned HTTP 403.
- `scripts/validate_content.py`: Python stdlib only; rejects invalid roots/schema/IDs/family distribution/durations/reference resolution/source kinds/URLs/duplicate JSON keys. Unicode invitation check counts code points, which is conservative relative to Swift graphemes for combined marks; current Chinese invitations have no combined-mark ambiguity.
- `Tests/ContentTests/test_content.py`: production pass and malformed fixture cases, including total-preserving family imbalance, duplicate IDs/keys/references, missing evidence fields, boolean or negative durations, sum mismatch, missing references, excessive invitations, invalid source URLs/kinds, malformed nested objects, and wrong root types.

Verification run:

```text
python3 scripts/validate_content.py
Content valid: 18 practices, 3 per family, 8 sources; durations and references checked.

python3 -m unittest discover -s Tests/ContentTests -v
Ran 15 tests — OK
```

This evidence validates the data contract and rejection behavior. It does not establish clinical efficacy, individual suitability, runtime UI layout, or physical-device behavior. Root/core agents own app integration verification.

Review follow-up, 2026-11-06: clarified NCCIH limitation to “如果不适持续或很强烈，建议寻求合适的专业支持。” Added population boundaries to the Norris summary (meditation-naive university students; checked both studies' primary Methods in PMC) and Lindsay summary (153 stressed adults; primary PubMed abstract). Re-ran the validator and all 15 content tests successfully. The research document was already written; its source-depth, unread-full-books and WHO full-download HTTP 403 limitations remain explicit.
