#
# Cookbook:: chef_client_updater_enterprise
# Recipe:: windows_example
#
# Copyright:: 2025, The Authors, All Rights Reserved.
#
# Example of how to use this custom resource on Windows

# Only run on Windows platforms
return unless platform?('windows')

# Set Windows-specific attributes for the upgrade
node.override['chef_client_updater']['desired_version'] = '19.1.0'
node.override['chef_client_updater']['mode'] = 'online'
node.override['chef_client_updater']['migrate_download_url'] = 'https://packages.chef.io/files/stable/chef-migrate/latest/windows/2019/chef-migrate_latest_x64.tar.gz'
node.override['chef_client_updater']['preserve'] = true

# Define Windows-specific pre and post install scripts using PowerShell
node.override['chef_client_updater']['pre_install_script'] = [
  'Write-Host "Preparing for Chef Client upgrade on Windows..."',
  'Stop-Service chef-client -ErrorAction SilentlyContinue',
  'Get-Process chef-client -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue',
  'Write-Host "Stopped Chef Client services and processes"',
]

node.override['chef_client_updater']['post_install_script'] = [
  'Write-Host "Chef Client upgrade completed successfully"',
  'chef-client --version',
  'Start-Service chef-client -ErrorAction SilentlyContinue',
  'Get-Service chef-client | Select-Object Name, Status',
]

# Use the custom resource for Windows
chef_client_updater_enterprise 'windows_production_upgrade' do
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
