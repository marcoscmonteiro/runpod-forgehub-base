# runpod-forgehub-base

Clean, self-maintained CUDA + PyTorch + ComfyUI base image for [runpod-forgehub](https://github.com/marcoscmonteiro/runpod-forgehub), removing the external dependency on `huchukato/comfyui-base:cu130` and stripping unused interactive Pod tools (JupyterLab, FileBrowser).

## Default Stack (Phase 1 — 1:1 Parity)

- **OS / Python:** Ubuntu `24.04` + Python `3.12`
- **CUDA:** `13.0` (`cuda-minimal-build-13-0`, compatible with RunPod hosts `13.0`–`13.4`)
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
- **Docker Hub:** `marcoscmonteiro/runpod-forgehub-base`
- **GHCR:** `ghcr.io/marcoscmonteiro/runpod-forgehub-base` (also stores `:buildcache`)

Required repository secrets/variables (matching `runpod-forgehub`):
- `secrets.DOCKERHUB_TOKEN`
- `vars.DOCKERHUB_USERNAME` (optional, defaults to `marcoscmonteiro`)

## Usage in `runpod-forgehub`

Once built and validated, update `Dockerfile` in `runpod-forgehub`:

```dockerfile
FROM marcoscmonteiro/runpod-forgehub-base:cu130-pt210
```

And pass `-c /opt/comfyui-runtime-constraints.txt` when installing custom node requirements in `runpod-forgehub` so custom nodes cannot overwrite the pinned PyTorch wheel.

## Upgrading PyTorch / CUDA / ComfyUI (Phase 2)

Trigger **Actions → Build and Publish Base Image → Run workflow** with custom inputs without modifying `Dockerfile`. Examples:

- **PyTorch `2.14.1+cu130` (keeps CUDA 13.0 host compatibility):**
  - `image_tag`: `cu130-pt214`
  - `extra_tag`: *(empty)*
  - `cuda_apt_dash`: `13-0`
  - `cuda_index`: `cu130`
  - `torch_version`: `2.14.1+cu130`
  - `torchvision_version`: *(matching cu130 version)*
  - `torchaudio_version`: `2.14.1+cu130`
- **CUDA `13.2` + PyTorch `2.15.0+cu132` (requires RunPod hosts >= 13.2):**
  - `image_tag`: `cu132-pt215`
  - `cuda_apt_dash`: `13-2`
  - `cuda_index`: `cu132`
  - `torch_version`: `2.15.0+cu132`
  - `llama_cpp_wheel_url`: *(matching cu132 wheel or empty)*
