#!/bin/bash -e

# sirv, a small server for static files, is installed with npm, Node.js has to be installed first
cosyses --applicationName Node.js --applicationScript tool.sh --packageName sirv-cli --packageVersion "~3.0.0" --binaryNames sirv
