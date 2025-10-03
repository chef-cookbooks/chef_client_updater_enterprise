#
# Cookbook:: chef_client_updater_enterprise
# Attributes:: default
#
# Copyright:: 2025, The Authors, All Rights Reserved.
#

# Chef Client Updater Enterprise Configuration
default['chef_client_updater']['mode'] = 'online'

# Platform-specific migrate download URLs
# Both Linux/Unix and Windows systems use .tgz format
default['chef_client_updater']['migrate_download_url'] = if platform_family?('windows')
                                                         end
nil

default['chef_client_updater']['chef_client_download_url'] = nil
default['chef_client_updater']['license_key'] = nil
default['chef_client_updater']['license_server'] = 'https://services.chef.io'
default['chef_client_updater']['preserve'] = false
default['chef_client_updater']['symlink'] = false

# Unix/Linux specific settings (ignored on Windows)
default['chef_client_updater']['fstab'] = 'apply'
default['chef_client']['selinux_profile'] = nil
default['chef_client_updater']['selinux_ignore_warnings'] = false

default['chef_client_updater']['process_config'] = 'error'
default['chef_client_updater']['habitat_upgrade'] = false

# Hook scripts to run before the client update
# Platform-specific examples:
default['chef_client_updater']['pre_install_script'] = [
    # 'Stop-Service chef-client -ErrorAction SilentlyContinue',
    # 'Get-Process chef-client -ErrorAction SilentlyContinue | Stop-Process -Force'
  ]
if platform_family?('windows')
end
default['chef_client_updater']['post_install_script'] = [
    # 'Start-Service chef-client',
    # 'chef-client --version'
  ]

# Default desired version - should be overridden by wrapper cookbook
default['chef_client_updater']['desired_version'] = '19.0.'
