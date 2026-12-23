#!/bin/bash -e

# The generator, which also builds the project, needs Node.js 24.15 or 26 (or a late 22.22)
nestVersion="12.7"
nestCliVersion="12.1"
nestNodeVersion="24.15"

source "${cosysesPath}/NestJS/install-base.sh"
