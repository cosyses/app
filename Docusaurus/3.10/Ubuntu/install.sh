#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
siteTitle="Docusaurus"
siteNodeVersion="20.0"
siteCreateCommand="npx --yes create-docusaurus@~3.10.2 project classic --typescript --skip-install --package-manager npm"
sitePackages="'dependencies[@docusaurus/core]=~3.10.2' 'dependencies[@docusaurus/faster]=~3.10.2'"
sitePackages+=" 'dependencies[@docusaurus/preset-classic]=~3.10.2' 'devDependencies[@docusaurus/tsconfig]=~3.10.2'"
sitePackages+=" 'devDependencies[@docusaurus/module-type-aliases]=~3.10.2' 'devDependencies[@docusaurus/types]=~3.10.2'"
siteDemoPath="${cosysesPath}/Docusaurus/demo"
siteDemoScriptPath="src"
siteDemoRemove="src/components/HomepageFeatures"
siteCommand="node_modules/.bin/docusaurus"
siteDevelopmentCommand="start"
siteDevelopmentOptions="--no-open"
siteBuildPath="build"
siteHostNote="(not used, the development server of Docusaurus answers every name)"
frameworkName="docusaurus"
frameworkPort="3000"
}

source "${cosysesPath}/Node.js/site-base.sh"
