"""Exercise the duration-independent catalog contract and guard its evidence boundaries."""

import importlib.util
from pathlib import Path
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("validate_content", ROOT / "scripts/validate_content.py")
VALIDATOR = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(VALIDATOR)
EXPECTED_IDS = {
    "hands-contact", "hands-weight", "hands-move", "feet-ground", "feet-pressure", "feet-shift",
    "sound-near", "sound-layers", "sound-return", "sight-color", "sight-edge", "sight-room",
    "breath-arrival", "breath-place", "breath-return", "emotion-name", "emotion-room", "emotion-next",
    "hands-cup", "hands-message", "feet-commute", "feet-bed", "sound-gap", "sound-night",
    "sight-window", "sight-first", "breath-rest", "breath-begin", "emotion-weather", "emotion-tomorrow",
    "hands-seam", "hands-scroll", "feet-shoes", "feet-scan", "sound-rhythm", "sound-open",
    "sight-space", "sight-detail", "breath-sound", "breath-speech", "emotion-kindness", "emotion-pleasant",
    "hands-wait", "feet-queue", "sound-wait", "sight-loading", "breath-wait", "emotion-wait",
    "hands-meeting", "feet-meeting", "sound-meeting", "sight-meeting", "breath-meeting", "emotion-meeting",
    "hands-meal", "feet-meal", "sound-meal", "sight-meal", "breath-meal", "emotion-meal",
    "hands-exercise", "feet-exercise", "sound-exercise", "sight-exercise", "breath-exercise", "emotion-exercise",
}


