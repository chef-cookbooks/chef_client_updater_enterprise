# chef_client_updater_enterprise CHANGELOG

This file is used to list changes made in each version of the chef_client_updater_enterprise cookbook.

## 1.0.1

### Major Changes

- **BREAKING**: Separated upgrade and cleanup functionality into two distinct resources
  - Renamed `chef_client.rb` resource to `chef_client_upgrade.rb`
  - Created new `cleanup_omnibus_chef_client` resource for removing old omnibus installations
  - Removed `preserve_omnibus` property from upgrade resource (upgrade now always preserves)
  - Removed all cleanup logic and templates from upgrade resource

### New Features

- Added `cleanup_omnibus_chef_client` resource with cross-platform support
  - Verifies habitat-based Chef installation before cleanup
  - Removes old omnibus packages (Windows and Linux)
  - Cleans up old installation directories
  - Includes safety checks and detailed logging

### Improvements

- Created `documentation/` directory with detailed resource documentation
  - `documentation/resources/chef_client_upgrade.md`
  - `documentation/resources/cleanup_omnibus_chef_client.md`
  - `documentation/README.md` explaining two-phase upgrade approach
- Fixed Windows MSI package removal using PowerShell WMI queries
  - Handles version suffixes in package names
  - Supports both "Chef Infra Client*" and "Chef Client*" patterns
- Moved GOGC and GODEBUG environment variables from resource code to kitchen.yml
  - Prevents Go runtime heap corruption panics under QEMU/Rosetta2 emulation on Apple Silicon
  - GOGC=off disables garbage collection for the migrate-ice process
  - GODEBUG=madvdontneed=1 prevents Go 1.21+ heap corruption in containers
- Added comprehensive GitHub Actions workflows
  - CI orchestration workflow (ci.yml)
  - Linting workflows for cookstyle, yamllint, markdown (lint.yml)
  - Integration testing with matrix strategy (integration.yml)
  - Continuous deployment to Supermarket (cd.yml)

### Bug Fixes

- Fixed Policyfile dependency resolution using local cookbook paths
- Fixed Windows MSI cleanup that was failing due to exact package name matching

### Removed

- Deleted `chef-cleanup-linux.sh.erb` template
- Deleted `chef-cleanup-windows.ps1.erb` template
- Removed `preserve_omnibus` test suite

## 1.0.0

Initial release.
