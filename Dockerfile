ARG CUDA_IMAGE=nvidia/cuda:13.3.0-runtime-ubuntu24.04@sha256:789e629e49401647e22b7054ae9c6c4f6427dba68010ba428deb4cc6b063676e
FROM ${CUDA_IMAGE} AS base

ARG SOURCE_COMMIT
ARG RUNTIME_UID=1000
ARG RUNTIME_GID=1000

LABEL org.opencontainers.image.source="https://github.com/ramudaderuta/ComfyUI"
LABEL org.opencontainers.image.revision="${SOURCE_COMMIT}"
LABEL org.opencontainers.image.cuda="13.3.0-runtime-ubuntu24.04@sha256:789e629e49401647e22b7054ae9c6c4f6427dba68010ba428deb4cc6b063676e"

ENV DEBIAN_FRONTEND=noninteractive \
    UV_PYTHON_INSTALL_DIR=/opt/uv-python \
    PATH=/opt/python/bin:/usr/local/bin:${PATH} \
    LD_LIBRARY_PATH=/opt/python/lib \
    COMFY_SOURCE_COMMIT=${SOURCE_COMMIT} \
    COMFY_CUDA_IMAGE=13.3.0-runtime-ubuntu24.04@sha256:789e629e49401647e22b7054ae9c6c4f6427dba68010ba428deb4cc6b063676e \
    PIP_CONSTRAINT=/config/core-constraints.txt \
    UV_CONSTRAINT=/config/core-constraints.txt

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git libx11-6 libxext6 libxrender1 cuda-cupti-13-3 libcudnn9-cuda-13 libcusparselt0-cuda-13 \
    && rm -rf /var/lib/apt/lists/*

RUN apt-get update \
    && apt-get install -y --no-install-recommends gcc libc6-dev \
    && printf '%s\n' 'int iJIT_NotifyEvent() { return 0; }' 'int iJIT_IsProfilingActive() { return 0; }' 'int iJIT_GetNewMethodID() { return 0; }' 'int iJIT_Method_Load() { return 0; }' 'int iJIT_Method_Enter() { return 0; }' 'int iJIT_Method_Leave() { return 0; }' 'int iJIT_ThreadName() { return 0; }' 'int iJIT_ThreadIgnore() { return 0; }' 'int iJIT_SetPaused() { return 0; }' 'int iJIT_Resume() { return 0; }' 'int iJIT_Pause() { return 0; }' | gcc -shared -fPIC -x c -o /opt/ittnotify.so - \
    && apt-get purge -y --auto-remove gcc libc6-dev \
    && rm -rf /var/lib/apt/lists/*

ENV LD_PRELOAD=/opt/ittnotify.so

RUN curl -fsSL https://astral.sh/uv/0.11.29/install.sh | UV_UNMANAGED_INSTALL=/usr/local/bin sh \
    && uv --version \
    && uv python install 3.13.11 \
    && uv venv --seed --python 3.13.11 /opt/python \
    && /opt/python/bin/python --version

COPY wheels/ /opt/wheels/
COPY config/core-constraints.txt /config/core-constraints.txt

RUN uv pip install --python /opt/python/bin/python \
        /opt/wheels/torch-2.14.0a0.post20260719-cp313-cp313-linux_x86_64.whl \
        /opt/wheels/torchvision-0.29.0a0.post20260719-cp313-cp313-linux_x86_64.whl \
        /opt/wheels/torchaudio-2.11.0a0.post20260719-cp313-cp313-linux_x86_64.whl \
        /opt/wheels/pytorch_triton-3.8.0+git694c0c3b.post20260719-cp313-cp313-linux_x86_64.whl \
    && uv pip install --python /opt/python/bin/python -r /opt/wheels/requirements-runtime.txt \
    && ln -s libmkl_intel_lp64.so.3 /opt/python/lib/libmkl_intel_lp64.so \
    && ln -s libmkl_intel_thread.so.3 /opt/python/lib/libmkl_intel_thread.so \
    && ln -s libmkl_core.so.3 /opt/python/lib/libmkl_core.so \
    && ln -s libiomp5.so /opt/python/lib/libomp.so.5

COPY src/ /opt/comfyui/
RUN uv pip install --python /opt/python/bin/python -r /opt/comfyui/requirements.txt -r /opt/comfyui/manager_requirements.txt \
    && /opt/python/bin/python -m pip check

COPY scripts/entrypoint.sh /usr/local/bin/comfyui-entrypoint
RUN chmod 0755 /usr/local/bin/comfyui-entrypoint

WORKDIR /opt/comfyui
USER ${RUNTIME_UID}:${RUNTIME_GID}
ENTRYPOINT ["/usr/local/bin/comfyui-entrypoint"]

FROM base AS sage3
USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends gcc libc6-dev \
    && rm -rf /var/lib/apt/lists/* \
    && uv pip install --python /opt/python/bin/python /opt/wheels/sageattn3-1.0.0-cp313-cp313-linux_x86_64.whl \
    && /opt/python/bin/python -m pip check
USER ${RUNTIME_UID}:${RUNTIME_GID}
