# iviau-server-base

Clean, provider-agnostic CUDA + PyTorch + ComfyUI base container image for [iviau-server](https://github.com/iviau-ai-studio/iviau-server) and **[IVIAU AI Studio](https://iviau.org)**.

Designed to power GPU deployments across **RunPod** (Serverless & Pods) as well as future **Vast.ai** and self-hosted GPU servers, without unnecessary interactive notebook bloat (JupyterLab, FileBrowser).

## Default Stack

- **OS / Python:** Ubuntu `24.04` + Python `3.12`
- **CUDA:** `13.0` (`cuda-minimal-build-13-0`, compatible with hosts running CUDA `13.0`–`13.4`)
- **PyTorch:** `2.10.0+cu130` (`torchvision==0.25.0+cu130`, `torchaudio==2.10.0+cu130`)
- **ComfyUI:** `v0.49.3` baked at `/opt/comfyui-baked` (with `ComfyUI-Manager`)
- **Inference / CUDA Wheels:**
  - `triton` (from PyTorch deps)
  - `sageattention==1.0.6`
  - `tensorrt_cu13==10.15.1.29` + `polygraphy==0.49.14`
  - `llama_cpp_python==0.4.11+cu130` (prebuilt wheel from `JamePeng/llama-cpp-python`)
- **Runtime Constraints:** `/opt/comfyui-runtime-constraints.txt` pins `torch`, `torchvision`, and `torchaudio` so downstream `pip install` steps do not accidentally upgrade PyTorch.

## Registries

Published via GitHub Actions (`.github/workflows/docker-publish.yml`) to:
- **GHCR (primary):** `ghcr.io/iviau-ai-studio/iviau-server-base` (also stores `:buildcache`)
- **Docker Hub (fast pull mirror):** `marcoscmonteiro/iviau-server-base`

Required repository/organization secrets & variables:
- `secrets.DOCKERHUB_TOKEN`
- `vars.DOCKERHUB_USERNAME` (optional, defaults to `marcoscmonteiro`)

## Usage in `iviau-server`

```dockerfile
ARG BASE_IMAGE=marcoscmonteiro/iviau-server-base:cu130-pt210
FROM ${BASE_IMAGE}
```

Pass `-c /opt/comfyui-runtime-constraints.txt` when installing custom node requirements so custom nodes cannot overwrite the pinned PyTorch wheel.

## Upgrading PyTorch / CUDA / ComfyUI

Trigger **Actions → Build and Publish Base Image → Run workflow** with custom inputs without modifying `Dockerfile`. Examples:

- **PyTorch `2.14.1+cu130` (keeps CUDA 13.0 host compatibility):**
  - `image_tag`: `cu130-pt214`
  - `extra_tag`: *(empty)*
  - `cuda_apt_dash`: `13-0`
  - `cuda_index`: `cu130`
  - `torch_version`: `2.14.1+cu130`
  - `torchvision_version`: *(matching cu130 version)*
  - `torchaudio_version`: `2.14.1+cu130`
- **CUDA `13.2` + PyTorch `2.15.0+cu132` (requires hosts >= 13.2):**
  - `image_tag`: `cu132-pt215`
  - `cuda_apt_dash`: `13-2`
  - `cuda_index`: `cu132`
  - `torch_version`: `2.15.0+cu132`
  - `llama_cpp_wheel_url`: *(matching cu132 wheel or empty)*

## License

Licensed under the [Apache License, Version 2.0](LICENSE) (`© 2026 Marcos C. Monteiro / IVIAU AI Studio`).
