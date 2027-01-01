#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Sanic"
serverPythonVersion="3.10"
serverPackages=( "sanic~=25.12.0" )
serverPath="${cosysesPath}/Sanic"
serverModule="main:app"
serverProductionCommand="sanic MODULE --host 0.0.0.0 --port PORT --workers 2"
serverDevelopmentCommand="sanic MODULE --host 0.0.0.0 --port PORT --dev"
serverRunner="its own server"
frameworkName="sanic"
frameworkPort="8000"
}

source "${cosysesPath}/Python/server-base.sh"
