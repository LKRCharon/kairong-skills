#!/usr/bin/env python3
"""Regression checks for guarded WeType 697 Dart color serialization."""

import pathlib
import subprocess
import tempfile
import unittest


SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "scripts/aot_snapshot_colors.pl"
SOURCE = ["11110fb9", "6f5002b8", "766202b8", "0e2903b8", "66585ab8", "706f23bf"]
TARGETS = {
    "macBlue": ["7f7501b8", "552301b8", "7f7501b8", "552301b8", "7f7501b8", "7f672bbf"],
    "rosePink": ["705a64be", "563a5cbd", "705a64be", "563a5cbd", "705a64be", "75617fbf"],
    "wechatGreen": SOURCE,
}
OFFSETS = {
    "arm64": [0x522B6D, 0x522B72, 0x522B81, 0x522A56, 0x522AA0, 0x522B86],
    "x86_64": [0x561032, 0x561037, 0x561046, 0x560F1B, 0x560F65, 0x56104B],
}
CPU = {"arm64": 0x0100000C, "x86_64": 0x01000007}


def source_slice(arch):
    data = bytearray(max(OFFSETS[arch]) + 5)
    data[:4] = (0xFEEDFACF).to_bytes(4, "little")
    data[4:8] = CPU[arch].to_bytes(4, "little")
    for offset, value in zip(OFFSETS[arch], SOURCE):
        data[offset : offset + 5] = bytes.fromhex(value + "c0")
    return data


def run(mode, arch, path, theme):
    return subprocess.run(
        ["/usr/bin/perl", str(SCRIPT), mode, "697", arch, str(path), theme],
        capture_output=True,
        text=True,
        check=False,
    )


class SnapshotColorTests(unittest.TestCase):
    def test_themes_preserve_record_width_and_are_idempotent(self):
        with tempfile.TemporaryDirectory() as directory:
            for arch in OFFSETS:
                for theme, values in TARGETS.items():
                    with self.subTest(arch=arch, theme=theme):
                        path = pathlib.Path(directory) / f"{arch}-{theme}"
                        original = source_slice(arch)
                        path.write_bytes(original)
                        self.assertEqual(run("patch", arch, path, theme).returncode, 0)
                        patched = path.read_bytes()
                        self.assertEqual(len(patched), len(original))
                        for offset, value in zip(OFFSETS[arch], values):
                            self.assertEqual(patched[offset : offset + 5], bytes.fromhex(value + "c0"))
                        self.assertEqual(run("verify", arch, path, theme).returncode, 0)
                        self.assertEqual(run("patch", arch, path, theme).returncode, 0)
                        self.assertEqual(path.read_bytes(), patched)

    def test_unknown_value_is_rejected_without_partial_writes(self):
        with tempfile.TemporaryDirectory() as directory:
            for arch in OFFSETS:
                with self.subTest(arch=arch):
                    path = pathlib.Path(directory) / arch
                    data = source_slice(arch)
                    data[OFFSETS[arch][-1]] ^= 1
                    path.write_bytes(data)
                    self.assertNotEqual(run("patch", arch, path, "macBlue").returncode, 0)
                    self.assertEqual(path.read_bytes(), data)
                    self.assertNotEqual(run("verify", arch, path, "macBlue").returncode, 0)

    def test_wrong_architecture_is_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            path = pathlib.Path(directory) / "slice"
            path.write_bytes(source_slice("arm64"))
            self.assertNotEqual(run("patch", "x86_64", path, "macBlue").returncode, 0)


if __name__ == "__main__":
    unittest.main()
