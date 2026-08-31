ARG VLLM_VERSION=0.26.1rc1.dev1024

FROM nvidia/cuda:13.0.2-base-ubuntu24.04

ARG VLLM_VERSION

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
    && rm -rf /var/lib/apt/lists/* \
    && python3 -m venv /opt/venv \
    && pip install --no-cache-dir --upgrade pip \
    && pip install --no-cache-dir \
        --extra-index-url https://wheels.vllm.ai/nightly \
        "vllm==${VLLM_VERSION}" \
        hf_transfer

WORKDIR /app

CMD ["vllm", "--help"]