/* Dynamic bindings to the pinned local llama.cpp runtime. The Blood worker owns
 * request framing and lives in a child process so native failures stay isolated. */
#include "llama-b12774.h"

#include <dlfcn.h>
#include <limits.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#define QWEN_API(X) \
    X(ggml_backend_load_all_from_path) \
    X(llama_backend_init) X(llama_backend_free) X(llama_log_set) \
    X(llama_model_default_params) X(llama_context_default_params) \
    X(llama_model_load_from_file) X(llama_model_free) X(llama_model_get_vocab) \
    X(llama_init_from_model) X(llama_free) X(llama_n_ctx) \
    X(llama_get_memory) X(llama_memory_clear) \
    X(llama_tokenize) X(llama_token_to_piece) X(llama_vocab_is_eog) \
    X(llama_batch_get_one) X(llama_decode) \
    X(llama_sampler_chain_default_params) X(llama_sampler_chain_init) \
    X(llama_sampler_chain_add) X(llama_sampler_init_grammar) \
    X(llama_sampler_init_greedy) X(llama_sampler_free) X(llama_sampler_sample) \
    X(llama_sampler_apply) X(llama_sampler_accept)

#define QWEN_FIELD(symbol) __typeof__(&symbol) symbol;
struct qwen {
    QWEN_API(QWEN_FIELD)
    void *library;
    bool initialized;
    struct llama_model *model;
    struct llama_context *context;
    const struct llama_vocab *vocab;
    llama_token *tokens;
    uint32_t capacity;
    uint32_t used;
    uint32_t pending;
};

enum { DECODE_FAILED = -1, CONTEXT_FULL = -2, REPLY_TOO_LARGE = -3 };

static void qwen_log(enum ggml_log_level level, const char *message, void *data) {
    (void)data;
    if (level >= GGML_LOG_LEVEL_WARN) fputs(message, stderr);
}

void micro_qwen_close(uint64_t handle) {
    struct qwen *q = (struct qwen *)(uintptr_t)handle;
    if (q->context) q->llama_free(q->context);
    if (q->model) q->llama_model_free(q->model);
    if (q->initialized) q->llama_backend_free();
    if (q->library) dlclose(q->library);
    free(q->tokens);
    free(q);
}

