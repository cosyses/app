#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Sets up an HTTP service for GLiNER (installed with: cosyses GLiNER) that finds the passages of a text matching freely
chosen labels, e.g. software or technology. Installs FastAPI and uvicorn into the GLiNER environment, writes the service
to /usr/local/lib/gliner-server/server.py and the start script /usr/local/bin/gliner-server-start, and in containers of
the cosyses images the start and stop scripts in /usr/local/lib/start and /usr/local/lib/stop, so the service starts
with the container and its output appears in the container log. Run it again with other options to change the
configuration.

The model is downloaded from Hugging Face on the first start into the model path, which should be a volume in
containers. Long texts are split at sentence ends into pieces the model can read at once. The variables GLINER_MODEL,
GLINER_THRESHOLD, GLINER_THREADS and GLINER_API_KEY override the options when the container or server starts.

  GET  /health   {"status": "ok", "model": "<model>"}
  POST /extract  {"text": "...", "labels": ["software", ...], "threshold": 0.5, "multiLabel": false}
                 -> {"entities": [{"text": "SAP", "label": "software", "score": 0.93, "start": 16, "end": 19}, ...]}

OPTIONS:
  --help         Show this message
  --model        Model from Hugging Face, default: urchade/gliner_multi-v2.1
  --modelPath    Directory for models downloaded from Hugging Face, default: /var/lib/gliner
  --bindAddress  Bind address, default: 127.0.0.1
  --port         Port, default: 8000
  --threshold    Default minimum score of an entity (0 to 1), default: 0.5
  --threads      Number of CPU threads, default: chosen by PyTorch
  --apiKey       API key the clients have to send as "Authorization: Bearer <key>", default: none

Example: ${scriptFileName} --bindAddress 0.0.0.0 --port 8000
EOF
}

model=
modelPath=
bindAddress=
port=
threshold=
threads=
apiKey=

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${model}" ]]; then
  model="urchade/gliner_multi-v2.1"
fi

if [[ -z "${modelPath}" ]]; then
  modelPath="/var/lib/gliner"
fi

if [[ -z "${bindAddress}" ]]; then
  bindAddress="127.0.0.1"
fi

if [[ -z "${port}" ]]; then
  port="8000"
fi

if [[ -z "${threshold}" ]]; then
  threshold="0.5"
fi

if [[ ! -x /usr/local/bin/gliner-python ]]; then
  >&2 echo "GLiNER not found, install it first with: cosyses GLiNER"
  exit 1
fi

glinerFastApiVersion="0.165.2"
glinerUvicornVersion="0.56.0"

echo "Installing FastAPI ${glinerFastApiVersion} and uvicorn ${glinerUvicornVersion} into the GLiNER environment"
gliner-python -m pip install --no-cache-dir --quiet "fastapi==${glinerFastApiVersion}" "uvicorn==${glinerUvicornVersion}"

echo "Creating model path: ${modelPath}"
mkdir -p "${modelPath}"

echo "Creating service at: /usr/local/lib/gliner-server/server.py"
mkdir -p /usr/local/lib/gliner-server
cat <<'EOF' > /usr/local/lib/gliner-server/server.py
# Written by: cosyses GLiNER server.sh
import os
import re

import torch
from fastapi import Depends, FastAPI, Header, HTTPException
from gliner import GLiNER
from pydantic import BaseModel, Field

MODEL = os.environ["GLINER_MODEL"]
THRESHOLD = float(os.environ.get("GLINER_THRESHOLD", "0.5"))
THREADS = int(os.environ.get("GLINER_THREADS") or 0)
API_KEY = os.environ.get("GLINER_API_KEY", "")

if THREADS > 0:
    torch.set_num_threads(THREADS)

model = GLiNER.from_pretrained(MODEL)
model.eval()

# The model reads at most max_len words at once (punctuation counts as a word) and ignores the rest
MAX_WORDS = int(getattr(model.config, "max_len", 384) * 0.9)
WORD = re.compile(r"\w+(?:[-_]\w+)*|\S")
SEGMENT = re.compile(r".+?(?:[.!?](?=\s)|\n|$)", re.S)


