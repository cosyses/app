#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="aiohttp"
serverPythonVersion="3.13"
frameworkPythonVersion="3.13"
serverPackages=( "aiohttp~=3.11.18" "gunicorn>=27.0,<28" "watchfiles~=1.2" )
serverPath="${cosysesPath}/aiohttp"
serverModule="main:app"
serverProductionCommand="gunicorn MODULE --worker-class aiohttp.GunicornWebWorker --bind 0.0.0.0:PORT --workers 2"
# With the worker of aiohttp, --reload of Gunicorn ends the server after a syntax error
serverDevelopmentCommand="watchfiles --filter python '.venv/bin/gunicorn MODULE --worker-class aiohttp.GunicornWebWorker --bind 0.0.0.0:PORT' ."
serverRunner="Gunicorn"
frameworkName="aiohttp"
frameworkPort="8080"
frameworkOutdated="aiohttp 3.11"
}

source "${cosysesPath}/Python/server-base.sh"
