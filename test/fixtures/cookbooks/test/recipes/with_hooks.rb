#
# Cookbook:: test
# Recipe:: with_hooks
#
# Test recipe demonstrating pre and post install scripts

# Create symlink for chef-client in /usr/bin (workaround for missing PATH entry)
link '/usr/bin/chef-client' do
  to '/opt/chef/bin/chef-client'
  action :create
end

chef_client_updater_enterprise 'upgrade_with_hooks' do
  version node['version'] ? node['version'].to_s : '19.1.164'
  mode 'online'
  license_key node['license_key'] if node['license_key']
  migrate_download_url node['migrate_download_url'] if node['migrate_download_url']
  preserve_omnibus false
  debug true
  
  pre_install_script [
    'echo "Starting Chef Client upgrade process..."',
    'chef-client --version',
  ]
  
  post_install_script [
    'echo "Chef Client upgrade completed successfully"',
    'chef-client --version',
  ]
  
  action :upgrade
end
