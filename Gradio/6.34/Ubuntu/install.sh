#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dataFramework="Gradio"
dataPackage="gradio"
dataVersion="6.34"
dataPythonVersion="3.10"
dataRequirements=""
dataProductionServer="runs app.py"
dataPort="7860"
frameworkName="gradio"
}

gradioCommand()
{
  echo "exec env GRADIO_SERVER_NAME=0.0.0.0 GRADIO_SERVER_PORT=${port} GRADIO_ANALYTICS_ENABLED=False"
}

productionCommand()
{
  echo "$(gradioCommand) .venv/bin/python app.py"
}

# The reloading server of Gradio, needs the application in the variable demo
developmentCommand()
{
  echo "$(gradioCommand) .venv/bin/gradio app.py"
}

source "${cosysesPath}/Python/data/install-base.sh"
