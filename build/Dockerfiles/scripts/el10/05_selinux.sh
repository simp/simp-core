#!/bin/bash
#
# Match every installed package to the pinned repos, and install the SELinux
# policy and management tooling.
#
# Used by: ISO build images (SIMP_EL*_Build.dockerfile)
#
set -euo pipefail

# The base image can be older than the final packages of its minor release.
# Packages don't always declare the library version they need, so a mix of the
# two can install and then fail at runtime.
dnf distro-sync -y

dnf install -y sudo selinux-policy-targeted selinux-policy-devel policycoreutils policycoreutils-python-utils
