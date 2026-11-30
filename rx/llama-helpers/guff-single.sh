#!/bin/bash

podman build \
  --mount=type=bind,src=/path/to/host/model.gguf,dst=/mnt/gguf/model.gguf,ro=true \
  -f charismaticllama -t firefly:charismaticllama .
