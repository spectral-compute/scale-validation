# This is a script we use internally to tell our CI:
#   - what to run
#   - what we expect to fail
#   - what stage we expect it to fail at (build or run)
#   - what docker image to build and run it in
# It's probably not useful to you if you don't work at spectral
# See also: README_INTERNAL.md

import json
import os
import re
from pathlib import Path

from image_graph import PRIMARY_DISTRO, project_image

REPO_BASE = Path.cwd()
IGNORE_LIST = [".jj", ".forgejo", ".git", "util", ".claude", "images"]

TARGETS_REGEX = re.compile(os.environ.get("TARGETS_REGEX", ".*"))
ISAS = json.loads(os.environ["ISAS"])


def image(target: str, isa: str) -> str:
    """The image to build and run `target` for `isa` in, without the registry or tag."""
    return project_image(target, PRIMARY_DISTRO, nv=isa.startswith("sm"))


should_build = set()
should_run = set()
xfail_build = set()
xfail_run = set()
for subdir in REPO_BASE.iterdir():
    if not subdir.is_dir():
        print(f"skip : {subdir} - not directory")
        continue

    if subdir.name in IGNORE_LIST:
        print(f"skip : {subdir} - in ignore list")
        continue

    if not TARGETS_REGEX.fullmatch(subdir.name):
        print(
            f"skip : {subdir} - name does not match TARGETS_REGEX ({subdir.name} does not match {TARGETS_REGEX})"
        )
        continue

    if (subdir / ".skip-ci").is_file():
        print(f"skip : {subdir} - .skip-ci file exists")
        continue

    name = subdir.name
    print(f"build: {name}")
    should_build.add(name)
    if (subdir / ".build-fails").is_file():
        print(f"xfail: {name} - .build-fails file exists")
        xfail_build.add(name)

    if (subdir / ".run-fails").is_file():
        print(f"xfail: {name} - .run-fails file exists")
        xfail_run.add(name)

    for isa in ISAS:
        if isa.startswith("gfx") and (subdir / ".build-fails-on-amd").is_file():
            xfail_build.add((name, isa))

        if isa.startswith("sm") and (subdir / ".build-fails-on-nv").is_file():
            xfail_build.add((name, isa))

        if (subdir / f".build-fails-on-{isa}").is_file():
            xfail_build.add((name, isa))

        if isa.startswith("gfx") and (subdir / ".run-fails-on-amd").is_file():
            xfail_run.add((name, isa))

        if isa.startswith("sm") and (subdir / ".run-fails-on-nv").is_file():
            xfail_run.add((name, isa))

        if (subdir / f".run-fails-on-{isa}").is_file():
            xfail_run.add((name, isa))

    if not (subdir / ".build-only").is_file():
        print(f"run  : {name}")
        should_run.add(name)
    else:
        print(f"norun: {name} - .build-only file exists")

isas_by_vendor = {
    "nv": [isa for isa in ISAS if isa.startswith("sm")],
    "amd": [isa for isa in ISAS if isa.startswith("gfx")],
}

matrix = [
    (
        [
            {
                "vendor": vendor,
                "target": target,
                "isas": isas_by_vendor[vendor],
                "image": image(target, isas_by_vendor[vendor][0]),
                "xfail_build": target in xfail_build
                or any((target, i) in xfail_build for i in isas_by_vendor[vendor]),
                "run_matrix": [
                    {
                        "target": target,
                        "isa": isa,
                        "image": image(target, isa),
                        "should_run": target in should_run
                        and target not in xfail_build
                        and (target, isa) not in xfail_build,
                        "xfail": target in xfail_build
                        or target in xfail_run
                        or (target, isa) in xfail_build
                        or (target, isa) in xfail_run,
                    }
                    for isa in isas_by_vendor[vendor]
                ],
            }
        ]
        if vendor in isas_by_vendor and isas_by_vendor[vendor]
        else []
    )
    for target in should_build
    for vendor in isas_by_vendor.keys()
]


print("---")
print(f"building {len(should_build)} projects")
print(f"running {len(should_run)} projects")

if "FORGEJO_OUTPUT" in os.environ:
    with open(os.environ["FORGEJO_OUTPUT"], "a") as out:
        out.write(f"matrix={json.dumps(matrix)}\n")
else:
    print("---")
    print(json.dumps(matrix))
