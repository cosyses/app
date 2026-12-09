#!/bin/bash -e

# The Docker repository keeps all previous versions, so these stay installable
dockerVersion="5:29.9"
containerdVersion="2.4"
buildxVersion="0.38"
composeVersion="5.7"

source "${cosysesPath}/Docker/Ubuntu/install-base.sh"
