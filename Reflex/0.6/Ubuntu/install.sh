#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dataFramework="Reflex"
dataPackage="reflex"
dataVersion="0.6"
dataPythonVersion="3.13"
frameworkPythonVersion="3.13"
# Newer versions of these packages do not work with Reflex 0.6
dataRequirements="sqlmodel==0.0.22\nfastapi<0.116\n"
dataProductionServer="builds the pages at every start"
dataPort="3000"
dataAppFile="app/app.py, or as named in rxconfig.py"
dataRuntime="Bun and Node.js, which build and serve the pages (cosyses Bun 1.5, cosyses Node.js 24.13)"
dataOrigin="yes"
dataOptions="  --backendPort       HTTP port of the part written in Python, which the pages connect to, default: 8000
  --backendOrigin     Address of that part in the browser, needed like --origin, default: the origin with the backend
                      port"
dataProjectSuffix="-0.6"
dataDemoSuffix="-0.6"
frameworkName="reflex"
frameworkOutdated="Reflex 0.6"
}

backendPort=
backendOrigin=

checkRuntime()
{
  requireBun 1.1.29
  requireNode 18.18
}

writeSettings()
{
  if [[ -z "${backendOrigin}" ]]; then
    backendOrigin="${origin}"
    if [[ "${backendOrigin}" =~ :[0-9]+$ ]]; then
      backendOrigin="${backendOrigin%:*}"
    fi
    backendOrigin+=":${backendPort:-8000}"
  fi
  # Part of the built pages, which open their WebSocket there
  setEnvValue API_URL "${backendOrigin}"
  # The address of the pages, the only one that may connect (see rxconfig.py)
  setEnvValue DEPLOY_URL "${origin}"
  setEnvValue REFLEX_USE_SYSTEM_BUN "true"
  # It asks the Bun at this path for its version, not the one it uses
  setEnvValue BUN_PATH "$(command -v bun)"
  setEnvValue REFLEX_USE_SYSTEM_NODE "true"
  setEnvValue TELEMETRY_ENABLED "false"
  setEnvValue REFLEX_CHECK_LATEST_VERSION "false"
  # Otherwise Reflex takes the packages from a mirror of another operator, if that answers faster
  if ! hasEnvValue NPM_CONFIG_REGISTRY; then
    setEnvValue NPM_CONFIG_REGISTRY "https://registry.npmjs.org"
  fi
}

reflexCommand()
{
  # It starts the server of its backend (gunicorn) by name
  echo "export PATH=\"\${PWD}/.venv/bin:\${PATH}\"; exec .venv/bin/reflex run --backend-host 0.0.0.0 --frontend-port ${port} --backend-port ${backendPort:-8000}"
}

productionCommand()
{
  echo "$(reflexCommand) --env prod"
}

developmentCommand()
{
  echo "$(reflexCommand) --env dev"
}

source "${cosysesPath}/Python/data/install-base.sh"
