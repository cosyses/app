#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
jhipsterVersion="8.8"
jhipsterJavaVersion="17"
# The build of its applications refuses newer ones
javaNewestVersion="23"
jhipsterNodeVersion="22.12"
jhipsterNeedsGit="yes"
jhipsterFixesVueWatch="yes"
frameworkOutdated="JHipster 8.8"
}

source "${cosysesPath}/JHipster/install-base.sh"
