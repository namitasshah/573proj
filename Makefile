# choose your compiler, e.g. gcc/clang
# example override to clang: make run CC=clang
CC = gcc

# OpenMP: stock gcc on Linux uses -fopenmp. On macOS, Apple clang needs Homebrew libomp:
#   brew install libomp
# Optional override: make ... LIBOMP_PREFIX=/opt/homebrew/opt/libomp
UNAME_S := $(shell uname -s)
LIBOMP_PREFIX ?= $(shell brew --prefix libomp 2>/dev/null)
# If brew isn't in PATH, try usual Homebrew install locations for libomp
ifeq ($(UNAME_S),Darwin)
  ifeq ($(strip $(LIBOMP_PREFIX)),)
    ifneq ($(wildcard /opt/homebrew/opt/libomp/include/omp.h),)
      LIBOMP_PREFIX := /opt/homebrew/opt/libomp
    else ifneq ($(wildcard /usr/local/opt/libomp/include/omp.h),)
      LIBOMP_PREFIX := /usr/local/opt/libomp
    endif
  endif
endif
ifeq ($(UNAME_S),Darwin)
  ifneq ($(strip $(LIBOMP_PREFIX)),)
    RUNQ_OMP_FLAGS = -Xpreprocessor -fopenmp -I$(LIBOMP_PREFIX)/include
    RUNQ_OMP_LIBS  = -L$(LIBOMP_PREFIX)/lib -lomp
  else
    # Apple clang: plain -fopenmp fails — install Homebrew libomp, or set LIBOMP_PREFIX
    RUNQ_OMP_FLAGS = -fopenmp
    RUNQ_OMP_LIBS  =
  endif
else
  RUNQ_OMP_FLAGS = -fopenmp
  RUNQ_OMP_LIBS  =
endif
# Same idea as README runomp: -Ofast + native ISA + OpenMP
RUNQ_FAST_OMP = -Ofast -march=native $(RUNQ_OMP_FLAGS)

# the most basic way of building that is most likely to work on most systems
.PHONY: run
run: run.c
	$(CC) -O3 -o run run.c -lm
	$(CC) -O3 -o runq runq.c -lm

# useful for a debug build, can then e.g. analyze with valgrind, example:
# $ valgrind --leak-check=full ./run out/model.bin -n 3
rundebug: run.c
	$(CC) -g -o run run.c -lm
	$(CC) -g -o runq runq.c -lm

# Time Profiler / Instruments: separate stack frames for matmul, quantize, rmsnorm
#   make runq_profile
#   Instruments → target this binary, cwd = repo root, args e.g. stories15M_q80.bin -n 5000 -t 0
.PHONY: runq_profile
runq_profile: runq_profile.c runq_impl.c
	$(CC) -O2 -g -o runq_profile runq_profile.c -lm

# A/B benchmark builds (see runq_baseline.c, runq_rope.c, runq_fuse.c, runq_tile.c)
#   make runq_variants
# Default `runq` from `make run` is full opt (rope + fuse + tile); see runq.c
.PHONY: runq_variants
runq_variants: runq_baseline.c runq_rope.c runq_fuse.c runq_tile.c runq_impl.c
	$(CC) -O3 -o runq_baseline runq_baseline.c -lm
	$(CC) -O3 -o runq_rope runq_rope.c -lm
	$(CC) -O3 -o runq_fuse runq_fuse.c -lm
	$(CC) -O3 -o runq_tile runq_tile.c -lm

# OpenMP + Ofast + native (parallel matmul / attention). Builds *_omp binaries.
# Run with a thread count, e.g.:
#   OMP_NUM_THREADS=4 ./runq_rope_omp stories15M_q80.bin -n 2000 -t 0 -s 1
.PHONY: runq_variants_omp
runq_variants_omp: runq_baseline.c runq_rope.c runq_fuse.c runq_tile.c runq_impl.c runq.c runq_profile.c
	$(CC) $(RUNQ_FAST_OMP) -o runq_baseline_omp runq_baseline.c -lm $(RUNQ_OMP_LIBS)
	$(CC) $(RUNQ_FAST_OMP) -o runq_rope_omp runq_rope.c -lm $(RUNQ_OMP_LIBS)
	$(CC) $(RUNQ_FAST_OMP) -o runq_fuse_omp runq_fuse.c -lm $(RUNQ_OMP_LIBS)
	$(CC) $(RUNQ_FAST_OMP) -o runq_tile_omp runq_tile.c -lm $(RUNQ_OMP_LIBS)
	$(CC) $(RUNQ_FAST_OMP) -o runq_omp runq.c -lm $(RUNQ_OMP_LIBS)
	$(CC) -O2 -g $(RUNQ_OMP_FLAGS) -o runq_profile_omp runq_profile.c -lm $(RUNQ_OMP_LIBS)

# https://gcc.gnu.org/onlinedocs/gcc/Optimize-Options.html
# https://simonbyrne.github.io/notes/fastmath/
# -Ofast enables all -O3 optimizations.
# Disregards strict standards compliance.
# It also enables optimizations that are not valid for all standard-compliant programs.
# It turns on -ffast-math, -fallow-store-data-races and the Fortran-specific
# -fstack-arrays, unless -fmax-stack-var-size is specified, and -fno-protect-parens.
# It turns off -fsemantic-interposition.
# In our specific application this is *probably* okay to use
.PHONY: runfast
runfast: run.c
	$(CC) -Ofast -o run run.c -lm
	$(CC) -Ofast -o runq runq.c -lm

# additionally compiles with OpenMP, allowing multithreaded runs
# make sure to also enable multiple threads when running, e.g.:
# OMP_NUM_THREADS=4 ./run out/model.bin
.PHONY: runomp
runomp: run.c
	$(CC) $(RUNQ_FAST_OMP) run.c -lm $(RUNQ_OMP_LIBS) -o run
	$(CC) $(RUNQ_FAST_OMP) runq.c -lm $(RUNQ_OMP_LIBS) -o runq

.PHONY: win64
win64:
	x86_64-w64-mingw32-gcc -Ofast -D_WIN32 -o run.exe -I. run.c win.c
	x86_64-w64-mingw32-gcc -Ofast -D_WIN32 -o runq.exe -I. runq.c win.c

# compiles with gnu99 standard flags for amazon linux, coreos, etc. compatibility
.PHONY: rungnu
rungnu:
	$(CC) -Ofast -std=gnu11 -o run run.c -lm
	$(CC) -Ofast -std=gnu11 -o runq runq.c -lm

.PHONY: runompgnu
runompgnu:
	$(CC) -Ofast -std=gnu11 $(RUNQ_OMP_FLAGS) run.c -lm $(RUNQ_OMP_LIBS) -o run
	$(CC) -Ofast -std=gnu11 $(RUNQ_OMP_FLAGS) runq.c -lm $(RUNQ_OMP_LIBS) -o runq

# run all tests
.PHONY: test
test:
	pytest

# run only tests for run.c C implementation (is a bit faster if only C code changed)
.PHONY: testc
testc:
	pytest -k runc

# run the C tests, without touching pytest / python
# to increase verbosity level run e.g. as `make testcc VERBOSITY=1`
VERBOSITY ?= 0
.PHONY: testcc
testcc:
	$(CC) -DVERBOSITY=$(VERBOSITY) -O3 -o testc test.c -lm
	./testc

.PHONY: clean
clean:
	rm -f run
	rm -f runq
	rm -f runq_profile
	rm -f runq_baseline runq_rope runq_fuse runq_tile
	rm -f runq_baseline_omp runq_rope_omp runq_fuse_omp runq_tile_omp runq_omp runq_profile_omp
