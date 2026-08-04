#
# Cookbook:: test
# Recipe:: with_hooks
#
# Test recipe demonstrating pre and post install scripts
# This shows how to use custom resource properties directly without attributes

# Create symlink for chef-client in /usr/bin (workaround for missing PATH entry)
unless platform?('windows')
  link '/usr/bin/chef-client' do
    to '/opt/chef/bin/chef-client'
    action :create
  end
end

# Example: Upgrade with platform-specific hooks
chef_client_updater_enterprise 'upgrade_with_hooks' do
  version node['version'] ? node['version'].to_s : '19.2.12'
  license_key node['license_key'] if node['license_key']
  install_timeout 1800

  # Pre-install hooks: Run before Chef upgrade
  pre_install_script(
    if platform?('windows')
      [
        'Write-Host "Starting Chef Client upgrade on Windows..."',
        'chef-client --version',
        'Get-Service chef-client -ErrorAction SilentlyContinue | Stop-Service -ErrorAction SilentlyContinue',
        'Write-Host "Pre-install checks completed"',
      ]
    else
      [
        'echo "Starting Chef Client upgrade on Linux..."',
        'chef-client --version',
        'systemctl status chef-client || echo "Chef service not running"',
        'echo "Pre-install checks completed"',
      ]
    end
  )

  # Post-install hooks: Run after Chef upgrade
  post_install_script(
    if platform?('windows')
      [
        'Write-Host "Chef Client upgrade completed successfully"',
        'chef-client --version',
        'Get-Command chef-client | Select-Object -ExpandProperty Source',
        'Write-Host "Post-install verification completed"',
      ]
    else
      [
        'echo "Chef Client upgrade completed successfully"',
        'chef-client --version',
        'which chef-client',
        'ls -la /hab/bin/chef-client || echo "Habitat binlink not found"',
        'echo "Post-install verification completed"',
      ]
    end
  )

  action :upgrade
end

# Optional: Cleanup old omnibus installation after upgrade
# Uncomment to test cleanup functionality
# cleanup_omnibus_chef_client 'remove_old_chef' do
#   action :cleanup
# end
