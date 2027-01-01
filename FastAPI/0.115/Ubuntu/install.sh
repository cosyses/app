#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
fastapiVersion="0.115"
fastapiPythonVersion="3.10"
fastapiTestPackage="httpx~=0.28"
# It asks for an older Starlette with known vulnerabilities
frameworkOutdated="FastAPI 0.115"
}

source "${cosysesPath}/FastAPI/install-base.sh"
