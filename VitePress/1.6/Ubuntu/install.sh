#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
siteTitle="VitePress"
siteNodeVersion="20.0"
# VitePress only creates projects in a dialog
siteCreateCommand="cp -r $(printf '%q' "${cosysesPath}/VitePress/project") project"
# VitePress 1.6 asks for Vite 5, whose development server lets everyone who reaches it run code (CVE-2026-140097). The
# oldest version with a fix is 6.4.6
sitePackages="'devDependencies.vitepress=~1.6.4' 'overrides.vite=^6.4.6'"
siteDemoPath="${cosysesPath}/VitePress/demo"
siteDemoScriptPath="."
siteCommand="node_modules/.bin/vitepress"
siteDevelopmentCommand="dev"
siteDevelopmentOptions="--strictPort"
siteBuildPath=".vitepress/dist"
siteHostNote="(the development server of a new project only answers these names)"
frameworkName="vitepress"
frameworkPort="5173"
}

source "${cosysesPath}/Node.js/site-base.sh"
