#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dataFramework="Gradio"
dataPackage="gradio"
dataVersion="5.9"
dataPythonVersion="3.13"
frameworkPythonVersion="3.13"
# Gradio 5.9 uses a class that version 1 of this package does not have anymore
dataRequirements="huggingface-hub<1\n"
dataProductionServer="runs app.py"
dataPort="7860"
frameworkName="gradio"
frameworkOutdated="Gradio 5.9"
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
