#
# Cookbook:: chef_client_updater_enterprise
# Attributes:: default
#
# Copyright:: 2025, The Authors, All Rights Reserved.
#

# Chef Client Updater Enterprise Configuration
default['chef_client_updater']['mode'] = 'online'

# Platform-specific migrate download URLs
default['chef_client_updater']['migrate_download_url'] = if platform_family?('windows')
                                                           'https://chef19-migrate-tool-rc2.s3.ap-south-1.amazonaws.com/migration-tools-.1.2.1-rc3-Windows-x86_64.zip'
                                                         else
                                                           'https://chef19-migrate-tool-rc2.s3.ap-south-1.amazonaws.com/migration-tools-.1.2.1-rc3-Linux-x86_64.tar.gz'
                                                         end

# DEPRECATED: chef_client_download_url will be removed in future versions. Use chef_version instead.
# Only set this if you have a custom/private repository. Otherwise, leave as nil.
default['chef_client_updater']['chef_client_download_url'] = nil

# Preferred: Use version instead of chef_client_download_url
# The migrate tool will automatically form the download URL from the version
default['chef_client_updater']['version'] = '19.1.150'

default['chef_client_updater']['license_key'] = nil
# default['chef_client_updater']['license_server'] = 'https://services.chef.io'
default['chef_client_updater']['license_server'] = nil
default['chef_client_updater']['preserve'] = false
default['chef_client_updater']['symlink'] = false

# Unix/Linux specific settings (ignored on Windows)
default['chef_client_updater']['fstab'] = 'apply'
default['chef_client']['selinux_profile'] = nil
default['chef_client_updater']['selinux_ignore_warnings'] = false

default['chef_client_updater']['process_config'] = 'error'
default['chef_client_updater']['habitat_upgrade'] = false
default['chef_client_updater']['debug'] = false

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
