/* Baseline: upstream-style RoPE (per pair, per layer), three separate QKV matmuls, scalar matmul rows. */
#define RUNQ_ROPE_PRECOMPUTE 0
#define RUNQ_FUSE_QKV 0
#define RUNQ_TILED_MATMUL 0
#include "runq_impl.c"
