#!/bin/bash -e

# Installs the GLiNER Python library with the CPU build of PyTorch (no CUDA libraries) into its own virtual
# environment at /opt/gliner/<version> and creates /usr/local/bin/gliner-python to run Python in it.
# Set by the version's wrapper: glinerVersion (e.g. 0.2.30), glinerTorchVersion (e.g. 2.15.0),
# glinerTransformersVersion (e.g. 4.57.6; transformers 5 reads the tokenizer of the multilingual mDeBERTa models as a
# tiktoken file and fails) and glinerProtobufVersion (needed to convert the SentencePiece tokenizers of those models).

if [[ -z "${glinerVersion}" ]] || [[ -z "${glinerTorchVersion}" ]] || [[ -z "${glinerTransformersVersion}" ]] || \
   [[ -z "${glinerProtobufVersion}" ]]; then
  >&2 echo "No GLiNER, PyTorch, Transformers and protobuf version set!"
  exit 1
fi

installPath="/opt/gliner/${glinerVersion}"

install-package ca-certificates
install-package python3
install-package python3-venv

if [[ -x "${installPath}/bin/python" ]] && \
   "${installPath}/bin/python" -c "import importlib.metadata as m; exit(m.version('gliner') != '${glinerVersion}' or \
     m.version('transformers') != '${glinerTransformersVersion}' or m.version('protobuf') != '${glinerProtobufVersion}')" 2>/dev/null; then
  echo "GLiNER ${glinerVersion} already installed at: ${installPath}"
else
  echo "Creating Python environment at: ${installPath}"
  rm -rf "${installPath}"
  mkdir -p "$(dirname "${installPath}")"
  python3 -m venv "${installPath}"
  echo "Installing PyTorch ${glinerTorchVersion} (CPU)"
  "${installPath}/bin/pip" install --no-cache-dir --quiet --index-url https://download.pytorch.org/whl/cpu \
    "torch==${glinerTorchVersion}"
  echo "Installing GLiNER ${glinerVersion} with Transformers ${glinerTransformersVersion}"
  "${installPath}/bin/pip" install --no-cache-dir --quiet "gliner==${glinerVersion}" \
    "transformers==${glinerTransformersVersion}" "protobuf==${glinerProtobufVersion}"
fi

# A wrapper instead of a link: Python only finds its environment (pyvenv.cfg) next to the path it was started with
echo "Creating Python of the environment at: /usr/local/bin/gliner-python"
cat <<EOF > /usr/local/bin/gliner-python
#!/usr/bin/env bash
exec $(printf '%q' "${installPath}/bin/python") "\$@"
EOF
chmod +x /usr/local/bin/gliner-python

gliner-python -c "import importlib.metadata as m; print('GLiNER', m.version('gliner'), 'with PyTorch', m.version('torch'), 'and Transformers', m.version('transformers'))"
