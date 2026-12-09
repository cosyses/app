#!/bin/bash -e

# The Docker repository keeps all previous versions, so these stay installable
dockerVersion="5:29.10"
containerdVersion="2.4"
buildxVersion="0.39"
composeVersion="5.8"

source "${cosysesPath}/Docker/Ubuntu/install-base.sh"
