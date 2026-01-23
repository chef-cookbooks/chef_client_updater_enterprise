#
# Cookbook:: chef_client_updater_enterprise
# Resource:: chef_client
#
# Copyright:: 2025, The Authors, All Rights Reserved.
#
# Custom resource for upgrading Chef Infra Client

provides :chef_client_updater_enterprise
unified_mode true

# Resource properties with defaults and validation
property :version, String,
         description: 'The target version of Chef Infra Client to upgrade to (e.g., 19.1.150)',
         required: true

property :mode, String,
         description: 'Installation mode for the upgrade',
         default: 'online',
         equal_to: %w(online offline)

property :migrate_download_url, String,
         description: 'URL to download the migrate tool (mandatory for online mode)',
         required: false

property :chef_client_download_url, String,
         description: 'Override URL for downloading Chef Infra Client',
         required: false
         # DEPRECATED: This will be removed in future versions. Use version instead.

property :license_key, String,
         description: 'License key for Chef Infra Client',
         required: false,
         sensitive: true

property :license_server, String,
         description: 'License server URL',
         default: 'https://services.chef.io'

property :preserve, [true, false],
         description: 'Whether to preserve existing configuration',
         default: false

property :symlink, [true, false],
         description: 'Whether to create symlinks',
         default: false

property :fstab, String,
         description: 'How to handle fstab entries',
         default: 'apply',
         equal_to: %w(apply ignore error)

property :process_config, String,
         description: 'How to process configuration files',
         default: 'error',
         equal_to: %w(apply ignore error)

property :selinux_profile, String,
         description: 'SELinux profile to use',
         required: false

property :selinux_ignore_warnings, [true, false],
         description: 'Whether to ignore SELinux warnings',
         default: false

property :habitat_upgrade, [true, false],
         description: 'Whether to upgrade Habitat',
         default: false

property :debug, [true, false],
         description: 'Enable debug mode for migrate tool',
         default: false

property :pre_install_script, Array,
         description: 'Array of scripts to run before installation',
         default: lazy { node['chef_client_updater']['pre_install_script'] || [] }

property :post_install_script, Array,
         description: 'Array of scripts to run after installation',
         default: lazy { node['chef_client_updater']['post_install_script'] || [] }

# Default action
default_action :upgrade

action_class do
  # Helper method to run pre-install hooks
  def run_pre_install_hooks
    Array(new_resource.pre_install_script).each do |script|
      execute "chef_client_updater pre-install script: #{script}" do
        command script
        action :run
      end
    end
  end

  # Helper method to run post-install hooks
  def run_post_install_hooks
    Array(new_resource.post_install_script).each do |script|
      execute "chef_client_updater post-install script: #{script}" do
        command script
        action :run
      end
    end
  end

  # Helper method to validate required properties
  def validate_properties!
    if new_resource.mode == 'online' && new_resource.migrate_download_url.nil?
      raise Chef::Exceptions::ValidationFailed,
            "migrate_download_url is required when mode is 'online'"
    end
    
    # Ensure either version or chef_client_download_url is provided
    if new_resource.version.nil? && new_resource.chef_client_download_url.nil?
      raise Chef::Exceptions::ValidationFailed,
            "Either version or chef_client_download_url must be provided"
    end
  end

  # Helper method to get current Chef client version
  def current_chef_version
    @current_chef_version ||= begin
      # Get the installed Chef client version from the system
      version_output = shell_out!('chef-client --version').stdout.strip

      # Parse version from output like "Chef Infra Client: 18.4.12"
      version_match = version_output.match(/Chef Infra Client:?\s*(\d+\.\d+\.\d+)/)
      if version_match
        Gem::Version.new(version_match[1])
      else
        # Fail fast if we can't parse the version
        raise Chef::Exceptions::ValidationFailed,
              "Could not parse Chef client version from output: '#{version_output}'. " \
              "Expected format: 'Chef Infra Client: X.Y.Z'"
      end
                              rescue Mixlib::ShellOut::ShellCommandFailed => e
                                # Fail fast if the command fails
                                raise Chef::Exceptions::ValidationFailed,
                                      "Failed to get Chef client version by running 'chef-client --version': #{e.message}. " \
                                      'Ensure Chef Infra Client is properly installed and accessible in PATH.'
    end
  end

  # Helper method to check if upgrade is needed
  def upgrade_needed?(target_version)
    current_version = current_chef_version

    Chef::Log.info("Current Chef Infra Client version: #{current_version}")
    Chef::Log.info("Desired Chef Infra Client version: #{target_version}")

    if current_version == target_version
      Chef::Log.info("Chef Infra Client is already at the desired version #{target_version}. Up-to-date, no upgrade needed.")
      false
    elsif current_version > target_version
      Chef::Log.warn("Current Chef Infra Client version #{current_version} is newer than desired version #{target_version}. Skipping downgrade.")
      false
    else
      Chef::Log.info("Chef Infra Client upgrade needed from #{current_version} to #{target_version}")
      true
    end
  end

  # Helper method to get platform-specific file paths and extensions
  def platform_specific_paths
    if platform?('windows')
      {
        archive_extension: '.tgz',
        executable_name: 'chef-migrate.exe',
        cache_path: Chef::Config[:file_cache_path].tr('/', '\\'),
      }
    else
      {
        archive_extension: '.tgz',
        executable_name: 'chef-migrate',
        cache_path: Chef::Config[:file_cache_path],
      }
    end
  end

  # Helper method to get archive file name
  def archive_filename
    "migrate-tool#{platform_specific_paths[:archive_extension]}"
  end

  # Helper method to get migrate executable path
  def migrate_executable_path
    ::File.join(platform_specific_paths[:cache_path], platform_specific_paths[:executable_name])
  end

  # Helper method to check if migrate tool exists
  def migrate_tool_exists?
    ::File.exist?(migrate_executable_path)
  end
