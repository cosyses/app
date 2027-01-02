#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
siteTitle="VitePress"
siteNodeVersion="20.0"
# VitePress only creates projects in a dialog
siteCreateCommand="cp -r $(printf '%q' "${cosysesPath}/VitePress/project") project"
# It builds CommonJS modules
siteCreateCommand+=" && (cd project && npm pkg delete type)"
sitePackages="'devDependencies.vitepress=~0.22.4'"
siteDemoPath="${cosysesPath}/VitePress/demo-0.22"
siteDemoScriptPath="."
siteCommand="node_modules/.bin/vitepress"
siteDevelopmentCommand="dev"
siteDevelopmentOptions="--strictPort"
siteBuildPath=".vitepress/dist"
siteHostNote="(not used, the development server of VitePress 0.22 answers every name)"
frameworkName="vitepress"
frameworkPort="5173"
}

source "${cosysesPath}/Node.js/site-base.sh"
