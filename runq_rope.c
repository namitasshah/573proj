/* RoPE only: precompute cos/sin once per token; no fused QKV; no tiled matmul. */
#define RUNQ_ROPE_PRECOMPUTE 0
#define RUNQ_FUSE_QKV 0
#define RUNQ_TILED_MATMUL 0
#include "runq_impl.c"
