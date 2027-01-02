#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dataFramework="Reflex"
# Until version 0.2 its package was Pynecone
dataPackage="pynecone"
dataVersion="0.1"
dataPythonVersion="3.11"
frameworkPythonVersion="3.11"
dataRequirements="click<8.2\n"
dataProductionServer="builds the pages at every start"
dataPort="3000"
dataAppFile="app/app.py, or as named in pcconfig.py"
dataRuntime="Node.js, which builds and serves the pages (cosyses Node.js 24.13)"
dataOrigin="yes"
dataOptions="  --backendPort       HTTP port of the part written in Python, which the pages connect to, default: 8000
  --backendOrigin     Address of that part in the browser, needed like --origin, default: the origin with the backend
                      port"
dataProjectSuffix="-0.1"
dataDemoSuffix="-0.1"
frameworkName="reflex"
}

backendPort=
backendOrigin=

checkRuntime()
{
  requireNode 16.14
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
}

reflexCommand()
{
  # It starts the servers of its backend (gunicorn, uvicorn) by name
  echo "export PATH=\"\${PWD}/.venv/bin:\${PATH}\"; if [[ ! -d .web ]]; then pc init; fi; exec .venv/bin/python .venv/bin/pc run --backend-host 0.0.0.0 --frontend-port ${port} --backend-port ${backendPort:-8000}"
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
