#!/bin/bash

podman build \
  --mount=type=bind,src=/path/to/host/models,dst=/mnt/gguf,ro=true \
  --build-arg GGUF_MODEL_PATH=/mnt/gguf/my-model-Q4_K_M.gguf \
  --build-arg PGO_WORKLOAD_CMD='/build/llama-zen/build/bin/llama-bench -m "$GGUF_MODEL" -p 512 -n 128 -r 2' \
  -f charismaticllama -t firefly:charismaticllama .
