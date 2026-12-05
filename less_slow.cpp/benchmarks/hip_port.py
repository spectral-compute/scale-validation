# Finish porting a hipify-perl'd less_slow.cpp checkout to HIP: retarget CMakeLists.txt from CUDA to
# HIP, and fix what hipify-perl doesn't. Usage: hip_port.py <checkout>
import os
import sys

EDITS = {
    "CMakeLists.txt": [
        ("set(CMAKE_CUDA_STANDARD 20)", "set(CMAKE_HIP_STANDARD 20)"),
        ("set(CMAKE_CUDA_STANDARD_REQUIRED YES)", "set(CMAKE_HIP_STANDARD_REQUIRED YES)"),
        ("check_language(CUDA)", "check_language(HIP)"),
        ("if (CMAKE_CUDA_COMPILER)\n    enable_language(CUDA)",
         "if (CMAKE_HIP_COMPILER)\n    enable_language(HIP)"),
        ("find_package(CUDAToolkit REQUIRED)",
         "find_package(hip REQUIRED)\n    find_package(hipblas REQUIRED)\n"
         "    find_package(hipblaslt REQUIRED)\n    find_package(rocthrust REQUIRED)\n"
         "    find_package(hipcub REQUIRED)"),
        # The host-side CUDA code is in less_slow.cpp, which includes Thrust.
        ("target_sources(less_slow PRIVATE less_slow.cu)",
         "target_sources(less_slow PRIVATE less_slow.cu)\n"
         "    set_source_files_properties(less_slow.cu less_slow.cpp PROPERTIES LANGUAGE HIP)"),
        # hipblasHgemm takes __half only with HIPBLAS_USE_HIP_HALF.
        ("target_include_directories(less_slow PRIVATE ${CUDAToolkit_INCLUDE_DIRS})\n",
         "target_compile_definitions(less_slow PRIVATE HIPBLAS_USE_HIP_HALF)\n"),
        ("CUDA::cudart CUDA::cublas CUDA::cuda_driver",
         "hip::host roc::hipblas roc::hipblaslt roc::rocthrust hip::hipcub"),
    ],
    "less_slow.cu": [
        ("thrust::cuda::par", "thrust::hip::par"),
        ("__dp4a(a, b, c)", "__builtin_amdgcn_udot4(a, b, c, false)"),
        # The half/bf16 FMA kernels (and their headers) are guarded by __CUDA_ARCH__, which HIP
        # doesn't define.
        ("#if (__CUDA_ARCH__ >= 700)\n", "#if (__CUDA_ARCH__ >= 700) || defined(__HIP_PLATFORM_AMD__)\n"),
        ("#if (__CUDA_ARCH__ >= 800)\n", "#if (__CUDA_ARCH__ >= 800) || defined(__HIP_PLATFORM_AMD__)\n"),
        # No WMMA. The tensor-core kernels' bodies are __CUDA_ARCH__-guarded already, so only the
        # templates need to go.
        ("#include <mma.h>", "#if !defined(__HIP_PLATFORM_AMD__)\n#include <mma.h>"),
        ("#if defined(__CUDA_ARCH__) && (__CUDA_ARCH__ >= 750) //? Binary",
         "#endif\n#if defined(__CUDA_ARCH__) && (__CUDA_ARCH__ >= 750) //? Binary"),
    ],
    "less_slow.cpp": [
        ("thrust::cuda::par", "thrust::hip::par"),
        ("#include <hipblas.h>", "#include <hipblas/hipblas.h>"),
        ("#include <hipblaslt.h>", "#include <hipblaslt/hipblaslt.h>"),
        ("HIP_R_32I, HIPBLAS_GEMM_DEFAULT", "HIPBLAS_COMPUTE_32I, HIPBLAS_GEMM_DEFAULT"),
        ("cublasGetStatusName(status)", "hipblasStatusToString(status)"),
        ("cublasGetStatusString(status)", '""'),
    ],
}

for name, edits in EDITS.items():
    path = os.path.join(sys.argv[1], name)
    with open(path) as f:
        text = f.read()
    for old, new in edits:
        if old not in text:
            sys.exit(f"hip_port.py: {name}: pattern not found: {old!r}")
        text = text.replace(old, new)
    with open(path, "w") as f:
        f.write(text)
