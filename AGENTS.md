# AGENTS.md

This file provides guidance to AI agents when working with code in this repository.

## What is simp-core?

simp-core is the metamodule (supermodule) for SIMP — it aggregates 100+ Puppet module dependencies, defines the overall release, and houses the build infrastructure for producing SIMP ISOs and RPM packages. It does not contain Puppet manifests of its own.

## Common Commands

```bash
bundle install                        # Install Ruby dependencies

# Linting / validation
bundle exec rake check:syntax:yaml    # Validate YAML under build/, .github/, top-level
bundle exec rake check:pkglist_lint   # Verify package list files are sorted correctly
bundle exec rake metadata_lint        # Validate metadata.json

# Dependency management (r10k)
bundle exec rake deps:checkout        # Check out all Puppetfile modules into src/
bundle exec rake deps:clean           # Remove checked-out dependencies

# Module status checks (queries the GitHub and Puppet Forge APIs; set GITHUB_TOKEN, e.g. $(gh auth token))
bundle exec rake puppetfile:check     # Check all pinned modules against GitHub/Forge
bundle exec rake puppetfile:check_module[module_name]  # Check a single module
bundle exec rake puppetfile:sync_branches  # Copy external module versions from Puppetfile.pinned to Puppetfile.branches

# Build artifacts
bundle exec rake pkg:build_clean      # Remove built RPM/ISO artifacts

# Change tracking between releases
bundle exec rake deps:changes_since[prev_tag]  # EXPERIMENTAL: generate changelog diff
```

## Architecture

### Puppetfiles

Two Puppetfile variants exist:
- **`Puppetfile.pinned`** (← `Puppetfile.tracking` symlink) — production; all components pinned to exact tags; used for releases
- **`Puppetfile.branches`** — development; tracks branches for in-flight work

r10k uses `moduledir 'src'` (Puppet modules) and `moduledir 'src/assets'` (non-module SIMP assets like simp-cli, simp-environment, simp-utils). After `deps:checkout`, the full tree is under `src/`.

### Rake Tasks (rakelib/)

| File | Purpose |
|---|---|
| `deps.rake` | r10k checkout/clean, change-tracking between releases |
| `puppetfile.rake` | Module release status (GitHub releases + Puppet Forge + local reposync) |
| `pkg.rake` | Clean build artifacts under `build/distributions/` |
| `yamllint.rake` | YAML syntax validation |
| `pkglist_lint.rake` | RPM package list ordering checks |
| `simp_core_deps_helper.rb` | Shared helpers: changelog diffs, component version extraction, git log gathering |

The Rakefile also loads `simp-rake-helpers` (`Simp::Rake::Build::Helpers`), which provides the broader ISO/RPM build pipeline. A load failure aborts rake rather than silently dropping the `build:*`/`pkg:*` tasks.

### Build Infrastructure (`build/`)

- `build/distributions/` — per-distro configs (CentOS 7, RedHat 7/8); each distro/version/arch directory contains:
  - `mock.cfg` — Mock RPM build environment
  - `yum_data/` — repo configs and `packages.yaml` (external package manifest)
  - `release_mappings.yaml` — official SIMP releases for that distro
  - Output dirs created at build time: `SIMP/`, `SIMP_ISO/`, `SIMP_ISO_STAGING/`
- `build/Dockerfiles/` — Docker images for isolated build (`SIMP_EL{8,9,10}_Build`) and acceptance testing (`SIMP_EL{8,9,10}_Beaker`)
- `build/metadata.yaml` — controls which distros are enabled for builds; override with `SIMP_BUILD_distro=CentOS,7,x86_64`

### CI (`.github/workflows/`)

- **`pr_checks.yml`** — runs on PRs: YAML lint, package list lint, RPM file checks (`rake check:dot_underscore`, `rake check:test_file`), metadata lint, a module test-build (`rake pupmod:build`), and the spec suite (Puppetfile validation) on Ruby 3.2/3.4/4.0 with the OpenVox 8 gem; sets `SIMP_RPM_dist=.el8`
- **`containers.yml`** — builds all `build/Dockerfiles/` images. On PRs touching the Dockerfiles it builds every image without pushing (pre-merge validation); on push to master (path-filtered), a weekly schedule, and manual dispatch it builds and pushes to `ghcr.io` tagged `latest` + `YYYYMMDD`
- **`build_container.yml`** — reusable (`workflow_call`) workflow that builds/pushes a single image; called by `containers.yml` and `build_containers.yml`
- **`build_containers.yml`** — manual (`workflow_dispatch`) single-image build + publish for ad-hoc rebuilds (specific Ruby version, git ref, or extra tag)

### Gemfile Notes

- `PUPPET_VERSION` env var pins the Puppet/OpenVox gem version (default: `>= 8, < 9`); `OPENVOX_VERSION` overrides it for the `openvox` gem specifically
- `GEM_SERVERS` env var overrides gem sources
- Optional extra Gemfiles: `Gemfile.project`, `Gemfile.local`, `~/.gemfile`
