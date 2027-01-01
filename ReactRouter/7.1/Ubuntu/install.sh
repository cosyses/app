#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
ssrTitle="React Router"
# React Router 7 needs Node.js 20, the SQLite database of the demo application 22.13
ssrNodeVersion="22.13"
ssrCreateCommand="npx --yes create-react-router@7.1.5 project --no-install --no-git-init --yes < /dev/null"
ssrPackages="'dependencies.react-router=~7.1.5' 'dependencies[@react-router/node]=~7.1.5' 'dependencies[@react-router/serve]=~7.1.5' 'devDependencies[@react-router/dev]=~7.1.5'"
# The template is the one of a newer React Router with Vite 8, which 7.1 does not work with
ssrPackages+=" 'devDependencies.vite=^6.4.6' 'devDependencies.vite-tsconfig-paths=^5.1.4'"
ssrProjectPath="${cosysesPath}/ReactRouter/project-7.1"
ssrDemoPath="${cosysesPath}/ReactRouter/demo-7.1"
ssrDemoRemove="app/welcome"
ssrDemoServerPath="app/.server"
ssrDemoStyleFile="app/app.css"
ssrServerFile="build/server/index.js"
ssrProductionCommand="node_modules/.bin/react-router-serve build/server/index.js"
ssrDevelopmentCommand="node_modules/.bin/react-router dev --host 0.0.0.0 --port \"\${PORT}\" --strictPort"
frameworkName="reactrouter"
frameworkOutdated="React Router 7.1"
frameworkPort="3000"
}

source "${cosysesPath}/Node.js/ssr-base.sh"
