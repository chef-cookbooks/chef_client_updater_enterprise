#
# Cookbook:: chef_client_updater_enterprise
# Attributes:: default
#
# Copyright:: 2025, The Authors, All Rights Reserved.
#

# ============================================================================
# Chef Client Updater Enterprise Configuration
# Based on migrate-ice CLI reference: https://docs.chef.io/client/19.1/install/migration_tool/reference/
# ============================================================================

# Installation mode: 'online' (network download) or 'airgap' (pre-downloaded bundles)
default['chef_client_updater']['mode'] = 'online'

# ============================================================================
# Download Configuration
# ============================================================================

# migrate-ice download URL (optional)
# Platform-specific URLs for downloading the migrate-ice tool
# If not set, will be fetched automatically using license_key from Chef API
default['chef_client_updater']['migrate_download_url'] = if platform_family?('windows')
                                                           'https://chef18-test.s3.ap-south-1.amazonaws.com/migration-ice-1.2.26-Windows-x86_64.zip'
                                                         else
                                                           'https://chef18-test.s3.ap-south-1.amazonaws.com/migration-ice-1.2.26-Linux-x86_64.tar.gz'
                                                         end

# DEPRECATED: chef_client_download_url will be removed in future versions
# Use --chef-version flag instead (see 'version' attribute below)
# Only set this if you have a custom/private repository. Otherwise, leave as nil.
default['chef_client_updater']['chef_client_download_url'] = nil

# --chef-version <VERSION>
# Specify the Chef Infra Client version to download and install (online mode only)
# Valid format: 19.x.x (e.g., 19.1.0, 19.0.5) or 'latest'
# Requires --license-key to be set
# This flag is mutually exclusive with --download-url
default['chef_client_updater']['version'] = 'latest'

# ============================================================================
# License Configuration
# ============================================================================

# --license-key <key>
# A Progress Chef License key (required for downloading Chef Infra Client)
default['chef_client_updater']['license_key'] = 'tmns-65560889-4977-46bf-8a29-5ba93f914ba8-3190'

# --license-server <URL>
# URL of the private or public Chef licensing service (optional)
# Default: https://services.chef.io
# default['chef_client_updater']['license_server'] = 'https://services.chef.io'
default['chef_client_updater']['license_server'] = nil

# ============================================================================
# Omnibus Installation Management
# ============================================================================

# --preserve-omnibus
# Whether to preserve an existing Omnibus Chef Infra Client installation
# Valid values: true or false
# Default: false
# Note: In this cookbook, the migrate-ice tool always runs with --preserve-omnibus=true
# to avoid file lock issues. This attribute controls only the post-migration cleanup:
#   - false (default): Old installation (/opt/opscode or C:\opscode) is removed after Chef exits
#   - true: Old installation is preserved permanently
default['chef_client_updater']['preserve_omnibus'] = false

# --symlink
# Replaces symbolic links to essential binaries (ruby, chef-client, openssl) from
# Omnibus-based to Habitat-based Chef Infra Client
# Processes binaries in /opt/chef/bin and /opt/chef/embedded/bin
# Valid values: true or false
# Default: false
# Note: Flag not available on Windows (Linux only)
default['chef_client_updater']['symlink'] = false

# ============================================================================
# Linux/Unix Specific Settings (ignored on Windows)
# ============================================================================

# --fstab <option>
# Remount Chef Infra Client from /opt/chef to /hab
# Maintains system integrity while transitioning from Omnibus to Habitat-based setup
# Valid values:
#   - 'apply': Performs the mount migration from /opt/chef to /hab (default)
#   - 'fail': Checks whether /opt/chef is already mounted and logs result without migration
#   - 'ignore': Skips the mount migration check entirely
# Default: 'apply'
# Note: Flag not available on Windows
default['chef_client_updater']['fstab'] = 'apply'

# --selinux-profile <option>
# Install a default or custom SELinux profile
# Valid options: 'default' or <PROFILE_FILE_PATH>
# Default: nil (not used)
# Note: Flag not available on Windows
default['chef_client']['selinux_profile'] = nil

# --selinux-ignore-warnings
# Ignore warnings related to SELinux handling
# Valid values: true or false
# Default: false
# Note: Flag not available on Windows
default['chef_client_updater']['selinux_ignore_warnings'] = false

# ============================================================================
# Configuration Management
# ============================================================================

# --process-config <option>
# Analyzes the client.rb config file to determine if it references the Omnibus-based
# Chef Infra Client installation (/opt/chef)
# Valid values:
#   - 'ignore': Skips the configuration check entirely
#   - 'warn': Logs a warning if /opt/chef is found in client.rb but continues execution
#   - 'error': Aborts execution if /opt/chef is found, preventing potential conflicts (default)
# Default: 'error'
default['chef_client_updater']['process_config'] = 'error'
# ============================================================================
# Habitat Management
# ============================================================================

# --habitat-upgrade
# Whether to upgrade Chef Habitat to the latest version
# Valid values: true or false
# Default: false
default['chef_client_updater']['habitat_upgrade'] = false
# ============================================================================
# Debug Configuration
# ============================================================================

# --debug
# Enable debug logs
# Logs are available in /var/log/chef19migrate.log
# Valid values: true or false
# Default: false
default['chef_client_updater']['debug'] = false

# ============================================================================
# Pre/Post Installation Hooks
# ============================================================================

# Hook scripts to run before the client update
# Platform-specific examples:
default['chef_client_updater']['pre_install_script'] = [
    # 'Stop-Service chef-client -ErrorAction SilentlyContinue',
    # 'Get-Process chef-client -ErrorAction SilentlyContinue | Stop-Process -Force'
  ]
if platform_family?('windows')
end

# Hook scripts to run after the client update
default['chef_client_updater']['post_install_script'] = [
    # 'Start-Service chef-client',
    # 'chef-client --version'
  ]
