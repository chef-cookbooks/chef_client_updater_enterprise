#
# Cookbook:: chef_client_updater_enterprise
# Recipe:: wrapper_example
#
# Copyright:: 2025, The Authors, All Rights Reserved.
#
# Example of how a wrapper cookbook would use this custom resource

# Set attributes for the upgrade
node.override['chef_client_updater']['desired_version'] = '19.1.0'
node.override['chef_client_updater']['mode'] = 'online'
node.override['chef_client_updater']['migrate_download_url'] = 'https://packages.chef.io/files/stable/chef-migrate/latest/ubuntu/22.04/chef-migrate_latest_amd64.tar.gz'
begin
  node.override['chef_client_updater']['license_key'] = data_bag_item('secrets', 'chef_license')['key'] if data_bag('secrets')
rescue
  nil
end
node.override['chef_client_updater']['preserve'] = true

# Define pre and post install scripts
node.override['chef_client_updater']['pre_install_script'] = [
  'echo "Preparing for Chef Client upgrade..."',
  'systemctl stop chef-client || true',
  'ps aux | grep chef-client || true',
]

node.override['chef_client_updater']['post_install_script'] = [
  'echo "Chef Client upgrade completed successfully"',
  'chef-client --version',
  'systemctl start chef-client || true',
  'systemctl status chef-client --no-pager || true',
]

# Use the custom resource
chef_client_updater_enterprise 'production_upgrade' do
  desired_version node['chef_client_updater']['desired_version']
  mode node['chef_client_updater']['mode']
  migrate_download_url node['chef_client_updater']['migrate_download_url']
  license_key node['chef_client_updater']['license_key']
  preserve node['chef_client_updater']['preserve']
  pre_install_script node['chef_client_updater']['pre_install_script']
  post_install_script node['chef_client_updater']['post_install_script']
  action :upgrade
  not_if { node['chef_client_updater']['migrate_download_url'].nil? || node['chef_client_updater']['migrate_download_url'].empty? }
end
