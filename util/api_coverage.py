# Keeps the "API coverage" section of README.md up to date.
#
# The numbers come from SCALE's API coverage pages in the documentation
# (https://docs.scale-lang.com/stable/manual/library/apidiff/apis/), which are built
# from apidiff's `<api>-<cuda version>.diff` files. Two sources are understood:
#
#   - the published overview page (the default), or a saved copy of it;
#   - a directory of `.diff` files, counted the same way the documentation counts them.
#
# Usage:
#   api_coverage.py [--source URL_OR_PATH] [--cuda VERSION] [--check]
#
# Without --check this rewrites the section of README.md between the two marker
# comments and the bar images in images/api-coverage/. With --check it changes
# nothing and exits with status 1 if they are out of date.

import argparse
import html
import re
import sys
import urllib.request
from dataclasses import dataclass
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
README = REPO / "README.md"
BAR_DIR = REPO / "images" / "api-coverage"
DEFAULT_SOURCE = "https://docs.scale-lang.com/stable/manual/library/apidiff/apis/"
DOCS_PAGE = "https://docs.scale-lang.com/stable/manual/library/apidiff/{}-api/"

BEGIN = "<!-- api-coverage:begin -->"
END = "<!-- api-coverage:end -->"

# What the README shows: key used by the documentation, and the name shown.
SHOWN = [("driver", "Driver API"), ("runtime", "Runtime API"), ("math", "Math API")]


@dataclass(frozen=True)
class Coverage:
    present: int
    total: int

    @property
    def percent(self) -> float:
        return 100 * self.present / self.total if self.total else 0.0


# {api key: {cuda version: Coverage}}
Table = dict[str, dict[str, Coverage]]


def version_key(version: str) -> tuple[int, ...]:
    return tuple(int(x) for x in version.split("."))


def count_diff(text: str) -> Coverage:
    """Count the declarations in one apidiff file.

    Every non-empty line inside a ```diff block is one declaration. A leading `-`
    marks one SCALE does not provide. Lines indented under a declaration (the members
    of an enum or a struct) are not counted. Host and `__device__` variants are
    separate declarations. This is the rule the documentation itself uses.
    """
    present = missing = 0
    in_block = False
    for line in text.splitlines():
        if line.startswith("```"):
            in_block = not in_block
        elif in_block and line[1:5] != "    " and line[1:].strip():
            if line[0] == "-":
                missing += 1
            else:
                present += 1
    return Coverage(present, present + missing)


def read_diff_dir(path: Path) -> Table:
    table: Table = {}
    for f in sorted(path.glob("*.diff")):
        api, _, version = f.stem.rpartition("-")
        if api:
            table.setdefault(api, {})[version] = count_diff(f.read_text())
    return table


ROW = re.compile(r"<tr>(.*?)</tr>", re.DOTALL)
CELL = re.compile(r"<t[hd][^>]*>(.*?)</t[hd]>", re.DOTALL)
TITLE = re.compile(r'title="(\d+) of (\d+) declarations available"')
TAGS = re.compile(r"<[^>]*>")


def parse_index(page: str) -> Table:
    """Read the overview table of the documentation page.

    The first row names the CUDA versions ("CUDA 12.9"). Each other row starts with
    the API's name, then one cell per version that holds a meter whose title reads
    "<present> of <total> declarations available". Empty cells are skipped.
    """
    table: Table = {}
    versions: list[str] = []
    for row in ROW.findall(page):
        cells = CELL.findall(row)
        if not cells:
            continue
        names = [html.unescape(TAGS.sub("", c)).strip() for c in cells]
        if not versions:
            found = [re.fullmatch(r"CUDA (\d+(?:\.\d+)*)", n) for n in names[1:]]
            if names[0] == "API" and found and all(found):
                versions = [m.group(1) for m in found if m]
            continue
        api = names[0].lower().removesuffix(" api")
        for version, cell in zip(versions, cells[1:]):
            m = TITLE.search(cell)
            if m:
                table.setdefault(api, {})[version] = Coverage(
                    int(m.group(1)), int(m.group(2))
                )
    return table


