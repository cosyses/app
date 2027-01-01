#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
rubyFramework="Grape"
rubyFrameworkVersion="4.3"
# Grape 4.3 needs Ruby 3.3.1
rubyFrameworkRubyVersion="3.3.1"
rubyGems=( "grape ~> 4.3.0" "rack-protection ~> 4.2" "rack-unreloader ~> 2.1" "tilt ~> 2.0" )
frameworkName="grape"
frameworkPort="9292"
}

source "${cosysesPath}/Ruby/web/install-base.sh"
