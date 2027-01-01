#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
# Django 5.1 needs Python 3.10 or newer
djangoVersion="5.1"
djangoPythonVersion="3.10"
frameworkOutdated="Django 5.1"
}

source "${cosysesPath}/Django/install-base.sh"
