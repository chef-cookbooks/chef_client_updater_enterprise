#
# Cookbook:: chef_client_updater_enterprise
# Resource:: cleanup_omnibus_chef_client
#
# Copyright:: 2025, The Authors, All Rights Reserved.
#
# Custom resource for cleaning up old omnibus-based Chef Infra Client installations

provides :cleanup_omnibus_chef_client
unified_mode true

# Resource properties
property :old_install_path, String,
         description: 'Path to the old omnibus installation directory',
         default: lazy { platform?('windows') ? 'C:\\opscode' : '/opt/chef' }

property :force, [true, false],
         description: 'Force cleanup even if new Chef installation is not detected',
         default: false

# Default action
default_action :cleanup

action_class do
  # Helper method to check if new Habitat-based Chef is installed
  def habitat_chef_installed?
    if platform?('windows')
      ::File.exist?('C:\\hab\\pkgs\\chef\\chef-infra-client') || ::File.exist?('C:\\hab\\bin\\chef-client.bat')
    else
      ::File.exist?('/hab/pkgs/chef/chef-infra-client') || ::File.exist?('/hab/bin/chef-client')
    end
  end

  # Helper method to check if old omnibus installation exists
  def omnibus_installation_exists?
    ::File.directory?(new_resource.old_install_path)
  end

  # Helper method to remove Chef package (cross-platform)
  def remove_chef_package
    Chef::Log.info('Removing old Chef Infra Client package')

    if platform?('windows')
      # Use PowerShell to find and uninstall Chef MSI packages
      powershell_script 'remove-chef-msi' do
        code <<~POWERSHELL
          $ErrorActionPreference = 'Stop'

          # Find all Chef-related MSI packages
          $chefProducts = Get-WmiObject -Class Win32_Product | Where-Object {#{' '}
            $_.Name -like 'Chef Infra Client*' -or $_.Name -like 'Chef Client*'
          }

          if ($chefProducts) {
            foreach ($product in $chefProducts) {
              Write-Output "Found Chef product: $($product.Name) (Version: $($product.Version))"
              Write-Output "Product code: $($product.IdentifyingNumber)"
              Write-Output "Uninstalling..."
              $result = $product.Uninstall()
              if ($result.ReturnValue -eq 0) {
                Write-Output "Successfully uninstalled: $($product.Name)"
              } else {
                Write-Warning "Uninstall returned code: $($result.ReturnValue)"
              }
            }
          } else {
            Write-Output "No Chef MSI packages found to uninstall"
          }
        POWERSHELL
        action :run
      end
    else
      # Linux: use the package resource
      package 'chef' do
        action :remove
      end
    end
  end

  # Helper method to remove old installation directory
  def remove_old_directory
    return unless omnibus_installation_exists?

    Chef::Log.info("Removing old omnibus installation directory: #{new_resource.old_install_path}")

    directory new_resource.old_install_path do
      recursive true
      action :delete
    end
  end
end

action :cleanup do
  # Safety check: Ensure new Habitat-based Chef is installed unless force=true
  unless new_resource.force || habitat_chef_installed?
    Chef::Log.warn('New Habitat-based Chef Infra Client is not detected. Skipping cleanup to avoid breaking your system.')
    Chef::Log.warn('Set force=true if you want to proceed anyway.')
    new_resource.updated_by_last_action(false)
    return
  end

  # Check if anything needs to be cleaned up
  unless omnibus_installation_exists?
    Chef::Log.info('No omnibus Chef Infra Client installation found. Nothing to clean up.')
    new_resource.updated_by_last_action(false)
    return
  end

  converge_by('cleaning up old omnibus Chef Infra Client installation') do
    # Remove old Chef package (handles both Linux and Windows)
    remove_chef_package

    # Remove old installation directory
    remove_old_directory

    Chef::Log.info('Old omnibus Chef Infra Client installation has been cleaned up successfully!')
  end
end
