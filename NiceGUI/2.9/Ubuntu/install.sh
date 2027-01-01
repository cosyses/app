#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dataFramework="NiceGUI"
dataPackage="nicegui"
dataVersion="2.9"
dataPythonVersion="3.13"
frameworkPythonVersion="3.13"
dataRequirements=""
dataProductionServer="runs app.py"
dataPort="8080"
dataDemoSuffix="-2.9"
frameworkName="nicegui"
frameworkOutdated="NiceGUI 2.9"
}

# NiceGUI has no variables of its own for this, app.py has to pass them to ui.run
productionCommand()
{
  echo "exec env PORT=${port} .venv/bin/python app.py"
}

developmentCommand()
{
  echo "exec env PORT=${port} RELOAD=yes .venv/bin/python app.py"
}

source "${cosysesPath}/Python/data/install-base.sh"
