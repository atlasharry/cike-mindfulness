#!/usr/bin/env python3
"""Validate bundled content without network access or third-party packages."""

from __future__ import annotations

import argparse
from collections import Counter
import json
from pathlib import Path
import re
import sys
from urllib.parse import urlsplit


FAMILIES = ("hands", "feet", "sound", "sight", "breath", "emotion")
PRACTICE_FIELDS = {
    "id", "family", "title", "subtitle", "invitation", "durationSeconds",
    "steps", "purpose", "context", "sourceIDs", "evidenceNote", "closing",
}
SOURCE_FIELDS = {"id", "kind", "title", "author", "year", "url", "summary", "limitation"}
ID_PATTERN = re.compile(r"[a-z][a-z0-9]*(?:-[a-z0-9]+)*\Z", re.ASCII)
ROOT = Path(__file__).resolve().parents[1]


def _unique_object(pairs: list[tuple[str, object]]) -> dict:
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"duplicate JSON key: {key}")
        result[key] = value
    return result


def read_resource(path: Path) -> object:
    """Reject duplicate keys and JSON non-finite numbers rather than normalizing them."""
    def reject_constant(value: str) -> None:
        raise ValueError(f"invalid JSON numeric constant: {value}")
    return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=_unique_object,
                      parse_constant=reject_constant)


def validate_content(practices: object, sources: object) -> list[str]:
    errors: list[str] = []

    def problem(path: str, message: str) -> None:
        errors.append(f"{path}: {message}")

    def record(value: object, fields: set[str], path: str) -> bool:
        if not isinstance(value, dict):
            problem(path, "must be an object")
            return False
        if set(value) != fields:
            missing, extra = fields - set(value), set(value) - fields
            problem(path, f"schema mismatch; missing={sorted(missing)}, extra={sorted(extra)}")
        return True

    def text(value: object, path: str) -> bool:
        if not isinstance(value, str) or not value.strip():
            problem(path, "must be a nonempty string")
            return False
        if value != value.strip():
            problem(path, "must not have leading or trailing whitespace")
        return True

    def identifier(value: object, path: str) -> bool:
        if not isinstance(value, str) or not ID_PATTERN.fullmatch(value):
            problem(path, "must be a stable lowercase ASCII identifier")
            return False
        return True

    if not isinstance(practices, list):
        problem("practices", "root must be an array")
    if not isinstance(sources, list):
        problem("sources", "root must be an array")
    if errors:
        return errors
    if len(practices) != 18:
        problem("practices", "must contain exactly 18 practices")
    if not sources:
        problem("sources", "must not be empty")

    source_ids: set[str] = set()
    for index, source in enumerate(sources):
        path = f"sources[{index}]"
        if not record(source, SOURCE_FIELDS, path):
            continue
        for field in SOURCE_FIELDS - {"id"}:
            text(source.get(field), f"{path}.{field}")
        value = source.get("id")
        if identifier(value, f"{path}.id"):
            if value in source_ids:
                problem(f"{path}.id", "duplicate source ID")
            source_ids.add(value)
        if source.get("kind") not in ("book", "research", "guidance"):
            problem(f"{path}.kind", "must be book, research, or guidance")
        url = source.get("url")
        if isinstance(url, str):
            try:
                parsed = urlsplit(url)
                valid_url = parsed.scheme in ("https", "http") and parsed.hostname and not any(c.isspace() for c in url)
                if not valid_url or parsed.username or parsed.password:
                    problem(f"{path}.url", "must be an absolute HTTP(S) URL without credentials")
            except ValueError:
                problem(f"{path}.url", "invalid URL")

    practice_ids: set[str] = set()
    family_counts: Counter = Counter()
    for index, practice in enumerate(practices):
        path = f"practices[{index}]"
        if not record(practice, PRACTICE_FIELDS, path):
            continue
        for field in PRACTICE_FIELDS - {"id", "durationSeconds", "steps", "sourceIDs"}:
            text(practice.get(field), f"{path}.{field}")
        value = practice.get("id")
        family = practice.get("family")
        if identifier(value, f"{path}.id"):
            if value in practice_ids:
                problem(f"{path}.id", "duplicate practice ID")
            practice_ids.add(value)
            if isinstance(family, str) and not value.startswith(family + "-"):
                problem(f"{path}.id", "must begin with its family followed by a hyphen")
        if isinstance(family, str) and family in FAMILIES:
            family_counts[family] += 1
        else:
            problem(f"{path}.family", "unknown practice family")
        invitation = practice.get("invitation")
        if isinstance(invitation, str) and len(invitation) > 16:
            problem(f"{path}.invitation", "must be at most 16 Unicode code points")
        duration = practice.get("durationSeconds")
        if type(duration) is not int or not 20 <= duration <= 60:
            problem(f"{path}.durationSeconds", "must be an integer between 20 and 60")
        steps = practice.get("steps")
        if not isinstance(steps, list) or not 3 <= len(steps) <= 4:
            problem(f"{path}.steps", "must be an array of 3 or 4 timed steps")
        else:
            total = 0
            valid_durations = True
            for step_index, step in enumerate(steps):
                step_path = f"{path}.steps[{step_index}]"
                if not record(step, {"text", "durationSeconds"}, step_path):
                    valid_durations = False
                    continue
                text(step.get("text"), f"{step_path}.text")
                seconds = step.get("durationSeconds")
                if type(seconds) is not int or seconds <= 0:
                    problem(f"{step_path}.durationSeconds", "must be a positive integer")
                    valid_durations = False
                else:
                    total += seconds
            if valid_durations and total != duration:
                problem(f"{path}.steps", f"duration sum {total} differs from total {duration}")
        references = practice.get("sourceIDs")
        if not isinstance(references, list) or not references:
            problem(f"{path}.sourceIDs", "must be a nonempty source ID array")
        else:
            seen_references: set[str] = set()
            for reference in references:
                if not identifier(reference, f"{path}.sourceIDs"):
                    continue
                if reference not in source_ids:
                    problem(f"{path}.sourceIDs", f"unknown source ID {reference}")
                if reference in seen_references:
                    problem(f"{path}.sourceIDs", f"duplicate source ID {reference}")
                seen_references.add(reference)
    for family in FAMILIES:
        if family_counts[family] != 3:
            problem("practices", f"family {family} must contain exactly 3 practices; found {family_counts[family]}")
    return errors


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--practices", type=Path, default=ROOT / "Shared/Resources/practices.json")
    parser.add_argument("--sources", type=Path, default=ROOT / "Shared/Resources/sources.json")
    args = parser.parse_args(argv)
    try:
        practices, sources = read_resource(args.practices), read_resource(args.sources)
        errors = validate_content(practices, sources)
    except (OSError, ValueError) as error:
        print(f"Content validation failed: {error}", file=sys.stderr)
        return 1
    if errors:
        print("Content validation failed:\n" + "\n".join(errors), file=sys.stderr)
        return 1
    print(f"Content valid: {len(practices)} practices, 3 per family, {len(sources)} sources; durations and references checked.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
