/* Subset of the llama.cpp b12774 C ABI (171527522610996f5f0acf12334e185156ca8f44).
 * See LICENSE.llama.cpp for the upstream MIT license. */
#ifndef MICRO_HCT_LLAMA_B12774_H
#define MICRO_HCT_LLAMA_B12774_H
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

struct llama_context;
struct llama_model;
struct llama_model_tensor_buft_override;
struct llama_model_kv_override;
struct llama_sampler;
struct llama_vocab;
struct llama_sampler_seq_config;
typedef struct ggml_backend_device * ggml_backend_dev_t;
typedef struct llama_memory_i * llama_memory_t;
typedef int32_t llama_pos;
typedef int32_t llama_token;
typedef int32_t llama_seq_id;
struct ggml_tensor;
typedef bool (*ggml_abort_callback)(void *);
typedef bool (*ggml_backend_sched_eval_callback)(struct ggml_tensor *, bool, void *);
typedef bool (*llama_progress_callback)(float, void *);

enum ggml_log_level {
    GGML_LOG_LEVEL_NONE  = 0,
    GGML_LOG_LEVEL_DEBUG = 1,
    GGML_LOG_LEVEL_INFO  = 2,
    GGML_LOG_LEVEL_WARN  = 3,
    GGML_LOG_LEVEL_ERROR = 4,
    GGML_LOG_LEVEL_CONT  = 5, // continue previous log
};

enum ggml_type {
    GGML_TYPE_F32     = 0,
    GGML_TYPE_F16     = 1,
    GGML_TYPE_Q4_0    = 2,
    GGML_TYPE_Q4_1    = 3,
    // GGML_TYPE_Q4_2 = 4, support has been removed
    // GGML_TYPE_Q4_3 = 5, support has been removed
    GGML_TYPE_Q5_0    = 6,
    GGML_TYPE_Q5_1    = 7,
    GGML_TYPE_Q8_0    = 8,
    GGML_TYPE_Q8_1    = 9,
    GGML_TYPE_Q2_K    = 10,
    GGML_TYPE_Q3_K    = 11,
    GGML_TYPE_Q4_K    = 12,
    GGML_TYPE_Q5_K    = 13,
    GGML_TYPE_Q6_K    = 14,
    GGML_TYPE_Q8_K    = 15,
    GGML_TYPE_IQ2_XXS = 16,
    GGML_TYPE_IQ2_XS  = 17,
    GGML_TYPE_IQ3_XXS = 18,
    GGML_TYPE_IQ1_S   = 19,
    GGML_TYPE_IQ4_NL  = 20,
    GGML_TYPE_IQ3_S   = 21,
    GGML_TYPE_IQ2_S   = 22,
    GGML_TYPE_IQ4_XS  = 23,
    GGML_TYPE_I8      = 24,
    GGML_TYPE_I16     = 25,
    GGML_TYPE_I32     = 26,
    GGML_TYPE_I64     = 27,
    GGML_TYPE_F64     = 28,
    GGML_TYPE_IQ1_M   = 29,
    GGML_TYPE_BF16    = 30,
    // GGML_TYPE_Q4_0_4_4 = 31, support has been removed from gguf files
    // GGML_TYPE_Q4_0_4_8 = 32,
    // GGML_TYPE_Q4_0_8_8 = 33,
    GGML_TYPE_TQ1_0   = 34,
    GGML_TYPE_TQ2_0   = 35,
    // GGML_TYPE_IQ4_NL_4_4 = 36,
    // GGML_TYPE_IQ4_NL_4_8 = 37,
    // GGML_TYPE_IQ4_NL_8_8 = 38,
    GGML_TYPE_MXFP4   = 39, // MXFP4 (1 block)
    GGML_TYPE_NVFP4   = 40, // NVFP4 (4 blocks, E4M3 scale)
    GGML_TYPE_Q1_0    = 41,
    GGML_TYPE_Q2_0    = 42,
    GGML_TYPE_F8_E4M3 = 43,
    GGML_TYPE_COUNT   = 44,
};

