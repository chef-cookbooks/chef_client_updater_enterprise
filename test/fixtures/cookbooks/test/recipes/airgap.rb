#
# Cookbook:: test
# Recipe:: airgap
#
# Test recipe for airgap/offline installation using download_url_override
# Demonstrates using a custom package URL instead of Chef commercial API

# Create symlink for chef-client in /usr/bin (workaround for missing PATH entry)
link '/usr/bin/chef-client' do
  to '/opt/chef/bin/chef-client'
  action :create
end

# NOTE: In a real airgap scenario, you would:
# 1. Pre-download the Chef package to an internal mirror
# 2. Calculate the SHA-256 checksum
# 3. Provide both URL and checksum here

# Platform-specific package URLs for testing
# In production, you'd have your own internal mirror
case node['platform_family']
when 'rhel', 'amazon', 'fedora'
  # RPM-based systems
  package_url = 'https://chef18-test.s3.ap-south-1.amazonaws.com/chef-ice-19.2.73-1.amzn2.x86_64.rpm'
  package_checksum = 'aa1d19629b1bccc662562b51ce9f9818d7d009d600fdd7fb16682891b0ec1965'
when 'debian'
  # DEB-based systems (Ubuntu, Debian)
  # For now, skip the airgap test on Debian systems as we don't have a .deb package in S3
  # You can add a .deb package URL here when available
  Chef::Log.warn('Airgap test not configured for Debian-based systems')
  Chef::Log.warn('Please upload a .deb package and update this recipe')
  return
else
  Chef::Log.warn("Airgap test not configured for platform family: #{node['platform_family']}")
  return
end

chef_client_updater_enterprise 'airgap_upgrade' do
  version '19.2.73'
  download_url_override package_url
  checksum package_checksum
  action :upgrade
end