uint64_t micro_qwen_open(const char *library, const char *directory, const char *model,
                        uint32_t context_size, int32_t gpu_layers) {
    struct qwen *q = calloc(1, sizeof(*q));
    if (!q) return 0;
    q->library = dlopen(library, RTLD_NOW | RTLD_LOCAL);
    if (!q->library) {
        fprintf(stderr, "Cannot open llama.cpp: %s\n", dlerror());
        goto failed;
    }
#define QWEN_LOAD(symbol) \
    q->symbol = (__typeof__(q->symbol))dlsym(q->library, #symbol); \
    if (!q->symbol) { fprintf(stderr, "Missing llama.cpp symbol %s\n", #symbol); goto failed; }
    QWEN_API(QWEN_LOAD)
#undef QWEN_LOAD

    q->llama_log_set(qwen_log, NULL);
    q->ggml_backend_load_all_from_path(directory);
    q->llama_backend_init();
    q->initialized = true;

    struct llama_model_params model_params = q->llama_model_default_params();
    model_params.n_gpu_layers = gpu_layers;
    q->model = q->llama_model_load_from_file(model, model_params);
    if (!q->model) goto failed;

    struct llama_context_params context_params = q->llama_context_default_params();
    context_params.n_ctx = context_size;
    context_params.n_batch = 512;
    context_params.n_ubatch = 512;
    long cpus = sysconf(_SC_NPROCESSORS_ONLN);
    int32_t threads = cpus > 1 ? (cpus > 16 ? 8 : (int32_t)((cpus + 1) / 2)) : 1;
    context_params.n_threads = threads;
    context_params.n_threads_batch = threads;
    q->context = q->llama_init_from_model(q->model, context_params);
    if (!q->context) goto failed;
    q->vocab = q->llama_model_get_vocab(q->model);
    q->capacity = q->llama_n_ctx(q->context);
    if (q->capacity > context_size) q->capacity = context_size;
    q->tokens = calloc(q->capacity, sizeof(*q->tokens));
    if (!q->tokens) goto failed;
    return (uint64_t)(uintptr_t)q;

failed:
    micro_qwen_close((uint64_t)(uintptr_t)q);
    return 0;
}

void micro_qwen_reset(uint64_t handle) {
    struct qwen *q = (struct qwen *)(uintptr_t)handle;
    q->llama_memory_clear(q->llama_get_memory(q->context), true);
    q->used = 0;
    q->pending = 0;
}

// Prefill only tokenizes. Include those staged tokens so the worker can decide
// whether to compact before doing any expensive decoding.
uint32_t micro_qwen_used(uint64_t handle) {
    const struct qwen *q = (const struct qwen *)(uintptr_t)handle;
    return q->used + q->pending;
}

uint32_t micro_qwen_capacity(uint64_t handle) {
    return ((const struct qwen *)(uintptr_t)handle)->capacity;
}

static int decode(struct qwen *q, llama_token *tokens, int32_t count) {
    if ((uint32_t)count >= q->capacity - q->used) return CONTEXT_FULL;
    for (int32_t i = 0; i < count;) {
        int32_t batch = count - i > 512 ? 512 : count - i;
        if (q->llama_decode(q->context, q->llama_batch_get_one(tokens + i, batch)) != 0)
            return DECODE_FAILED;
        q->used += (uint32_t)batch;
        i += batch;
    }
    return 0;
}

int32_t micro_qwen_prefill(uint64_t handle, const uint8_t *text, size_t length, bool special) {
    struct qwen *q = (struct qwen *)(uintptr_t)handle;
    if (length > INT32_MAX) return CONTEXT_FULL;
    uint32_t available = q->capacity - q->used - q->pending;
    int32_t n = q->llama_tokenize(q->vocab, (const char *)text, (int32_t)length,
                                  q->tokens + q->pending, (int32_t)available,
                                  q->used == 0 && q->pending == 0, special);
    if (n < 0 || (uint32_t)n >= available) return CONTEXT_FULL;
    q->pending += (uint32_t)n;
    return 0;
}

int32_t micro_qwen_generate(uint64_t handle, const char *grammar, uint8_t *output, size_t size) {
    struct qwen *q = (struct qwen *)(uintptr_t)handle;
    int32_t status = decode(q, q->tokens, (int32_t)q->pending);
    q->pending = 0;
    if (status != 0) return status;

    struct llama_sampler *constraint = q->llama_sampler_init_grammar(q->vocab, grammar, "root");
    if (!constraint) return DECODE_FAILED;
    struct llama_sampler *chain = q->llama_sampler_chain_init(q->llama_sampler_chain_default_params());
    q->llama_sampler_chain_add(chain, constraint);
    q->llama_sampler_chain_add(chain, q->llama_sampler_init_greedy());
    struct llama_sampler *greedy = q->llama_sampler_init_greedy();
    size_t used = 0;
    for (;;) {
        // Usually the highest-logit token already satisfies the grammar.
        llama_token token = q->llama_sampler_sample(greedy, q->context, -1);
        llama_token_data candidate = { token, 0.0f, 0.0f };
        llama_token_data_array candidates = { &candidate, 1, -1, false };
        q->llama_sampler_apply(constraint, &candidates);
        if (!isfinite(candidate.logit))
            token = q->llama_sampler_sample(chain, q->context, -1);
        else
            q->llama_sampler_accept(chain, token);

        if (q->llama_vocab_is_eog(q->vocab, token)) {
            status = (int32_t)used;
            break;
        }
        int32_t n = q->llama_token_to_piece(q->vocab, token, (char *)output + used,
                                            (int32_t)(size - used), 0, true);
        if (n < 0 || used + (size_t)n >= size) {
            status = REPLY_TOO_LARGE;
            break;
        }
        used += (size_t)n;
        status = decode(q, &token, 1);
        if (status != 0) break;
    }
    q->llama_sampler_free(greedy);
    q->llama_sampler_free(chain);
    return status;
}
