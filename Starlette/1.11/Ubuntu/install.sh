#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Starlette"
serverPythonVersion="3.11"
serverPackages=( "starlette~=1.11.0" "uvicorn[standard]>=0.58" )
serverDemoPackages=( "python-multipart>=0.0.37" )
serverPath="${cosysesPath}/Starlette"
serverModule="main:app"
serverProductionCommand="uvicorn MODULE --host 0.0.0.0 --port PORT --workers 2"
serverDevelopmentCommand="uvicorn MODULE --host 0.0.0.0 --port PORT --reload"
serverRunner="Uvicorn"
frameworkName="starlette"
frameworkPort="8000"
}

source "${cosysesPath}/Python/server-base.sh"
