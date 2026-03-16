#
# Cookbook:: test
# Recipe:: preserve_omnibus
#
# Test recipe for upgrade with preserve_omnibus enabled

# Create symlink for chef-client in /usr/bin (workaround for missing PATH entry)
link '/usr/bin/chef-client' do
  to '/opt/chef/bin/chef-client'
  action :create
end

chef_client_updater_enterprise 'preserve_omnibus_upgrade' do
  version node['version'] ? node['version'].to_s : '19.1.164'
  mode 'online'
  license_key node['license_key'] if node['license_key']
  migrate_download_url node['migrate_download_url'] if node['migrate_download_url']
  preserve_omnibus true
  debug true
  action :upgrade
end
