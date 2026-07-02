# chef_client_updater_enterprise CHANGELOG

This file is used to list changes made in each version of the chef_client_updater_enterprise cookbook.

## 2.0.0

### Breaking Changes

- **Complete architecture change**: Replaced migrate-ice tool with native package installation using mixlib-install
  - Removed migrate-ice binary download and execution
  - Now uses native Chef packages (RPM, DEB, MSI) directly via mixlib-install library
  - Follows the same pattern as chef_client_updater cookbook for consistency
  - Provides cleaner upgrade path with standard package managers (yum, apt, msiexec)

- **Removed dependency on attributes file for resource properties**:
  - `pre_install_script` and `post_install_script` now use direct property defaults (`[]`) instead of node attributes
  - All resource configuration must now be done via resource properties, not attributes
  - `attributes/default.rb` deprecated and marked for removal in future version
  - Migration path: Set properties directly in resource instead of using `node.default['chef_client_updater'][...]`

- **Removed migrate-ice specific properties**: `mode`, `migrate_download_url`, `symlink`, `fstab`, `process_config`, `selinux_profile`, `selinux_ignore_warnings`, `habitat_upgrade`, `debug`, `license_server`

- **Removed migrate-ice specific attributes**: `chef_client_updater.mode`, `chef_client_updater.migrate_download_url`, `chef_client_updater.license_server`

- **Property rename**: `chef_client_download_url` → `download_url_override` (aligns with chef_client_updater pattern)

### New Features

- **Smart Package Resolution**
  - Automatically determines platform and architecture (x86_64, aarch64 for Linux)
  - Fetches correct package type (rpm/deb/msi) based on platform family
  - Supports both 'latest' version and specific version strings
  - Validates Chef 19.0.0+ requirement

- **Airgap/Offline Support**
  - Supports custom package URLs via `download_url_override` property
  - Requires SHA-256 checksum via `checksum` property for package verification
  - Ideal for environments without internet access or custom package mirrors

- **New resource properties**:
  - `checksum` - SHA-256 checksum (required for airgap installations with download_url_override)
  - `install_timeout` - Installation timeout in seconds (default: 600)
  - `prevent_downgrade` - Prevents downgrading to older versions (default: true)

### Improvements

- **Improved idempotency**
  - Moved `mixlib-install` gem installation inside converge_by block (only installs when upgrade is needed)
  - Removed unused `mixlib-versioning` gem dependency (version comparison uses built-in Gem::Version)
  - Resource now shows "up to date" when Chef version matches target version instead of reinstalling gems unnecessarily

- **Better version management**
  - Uses Gem::Version for accurate version comparison
  - Prevents accidental downgrades (configurable via prevent_downgrade)
  - Clear logging of current vs. target versions

- **Better system integration**
  - Leverages platform native package managers for installation
  - Improved logging and error messages
  - Better defaults aligned with common use cases

### Bug Fixes

- **Fixed Windows MSI installation failure (exit code 1603)**:
  - `CHEF_PRESERVE_OMNIBUS` property now correctly passed to msiexec as a command-line argument
  - Previous implementation attempted to pass it as an environment variable, which `Start-Process` doesn't inherit
  - MSI properties must be injected into the ArgumentList string in the mixlib-install script
  - Pattern: `-ArgumentList "/qn /i $msi"` → `-ArgumentList "/qn /i $msi CHEF_PRESERVE_OMNIBUS=1"`
  - Fixes critical issue preventing Chef-ice 19+ installation on Windows when existing Chef 17-18 omnibus installation present

### Documentation

- **Clarified license_key requirement**: 
  - `license_key` is only required when fetching from Chef commercial API (not using `download_url_override`)
  - Can be set via resource property or `CHEF_LICENSE_KEY` environment variable
  - Not needed for airgap/offline installations using `download_url_override`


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