def chunks(text):
    """Pieces of the text with at most MAX_WORDS words, split at line breaks and sentence ends, with their offset."""
    start, end, words = None, 0, 0
    for segment in SEGMENT.finditer(text):
        segmentWords = list(WORD.finditer(segment.group()))
        if not segmentWords:
            continue
        if start is not None and words + len(segmentWords) > MAX_WORDS:
            yield start, text[start:end]
            start, words = None, 0
        if len(segmentWords) > MAX_WORDS:
            for index in range(0, len(segmentWords), MAX_WORDS):
                part = segmentWords[index:index + MAX_WORDS]
                partStart, partEnd = segment.start() + part[0].start(), segment.start() + part[-1].end()
                yield partStart, text[partStart:partEnd]
            continue
        if start is None:
            start = segment.start()
        end, words = segment.end(), words + len(segmentWords)
    if start is not None:
        yield start, text[start:end]


def checkApiKey(authorization: str = Header(default="")):
    if API_KEY and authorization != f"Bearer {API_KEY}":
        raise HTTPException(status_code=401, detail="Invalid API key")


class ExtractRequest(BaseModel):
    text: str
    labels: list[str] = Field(min_length=1)
    threshold: float | None = Field(default=None, ge=0, le=1)
    multiLabel: bool = False


app = FastAPI(title="GLiNER")


@app.get("/health")
def health():
    return {"status": "ok", "model": MODEL}


@app.post("/extract", dependencies=[Depends(checkApiKey)])
def extract(request: ExtractRequest):
    threshold = THRESHOLD if request.threshold is None else request.threshold
    entities = []
    with torch.inference_mode():
        for offset, chunk in chunks(request.text):
            for entity in model.predict_entities(chunk, request.labels, threshold=threshold,
                                                 flat_ner=not request.multiLabel, multi_label=request.multiLabel):
                entities.append({
                    "text": entity["text"],
                    "label": entity["label"],
                    "score": round(float(entity["score"]), 4),
                    "start": offset + entity["start"],
                    "end": offset + entity["end"],
                })
    return {"entities": entities}
EOF

echo "Creating start script at: /usr/local/bin/gliner-server-start"
cat <<EOF > /usr/local/bin/gliner-server-start
#!/usr/bin/env bash
# Written by: cosyses GLiNER server.sh
export HF_HOME=$(printf '%q' "${modelPath}")
export HF_HUB_DISABLE_TELEMETRY=1
export GLINER_MODEL=\${GLINER_MODEL:-$(printf '%q' "${model}")}
export GLINER_THRESHOLD=\${GLINER_THRESHOLD:-$(printf '%q' "${threshold}")}
export GLINER_THREADS=\${GLINER_THREADS:-$(printf '%q' "${threads}")}
export GLINER_API_KEY=\${GLINER_API_KEY:-$(printf '%q' "${apiKey}")}
exec /usr/local/bin/gliner-python -m uvicorn --app-dir /usr/local/lib/gliner-server server:app \\
  --host $(printf '%q' "${bindAddress}") --port $(printf '%q' "${port}") --no-access-log "\$@"
EOF
chmod 0700 /usr/local/bin/gliner-server-start

if [[ -d /usr/local/lib/start/ ]]; then
  echo "Creating start script at: /usr/local/lib/start/50-gliner-server.sh"
  cat <<EOF > /usr/local/lib/start/50-gliner-server.sh
#!/usr/bin/env bash
echo "Starting GLiNER server"
touch /usr/local/lib/start/container.out
nohup /usr/local/bin/gliner-server-start >> /usr/local/lib/start/container.out 2>&1 &
echo "\$!" > /var/run/gliner-server.pid
EOF
  chmod +x /usr/local/lib/start/50-gliner-server.sh
fi

if [[ -d /usr/local/lib/stop/ ]]; then
  echo "Creating stop script at: /usr/local/lib/stop/50-gliner-server.sh"
  cat <<EOF > /usr/local/lib/stop/50-gliner-server.sh
#!/usr/bin/env bash
echo "Stopping GLiNER server"
if [[ -f /var/run/gliner-server.pid ]]; then
  pid=\$(cat /var/run/gliner-server.pid)
  kill -15 "\${pid}" 2>/dev/null || true
  while kill -0 "\${pid}" 2>/dev/null; do sleep 1; done
  rm -f /var/run/gliner-server.pid
fi
EOF
  chmod +x /usr/local/lib/stop/50-gliner-server.sh
fi

if [[ ! -d /usr/local/lib/start/ ]]; then
  echo "Start the server with: gliner-server-start"
fi
