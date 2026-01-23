#
# Cookbook:: chef_client_updater_enterprise
# Recipe:: default
#
# Copyright:: 2025, The Authors, All Rights Reserved.
#
# Example usage of the chef_client_updater_enterprise_chef_client custom resource

# Example 1: Basic usage with minimal configuration
chef_client_updater_enterprise 'upgrade_chef_client' do
  version node['chef_client_updater']['version']  # Target version to upgrade to
  mode node['chef_client_updater']['mode']
  migrate_download_url node['chef_client_updater']['migrate_download_url']
  chef_client_download_url node['chef_client_updater']['chef_client_download_url']  # DEPRECATED: For backward compatibility
  debug node['chef_client_updater']['debug']
  action :upgrade
  not_if { node['chef_client_updater']['migrate_download_url'].nil? || node['chef_client_updater']['migrate_download_url'].empty? }
end

# Example 2: Advanced usage with all options
# Uncomment and modify as needed
# chef_client_updater_enterprise 'advanced_upgrade' do
#   desired_version '19.1.0'
#   mode 'online'
#   migrate_download_url 'https://example.com/migrate-tool.tgz'
#   chef_client_download_url 'https://custom-repo.example.com/chef-client'
#   license_key 'your-license-key-here'
#   license_server 'https://custom-license-server.example.com'
#   preserve true
#   symlink false
#   fstab 'apply'
#   process_config 'error'
#   selinux_profile 'chef-client'
#   selinux_ignore_warnings false
#   habitat_upgrade false
#   pre_install_script [
#     'echo "Starting Chef Client upgrade"',
#     'systemctl stop chef-client'
#   ]
#   post_install_script [
#     'systemctl start chef-client',
#     'echo "Chef Client upgrade completed"'
#   ]
#   action :upgrade
# end
