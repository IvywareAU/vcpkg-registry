#!/usr/bin/env python3
"""Move the ports to a new Msgcore or Targetcore release, as three commits.

    python3 tools/update.py targetcore 4.2.0
    python3 tools/update.py msgcore 5.0.2

The release's tag must be on GitHub, and VCPKG_ROOT must be a clone of
microsoft/vcpkg that has been bootstrapped. Run it on a new branch.

A Msgcore release changes both ports, because Targetcore's port builds against
the same Msgcore source. A Targetcore release also moves Msgcore when the tag's
tools/nuget/msgcore-version.txt names a newer one.
"""
import functools
import hashlib
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPOS = {"msgcore": "Msgcore", "targetcore": "Targetcore"}


def git(*args):
    return subprocess.run(["git", "-C", str(ROOT), *args], check=True,
                          capture_output=True, text=True).stdout.strip()


def edit(path, pattern, replacement):
    """Replace the only match of pattern, or stop."""
    file = ROOT / path
    text, count = re.subn(pattern, replacement, file.read_text(encoding="utf-8"))
    if count != 1:
        sys.exit(f"{path}: expected one match of {pattern}, found {count}")
    file.write_text(text, encoding="utf-8", newline="\n")


def manifest(library):
    return json.loads((ROOT / f"ports/ivyware-{library}/vcpkg.json").read_text(encoding="utf-8"))


def key(version):
    return tuple(int(part) for part in version.split("."))


@functools.cache
def archive_hash(library, version):
    url = f"https://github.com/IvywareAU/{REPOS[library]}/archive/v{version}.tar.gz"
    digest = hashlib.sha512()
    try:
        with urllib.request.urlopen(url, timeout=120) as reply:
            while block := reply.read(1 << 20):
                digest.update(block)
    except urllib.error.HTTPError as error:
        sys.exit(f"{url}: {error}")
    return digest.hexdigest()


def pinned_msgcore(version):
    """The Msgcore version a Targetcore release names, or None for one that names none."""
    url = (f"https://raw.githubusercontent.com/IvywareAU/Targetcore/v{version}"
           "/tools/nuget/msgcore-version.txt")
    try:
        with urllib.request.urlopen(url, timeout=60) as reply:
            return reply.read().decode().strip()
    except urllib.error.HTTPError as error:
        if error.code == 404:
            return None
        raise


def set_source(port, library, version):
    """Set the hash, and for a REF that is not ${VERSION} the tag, of one download."""
    path = f"ports/ivyware-{port}/portfile.cmake"
    block = rf"(REPO IvywareAU/{REPOS[library]}\n\s+REF )(\S+)(\n\s+SHA512 )[0-9a-f]{{128}}"
    ref = r"\g<2>" if port == library else f"v{version}"
    edit(path, block, rf"\g<1>{ref}\g<3>{archive_hash(library, version)}")


def set_version(library, version):
    path = f"ports/ivyware-{library}/vcpkg.json"
    edit(path, r'("version": ")[^"]+(",\n)(?:  "port-version": \d+,\n)?', rf"\g<1>{version}\g<2>")
    set_source(library, library, version)


def set_msgcore(version):
    set_version("msgcore", version)
    set_source("targetcore", "msgcore", version)
    edit("ports/ivyware-targetcore/vcpkg.json",
         r'("name": "ivyware-msgcore",\n\s+"version>=": ")[^"]+', rf"\g<1>{version}")


def main():
    if len(sys.argv) != 3 or sys.argv[1] not in REPOS or not re.fullmatch(r"\d+\.\d+\.\d+", sys.argv[2]):
        sys.exit(__doc__)
    library, version = sys.argv[1:]
    if git("status", "--porcelain", "--untracked-files=no"):
        sys.exit("Commit or undo your changes first.")

    current = manifest(library)["version"]
    if key(version) <= key(current):
        sys.exit(f"ivyware-{library} is already at {current}.")

    # Download everything first, so that a missing tag leaves the files alone.
    archive_hash(library, version)
    pinned = pinned_msgcore(version) if library == "targetcore" else None
    if pinned:
        archive_hash("msgcore", pinned)

    title = f"ivyware-{library}: update to {version}"
    if library == "msgcore":
        port = manifest("targetcore")
        set_msgcore(version)
        # Same Targetcore, different port: users need a new port-version.
        edit("ports/ivyware-targetcore/vcpkg.json",
             r'("version": "[^"]+",\n)(?:  "port-version": \d+,\n)?',
             rf'\g<1>  "port-version": {port.get("port-version", 0) + 1},\n')
    else:
        set_version("targetcore", version)
        if pinned and key(pinned) > key(manifest("msgcore")["version"]):
            set_msgcore(pinned)
            title += f", with Msgcore {pinned}"

    git("add", "ports")
    git("commit", "-m", title)

    vcpkg = Path(os.environ["VCPKG_ROOT"]) / ("vcpkg.exe" if os.name == "nt" else "vcpkg")
    subprocess.run([str(vcpkg), f"--x-builtin-ports-root={ROOT / 'ports'}",
                    f"--x-builtin-registry-versions-dir={ROOT / 'versions'}",
                    "x-add-version", "--all", "--verbose"], check=True)
    git("add", "versions")
    git("commit", "-m", f"Version database: ivyware-{library} {version}")

    # The example names the commit above, so merge with a merge commit: a squash
    # or a rebase would leave that commit out of master.
    edit("README.md", r'(IvywareAU/vcpkg-registry",\n\s+"baseline": ")[0-9a-f]{40}',
         rf'\g<1>{git("rev-parse", "HEAD")}')
    git("add", "README.md")
    git("commit", "-m", f"README: start from {REPOS[library]} {version}")
    print(title)


if __name__ == "__main__":
    main()
