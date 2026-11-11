from pathlib import Path

import pytest

import api_coverage as ac

# apidiff's own files: a diff block whose lines start with " " (provided) or "-"
# (missing). Members of an enum are indented further.
DIFF = """\
```diff
 cudaError_t cudaGetDevice(int* device);
 __device__ cudaError_t cudaGetDevice(int* device);
-cudaError_t cudaDeviceReset(void);
 enum cudaFoo {
     cudaFooA,
     cudaFooB
-__device__ cudaError_t cudaDeviceSynchronize(void);
```
Text outside a block is not counted.
"""

INDEX = """\
<table>
<tr><th>API</th><th>CUDA 11.8</th><th>CUDA 12.9</th></tr>
<tr><td><a href="driver-api/">Driver API</a></td>
<td>50%<span class="apidiff-meter" title="1 of 2 declarations available"></span></td>
<td>75%<span class="apidiff-meter" title="3 of 4 declarations available"></span></td></tr>
<tr><td><a href="runtime-api/">Runtime API</a></td><td></td>
<td>80%<span class="apidiff-meter" title="8 of 10 declarations available"></span></td></tr>
<tr><td><a href="math-api/">Math API</a></td>
<td>100%<span title="5 of 5 declarations available"></span></td>
<td>90%<span title="9 of 10 declarations available"></span></td></tr>
</table>
"""

README = f"# Title\n\nbefore\n\n{ac.BEGIN}\nold\n{ac.END}\n\nafter\n"


def test_count_diff_counts_declarations_not_members():
    assert ac.count_diff(DIFF) == ac.Coverage(present=3, total=5)


def test_count_diff_ignores_text_outside_blocks():
    assert ac.count_diff("-not in a block\n") == ac.Coverage(0, 0)


def test_read_diff_dir(tmp_path: Path):
    (tmp_path / "runtime-12.9.diff").write_text("```diff\n a\n-b\n```\n")
    (tmp_path / "runtime-8.0.diff").write_text("```diff\n a\n```\n")
    assert ac.read_diff_dir(tmp_path) == {
        "runtime": {"12.9": ac.Coverage(1, 2), "8.0": ac.Coverage(1, 1)}
    }


def test_parse_index():
    table = ac.parse_index(INDEX)
    assert table["driver"] == {"11.8": ac.Coverage(1, 2), "12.9": ac.Coverage(3, 4)}
    assert table["runtime"] == {"12.9": ac.Coverage(8, 10)}
    assert table["math"]["11.8"] == ac.Coverage(5, 5)


def test_parse_index_without_table_is_empty():
    assert ac.parse_index("<p>nothing here</p>") == {}


def test_newest_version_compares_numbers_not_text():
    table = {"a": {"9.2": ac.Coverage(1, 1), "10.2": ac.Coverage(1, 1)}}
    assert ac.newest_version(table) == "10.2"


def test_render_section_shows_counts_and_percent():
    section = ac.render_section(ac.parse_index(INDEX), "12.9")
    assert "CUDA 12.9" in section
    assert "75% | 3 of 4" in section
    assert "images/api-coverage/driver.svg" in section
    assert (
        "(https://docs.scale-lang.com/stable/manual/library/apidiff/math-api/)"
        in section
    )


def test_render_section_missing_version_fails():
    with pytest.raises(SystemExit):
        ac.render_section(ac.parse_index(INDEX), "11.8")  # no Runtime figure


def test_splice_replaces_only_between_markers():
    out = ac.splice(README, f"{ac.BEGIN}\nnew\n{ac.END}")
    assert out == README.replace("old", "new")


def test_splice_without_markers_fails():
    with pytest.raises(SystemExit):
        ac.splice("# no markers\n", "x")


def test_bar_width_follows_percent():
    assert 'width="120.0"' in ac.bar_svg(50)
    assert 'width="240.0"' in ac.bar_svg(100)


def test_main_updates_then_check_passes(tmp_path: Path):
    page = tmp_path / "apis.html"
    page.write_text(INDEX)
    readme = tmp_path / "README.md"
    readme.write_text(README)
    bars = tmp_path / "bars"
    argv = ["--source", str(page), "--readme", str(readme), "--bar-dir", str(bars)]

    ac.sys.argv = ["api_coverage.py", *argv, "--check"]
    assert ac.main() == 1  # out of date, nothing written
    assert readme.read_text() == README

    ac.sys.argv = ["api_coverage.py", *argv]
    assert ac.main() == 0
    assert "75% | 3 of 4" in readme.read_text()
    assert (bars / "math.svg").exists()

    ac.sys.argv = ["api_coverage.py", *argv, "--check"]
    assert ac.main() == 0  # up to date
