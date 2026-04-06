#
# Cookbook:: test
# Recipe:: cleanup
#
# Test recipe for cleanup_omnibus_chef_client resource

# Create symlink for chef-client in /usr/bin (workaround for missing PATH entry)
link '/usr/bin/chef-client' do
  to '/opt/chef/bin/chef-client'
  action :create
  only_if { ::File.exist?('/opt/chef/bin/chef-client') }
end

# First upgrade to Chef 19+
chef_client_updater_enterprise 'upgrade_before_cleanup' do
  version node['version'] ? node['version'].to_s : '19.1.164'
  mode 'online'
  license_key node['license_key'] if node['license_key']
  migrate_download_url node['migrate_download_url'] if node['migrate_download_url']
  debug true
  action :upgrade
end

# Then cleanup the old omnibus installation
cleanup_omnibus_chef_client 'cleanup_old_installation' do
  action :cleanup
end
