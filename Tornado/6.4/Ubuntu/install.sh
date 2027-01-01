#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Tornado"
serverPythonVersion="3.11"
serverPackages=( "tornado~=6.4.2" )
serverPath="${cosysesPath}/Tornado"
serverModule="main"
serverModuleNote="Runs with the options --port and --debug (in development), defined with tornado.options"
serverProductionCommand="python -m MODULE --port=PORT"
# Without tornado.autoreload the server ends after a syntax error
serverDevelopmentCommand="python -m tornado.autoreload -m MODULE -- --port=PORT --debug"
serverRunner="its own server"
frameworkName="tornado"
frameworkPort="8888"
frameworkOutdated="Tornado 6.4"
}

source "${cosysesPath}/Python/server-base.sh"
