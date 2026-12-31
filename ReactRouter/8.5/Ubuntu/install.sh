#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
ssrTitle="React Router"
ssrNodeVersion="22.22"
ssrCreateCommand="npx --yes create-react-router@8 project --no-install --no-git-init --no-agent-skills --yes < /dev/null"
ssrPackages="'dependencies.react-router=~8.5.0' 'dependencies[@react-router/node]=~8.5.0' 'dependencies[@react-router/serve]=~8.5.0' 'devDependencies[@react-router/dev]=~8.5.0'"
ssrProjectPath="${cosysesPath}/ReactRouter/project"
ssrDemoPath="${cosysesPath}/ReactRouter/demo"
ssrDemoRemove="app/welcome"
ssrDemoServerPath="app/.server"
ssrDemoStyleFile="app/app.css"
ssrServerFile="build/server/index.js"
ssrProductionCommand="node_modules/.bin/react-router-serve build/server/index.js"
ssrDevelopmentCommand="node_modules/.bin/react-router dev --host 0.0.0.0 --port \"\${PORT}\" --strictPort"
frameworkName="reactrouter"
frameworkPort="3000"
}

source "${cosysesPath}/Node.js/ssr-base.sh"
