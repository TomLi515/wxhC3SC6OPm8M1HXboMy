# ---- Base image ----
    FROM python:3.10-slim

    # ---- Env defaults & HF robustness ----
    ENV PIP_NO_CACHE_DIR=1 \
        PYTHONDONTWRITEBYTECODE=1 \
        HF_HUB_TIMEOUT=60 \
        HF_HUB_ENABLE_HF_TRANSFER=1 \
        HF_HOME=/root/.cache/huggingface \
        JUPYTER_TOKEN=pe \
        OPENAI_API_KEY=""
    
    WORKDIR /workspace
    
    # ---- System deps ----
    RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential git curl ca-certificates tini && \
        rm -rf /var/lib/apt/lists/*
    
    # ---- Python deps ----
    RUN python -m pip install --upgrade pip && \
        pip install openai datasets pandas python-dotenv jupyterlab papermill nbconvert
    
    # ---- Copy repo into image ----
    COPY . /workspace
    
    # ---- Expose Jupyter ----
    EXPOSE 8888
    
    # ---- Outputs dir for headless artifacts ----
    RUN mkdir -p /outputs
    
    # ---- Entry script (MODE=lab | run) ----
    RUN printf '%s\n' \
    '#!/usr/bin/env bash' \
    'set -euo pipefail' \
    'if [[ "${MODE:-lab}" == "lab" ]]; then' \
    '  echo "[info] Starting Jupyter Lab on 0.0.0.0:8888 (token: $JUPYTER_TOKEN)"' \
    '  exec python -m jupyterlab --ServerApp.token="$JUPYTER_TOKEN" --ServerApp.password="" --ServerApp.allow_origin="*" --ServerApp.ip=0.0.0.0 --ServerApp.port=8888 --ServerApp.allow_remote_access=True --NotebookApp.default_url="/lab"' \
    'else' \
    '  echo "[info] Headless run mode: executing notebook with papermill"' \
    '  if [[ ! -f "PE_GSM8K.ipynb" ]]; then echo "[error] notebook not found: PE_GSM8K.ipynb"; exit 1; fi' \
    '  # IMPORTANT: provide OPENAI_API_KEY via -e OPENAI_API_KEY=...' \
    '  papermill PE_GSM8K.ipynb /outputs/run.ipynb' \
    '  jupyter nbconvert --to html /outputs/run.ipynb --output /outputs/run.html' \
    '  ls -lh /outputs' \
    'fi' > /usr/local/bin/start.sh && chmod +x /usr/local/bin/start.sh
    
    ENTRYPOINT ["/usr/bin/tini","--"]
    CMD ["/usr/local/bin/start.sh"]
    