def load(source: str) -> Table:
    if re.match(r"https?://", source):
        # The docs site refuses Python's default user agent.
        req = urllib.request.Request(source, headers={"User-Agent": "scale-validation"})
        with urllib.request.urlopen(req, timeout=60) as r:
            return parse_index(r.read().decode())
    path = Path(source)
    if path.is_dir():
        return read_diff_dir(path)
    return parse_index(path.read_text())


def newest_version(table: Table) -> str:
    versions = {v for api in table.values() for v in api}
    if not versions:
        raise SystemExit("error: no coverage figures found in the source")
    return max(versions, key=version_key)


# Bars carry no text, so they read the same in light and dark mode: the README text
# beside each one is what changes with the theme. Colours show on both backgrounds.
BAR_WIDTH = 240
BAR_HEIGHT = 14


def bar_svg(percent: float) -> str:
    fill = round(BAR_WIDTH * percent / 100, 1)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{BAR_WIDTH}" '
        f'height="{BAR_HEIGHT}" viewBox="0 0 {BAR_WIDTH} {BAR_HEIGHT}">\n'
        f'  <rect width="{BAR_WIDTH}" height="{BAR_HEIGHT}" rx="7" fill="#8c959f" '
        f'fill-opacity="0.35"/>\n'
        f'  <rect width="{fill}" height="{BAR_HEIGHT}" rx="7" fill="#0969da"/>\n'
        f"</svg>\n"
    )


def render_section(table: Table, cuda: str) -> str:
    rows = [
        "| API | Coverage | Declarations |",
        "|-----|----------|--------------|",
    ]
    for key, name in SHOWN:
        c = table.get(key, {}).get(cuda)
        if c is None:
            raise SystemExit(f"error: no figure for {name} at CUDA {cuda}")
        rows.append(
            f"| [{name}]({DOCS_PAGE.format(key)}) "
            f'| <img src="images/api-coverage/{key}.svg" width="{BAR_WIDTH}" '
            f'alt="{c.percent:.0f}%"> {c.percent:.0f}% '
            f"| {c.present} of {c.total} |"
        )
    return "\n".join(
        [
            BEGIN,
            (
                f"Declarations of the CUDA {cuda} APIs that SCALE provides, "
                "according to the [SCALE documentation]"
                "(https://docs.scale-lang.com/stable/manual/library/apidiff/apis/). "
                "Host and `__device__` variants count separately."
            ),
            "",
            *rows,
            END,
        ]
    )


def splice(readme: str, section: str) -> str:
    start, end = readme.find(BEGIN), readme.find(END)
    if start < 0 or end < start:
        raise SystemExit(f"error: README.md needs the markers {BEGIN} and {END}")
    return readme[:start] + section + readme[end + len(END) :]


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__ and __doc__.splitlines()[0])
    ap.add_argument(
        "--source",
        default=DEFAULT_SOURCE,
        help="page URL, saved page or diff directory",
    )
    ap.add_argument("--cuda", help="CUDA version to show (default: the newest listed)")
    ap.add_argument("--readme", type=Path, default=README)
    ap.add_argument("--bar-dir", type=Path, default=BAR_DIR)
    ap.add_argument(
        "--check", action="store_true", help="change nothing; exit 1 if out of date"
    )
    args = ap.parse_args()

    table = load(args.source)
    cuda = args.cuda or newest_version(table)
    section = render_section(table, cuda)
    outputs = {args.readme: splice(args.readme.read_text(), section)}
    for key, _ in SHOWN:
        outputs[args.bar_dir / f"{key}.svg"] = bar_svg(table[key][cuda].percent)

    stale = [
        p for p, text in outputs.items() if not p.exists() or p.read_text() != text
    ]
    for p in stale:
        print(("out of date: " if args.check else "updated: ") + str(p))
        if not args.check:
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(outputs[p])
    return 1 if args.check and stale else 0


if __name__ == "__main__":
    sys.exit(main())