enum llama_rope_scaling_type {
    LLAMA_ROPE_SCALING_TYPE_UNSPECIFIED = -1,
    LLAMA_ROPE_SCALING_TYPE_NONE        = 0,
    LLAMA_ROPE_SCALING_TYPE_LINEAR      = 1,
    LLAMA_ROPE_SCALING_TYPE_YARN        = 2,
    LLAMA_ROPE_SCALING_TYPE_LONGROPE    = 3,
    LLAMA_ROPE_SCALING_TYPE_MAX_VALUE   = LLAMA_ROPE_SCALING_TYPE_LONGROPE,
};

enum llama_pooling_type {
    LLAMA_POOLING_TYPE_UNSPECIFIED = -1,
    LLAMA_POOLING_TYPE_NONE = 0,
    LLAMA_POOLING_TYPE_MEAN = 1,
    LLAMA_POOLING_TYPE_CLS  = 2,
    LLAMA_POOLING_TYPE_LAST = 3,
    LLAMA_POOLING_TYPE_RANK = 4, // used by reranking models to attach the classification head to the graph
};

enum llama_attention_type {
    LLAMA_ATTENTION_TYPE_UNSPECIFIED = -1,
    LLAMA_ATTENTION_TYPE_CAUSAL      = 0,
    LLAMA_ATTENTION_TYPE_NON_CAUSAL  = 1,
};

enum llama_flash_attn_type {
    LLAMA_FLASH_ATTN_TYPE_AUTO     = -1,
    LLAMA_FLASH_ATTN_TYPE_DISABLED = 0,
    LLAMA_FLASH_ATTN_TYPE_ENABLED  = 1,
};

enum llama_split_mode {
    LLAMA_SPLIT_MODE_NONE   = 0, // single GPU
    LLAMA_SPLIT_MODE_LAYER  = 1, // split layers and KV across GPUs
    LLAMA_SPLIT_MODE_ROW    = 2, // split layers and KV across GPUs, use tensor parallelism if supported
    LLAMA_SPLIT_MODE_TENSOR = 3,
};

enum llama_load_mode {
    LLAMA_LOAD_MODE_AUTO       = -1, // auto-detect based on device capabilities
    LLAMA_LOAD_MODE_NONE       =  0, // no special loading mode
    LLAMA_LOAD_MODE_MMAP       =  1, // memory map the model
    LLAMA_LOAD_MODE_MLOCK      =  2, // force system to keep model in RAM rather than swapping or compressing
    LLAMA_LOAD_MODE_MMAP_MLOCK =  3, // mmap + force system to keep model in RAM rather than swapping or compressing
    LLAMA_LOAD_MODE_DIRECT_IO  =  4, // use direct I/O if available
};

enum llama_lazy_mode {
    LLAMA_LAZY_MODE_OFF  = 0, // always read the whole tensor up front
    LLAMA_LAZY_MODE_AUTO = 1, // lazy only for marked tensors larger than 4 GiB (requires mmap)
    LLAMA_LAZY_MODE_ON   = 2, // read the rows of tensors marked by the arch on demand (requires mmap)
};

enum llama_context_type {
    LLAMA_CONTEXT_TYPE_DEFAULT = 0,
    LLAMA_CONTEXT_TYPE_MTP     = 1,
};

struct llama_model_params {
    // NULL-terminated list of devices to use for offloading (if NULL, all available devices are used)
    ggml_backend_dev_t * devices;

    // NULL-terminated list of buffer types to use for tensors that match a pattern
    const struct llama_model_tensor_buft_override * tensor_buft_overrides;

    int32_t n_gpu_layers; // number of layers to store in VRAM, a negative value means all layers
    enum llama_split_mode split_mode; // how to split the model across multiple GPUs
    enum llama_load_mode  load_mode;  // how to load the model

    enum llama_lazy_mode lazy_mode; // on-demand reading of tensors marked by the arch

    // the GPU that is used for the entire model when split_mode is LLAMA_SPLIT_MODE_NONE
    int32_t main_gpu;

    // proportion of the model (layers or rows) to offload to each GPU, size: llama_max_devices()
    const float * tensor_split;

