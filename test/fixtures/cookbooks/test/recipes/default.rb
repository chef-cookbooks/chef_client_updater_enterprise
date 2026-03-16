#
# Cookbook:: test
# Recipe:: default
#
# Test recipe for verifying chef_client_updater_enterprise resource
# This is a basic test that shows minimal resource configuration

# Create symlink for chef-client in /usr/bin (workaround for missing PATH entry)
link '/usr/bin/chef-client' do
  to '/opt/chef/bin/chef-client'
  action :create
end

chef_client_updater_enterprise 'basic_upgrade' do
  version node['version'] ? node['version'].to_s : '19.1.164'
  license_key node['license_key'] if node['license_key']
  migrate_download_url node['migrate_download_url'] if node['migrate_download_url']
  preserve_omnibus node['preserve_omnibus'] if node['preserve_omnibus']
  fstab node['fstab'] if node['fstab']
  debug node['debug'] if node['debug']
  action :upgrade
end
