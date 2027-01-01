#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
angularVersion="19.0"
# Angular 19 needs Node.js 18.19, the SQLite database of the demo application 22.13
angularNodeVersion="22.13"
angularPackages=
for package in animations common compiler core forms platform-browser platform-browser-dynamic router; do
  angularPackages+=" 'dependencies[@angular/${package}]=~19.0.7'"
done
for package in @angular-devkit/build-angular @angular/cli @angular/compiler-cli; do
  angularPackages+=" 'devDependencies[${package}]=~19.0.7'"
done
angularServerPackages="'dependencies[@angular/platform-server]=~19.0.7' 'dependencies[@angular/ssr]=~19.0.7'"
# The types of the Node.js versions this routine needs, for the SQLite database of the demo application
angularServerPackages+=" 'devDependencies[@types/node]=^22.13.0'"
# Angular 19.0 asks for Vite 5, whose development server lets everyone who reaches it run code (CVE-2026-140097). The
# oldest version with a fix is 6.4.6
angularPackages+=" 'overrides.vite=^6.4.6'"
frameworkOutdated="Angular 19.0"
}

source "${cosysesPath}/Angular/install-base.sh"