    // Called with a progress value between 0.0 and 1.0. Pass NULL to disable.
    // If the provided progress_callback returns true, model loading continues.
    // If it returns false, model loading is immediately aborted.
    llama_progress_callback progress_callback;

    // context pointer passed to the progress callback
    void * progress_callback_user_data;

    // override key-value pairs of the model meta data
    const struct llama_model_kv_override * kv_overrides;

    // Keep the booleans together to avoid misalignment during copy-by-value.
    bool vocab_only;      // only load the vocabulary, no weights
    bool check_tensors;   // validate model tensor data
    bool use_extra_bufts; // use extra buffer types (used for weight repacking)
    bool no_host;         // bypass host buffer allowing extra buffers to be used
    bool no_alloc;        // only load metadata and simulate memory allocations
    bool load_mtp;        // whether to load MTP layers
};

struct llama_context_params {
    uint32_t n_ctx;                 // text context, 0 = from model
    uint32_t n_batch;               // logical maximum batch size that can be submitted to llama_decode
    uint32_t n_ubatch;              // physical maximum batch size
    uint32_t n_seq_max;             // max number of sequences (i.e. distinct states for recurrent models)
    uint32_t n_rs_seq;              // number of recurrent-state snapshots per seq for rollback (0 = no rollback) [EXPERIMENTAL]
    uint32_t n_outputs_max;         // max outputs in a ubatch (0 = n_batch)
    uint32_t n_outputs_max_per_seq; // max outputs per sequence (0 = n_outputs_max)
    int32_t  n_threads;             // number of threads to use for generation
    int32_t  n_threads_batch;       // number of threads to use for batch processing

    enum llama_context_type      ctx_type;          // set the context type (e.g. MTP)
    enum llama_rope_scaling_type rope_scaling_type; // RoPE scaling type, from `enum llama_rope_scaling_type`
    enum llama_pooling_type      pooling_type;      // whether to pool (sum) embedding results by sequence id
    enum llama_attention_type    attention_type;    // attention type to use for embeddings
    enum llama_flash_attn_type   flash_attn_type;   // when to enable Flash Attention

    // ref: https://github.com/ggml-org/llama.cpp/pull/2054
    float    rope_freq_base;   // RoPE base frequency, 0 = from model
    float    rope_freq_scale;  // RoPE frequency scaling factor, 0 = from model
    float    yarn_ext_factor;  // YaRN extrapolation mix factor, negative = from model
    float    yarn_attn_factor; // YaRN magnitude scaling factor
    float    yarn_beta_fast;   // YaRN low correction dim
    float    yarn_beta_slow;   // YaRN high correction dim
    uint32_t yarn_orig_ctx;    // YaRN original context size

    ggml_backend_sched_eval_callback cb_eval;
    void * cb_eval_user_data;

    enum ggml_type type_k; // data type for K cache [EXPERIMENTAL]
    enum ggml_type type_v; // data type for V cache [EXPERIMENTAL]

    size_t moe_cache_size;      // device cache in bytes for the experts kept in host memory, split among the devices like the layers, 0 = disabled [EXPERIMENTAL]
    float  moe_cache_cpu_share; // share of the MoE cache misses computed on the CPU instead of uploaded, 0 = all uploaded [EXPERIMENTAL]

    // Abort callback
    // if it returns true, execution of llama_decode() will be aborted
    // currently works only with CPU execution
    ggml_abort_callback abort_callback;
    void *              abort_callback_data;

    // Keep the booleans together and at the end of the struct to avoid misalignment during copy-by-value.
    bool embeddings;  // if true, extract embeddings (together with logits, except for a pooling type other than NONE)
    bool offload_kqv; // offload the KQV ops (including the KV cache) to GPU
    bool no_perf;     // measure performance timings
    bool op_offload;  // offload host tensor operations to device
    bool swa_full;    // use full-size SWA cache (https://github.com/ggml-org/llama.cpp/pull/13194#issuecomment-2868343055)
                      // NOTE: setting to false when n_seq_max > 1 can cause bad performance in some cases
                      //       ref: https://github.com/ggml-org/llama.cpp/pull/13845#issuecomment-2924800573
    bool kv_unified;  // use a unified buffer across the input sequences when computing the attention
                      // try to disable when n_seq_max > 1 for improved performance when the sequences do not share a large prefix
                      // ref: https://github.com/ggml-org/llama.cpp/pull/14363

