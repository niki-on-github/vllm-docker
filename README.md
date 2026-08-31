# vllm-docker

Generic, pinned **vLLM** container image for NVIDIA CUDA 13.0. Built for serving
Qwen3.8-27B on a single **CMP 170HX 64GB**, but usable for any vLLM workload.

The Qwen-specific launch recipe is **not** baked into this image — it is
delivered as a Kubernetes ConfigMap in the
[`nixos-2xp40`](https://github.com/niki-on-github/nixos-2xp40) flux repo
(`kubernetes/gpu/vllm-qwen38`), so the image stays model-agnostic.

## Pin

| Component | Value |
|---|---|
| vLLM wheel | `0.26.1rc1.dev1024` (resolves to commit-pinned `0.26.1rc1.dev1024+g1fe3a1571` on `wheels.vllm.ai/nightly`) |
| torch | `2.13.0+cu130` (pulled by the wheel) |
| Base image | `nvidia/cuda:13.0.2-base-ubuntu24.04` |
| Reference recipe | `ahnguyen17/cmp-170hx-vllm`, nightly branch |

The nightly index is a moving target — the build is pinned to one commit and
**never auto-bumped**. `VLLM_VERSION` is the single source of truth.

## Images

GitHub Actions (`/.github/workflows/build.yaml`) builds and pushes to GHCR on:

- push to `main` → `ghcr.io/niki-on-github/vllm-docker:<vllm-version>` + `:latest`
- git tag `v<vllm-version>` → `ghcr.io/niki-on-github/vllm-docker:<vllm-version>`
  (e.g. `git tag v0.26.1rc1.dev1024 && git push --tags`)

The image tag is **the vLLM version** (PEP 440 local version `+g<sha>` is
sanitized to `-` because `+` is invalid in Docker tags).

## Bumping the pin

1. Find the new commit-pinned nightly on <https://wheels.vllm.ai/nightly>.
2. Update `VLLM_VERSION` (the public version part, e.g. `0.26.1rc1.dev1025`).
3. Push to `main` (builds `:latest` + the version tag), and/or mint a release
   tag `v<version>`.

Do **not** bump past the validated commit without re-running the
benchmark/verification from the reference recipe.

## Running

The image is generic — override the command/args, or pass serve flags:

```bash
docker run --gpus all --ipc=host \
  -e MODEL_PATH=/models/Qwen3.8-27B \
  -e API_KEY=secret \
  -p 8012:8012 \
  ghcr.io/niki-on-github/vllm-docker:0.26.1rc1.dev1024 \
  serve /models/Qwen3.8-27B --served-model-name qwen3.8-27b --port 8012
```

In Kubernetes the pod mounts a ConfigMap `serve.sh` (the exact
Qwen3.8-27B + MTP + prefix-caching recipe) and runs `/bin/bash /app/serve.sh`;
see the `vllm-qwen38` app in `nixos-2xp40`.

Health: `GET /health` on the serve port.

## Runtime notes (Qwen3.8 on CMP 170HX)

- Driver 610.x required (recipe validated on 610.43.03). Runs under the k8s
  NVIDIA runtime with `runtimeClassName: nvidia`.
- Hynix-memory 64GB variant only. Samsung-memory cards wedge (Xid 79) under
  the Marlin kernels this recipe uses.
- Do **not** raise `--max-num-batched-tokens` above 8192 (GDN prefill
  intermediates OOM and wedge the card; reboot-only recovery).
- The flag trio `--async-scheduling --max-num-batched-tokens 8192
  --max-num-scheduled-tokens 8192` is required for prefix caching to actually
  hit (otherwise it silently runs at 0.0%).
- If flashinfer JIT fails at startup on the slim base image (missing
  `curand.h`), symlink the header from the pip `nvidia` cu13 package into
  `/usr/local/cuda/include` and clear the flashinfer JIT cache — same fix as
  PixelML/Qwen3.8-27B-CMP-170HX.