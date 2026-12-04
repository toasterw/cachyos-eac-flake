#!/usr/bin/env python3
import base64
import contextlib
import hashlib
import json
import pathlib
import re
import sys
import tarfile
import urllib.request

MIRROR = "https://mirror.cachyos.org/repo/x86_64/cachyos"
NVIDIA_RUN_URL = "https://us.download.nvidia.com/XFree86/Linux-x86_64/{v}/NVIDIA-Linux-x86_64-{v}.run"
DEFAULT_LOCK_FILE = pathlib.Path(__file__).resolve().parents[1] / "cachyos.lock"
USER_AGENT = "update-lock/1.0"
PACKAGES = (
    "cachyos-eac-signing-key",
    "cachyos-settings",
    "linux-cachyos-eac",
    "linux-cachyos-eac-nvidia-open",
    "systemd-boot-cachyos-signed",
)


def parse_desc(text: str) -> dict[str, list[str]]:
    out: dict[str, list[str]] = {}
    for block in text.split("\n\n"):
        if lines := [ln.strip() for ln in block.splitlines() if ln.strip()]:
            if lines[0].startswith("%") and lines[0].endswith("%"):
                out[lines[0][1:-1]] = lines[1:]
    return out


def fetch_sri_sha256(url: str) -> str:
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    hasher = hashlib.sha256()
    with urllib.request.urlopen(req, timeout=300) as resp:
        while chunk := resp.read(1024 * 1024):
            hasher.update(chunk)
    return "sha256-" + base64.b64encode(hasher.digest()).decode("ascii")


def main() -> None:
    lock_file = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_LOCK_FILE

    req = urllib.request.Request(f"{MIRROR}/cachyos.db", headers={"User-Agent": USER_AGENT})
    found: dict[str, dict[str, list[str]]] = {}

    with urllib.request.urlopen(req, timeout=60) as resp, tarfile.open(fileobj=resp, mode="r|*") as tf:
        for member in tf:
            if not (member.isfile() and member.name.endswith("/desc")):
                continue
            if (f := tf.extractfile(member)) is None:
                continue
            desc = parse_desc(f.read().decode())
            if (name := desc.get("NAME", [None])[0]) in PACKAGES:
                found[name] = desc
                if len(found) == len(PACKAGES):
                    break

    if missing := [p for p in PACKAGES if p not in found]:
        raise RuntimeError(f"Missing packages in cachyos.db: {', '.join(missing)}")

    nvidia_ver = next(
        (
            m.group(1)
            for d in found["linux-cachyos-eac-nvidia-open"].get("DEPENDS", [])
            if (m := re.match(r"^nvidia-utils=(?:\d+:)?([^-]+)", d))
        ),
        None,
    )
    if not nvidia_ver:
        raise RuntimeError("Could not determine nvidia-utils version from linux-cachyos-eac-nvidia-open")

    existing: dict = {}
    if lock_file.is_file():
        with contextlib.suppress(json.JSONDecodeError):
            existing = json.loads(lock_file.read_text())

    nvidia_url = NVIDIA_RUN_URL.format(v=nvidia_ver)
    prev_nv = existing.get("nvidia", {})
    nvidia_sha = (
        prev_nv["sha256"]
        if prev_nv.get("version") == nvidia_ver and prev_nv.get("sha256")
        else fetch_sri_sha256(nvidia_url)
    )

    lock = {
        **{
            name: {
                "version": found[name]["VERSION"][0],
                "url": f"{MIRROR}/{found[name]['FILENAME'][0]}",
                "sha256": found[name]["SHA256SUM"][0],
            }
            for name in PACKAGES
        },
        "nvidia": {"version": nvidia_ver, "url": nvidia_url, "sha256": nvidia_sha},
    }

    lock_file.write_text(json.dumps(lock, indent=2) + "\n")
    for name, pkg in lock.items():
        print(f"{name}: {pkg['version']}")


if __name__ == "__main__":
    main()
