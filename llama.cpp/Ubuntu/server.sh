#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Sets up llama-server (installed with: cosyses llama.cpp) to serve a model through its OpenAI-compatible API and chat UI.
Writes the start script /usr/local/bin/llama-server-start with the configured command line, and in containers of the
cosyses images the start and stop scripts in /usr/local/lib/start and /usr/local/lib/stop, so the server starts with the
container and its output appears in the container log. Run it again with other options to change the configuration.

A model from Hugging Face is downloaded on the first start into the model path, which should be a volume in containers.
Every other option of llama-server can be set through its environment variable when the container or server starts,
e.g. LLAMA_ARG_N_PARALLEL=2 or LLAMA_ARG_NO_WEBUI=1 (see: llama-server --help). Options without an environment
variable, such as the default sampling settings, go into LLAMA_SERVER_ARGS, e.g. LLAMA_SERVER_ARGS="--temp 0.2 --top-k 80".

OPTIONS:
  --help              Show this message
  --huggingFaceModel  Model from Hugging Face as <user>/<repository>[:<quantization>], e.g. inclusionAI/Ling-3.0-tiny-GGUF:Q4_K_M
  --model             Path of a GGUF model file (instead of --huggingFaceModel)
  --modelPath         Directory for models downloaded from Hugging Face, default: /var/lib/llama.cpp
  --bindAddress       Bind address, default: 127.0.0.1
  --port              Port, default: 8080
  --contextSize       Context size in tokens, default: the size the model was trained with
  --threads           Number of CPU threads, default: chosen by llama-server
  --apiKey            API key the clients have to send, default: none

Example: ${scriptFileName} --huggingFaceModel inclusionAI/Ling-3.0-tiny-GGUF:Q4_K_M --bindAddress 0.0.0.0 --contextSize 16384
EOF
}

huggingFaceModel=
model=
modelPath=
bindAddress=
port=
contextSize=
threads=
apiKey=

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${huggingFaceModel}" ]] && [[ -z "${model}" ]]; then
  >&2 echo "No model specified (--huggingFaceModel or --model)!"
  echo ""
  exit 1
fi

if [[ -n "${huggingFaceModel}" ]] && [[ -n "${model}" ]]; then
  >&2 echo "Specify either --huggingFaceModel or --model, not both!"
  echo ""
  exit 1
fi

if [[ -z "${modelPath}" ]]; then
  modelPath="/var/lib/llama.cpp"
fi

if [[ -z "${bindAddress}" ]]; then
  bindAddress="127.0.0.1"
fi

if [[ -z "${port}" ]]; then
  port="8080"
fi

if [[ ! -x /usr/local/bin/llama-server ]]; then
  >&2 echo "llama-server not found, install it first with: cosyses llama.cpp"
  exit 1
fi

serverCommand=(/usr/local/bin/llama-server --host "${bindAddress}" --port "${port}")
if [[ -n "${huggingFaceModel}" ]]; then
  serverCommand+=(--hf-repo "${huggingFaceModel}")
else
  serverCommand+=(--model "${model}")
fi
if [[ -n "${contextSize}" ]]; then
  serverCommand+=(--ctx-size "${contextSize}")
fi
if [[ -n "${threads}" ]]; then
  serverCommand+=(--threads "${threads}")
fi
if [[ -n "${apiKey}" ]]; then
  serverCommand+=(--api-key "${apiKey}")
fi

echo "Creating model path: ${modelPath}"
mkdir -p "${modelPath}"

echo "Creating start script at: /usr/local/bin/llama-server-start"
cat <<EOF > /usr/local/bin/llama-server-start
#!/usr/bin/env bash
# Written by: cosyses llama.cpp server.sh
export HF_HUB_CACHE=$(printf '%q' "${modelPath}")
# shellcheck disable=SC2086
exec $(printf '%q ' "${serverCommand[@]}")\${LLAMA_SERVER_ARGS} "\$@"
EOF
chmod 0700 /usr/local/bin/llama-server-start

if [[ -d /usr/local/lib/start/ ]]; then
  echo "Creating start script at: /usr/local/lib/start/50-llama-server.sh"
  cat <<EOF > /usr/local/lib/start/50-llama-server.sh
#!/usr/bin/env bash
echo "Starting llama-server"
touch /usr/local/lib/start/container.out
nohup /usr/local/bin/llama-server-start >> /usr/local/lib/start/container.out 2>&1 &
echo "\$!" > /var/run/llama-server.pid
EOF
  chmod +x /usr/local/lib/start/50-llama-server.sh
fi

if [[ -d /usr/local/lib/stop/ ]]; then
  echo "Creating stop script at: /usr/local/lib/stop/50-llama-server.sh"
  cat <<EOF > /usr/local/lib/stop/50-llama-server.sh
#!/usr/bin/env bash
echo "Stopping llama-server"
if [[ -f /var/run/llama-server.pid ]]; then
  pid=\$(cat /var/run/llama-server.pid)
  kill -15 "\${pid}" 2>/dev/null || true
  while kill -0 "\${pid}" 2>/dev/null; do sleep 1; done
  rm -f /var/run/llama-server.pid
fi
EOF
  chmod +x /usr/local/lib/stop/50-llama-server.sh
fi

if [[ ! -d /usr/local/lib/start/ ]]; then
  echo "Start the server with: llama-server-start"
fi