class ContentValidationTests(unittest.TestCase):
    def setUp(self):
        self.practices = VALIDATOR.read_resource(ROOT / "Shared/Resources/practices.json")
        self.sources = VALIDATOR.read_resource(ROOT / "Shared/Resources/sources.json")

    def errors(self):
        return "\n".join(VALIDATOR.validate_content(self.practices, self.sources))

    def test_production_content_passes(self):
        self.assertEqual(self.errors(), "")

    def test_stable_catalog_entries_survive_upgrade(self):
        self.assertEqual({p["id"] for p in self.practices}, EXPECTED_IDS)

    def test_first_screen_is_explicit_not_inferred_from_guidance(self):
        for p in self.practices:
            with self.subTest(practice=p["id"]):
                self.assertTrue(p.get("anchorText"))
                self.assertTrue(p.get("supportText"))
                self.assertNotEqual(p.get("anchorText"), p["steps"][0]["text"])
                self.assertNotIn("durationSeconds", p)
                self.assertTrue(all(set(s) == {"text"} for s in p["steps"]))

    def test_breath_and_emotion_alternatives_are_on_first_screen(self):
        for p in self.practices:
            if p["family"] == "breath":
                support = p.get("supportText", "")
                self.assertRegex(support, r"不[必用]配合画面")
                self.assertIn("手的接触", support)
                self.assertIn("不舒服", support)
            if p["family"] == "emotion":
                self.assertIn("不舒服", p.get("supportText", ""))
                self.assertIn("停下", p.get("supportText", ""))

    def test_spoken_prompts_are_complete_and_do_not_repeat_a_cue(self):
        # The first utterance joins anchor and support. Each needs its own
        # sentence boundary, even when the two labels look separate on screen.
        for p in self.practices:
            with self.subTest(practice=p["id"]):
                lines = [p["anchorText"], p["supportText"]]
                lines.extend(step["text"] for step in p["steps"])
                lines.append(p["closing"])
                for line in lines:
                    self.assertRegex(line, r"[。！？][”」]?$")
                self.assertEqual(len(lines), len(set(lines)))

    def test_swiping_to_another_practice_has_a_distinct_prompt(self):
        for field in ("title", "invitation", "homeText", "anchorText"):
            with self.subTest(field=field):
                self.assertEqual(len({p[field] for p in self.practices}), len(self.practices))

    def test_roots_must_be_arrays(self):
        self.assertIn("root must be an array", "\n".join(VALIDATOR.validate_content({}, self.sources)))

    def test_required_and_unexpected_fields_rejected(self):
        del self.practices[0]["evidenceNote"]
        self.practices[0]["claim"] = "unexpected"
        self.assertIn("schema mismatch", self.errors())

    def test_home_and_first_screen_fields_required(self):
        for field in ("homeText", "anchorText", "supportText"):
            self.practices[0][field] = " "
            self.assertIn(f".{field}: must be a nonempty string", self.errors())

    def test_first_screen_is_plain_untimed_text(self):
        for copy in ("看一眼\n这里", "**看看这里**", "看\t这里", "看\u2028这里", "第1步：看这里", "停留30秒", "停留三十秒"):
            with self.subTest(copy=copy):
                self.practices[0]["anchorText"] = copy
                self.assertIn("plain untimed text", self.errors())

    def test_old_catalog_duration_fields_are_rejected(self):
        self.practices[0]["durationSeconds"] = 30
        self.practices[0]["steps"][0]["durationSeconds"] = 10
        self.assertIn("schema mismatch", self.errors())

    def test_unknown_but_valid_looking_practice_id_rejected(self):
        self.practices[0]["id"] = "hands-unknown"
        self.assertIn("stable practice IDs", self.errors())

    def test_same_total_with_wrong_family_distribution_rejected(self):
        self.practices[0]["family"] = "feet"
        self.assertIn("family hands must contain exactly 11", self.errors())
        self.assertIn("family feet must contain exactly 11", self.errors())

    def test_duplicate_practice_and_source_ids_rejected(self):
        self.practices[1]["id"] = self.practices[0]["id"]
        self.sources[1]["id"] = self.sources[0]["id"]
        self.assertIn("duplicate practice ID", self.errors())
        self.assertIn("duplicate source ID", self.errors())

    def test_non_ascii_id_rejected(self):
        self.practices[0]["id"] = "hands-接触"
        self.assertIn("ASCII identifier", self.errors())

    def test_unknown_duplicate_or_empty_references_rejected(self):
        self.practices[0]["sourceIDs"] = ["missing-source", "missing-source"]
        self.practices[1]["sourceIDs"] = []
        self.assertIn("unknown source ID", self.errors())
        self.assertIn("duplicate source ID", self.errors())
        self.assertIn("nonempty source ID array", self.errors())

    def test_source_summary_cannot_replace_its_limitations(self):
        self.sources[0]["limitation"] = " "
        self.assertIn(".limitation: must be a nonempty string", self.errors())

    def test_guidance_count_blank_and_numbered_paragraphs_rejected(self):
        self.practices[0]["steps"] = self.practices[0]["steps"][:2]
        self.practices[1]["steps"][0]["text"] = " "
        self.practices[2]["steps"][0]["text"] = "1. 把手放好。"
        self.assertIn("3 or 4 guidance paragraphs", self.errors())
        self.assertIn("nonempty string", self.errors())
        self.assertIn("unnumbered prose", self.errors())

    def test_optional_final_paragraph_cannot_reintroduce_timing(self):
        self.practices[0]["closing"] = "再停留30秒。"
        self.assertIn(".closing: must be unnumbered prose", self.errors())

    def test_invitation_length_uses_unicode_code_points(self):
        for invitation in ("a" * 16, "看" * 16, "🌿" * 16,
                           "e\u0301" * 8, "👩\u200d🌾" * 5 + "a"):
            with self.subTest(invitation=invitation):
                self.practices[0]["invitation"] = invitation
                self.assertEqual(self.errors(), "")
                self.practices[0]["invitation"] = invitation + "a"
                self.assertIn("at most 16 Unicode code points", self.errors())

    def test_invalid_source_kind_and_url_rejected(self):
        self.sources[0]["kind"] = "endorsement"
        self.sources[0]["url"] = "javascript:alert(1)"
        self.assertIn("book, research, or guidance", self.errors())
        self.assertIn("absolute HTTP(S) URL", self.errors())

    def test_source_urls_reject_empty_credentials_and_invalid_ports(self):
        for url in ("https://@example.org/article", "https://:@example.org/article",
                    "https://example.org:abc/article", "https://example.org:65536/article"):
            with self.subTest(url=url):
                self.sources[0]["url"] = url
                self.assertIn("sources[0].url:", self.errors())

    def test_source_urls_accept_explicit_ports_and_ipv6(self):
        for url in ("https://example.org:443/article", "https://[2001:db8::1]/article",
                    "https://[2001:db8::1]:8443/article?author=editor@example.org#methods"):
            with self.subTest(url=url):
                self.sources[0]["url"] = url
                self.assertEqual(self.errors(), "")

    def test_duplicate_json_keys_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "duplicate.json"
            path.write_text('{"id":"first","id":"second"}', encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "duplicate JSON key"):
                VALIDATOR.read_resource(path)

    def test_non_finite_json_values_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "nonfinite.json"
            path.write_text('{"value":NaN}', encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "invalid JSON numeric constant"):
                VALIDATOR.read_resource(path)

    def test_malformed_nested_objects_report_errors_without_crashing(self):
        self.practices[0]["family"] = []
        self.practices[1]["steps"][0] = None
        self.sources[0] = None
        self.assertIn("unknown practice family", self.errors())
        self.assertIn("must be an object", self.errors())

    def test_research_dose_and_book_reading_limits_are_preserved(self):
        sources = {s["id"]: s for s in self.sources}
        self.assertIn("十分钟", sources["norris-attention"]["summary"])
        self.assertIn("十五课", sources["lindsay-acceptance"]["summary"])
        self.assertIn("单次至两周", sources["schumer-brief"]["limitation"])
        for s in self.sources:
            if s["kind"] == "book":
                self.assertIn("未通读全书", s["limitation"])
        self.assertIn("校正发表偏倚", sources["schumer-brief"]["summary"])


if __name__ == "__main__":
    unittest.main()
