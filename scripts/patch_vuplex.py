#!/usr/bin/env python3
"""Hash-verified, reversible binary patch for VuplexWebViewWindows.dll (v4.15.2).

Disables accelerated shared-texture paint (--vx-accelerated-paint-disabled) and
enables Chromium remote debugging on 127.0.0.1:9222 so login flows (such as
Sign in with Apple) can be viewed and operated in a local macOS browser when
cross-process ID3D11Device::OpenSharedResource is unsupported by macOS Wine D3D11
translators.
"""

import argparse
import hashlib
import os
import shutil
import sys

ORIG_SHA256 = "15173c90454d73a5c2468c248c7edc47813cdf73d7f893a6d7c1496485360e9b"
PATCHED_SHA256 = "9dce4638da3a5a0cc592daf17699af6887fedc3710fbf27771fd33e1388e7e23"

ACCEL_TEXT_OFF = 0xF438
ACCEL_TEXT_ORIG = bytes.fromhex("c605c90c050001")
ACCEL_BYTE_OFF = 0xF43E
ACCEL_DATA_OFF = 0x5E708

DBG_OFF = 0xFDEE
DBG_ORIG = bytes.fromhex("8b157c28050085d20f84de000000")
DBG_PATCH = bytes.fromhex("ba0624000090")  # mov edx, 9222; nop


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def apply_patch(dll_path: str) -> int:
    if not os.path.isfile(dll_path):
        print(f"Vuplex DLL not found: {dll_path}", file=sys.stderr)
        return 1

    current_sha = sha256_file(dll_path)
    if current_sha == PATCHED_SHA256:
        print("VuplexWebViewWindows.dll is already patched (port 9222 + software paint).")
        return 0

    orig_path = dll_path + ".orig"
    if current_sha != ORIG_SHA256:
        if os.path.isfile(orig_path) and sha256_file(orig_path) == ORIG_SHA256:
            data = bytearray(open(orig_path, "rb").read())
        else:
            print(
                f"Skipping Vuplex patch: unrecognized DLL SHA-256 {current_sha} "
                "(client update may have changed VuplexWebViewWindows.dll).",
                file=sys.stderr,
            )
            return 0
    else:
        data = bytearray(open(dll_path, "rb").read())
        if not os.path.exists(orig_path):
            shutil.copy2(dll_path, orig_path)

    if (
        bytes(data[ACCEL_TEXT_OFF : ACCEL_TEXT_OFF + len(ACCEL_TEXT_ORIG)]) != ACCEL_TEXT_ORIG
        or data[ACCEL_DATA_OFF] != 0x01
        or bytes(data[DBG_OFF : DBG_OFF + len(DBG_ORIG)]) != DBG_ORIG
    ):
        print("Skipping Vuplex patch: expected byte signature mismatch.", file=sys.stderr)
        return 0

    data[ACCEL_BYTE_OFF] = 0x00
    data[ACCEL_DATA_OFF] = 0x00
    data[DBG_OFF : DBG_OFF + len(DBG_PATCH)] = DBG_PATCH

    tmp_path = dll_path + ".tmp"
    with open(tmp_path, "wb") as f:
        f.write(data)
    os.replace(tmp_path, dll_path)
    print(f"Applied Vuplex remote-debugging patch (SHA-256: {sha256_file(dll_path)}).")
    return 0


def restore_patch(dll_path: str) -> int:
    orig_path = dll_path + ".orig"
    if not os.path.isfile(orig_path):
        print(f"Backup not found: {orig_path}", file=sys.stderr)
        return 1
    shutil.copy2(orig_path, dll_path)
    print(f"Restored original VuplexWebViewWindows.dll (SHA-256: {sha256_file(dll_path)}).")
    return 0


def check_patch(dll_path: str) -> int:
    if not os.path.isfile(dll_path):
        print(f"Vuplex DLL not found: {dll_path}", file=sys.stderr)
        return 1
    current_sha = sha256_file(dll_path)
    if current_sha == PATCHED_SHA256:
        print("status: patched (remote debugging port 9222 + software paint)")
    elif current_sha == ORIG_SHA256:
        print("status: original (unpatched)")
    else:
        print(f"status: unknown ({current_sha})")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Manage VuplexWebViewWindows.dll compatibility patch.")
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--apply", action="store_true", help="Apply patch (with .orig backup)")
    group.add_argument("--restore", action="store_true", help="Restore .orig backup")
    group.add_argument("--check", action="store_true", help="Check current patch state")
    parser.add_argument("dll", help="Path to VuplexWebViewWindows.dll")
    args = parser.parse_args()

    if args.apply:
        return apply_patch(args.dll)
    if args.restore:
        return restore_patch(args.dll)
    return check_patch(args.dll)


if __name__ == "__main__":
    sys.exit(main())
