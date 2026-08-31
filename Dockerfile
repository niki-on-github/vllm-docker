# Pin: vllm nightly commit 1fe3a1571 -> 0.26.1rc1.dev1024+g1fe3a1571
ARG VLLM_VERSION=0.26.1rc1.dev1024
ARG VLLM_WHEEL_URL=https://wheels.vllm.ai/1fe3a1571ac67581478a11743e55a306de1d136f/vllm-0.26.1rc1.dev1024%2Bg1fe3a1571-cp38-abi3-manylinux_2_28_x86_64.whl

FROM nvidia/cuda:13.0.2-base-ubuntu24.04

ARG VLLM_VERSION
ARG VLLM_WHEEL_URL

ENV VIRTUAL_ENV=/opt/venv \
    PATH=/opt/venv/bin:$PATH \
    HF_HUB_ENABLE_HF_TRANSFER=1 \
    HF_HUB_DISABLE_TELEMETRY=1

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        python3 \
        python3-pip \
        python3-venv \
        curl \
        build-essential \
    && rm -rf /var/lib/apt/lists/* \
    && python3 -m venv /opt/venv \
    && pip install --no-cache-dir --upgrade pip \
    && pip install --no-cache-dir \
        --extra-index-url https://download.pytorch.org/whl/cu130 \
        --extra-index-url https://wheels.vllm.ai/nightly \
        "${VLLM_WHEEL_URL}" \
        hf_transfer

WORKDIR /app

CMD ["vllm", "--help"]