end

action :upgrade do
  # Validate required properties
  validate_properties!

  # Parse desired version
  target_version = Gem::Version.new(new_resource.version)

  # First check: Ensure desired version is 19.0.0 or above
  if target_version < Gem::Version.new('19.0.0')
    Chef::Log.warn("Desired Chef Infra Client version #{target_version} is below 19.0.0. This resource only supports versions 19.0.0 and above.")
    raise Chef::Exceptions::UnsupportedAction,
          "This resource only supports Chef Infra Client versions 19.0.0 and above. Requested version: #{target_version}"
  end

  Chef::Log.info("Chef Infra Client version #{target_version} is 19.0.0 or above. Using new execution path.")

  # Check if upgrade is needed for idempotency
  unless upgrade_needed?(target_version)
    current_version = current_chef_version
    Chef::Log.info("Chef Infra Client is already at desired version #{target_version} or newer (current: #{current_version}). Skipping upgrade.")
    new_resource.updated_by_last_action(false)
    return
  end

  converge_by("upgrading Chef Infra Client from #{current_chef_version} to #{target_version}") do
    run_pre_install_hooks

    # Download migrate tool
    remote_file "#{Chef::Config[:file_cache_path]}/#{archive_filename}" do
      source new_resource.migrate_download_url
      action :create_if_missing
      not_if { new_resource.migrate_download_url.nil? || new_resource.migrate_download_url.empty? }
    end

    # Extract the migrate tool using the archive_file resource
    archive_file 'extract-migrate-tool' do
      path "#{Chef::Config[:file_cache_path]}/#{archive_filename}"
      destination Chef::Config[:file_cache_path]
      overwrite true
      action :extract
      not_if { migrate_tool_exists? }
      not_if { new_resource.migrate_download_url.nil? || new_resource.migrate_download_url.empty? }
    end

    # Make migrate tool executable (Unix/Linux only)
    file migrate_executable_path do
      mode '0755'
      action :touch
      only_if { migrate_tool_exists? }
      not_if { platform?('windows') }
    end

    # Build the command with conditional parameters
    migrate_command = []

    # Use proper executable path with quotes for Windows
    executable_path = platform?('windows') ? "\"#{migrate_executable_path}\"" : migrate_executable_path
    migrate_command << "#{executable_path} apply #{new_resource.mode}"

    # Add optional parameters only if they are provided
    # Prefer --chef-version (new approach) over --download-url (legacy/deprecated)
    if new_resource.version
      migrate_command << "--chef-version #{new_resource.version}"
    elsif new_resource.chef_client_download_url
      # DEPRECATED: This will be removed in future versions
      migrate_command << "--download-url \"#{new_resource.chef_client_download_url}\""
    end
    migrate_command << "--license-key #{new_resource.license_key}" if new_resource.license_key
    migrate_command << "--license-server #{new_resource.license_server}" if new_resource.license_server != 'https://services.chef.io'
    migrate_command << "--preserve-omnibus=#{new_resource.preserve}"
    migrate_command << "--symlink=#{new_resource.symlink}"

    # Skip Unix-specific options on Windows
    unless platform?('windows')
      migrate_command << "--fstab #{new_resource.fstab}"
      migrate_command << "--selinux-profile #{new_resource.selinux_profile}" if new_resource.selinux_profile
      migrate_command << "--selinux-ignore-warnings=#{new_resource.selinux_ignore_warnings}"
    end

    migrate_command << "--process-config #{new_resource.process_config}"
    migrate_command << "--habitat-upgrade=#{new_resource.habitat_upgrade}"
    migrate_command << "--debug" if new_resource.debug

    # Log the complete migrate command for debugging
    Chef::Log.info("Executing migrate command: #{migrate_command.join(' ')}")

    # Run migrate tool using platform-appropriate command
    if platform?('windows')
      powershell_script 'run-migrate-tool' do
        code migrate_command.join(' ')
        action :run
        live_stream true
        returns [0]
        only_if { migrate_tool_exists? }
      end
    else
      bash 'run-migrate-tool' do
        code migrate_command.join(' ')
        action :run
        live_stream true
        returns [0]
        only_if { migrate_tool_exists? }
      end
    end

    # Run post-install hooks
    run_post_install_hooks
  end
end
