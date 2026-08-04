#
# Cookbook:: chef_client_updater_enterprise
# Resource:: chef_client_upgrade
#
# Copyright:: 2025, The Authors, All Rights Reserved.
#
# Custom resource for upgrading Chef Infra Client to 19.0+ using native packages
# Uses mixlib-install for package installation (replaces migrate-ice approach)

provides :chef_client_updater_enterprise
unified_mode true

# Include helper modules
include ChefClientUpdaterEnterprise::MixlibInstallHelper

# Resource properties with defaults and validation
property :version, String,
         description: 'The target version of Chef Infra Client to install (e.g., "19.2.12" or "latest")',
         default: 'latest',
         required: false

property :download_url_override, String,
         description: 'Direct URL to Chef Infra Client package (for airgap/offline installations)',
         required: false

property :checksum, String,
         description: 'SHA-256 checksum of the package (required when using download_url_override)',
         required: false

property :license_key, String,
         description: 'License key for accessing Chef commercial downloads',
         required: false,
         sensitive: true,
         default: lazy { ENV['CHEF_LICENSE_KEY'] }

property :install_timeout, Integer,
         description: 'Timeout in seconds for package installation',
         default: 600

property :prevent_downgrade, [true, false],
         description: 'Prevent downgrading to an older version',
         default: true

property :pre_install_script, Array,
         description: 'Array of shell commands to run before installation',
         default: []

property :post_install_script, Array,
         description: 'Array of shell commands to run after installation',
         default: []

# Default action
default_action :upgrade

action_class do
  # Helper method to run pre-install hooks
  def run_pre_install_hooks
    return if new_resource.pre_install_script.empty?

    Chef::Log.info('Running pre-install scripts')
    Array(new_resource.pre_install_script).each do |script|
      execute "pre-install: #{script}" do
        command script
        action :run
      end
    end
  end

  # Helper method to run post-install hooks
  def run_post_install_hooks
    return if new_resource.post_install_script.empty?

    Chef::Log.info('Running post-install scripts')
    Array(new_resource.post_install_script).each do |script|
      execute "post-install: #{script}" do
        command script
        action :run
      end
    end
  end

  # Validates required properties
  def validate_properties!
    # If using custom download URL, checksum is required
    if new_resource.download_url_override && !new_resource.checksum
      raise Chef::Exceptions::ValidationFailed,
            'checksum property is required when using download_url_override'
    end

    # If not using custom URL, license_key is required
    if !new_resource.download_url_override && !new_resource.license_key
      raise Chef::Exceptions::ValidationFailed,
            'license_key is required for downloading Chef packages from commercial API. ' \
            'Set via resource property or CHEF_LICENSE_KEY environment variable.'
    end
  end

  # Validates required properties
  def validate_properties!
    # If using custom download URL, checksum is required
    if new_resource.download_url_override && !new_resource.checksum
      raise Chef::Exceptions::ValidationFailed,
            'checksum property is required when using download_url_override'
    end

    # If not using custom URL, license_key is required
    if !new_resource.download_url_override && !new_resource.license_key
      raise Chef::Exceptions::ValidationFailed,
            'license_key is required for downloading Chef packages from commercial API. ' \
            'Set via resource property or CHEF_LICENSE_KEY environment variable.'
    end
  end

  # Gets current Chef Infra Client version
  # @return [Gem::Version] Current installed version
  def current_chef_version
    @current_chef_version ||= begin
      version_output = shell_out!('chef-client --version').stdout.strip
      version_match = version_output.match(/Chef Infra Client:?\s*(\d+\.\d+\.\d+)/)

      if version_match
        Gem::Version.new(version_match[1])
      else
        raise Chef::Exceptions::ValidationFailed,
              "Could not parse Chef client version from: '#{version_output}'"
      end
                              rescue Mixlib::ShellOut::ShellCommandFailed => e
                                raise Chef::Exceptions::ValidationFailed,
                                      "Failed to get Chef client version: #{e.message}"
    end
  end

  # Checks if upgrade is needed
  # @param target_version [Gem::Version] Desired version
  # @return [Boolean] true if upgrade needed
  def upgrade_needed?(target_version)
    current_version = current_chef_version

    Chef::Log.info("Current Chef Infra Client version: #{current_version}")
    Chef::Log.info("Target Chef Infra Client version: #{target_version}")

    if current_version == target_version
      Chef::Log.info("Already at target version #{target_version}")
      false
    elsif current_version > target_version
      if new_resource.prevent_downgrade
        Chef::Log.warn("Current version #{current_version} is newer than target #{target_version}. Skipping downgrade (prevent_downgrade=true)")
        false
      else
        Chef::Log.warn("Downgrading from #{current_version} to #{target_version}")
        true
      end
    else
      Chef::Log.info("Upgrade needed from #{current_version} to #{target_version}")
      true
    end
  end

  # Resolves package download details
  # Returns URL and checksum for the Chef package
  # @return [Hash] Contains :url, :checksum, :version
  def resolve_package_details
    # Case 1: User provided custom download URL (airgap/offline)
    if new_resource.download_url_override
      Chef::Log.info("Using custom download URL: #{new_resource.download_url_override}")
      return {
        url: new_resource.download_url_override,
        checksum: new_resource.checksum,
        version: new_resource.version,
      }
    end

    # Case 2: Fetch from Chef commercial API
    Chef::Log.info('Resolving package URL from Chef commercial API')
    package_info = ChefClientUpdaterEnterprise::ChefIcePackageHelper.resolve_package_url(
      new_resource.version,
      new_resource.license_key,
      node
    )

    Chef::Log.info("Resolved package version: #{package_info[:version]}")
    Chef::Log.info("Package URL: #{package_info[:url]}")
    Chef::Log.info("Package type: #{package_info[:package_type]}")

    package_info
  end