    // [EXPERIMENTAL]
    // backend sampler chain configuration (make sure the caller keeps the sampler chains alive)
    // note: the samplers must be sampler chains (i.e. use llama_sampler_chain_init)
    struct llama_sampler_seq_config * samplers;
    size_t                            n_samplers;

    // a source/target/parent context
    // can be utilized in various ways, for example by sharing results or llama_memory between 2 contexts
    struct llama_context * ctx_other;
};

typedef struct llama_batch {
    int32_t n_tokens;

    llama_token  *  token;
    float        *  embd;
    llama_pos    *  pos;
    int32_t      *  n_seq_id;
    llama_seq_id ** seq_id;
    int8_t       *  logits;
} llama_batch;

typedef struct llama_sampler_chain_params {
    bool no_perf; // whether to measure performance timings
} llama_sampler_chain_params;

typedef struct llama_token_data {
    llama_token id; // token id
    float logit;    // log-odds of the token
    float p;        // probability of the token
} llama_token_data;

typedef struct llama_token_data_array {
    // TODO: consider SoA
    // NOTE: this pointer can be modified by the samplers
    llama_token_data * data;
    size_t size;
    int64_t selected; // this is the index in the data array (i.e. not the token id)
    bool sorted;      // note: do not assume the data is sorted - always check this flag
} llama_token_data_array;

typedef void (*ggml_log_callback)(enum ggml_log_level, const char *, void *);
void ggml_backend_load_all_from_path(const char *);
struct llama_batch llama_batch_get_one(llama_token *, int32_t);
int32_t llama_decode(struct llama_context *, struct llama_batch);
void llama_backend_init(void);
void llama_backend_free(void);
void llama_log_set(ggml_log_callback log_callback, void * user_data);
struct llama_model_params llama_model_default_params(void);
struct llama_context_params llama_context_default_params(void);
struct llama_model * llama_model_load_from_file( const char * path_model, struct llama_model_params params);
void llama_model_free(struct llama_model * model);
struct llama_context * llama_init_from_model( struct llama_model * model, struct llama_context_params params);
void llama_free(struct llama_context * ctx);
const struct llama_vocab * llama_model_get_vocab(const struct llama_model * model);
uint32_t llama_n_ctx (const struct llama_context * ctx);
 llama_memory_t llama_get_memory (const struct llama_context * ctx);
void llama_memory_clear( llama_memory_t mem, bool data);
int32_t llama_tokenize( const struct llama_vocab * vocab, const char * text, int32_t text_len, llama_token * tokens, int32_t n_tokens_max, bool add_special, bool parse_special);
int32_t llama_token_to_piece( const struct llama_vocab * vocab, llama_token token, char * buf, int32_t length, int32_t lstrip, bool special);
bool llama_vocab_is_eog(const struct llama_vocab * vocab, llama_token token);
struct llama_sampler_chain_params llama_sampler_chain_default_params(void);
struct llama_sampler * llama_sampler_chain_init(struct llama_sampler_chain_params params);
void llama_sampler_chain_add( struct llama_sampler * chain, struct llama_sampler * smpl);
struct llama_sampler * llama_sampler_init_grammar( const struct llama_vocab * vocab, const char * grammar_str, const char * grammar_root);
struct llama_sampler * llama_sampler_init_greedy(void);
void llama_sampler_free ( struct llama_sampler * smpl);
llama_token llama_sampler_sample(struct llama_sampler * smpl, struct llama_context * ctx, int32_t idx);
void llama_sampler_apply ( struct llama_sampler * smpl, llama_token_data_array * cur_p);
void llama_sampler_accept( struct llama_sampler * smpl, llama_token token);

#endif
