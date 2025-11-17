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

default['chef_client_updater']['chef_client_download_url'] = 'https://chef-hab-migration-tool-bucket.s3.amazonaws.com/Release-Candidate-3/chef-ice/19.2.RC3/linux/x86_64/chef-ice-19.2.rc3-linux.tar.gz?AWSAccessKeyId=AKIAW4FPVFT6C42N3U6R&Signature=NceR6lLaTic41t7Dcjqb%2BmyUvjg%3D&Expires=1776916349'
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
default['chef_client_updater']['desired_version'] = '19.0.8'
