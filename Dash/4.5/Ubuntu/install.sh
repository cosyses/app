#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dataFramework="Dash"
dataPackage="dash"
dataVersion="4.5"
dataPythonVersion="3.10"
dataRequirements="gunicorn>=27.0,<28\n"
dataProductionServer="Gunicorn with app:server"
dataPort="8050"
frameworkName="dash"
}

productionCommand()
{
  echo "exec .venv/bin/gunicorn app:server --bind 0.0.0.0:${port} --workers 2"
}

developmentCommand()
{
  echo "exec env HOST=0.0.0.0 PORT=${port} DASH_DEBUG=true .venv/bin/python app.py"
}

source "${cosysesPath}/Python/data/install-base.sh"
