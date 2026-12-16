import json
import os
from pathlib import Path

import gen_benchmark_matrix
import pytest
from gen_benchmark_matrix import benchmark

ENV_VARS = [
    "BENCH_PROJECTS",
    "BENCH_TOOLCHAINS",
    "BENCH_ISAS",
    "BENCH_REPEATS",
    "BENCH_TOOLCHAIN_FIELDS",
    "BENCH_ISAS_STRICT",
    "BENCH_PROJECTS_STRICT",
    "BENCH_INCLUDE_KNOWN_FAILURES",
]


@pytest.fixture
def repo(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> Path:
    """An empty repo, with a clean environment, to read projects from."""
    root = tmp_path / "repo"
    root.mkdir()
    monkeypatch.setattr(benchmark, "REPO_ROOT", root)
    monkeypatch.setattr(gen_benchmark_matrix, "VALIDATION", root)
    for var in ENV_VARS:
        monkeypatch.delenv(var, raising=False)
    monkeypatch.setenv("FORGEJO_OUTPUT", str(tmp_path / "output"))
    return root


def add_project(repo: Path, name: str, *scripts: str) -> None:
    """A project with the given scripts, relative to its directory."""
    for script in scripts:
        path = repo / name / script
        path.parent.mkdir(parents=True, exist_ok=True)
        path.touch()


def run_outputs(monkeypatch: pytest.MonkeyPatch, **env: str) -> dict:
    for var, value in env.items():
        monkeypatch.setenv(var, value)
    gen_benchmark_matrix.main()
    lines = Path(os.environ["FORGEJO_OUTPUT"]).read_text()
    outputs = {k: json.loads(v) for k, v in (line.split("=", 1) for line in lines.splitlines())}
    assert outputs["needs_scale"] == any(j["needs_scale"] for j in outputs["matrix"])
    return outputs


def run(monkeypatch: pytest.MonkeyPatch, **env: str) -> list[dict]:
    return run_outputs(monkeypatch, **env)["matrix"]


def fails(monkeypatch: pytest.MonkeyPatch, **env: str) -> str:
    with pytest.raises(SystemExit) as e:
        run(monkeypatch, **env)
    assert isinstance(e.value.code, str), "should exit with a message"
    return e.value.code


def jobs(matrix: list[dict]) -> set[tuple[str, str, str]]:
    return {(j["project"], j["toolchain"], j["isa"]) for j in matrix}


@pytest.fixture
def two_projects(repo: Path) -> Path:
    add_project(repo, "both", "00-clone.sh", "benchmarks/02-benchmark.sh")
    add_project(repo, "cuda-only", "benchmarks/02-benchmark-cuda.sh")
    return repo


def test_toolchains_pair_with_their_vendors_isas(two_projects, monkeypatch):
    matrix = run(monkeypatch, BENCH_PROJECTS="both", BENCH_ISAS="gfx1100 sm_89")
    assert jobs(matrix) == {
        ("both", "scale-amd", "gfx1100"),
        ("both", "scale-nvidia", "sm_89"),
        ("both", "nvcc-nvidia", "sm_89"),
        ("both", "hip-amd", "gfx1100"),
    }


def test_job_fields(two_projects, monkeypatch):
    matrix = run(
        monkeypatch,
        BENCH_PROJECTS="both",
        BENCH_TOOLCHAINS="scale-amd,hip-amd",
        BENCH_ISAS='["gfx1100"]',
        BENCH_TOOLCHAIN_FIELDS=json.dumps({
            "scale-amd": {"image": "a"},
            "hip-amd": {"image": "b", "project": "ignored"},
        }),
    )
    assert matrix == [
        {"image": "a", "project": "both", "toolchain": "scale-amd",
         "compiler": "scale", "isa": "gfx1100", "needs_scale": True,
         "known_failure": None},
        {"image": "b", "project": "both", "toolchain": "hip-amd",
         "compiler": "hip", "isa": "gfx1100", "needs_scale": False,
         "known_failure": None},
    ]


def test_all_projects_by_default(two_projects, monkeypatch):
    matrix = run(monkeypatch, BENCH_ISAS="sm_89", BENCH_TOOLCHAINS="nvcc-nvidia")
    assert {j["project"] for j in matrix} == {"both", "cuda-only"}


def test_duplicates_are_dropped(two_projects, monkeypatch):
    matrix = run(
        monkeypatch,
        BENCH_PROJECTS="both both",
        BENCH_TOOLCHAINS="hip-amd hip-amd",
        BENCH_ISAS="gfx1100,gfx1100",
    )
    assert jobs(matrix) == {("both", "hip-amd", "gfx1100")}


def test_missing_scripts_strict(two_projects, monkeypatch):
    msg = fails(monkeypatch, BENCH_PROJECTS="cuda-only", BENCH_ISAS="gfx1100")
    assert "cuda-only (hip-amd)" in msg


def test_missing_scripts_lenient(two_projects, monkeypatch):
    matrix = run(
        monkeypatch,
        BENCH_PROJECTS="cuda-only",
        BENCH_ISAS="gfx1100",
        BENCH_PROJECTS_STRICT="0",
    )
    assert jobs(matrix) == {("cuda-only", "scale-amd", "gfx1100")}


def test_unused_isa_strict(two_projects, monkeypatch):
    msg = fails(monkeypatch, BENCH_TOOLCHAINS="hip-amd", BENCH_ISAS="gfx1100 sm_89")
    assert "sm_89" in msg


def test_unused_isa_lenient(two_projects, monkeypatch):
    matrix = run(
        monkeypatch,
        BENCH_PROJECTS="both",
        BENCH_TOOLCHAINS="hip-amd",
        BENCH_ISAS="gfx1100 sm_89",
        BENCH_ISAS_STRICT="0",
    )
    assert jobs(matrix) == {("both", "hip-amd", "gfx1100")}


def test_nothing_matched(two_projects, monkeypatch):
    msg = fails(
        monkeypatch,
        BENCH_PROJECTS="both",
        BENCH_TOOLCHAINS="hip-amd",
        BENCH_ISAS="sm_89",
        BENCH_ISAS_STRICT="0",
    )
    assert "matched nothing" in msg


@pytest.mark.parametrize(
    ("env", "expected"),
    [
        ({}, "No ISAs"),
        ({"BENCH_ISAS": "gfx1100 ampere"}, "ampere"),
        ({"BENCH_ISAS": "gfx1100", "BENCH_TOOLCHAINS": ""}, "No toolchains"),
        ({"BENCH_ISAS": "gfx1100", "BENCH_TOOLCHAINS": "rocm"}, "rocm"),
        ({"BENCH_ISAS": "gfx1100", "BENCH_PROJECTS": "nope"}, "nope"),
        ({"BENCH_ISAS": "gfx1100", "BENCH_REPEATS": "0"}, "repeats"),
        ({"BENCH_ISAS": "gfx1100", "BENCH_REPEATS": "two"}, "repeats"),
        ({"BENCH_ISAS": "gfx1100", "BENCH_TOOLCHAINS": "hip-amd",
          "BENCH_TOOLCHAIN_FIELDS": "{"}, "BENCH_TOOLCHAIN_FIELDS"),
        ({"BENCH_ISAS": "gfx1100", "BENCH_TOOLCHAINS": "hip-amd",
          "BENCH_TOOLCHAIN_FIELDS": '{"scale-amd": {}}'}, "hip-amd"),
        ({"BENCH_ISAS": "gfx1100", "BENCH_TOOLCHAINS": "hip-amd",
          "BENCH_TOOLCHAIN_FIELDS": "[1]"}, "BENCH_TOOLCHAIN_FIELDS"),
        ({"BENCH_ISAS": "[gfx1100"}, "BENCH_ISAS"),
        ({"BENCH_ISAS": '["gfx1100", 1]'}, "BENCH_ISAS"),
    ],
)
def test_bad_input(two_projects, monkeypatch, env, expected):
    assert expected in fails(monkeypatch, **env)


@pytest.fixture
def no_hip(repo: Path) -> Path:
    add_project(repo, "no-hip", "benchmarks/02-benchmark.sh", "benchmarks/.skip-hip")
    return repo


def test_skip_marker_drops_compiler(no_hip):
    project = no_hip / "no-hip"
    assert benchmark.resolve_scripts(project, benchmark.Compiler.HIP) == []
    assert benchmark.resolve_scripts(project, benchmark.Compiler.SCALE)


def test_skip_marker_is_not_strict(no_hip, monkeypatch):
    # The project says it can't run on HIP, so asking for it with every
    # toolchain isn't a mistake.
    matrix = run(monkeypatch, BENCH_PROJECTS="no-hip", BENCH_ISAS="gfx1100")
    assert jobs(matrix) == {("no-hip", "scale-amd", "gfx1100")}


def test_skip_marker_only(no_hip, monkeypatch):
    msg = fails(
        monkeypatch,
        BENCH_PROJECTS="no-hip",
        BENCH_TOOLCHAINS="hip-amd",
        BENCH_ISAS="gfx1100",
    )
    assert "matched nothing" in msg


ALL_JOBS = {
    ("p", "scale-amd", "gfx1100"),
    ("p", "scale-amd", "gfx900"),
    ("p", "hip-amd", "gfx1100"),
    ("p", "hip-amd", "gfx900"),
    ("p", "scale-nvidia", "sm_89"),
    ("p", "nvcc-nvidia", "sm_89"),
}


@pytest.mark.parametrize(
    ("marker", "failing"),
    [
        # The project's test markers describe SCALE only.
        (".build-fails", {j for j in ALL_JOBS if j[1].startswith("scale")}),
        (".run-fails", {j for j in ALL_JOBS if j[1].startswith("scale")}),
        (".build-fails-on-amd", {("p", "scale-amd", "gfx1100"), ("p", "scale-amd", "gfx900")}),
        (".run-fails-on-nv", {("p", "scale-nvidia", "sm_89")}),
        (".run-fails-on-gfx900", {("p", "scale-amd", "gfx900")}),
        ("benchmarks/.skip-hip-on-gfx900", {("p", "hip-amd", "gfx900")}),
        ("benchmarks/.skip-hip-on-amd", {("p", "hip-amd", "gfx1100"), ("p", "hip-amd", "gfx900")}),
        ("benchmarks/.skip-nvcc-on-sm_89", {("p", "nvcc-nvidia", "sm_89")}),
        ("benchmarks/.skip-scale-on-nv", {("p", "scale-nvidia", "sm_89")}),
        # Wrong vendor or ISA: no effect.
        (".build-fails-on-gfx1100x", set()),
        ("benchmarks/.skip-hip-on-nv", set()),
        # .build-only is about tests, not benchmarks.
        (".build-only", set()),
    ],
)
def test_known_failures_left_out(repo, monkeypatch, marker, failing):
    add_project(repo, "p", "benchmarks/02-benchmark.sh", marker)
    outputs = run_outputs(monkeypatch, BENCH_ISAS="gfx1100 gfx900 sm_89")
    assert jobs(outputs["matrix"]) == ALL_JOBS - failing
    assert jobs(outputs["skipped"]) == failing
    assert all(j["known_failure"] == f"p/{marker}" for j in outputs["skipped"])


@pytest.mark.parametrize("marker", [".skip-ci", "benchmarks/.skip-ci"])
def test_skip_ci(repo, monkeypatch, marker):
    add_project(repo, "p", "benchmarks/02-benchmark.sh", marker)
    add_project(repo, "q", "benchmarks/02-benchmark.sh")
    outputs = run_outputs(monkeypatch, BENCH_ISAS="gfx1100 gfx900 sm_89")
    assert {j["project"] for j in outputs["matrix"]} == {"q"}
    assert jobs(outputs["skipped"]) == ALL_JOBS


def test_known_failures_left_out_when_named(repo, monkeypatch):
    add_project(repo, "p", "benchmarks/02-benchmark.sh", ".build-fails-on-amd")
    matrix = run(monkeypatch, BENCH_PROJECTS="p", BENCH_ISAS="gfx1100")
    assert jobs(matrix) == {("p", "hip-amd", "gfx1100")}


def test_known_failures_included_on_request(repo, monkeypatch):
    add_project(repo, "p", "benchmarks/02-benchmark.sh", ".build-fails-on-amd")
    outputs = run_outputs(
        monkeypatch, BENCH_ISAS="gfx1100", BENCH_INCLUDE_KNOWN_FAILURES="1"
    )
    assert outputs["skipped"] == []
    assert {j["toolchain"]: j["known_failure"] for j in outputs["matrix"]} == {
        "scale-amd": "p/.build-fails-on-amd",
        "hip-amd": None,
    }


def test_only_known_failures_hints(repo, monkeypatch):
    add_project(repo, "p", "benchmarks/02-benchmark.sh", "benchmarks/.skip-ci")
    msg = fails(monkeypatch, BENCH_ISAS="gfx1100")
    assert "BENCH_INCLUDE_KNOWN_FAILURES" in msg


def test_first_marker_wins(repo):
    add_project(repo, "p", "benchmarks/02-benchmark.sh", ".skip-ci", ".build-fails")
    marker = benchmark.known_failure(repo / "p", benchmark.Compiler.SCALE, "gfx1100")
    assert marker == repo / "p" / ".skip-ci"
