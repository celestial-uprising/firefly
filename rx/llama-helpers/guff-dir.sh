#!/bin/bash
podman build \
  --mount=type=bind,src=/path/to/host/models,dst=/mnt/gguf,ro=true \
  -f charismaticllama -t firefly:charismaticllama .
