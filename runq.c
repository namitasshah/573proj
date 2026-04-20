/* Default build: all three optimizations enabled (rope precompute + fused QKV + tiled matmul). */
#define RUNQ_ROPE_PRECOMPUTE 1
#define RUNQ_FUSE_QKV 1
#define RUNQ_TILED_MATMUL 1
#include "runq_impl.c"
