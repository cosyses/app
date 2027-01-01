#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
dataFramework="Streamlit"
dataPackage="streamlit"
dataVersion="1.41"
dataPythonVersion="3.10"
dataRequirements=""
dataProductionServer="without file watcher and error details"
dataPort="8501"
frameworkName="streamlit"
frameworkOutdated="Streamlit 1.41"
}

# The server accepts connections of its pages only from the host name (and localhost)
streamlitCommand()
{
  echo "exec .venv/bin/streamlit run app.py --server.address 0.0.0.0 --server.port ${port} --server.headless true --browser.serverAddress $(printf '%q' "${hostName%%,*}") --browser.gatherUsageStats false"
}

productionCommand()
{
  echo "$(streamlitCommand) --server.fileWatcherType none --client.showErrorDetails none --client.toolbarMode minimal"
}

developmentCommand()
{
  echo "$(streamlitCommand) --server.runOnSave true"
}

source "${cosysesPath}/Python/data/install-base.sh"
