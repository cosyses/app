#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Litestar"
serverPythonVersion="3.11"
serverPackages=( "litestar~=2.25.0" "uvicorn[standard]>=0.58" )
serverPath="${cosysesPath}/Litestar"
serverModule="main:app"
serverProductionCommand="uvicorn MODULE --host 0.0.0.0 --port PORT --workers 2"
serverDevelopmentCommand="uvicorn MODULE --host 0.0.0.0 --port PORT --reload"
serverRunner="Uvicorn"
frameworkName="litestar"
frameworkPort="8000"
}

source "${cosysesPath}/Python/server-base.sh"
