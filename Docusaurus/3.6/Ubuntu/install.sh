#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
siteTitle="Docusaurus"
siteNodeVersion="18.0"
siteCreateCommand="npx --yes create-docusaurus@~3.6.3 project classic --typescript --skip-install --package-manager npm"
sitePackages="'dependencies[@docusaurus/core]=~3.6.3' 'dependencies[@docusaurus/faster]=~3.6.3'"
sitePackages+=" 'dependencies[@docusaurus/preset-classic]=~3.6.3' 'devDependencies[@docusaurus/tsconfig]=~3.6.3'"
sitePackages+=" 'devDependencies[@docusaurus/module-type-aliases]=~3.6.3' 'devDependencies[@docusaurus/types]=~3.6.3'"
# Version 6 of the progress bar passes options to webpack that its newer versions refuse. Docusaurus uses 7 itself later
sitePackages+=" 'overrides.webpackbar=^7.0.0'"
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
