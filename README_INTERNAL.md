# scale-validation internal docs

> Note: This information is public, but is probably not useful to you if you don't work on SCALE

## What CI runs

CI decides what to run by calling `util/gen_matrix.py`. The logic of that is:

  - Any subfolder that isn't listed in `IGNORE_LIST` is considered a test we might want to run.
  - If `subfolder/.skip-ci` exists, don't do anything with the test.
  - If `subfolder/.build-only` exists, there is nothing useful to run after it's done building.
  - If `subfolder/.build-fails` or `subfolder/.run-fails` exists, then we expect either building or running to fail.
  - Similarly, if `subfolder/.build-fails-on-$ISA` or `subfolder/.run-fails-on-$ISA` exists, then we expect either building or running to fail only for that specific ISA.

When you create one of these marker files, please populate it with a reference to an issue you've filed internally to track removing it.

Each matrix entry also names the docker image to build and run in, which is generated per-project from the `.dependencies` file by `util/image_graph.py`.
NVIDIA ISAs use the `-nv` variant, which is based on `scale-test-nv-ubuntu24.04` instead of `scale-test-ubuntu24.04`.
The generated `images/build.sh` builds them in order with `util/mkImage.sh`, which uses rootless buildah (>= 1.35) and pushes OCI images when `PUSH_IMAGE=1`.
Local builds land in containers-storage as `localhost/spectral/<image>:<tag>`, not in the docker daemon; export one to docker with `skopeo copy containers-storage:localhost/spectral/<image>:<tag> docker-daemon:spectral/<image>:<tag>`.
Their `RUN` lines run under `/bin/sh` (no inherited bash `SHELL`), so keep them POSIX sh.

You can debug this with the following one-liner:

```
export FORGEJO_OUTPUT=$(mktemp) && echo "" > $FORGEJO_OUTPUT && ISAS='["gfx1100", "sm_120"]' python util/gen_matrix.py && (cat $FORGEJO_OUTPUT | cut -c 8- | jq .)
```

When invoking the extended test workflow, you can also specify a regex to match the names of targets against. The name of a test must fully match the regex in order to run.

After all build steps are completed, we run `narrow_matrix.py` to narrow down the matrix to only ones whose build phase actually succeeded, and who have test scripts to run.
This is needed due to limitations in forgejo - see #1182 internally.

You can use `util/report_failures.sh` to get a summary of what is xfail'd, along with the contents of the marker files (which should include the reasons).

## What the benchmarks CI runs

Benchmarking CI runs `benchmark.py` for projects with a `benchmarks/` subdir, across SCALE, NVIDIA's `nvcc` and AMD's HIP. It decides what to run by calling `util/gen_benchmark_matrix.py`, which also checks its inputs. The script's docstring lists the environment variables it reads. To see what a set of inputs would run:

```
BENCH_ISAS='gfx1100 sm_89' BENCH_PROJECTS=HeCBench python3 util/gen_benchmark_matrix.py
```