end

action :upgrade do
  # Validate properties
  validate_properties!

  # Resolve package details (URL, checksum, version)
  package_details = resolve_package_details

  # Parse and validate target version
  target_version = Gem::Version.new(package_details[:version])

  # Validate version is 19.0.0 or above
  if target_version < Gem::Version.new('19.0.0')
    raise Chef::Exceptions::UnsupportedAction,
          "This resource only supports Chef Infra Client 19.0.0 and above. Requested: #{target_version}"
  end

  # Check if upgrade is needed (idempotency)
  unless upgrade_needed?(target_version)
    Chef::Log.info('No upgrade needed. Chef Infra Client is at desired version.')
    return
  end

  converge_by("Upgrade Chef Infra Client from #{current_chef_version} to #{target_version}") do
    # Install mixlib-install gem (only when upgrade is needed)
    chef_gem 'mixlib-install' do
      version '~> 3.14'
      compile_time false
    end

    # Run pre-install hooks
    run_pre_install_hooks

    # Generate installation script using mixlib-install
    Chef::Log.info('Generating installation script using mixlib-install')
    install_script = generate_install_script(
      package_details[:url],
      package_details[:checksum],
      package_details[:version]
    )

    # Execute the installation
    Chef::Log.info("Installing Chef Infra Client #{target_version} using native packages")
    if platform?('windows')
      Chef::Log.info('Executing Chef Infra Client installation on Windows')

      # Modify the generated script to properly pass CHEF_PRESERVE_OMNIBUS to msiexec
      # MSI properties must be passed as command-line arguments to msiexec, not environment variables
      Chef::Log.info('Injecting CHEF_PRESERVE_OMNIBUS property into msiexec command')
      
      # Add CHEF_PRESERVE_OMNIBUS=1 to the msiexec ArgumentList string
      install_script = install_script.gsub(
        /(-ArgumentList\s+".*?\$msi.*?)("\s+-)/,
        '\1 CHEF_PRESERVE_OMNIBUS=1\2'
      )

      powershell_script 'Install Chef Infra Client via mixlib-install' do
        code install_script
        timeout new_resource.install_timeout
        action :run
      end
    else
      Chef::Log.info('Executing Chef Infra Client installation on Linux')

      bash 'Install Chef Infra Client via mixlib-install' do
        code install_script
        timeout new_resource.install_timeout
        environment({ 'CHEF_PRESERVE_OMNIBUS' => '1' })
        live_stream true
        action :run
      end
    end

    Chef::Log.info('Chef Infra Client installation completed successfully')

    # Verify installation by checking chef-client version
    # This works for both HAB-based (C:\hab) and omnibus-based (C:\opscode) installs
    begin
      version_check = shell_out('chef-client --version')
      Chef::Log.info("Post-install verification: #{version_check.stdout.strip}")
    rescue => e
      Chef::Log.warn("Could not verify chef-client installation: #{e.message}")
    end

    Chef::Log.info("Chef Infra Client successfully upgraded to #{target_version}")

    # Run post-install hooks
    run_post_install_hooks

    Chef::Log.info('Upgrade complete!')
    Chef::Log.info('Note: The old omnibus installation (if present) has NOT been removed.')
    Chef::Log.info('Use the cleanup_omnibus_chef_client resource to remove it after verifying the upgrade.')
  end
end
