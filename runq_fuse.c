/* Fused QKV only: single pass over activations for Q,K,V; original RoPE; scalar matmul. */
#define RUNQ_ROPE_PRECOMPUTE 0
#define RUNQ_FUSE_QKV 1
#define RUNQ_TILED_MATMUL 0
#include "runq_impl.c"
