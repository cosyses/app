#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dataFramework="Reflex"
dataPackage="reflex"
dataVersion="0.12"
dataPythonVersion="3.11"
dataRequirements=""
dataProductionServer="builds the pages at every start"
dataPort="3000"
dataAppFile="app/app.py, or as named in rxconfig.py"
dataRuntime="Bun, which builds the pages (cosyses Bun 1.5)"
dataOrigin="yes"
frameworkName="reflex"
}

checkRuntime()
{
  requireBun 1.4.4
}

writeSettings()
{
  # Part of the built pages, which open their WebSocket there
  setEnvValue REFLEX_API_URL "${origin}"
  setEnvValue REFLEX_USE_SYSTEM_BUN "true"
  setEnvValue REFLEX_TELEMETRY_ENABLED "false"
  setEnvValue REFLEX_CHECK_LATEST_VERSION "false"
  # Otherwise Reflex takes the packages from a mirror of another operator, if that answers faster
  if ! hasEnvValue NPM_CONFIG_REGISTRY; then
    setEnvValue NPM_CONFIG_REGISTRY "https://registry.npmjs.org"
  fi
  # Without it every restart ends the sessions of all visitors
  if ! hasEnvValue REFLEX_SECRET_KEY; then
    setEnvValue REFLEX_SECRET_KEY "$("$(newestPython "${dataPythonVersion}")" -c 'import secrets; print(secrets.token_hex(32))')"
  fi
}

productionCommand()
{
  echo "exec .venv/bin/reflex run --env prod --single-port --backend-host 0.0.0.0 --frontend-port ${port} --backend-port ${port}"
}

# Reloads changes like the mode dev, but on one port and without the development server of Vite
developmentCommand()
{
  echo "exec .venv/bin/reflex run --env preview --backend-host 0.0.0.0 --frontend-port ${port}"
}

source "${cosysesPath}/Python/data/install-base.sh"
