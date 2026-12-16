# Build from AlmaLinux 10.1. The FROM line also sets the release that
# 00_setup_pinned_repos.sh pins the repos to; see "Pinned release" in README.md.
#
# To build using docker, run:
#
# ```sh
# docker build \
#   --tag "simp-core-iso-builder:el10.$(git rev-parse --short HEAD)" \
#   --file build/Dockerfiles/SIMP_EL10_Build.dockerfile \
#   build/Dockerfiles
# ```
#
# To build using podman, run:
# ```sh
# podman build \
#   --tag "simp-core-iso-builder:el10.$(git rev-parse --short HEAD)" \
#   --file build/Dockerfiles/SIMP_EL10_Build.dockerfile \
#   build/Dockerfiles
# ```
#
# After building, mount your ISO directory:
#
# ```sh
# docker run -v $PWD/ISO:/ISO:Z -it <container ID>
# ```

FROM almalinux:10.1
ENV container docker
ARG ruby_version=4.0

RUN mkdir /root/build_scripts
ADD scripts/common/* /root/build_scripts/
ADD scripts/el10/* /root/build_scripts/

WORKDIR /root/build_scripts
RUN chmod +x *

RUN ./00_setup_pinned_repos.sh
RUN ./00_system_prep.sh
RUN ./minimize_package_installs.sh
RUN ./05_selinux.sh
RUN ./10_dev_packages.sh
RUN ./user.sh
RUN ./install_mise.sh
RUN ./mise.sh build_user "$ruby_version"
RUN ./prime_ruby.sh
RUN ./verify_repos.sh
RUN ./package_cleanup.sh
RUN rm -rf /root/build_scripts

# Drop into a shell for building
CMD /bin/bash -c "su -l build_user"
