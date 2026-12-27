"""Unit tests for tools/history_protobuf.py and tools/rebuild_history.py."""

import base64
import sys
import unittest
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from history_protobuf import (  # noqa: E402
    build_trajectory_metadata_b64,
    decode_varint,
    encode_varint,
    parse_trajectory_summaries,
    serialize_trajectory_summaries,
)
from rebuild_history import classify_sidebar_status, sanitize_filename  # noqa: E402


class HistoryProtobufTests(unittest.TestCase):
    def test_varint_round_trip(self) -> None:
        for val in (0, 1, 127, 128, 300, 16384, 1_700_000_000):
            encoded = encode_varint(val)
            decoded, pos = decode_varint(encoded, 0)
            self.assertEqual(decoded, val)
            self.assertEqual(pos, len(encoded))

    def test_trajectory_summaries_round_trip(self) -> None:
        meta_b64 = build_trajectory_metadata_b64(
            "11111111-2222-3333-4444-555555555555",
            "Refactor fleet tools",
            42,
            1_700_000_000,
            1_700_000_500,
        )
        raw_meta = base64.b64decode(meta_b64)
        self.assertIn(b"Refactor fleet tools", raw_meta)
        self.assertIn(b"kleinbem/nix", raw_meta)

        entries = [
            {
                "uuid": "11111111-2222-3333-4444-555555555555",
                "meta_b64": meta_b64,
                "field2": 7,
                "other_fields": [(3, 0, 99)],
            }
        ]
        wire = serialize_trajectory_summaries(entries)
        parsed = parse_trajectory_summaries(wire)
        self.assertEqual(parsed, entries)

    def test_sanitize_filename_and_sidebar_status(self) -> None:
        self.assertEqual(sanitize_filename("Hello / World: v2!"), "hello-world-v2")
        self.assertEqual(sanitize_filename("!!!"), "untitled")
        self.assertTrue(len(sanitize_filename("a" * 100)) <= 60)

        self.assertIn("Active Sidebar", classify_sidebar_status({"conversations"}))
        self.assertIn("Brain Storage", classify_sidebar_status({"brain"}))


if __name__ == "__main__":
    unittest.main()
