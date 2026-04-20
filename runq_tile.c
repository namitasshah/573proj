/* Tiled matmul only: hardware-shaped tile kernel; original RoPE; three QKV matmuls. */
#define RUNQ_ROPE_PRECOMPUTE 0
#define RUNQ_FUSE_QKV 0
#define RUNQ_TILED_MATMUL 1
#include "runq_impl.c"
