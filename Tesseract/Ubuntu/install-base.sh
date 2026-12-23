#!/bin/bash -e

scriptFileName="${BASH_SOURCE[0]}"
if [[ -L "${scriptFileName}" ]] && [[ -x "$(command -v readlink)" ]]; then
  scriptFileName=$(readlink -f "${scriptFileName}")
fi

usage()
{
cat >&2 << EOF

usage: ${scriptFileName} options

Installs the text recognition (OCR) Tesseract with its language data.

OPTIONS:
  --help       Show this message
  --languages  Languages as Tesseract names them, separated by comma, default: deu,eng

Example: ${scriptFileName} --languages deu,eng,fra
EOF
}

if [[ -z "${cosysesPath}" ]]; then
  >&2 echo "No cosyses path exported!"
  echo ""
  exit 1
fi

# Set by the version specific install.sh which sources this script
if [[ -z "${tesseractVersion}" ]]; then
  >&2 echo "No Tesseract version specified!"
  echo ""
  exit 1
fi

languages=
source "${cosysesPath}/prepare-parameters.sh"

if [[ -z "${languages}" ]]; then
  languages="deu,eng"
fi

install-package tesseract-ocr "${tesseractVersion}"

IFS=',' read -r -a languageList <<< "${languages}"
for language in "${languageList[@]}"; do
  # Package names use a dash where Tesseract's language names have an underscore (chi_sim: tesseract-ocr-chi-sim)
  install-package "tesseract-ocr-${language//_/-}"
done
