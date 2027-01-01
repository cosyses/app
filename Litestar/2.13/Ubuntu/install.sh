#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Litestar"
serverPythonVersion="3.11"
# Litestar 2.13 uses sniffio without asking for it, older versions of AnyIO brought it along
serverPackages=( "litestar~=2.13.0" "sniffio~=1.3" "uvicorn[standard]>=0.58" )
serverPath="${cosysesPath}/Litestar"
serverModule="main:app"
serverProductionCommand="uvicorn MODULE --host 0.0.0.0 --port PORT --workers 2"
serverDevelopmentCommand="uvicorn MODULE --host 0.0.0.0 --port PORT --reload"
serverRunner="Uvicorn"
frameworkName="litestar"
frameworkPort="8000"
frameworkOutdated="Litestar 2.13"
}

source "${cosysesPath}/Python/server-base.sh"
