# iviau-server-base — Clean CUDA + PyTorch + ComfyUI base image for iviau-server (IVIAU AI Studio)
# Default target: Ubuntu 24.04 + Python 3.12 + CUDA 13.0 + PyTorch 2.10.0+cu130 + ComfyUI v0.49.3
FROM ubuntu:24.04

ARG CUDA_APT_DASH="13-0"
ARG CUDA_INDEX="cu130"
ARG TORCH_VERSION="2.10.0+cu130"
ARG TORCHVISION_VERSION="0.25.0+cu130"
ARG TORCHAUDIO_VERSION="2.10.0+cu130"
ARG COMFYUI_REF="v0.49.3"
ARG TENSORRT_SPEC="tensorrt_cu13==10.15.1.29"
ARG POLYGRAPHY_SPEC="polygraphy==0.49.14"
ARG SAGEATTENTION_SPEC="sageattention==1.0.6"
ARG LLAMA_CPP_WHEEL_URL="https://github.com/JamePeng/llama-cpp-python/releases/download/v0.4.11-cu130-linux-20261219/llama_cpp_python-0.4.11%2Bcu130-cp312-cp312-linux_x86_64.whl"
ARG INSTALL_COMFYUI_MANAGER="true"

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    PIP_BREAK_SYSTEM_PACKAGES=1 \
    IMAGEIO_FFMPEG_EXE=/usr/bin/ffmpeg \
    VENV_SUFFIX="${CUDA_INDEX}" \
    PATH="/usr/local/cuda/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
    LD_LIBRARY_PATH="/usr/local/cuda/lib64" \
    NVIDIA_REQUIRE_CUDA="" \
    NVIDIA_DISABLE_REQUIRE=true \
    NVIDIA_VISIBLE_DEVICES=all \
    NVIDIA_DRIVER_CAPABILITIES=all

# ──────────────────────────────────────────────────────────────────────────────
# 1. System packages + Python 3.12 + CUDA minimal build
# ──────────────────────────────────────────────────────────────────────────────
RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        git \
        python3.12 \
        python3.12-venv \
        python3.12-dev \
        build-essential \
        libssl-dev \
        wget \
        gnupg \
        xz-utils \
        openssh-client \
        openssh-server \
        nano \
        curl \
        htop \
        tmux \
        ca-certificates \
        less \
        net-tools \
        iputils-ping \
        procps \
        openssl \
        ffmpeg \
        rsync && \
    wget -q https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2404/x86_64/cuda-keyring_1.1-1_all.deb -O /tmp/cuda-keyring.deb && \
    dpkg -i /tmp/cuda-keyring.deb && \
    rm -f /tmp/cuda-keyring.deb && \
    apt-get update && \
    apt-get install -y --no-install-recommends "cuda-minimal-build-${CUDA_APT_DASH}" && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /tmp/* && \
    rm -f /usr/lib/python3.12/EXTERNALLY-MANAGED && \
    update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.12 1 && \
    update-alternatives --set python3 /usr/bin/python3.12 && \
    curl -fsSL https://bootstrap.pypa.io/get-pip.py | python3 - --no-cache-dir && \
    python3 -m pip install --no-cache-dir --upgrade setuptools wheel

# ──────────────────────────────────────────────────────────────────────────────
# 2. SSH setup (used by Pod mode)
# ──────────────────────────────────────────────────────────────────────────────
RUN sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin yes/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config && \
    mkdir -p /run/sshd && \
    rm -f /etc/ssh/ssh_host_*

# ──────────────────────────────────────────────────────────────────────────────
# 3. Runtime constraints + PyTorch (${CUDA_INDEX})
# ──────────────────────────────────────────────────────────────────────────────
RUN printf "torch==%s\ntorchvision==%s\ntorchaudio==%s\n" \
        "${TORCH_VERSION}" "${TORCHVISION_VERSION}" "${TORCHAUDIO_VERSION}" \
        > /opt/comfyui-runtime-constraints.txt && \
    pip install --no-cache-dir \
        "torch==${TORCH_VERSION}" \
        "torchvision==${TORCHVISION_VERSION}" \
        "torchaudio==${TORCHAUDIO_VERSION}" \
        --index-url "https://download.pytorch.org/whl/${CUDA_INDEX}"

# ──────────────────────────────────────────────────────────────────────────────
# 4. ComfyUI baked + Manager + CUDA/Inference wheels
# ──────────────────────────────────────────────────────────────────────────────
RUN git clone --depth 1 --branch "${COMFYUI_REF}" https://github.com/comfyanonymous/ComfyUI.git /opt/comfyui-baked && \
    pip install --no-cache-dir -c /opt/comfyui-runtime-constraints.txt -r /opt/comfyui-baked/requirements.txt && \
    if [ "${INSTALL_COMFYUI_MANAGER}" = "true" ]; then \
        if [ -f /opt/comfyui-baked/manager_requirements.txt ]; then \
            pip install --no-cache-dir -c /opt/comfyui-runtime-constraints.txt -r /opt/comfyui-baked/manager_requirements.txt; \
        fi; \
        if [ ! -d /opt/comfyui-baked/custom_nodes/ComfyUI-Manager ]; then \
            git clone --depth 1 https://github.com/Comfy-Org/ComfyUI-Manager.git /opt/comfyui-baked/custom_nodes/ComfyUI-Manager; \
            if [ -f /opt/comfyui-baked/custom_nodes/ComfyUI-Manager/requirements.txt ]; then \
                pip install --no-cache-dir -c /opt/comfyui-runtime-constraints.txt -r /opt/comfyui-baked/custom_nodes/ComfyUI-Manager/requirements.txt; \
            fi; \
        fi; \
    fi && \
    pip install --no-cache-dir -c /opt/comfyui-runtime-constraints.txt \
        "${SAGEATTENTION_SPEC}" \
        "${TENSORRT_SPEC}" \
        "${POLYGRAPHY_SPEC}" && \
    if [ -n "${LLAMA_CPP_WHEEL_URL}" ]; then \
        pip install --no-cache-dir -c /opt/comfyui-runtime-constraints.txt "${LLAMA_CPP_WHEEL_URL}"; \
    fi && \
    pip cache purge && \
    rm -rf /root/.cache/pip /tmp/* && \
    python3 -c "import torch, torchvision, torchaudio, triton, sageattention, tensorrt, llama_cpp, comfy_kitchen, comfy_aimdo; print('Base imports OK:', torch.__version__)"

LABEL org.opencontainers.image.title="runpod-forgehub-base" \
      org.opencontainers.image.description="Base image for runpod-forgehub (CUDA ${CUDA_APT_DASH}, PyTorch ${TORCH_VERSION}, ComfyUI ${COMFYUI_REF})"

WORKDIR /opt/comfyui-baked
CMD ["/bin/bash"]
