"""Exercise malformed catalogs as well as the production JSON contract."""

import copy
import importlib.util
from pathlib import Path
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("validate_content", ROOT / "scripts/validate_content.py")
VALIDATOR = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(VALIDATOR)


class ContentValidationTests(unittest.TestCase):
    def setUp(self):
        self.practices = VALIDATOR.read_resource(ROOT / "Shared/Resources/practices.json")
        self.sources = VALIDATOR.read_resource(ROOT / "Shared/Resources/sources.json")

    def errors(self):
        return "\n".join(VALIDATOR.validate_content(self.practices, self.sources))

    def test_production_content_passes(self):
        self.assertEqual(self.errors(), "")

    def test_roots_must_be_arrays(self):
        self.assertIn("root must be an array", "\n".join(VALIDATOR.validate_content({}, self.sources)))

    def test_required_and_unexpected_fields_rejected(self):
        del self.practices[0]["evidenceNote"]
        self.practices[0]["claim"] = "unexpected"
        self.assertIn("schema mismatch", self.errors())

    def test_same_total_with_wrong_family_distribution_rejected(self):
        self.practices[0]["family"] = "feet"
        self.assertIn("family hands must contain exactly 3", self.errors())
        self.assertIn("family feet must contain exactly 3", self.errors())

    def test_duplicate_practice_and_source_ids_rejected(self):
        self.practices[1]["id"] = self.practices[0]["id"]
        self.sources[1]["id"] = self.sources[0]["id"]
        self.assertIn("duplicate practice ID", self.errors())
        self.assertIn("duplicate source ID", self.errors())

    def test_non_ascii_id_rejected(self):
        self.practices[0]["id"] = "hands-接触"
        self.assertIn("ASCII identifier", self.errors())

    def test_unknown_or_duplicate_references_rejected(self):
        self.practices[0]["sourceIDs"] = ["missing-source", "missing-source"]
        self.assertIn("unknown source ID", self.errors())
        self.assertIn("duplicate source ID", self.errors())

    def test_duration_sum_must_match(self):
        self.practices[0]["steps"][0]["durationSeconds"] += 1
        self.assertIn("duration sum", self.errors())

    def test_bool_is_not_an_integer_duration(self):
        self.practices[0]["steps"][0]["durationSeconds"] = True
        self.assertIn("positive integer", self.errors())

    def test_negative_or_out_of_range_durations_rejected(self):
        self.practices[0]["durationSeconds"] = 61
        self.practices[0]["steps"][0]["durationSeconds"] = -1
        self.assertIn("between 20 and 60", self.errors())
        self.assertIn("positive integer", self.errors())

    def test_step_count_and_blank_step_rejected(self):
        self.practices[0]["steps"] = self.practices[0]["steps"][:2]
        self.practices[1]["steps"][0]["text"] = " "
        self.assertIn("3 or 4 timed steps", self.errors())
        self.assertIn("nonempty string", self.errors())

    def test_invitation_length_rejected(self):
        self.practices[0]["invitation"] = "看" * 17
        self.assertIn("at most 16", self.errors())

    def test_invalid_source_kind_and_url_rejected(self):
        self.sources[0]["kind"] = "endorsement"
        self.sources[0]["url"] = "javascript:alert(1)"
        self.assertIn("book, research, or guidance", self.errors())
        self.assertIn("absolute HTTP(S) URL", self.errors())

    def test_duplicate_json_keys_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "duplicate.json"
            path.write_text('{"id":"first","id":"second"}', encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "duplicate JSON key"):
                VALIDATOR.read_resource(path)

    def test_malformed_nested_objects_report_errors_without_crashing(self):
        self.practices[0]["family"] = []
        self.practices[1]["steps"][0] = None
        self.sources[0] = None
        self.assertIn("unknown practice family", self.errors())
        self.assertIn("must be an object", self.errors())


if __name__ == "__main__":
    unittest.main()
