/* Instruments-friendly: noinline matmul/quantize/rmsnorm; full optimizations. */
#define RUNQ_PROFILE_FRAMES 1
#define RUNQ_ROPE_PRECOMPUTE 1
#define RUNQ_FUSE_QKV 1
#define RUNQ_TILED_MATMUL 1
#include "runq_impl.c"
