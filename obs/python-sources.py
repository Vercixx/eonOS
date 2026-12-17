import hashlib
import itertools
import json
import sys
import urllib.request
from pathlib import Path

from packaging.tags import compatible_tags, cpython_tags
from packaging.utils import parse_wheel_filename


requirements, destination = map(Path, sys.argv[1:])
target = (3, 12)
tags = {
    tag: index
    for index, tag in enumerate(itertools.chain(cpython_tags(target), compatible_tags(target, "cp312")))
}

for requirement in requirements.read_text().splitlines():
    requirement = requirement.partition("#")[0].strip()
    if not requirement:
        continue
    name, version = requirement.split("==")
    with urllib.request.urlopen(f"https://pypi.org/pypi/{name}/{version}/json", timeout=60) as response:
        releases = json.load(response)["urls"]

    def rank(release):
        if release["packagetype"] == "bdist_wheel":
            wheel_tags = parse_wheel_filename(release["filename"])[3]
            return min((tags[tag] for tag in wheel_tags if tag in tags), default=sys.maxsize)
        if release["packagetype"] == "sdist":
            return len(tags)
        return sys.maxsize

    release = min(releases, key=rank)
    if rank(release) == sys.maxsize:
        raise SystemExit(f"No compatible source for {requirement}")
    path = destination / release["filename"]
    expected = release["digests"]["sha256"]
    if path.exists() and hashlib.sha256(path.read_bytes()).hexdigest() == expected:
        continue
    with urllib.request.urlopen(release["url"], timeout=90) as response:
        data = response.read()
    if hashlib.sha256(data).hexdigest() != expected:
        raise SystemExit(f"Checksum mismatch for {path.name}")
    path.write_bytes(data)
