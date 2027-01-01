#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Falcon"
serverPythonVersion="3.10"
serverPackages=( "falcon~=4.0.2" "gunicorn>=27.0,<28" )
serverPath="${cosysesPath}/Falcon"
serverModule="main:app"
serverProductionCommand="gunicorn MODULE --bind 0.0.0.0:PORT --workers 2"
serverDevelopmentCommand="gunicorn MODULE --bind 0.0.0.0:PORT --reload"
serverRunner="Gunicorn"
frameworkName="falcon"
frameworkPort="8000"
}

source "${cosysesPath}/Python/server-base.sh"
