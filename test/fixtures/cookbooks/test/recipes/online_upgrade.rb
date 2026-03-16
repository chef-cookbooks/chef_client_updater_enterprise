#
# Cookbook:: test
# Recipe:: online_upgrade
#
# Test recipe for online upgrade with license key

# Create symlink for chef-client in /usr/bin (workaround for missing PATH entry)
link '/usr/bin/chef-client' do
  to '/opt/chef/bin/chef-client'
  action :create
end

chef_client_updater_enterprise 'online_upgrade' do
  version node['version'] ? node['version'].to_s : '19.1.164'
  mode 'online'
  license_key node['license_key']
  preserve_omnibus false
  fstab node['fstab'] if node['fstab']
  debug true
  action :upgrade
end
