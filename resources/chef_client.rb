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

property :license_key, String,
         description: 'License key for Chef Infra Client',
         required: false,
         sensitive: true

property :license_server, String,
         description: 'License server URL',
         default: 'https://services.chef.io'

property :preserve_omnibus, [true, false],
         description: 'Whether to preserve existing omnibus installation',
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
    if new_resource.mode == 'online' && new_resource.migrate_download_url.nil? && new_resource.license_key.nil?
      raise Chef::Exceptions::ValidationFailed,
            "Either migrate_download_url or license_key is required when mode is 'online'"
    end

    # Ensure either version or chef_client_download_url is provided
    if new_resource.version.nil? && new_resource.chef_client_download_url.nil?
      raise Chef::Exceptions::ValidationFailed,
            'Either version or chef_client_download_url must be provided'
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

  # Helper method to resolve target Chef Infra Client version
  # Supports explicit version values and the special 'latest' value
  def resolved_target_version
    requested_version = new_resource.version.to_s.strip

    return requested_version unless requested_version.casecmp('latest').zero?

    unless new_resource.license_key
      raise Chef::Exceptions::ValidationFailed,
            "license_key is required when version is set to 'latest'"
    end

    Chef::Log.info("Version is set to 'latest'. Fetching latest version from chef-ice API")
    latest_version = ChefClientUpdaterEnterprise::ChefIceHelper.fetch_latest_version(new_resource.license_key)
    Chef::Log.info("Resolved latest Chef Infra Client version: #{latest_version}")

    latest_version
  end

  # Helper method to get migrate-ice download URL
  def get_migrate_download_url
    # If user provided a URL, use it
    return new_resource.migrate_download_url if new_resource.migrate_download_url

    # Otherwise, fetch from API using license key
    unless new_resource.license_key
      raise Chef::Exceptions::ValidationFailed,
            'Either migrate_download_url or license_key must be provided to download migrate-ice'
    end

    Chef::Log.info('Fetching migrate-ice download URL from API')

    # Fetch latest version
    migrate_version = ChefClientUpdaterEnterprise::MigrateIceHelper.fetch_latest_version(new_resource.license_key)
    Chef::Log.info("Latest migrate-ice version: #{migrate_version}")

    # Get download info for all platforms
    download_info = ChefClientUpdaterEnterprise::MigrateIceHelper.get_all_platform_urls(migrate_version, new_resource.license_key)

    # Select based on platform
    if platform?('windows')
      download_info[:windows]['url']
    else
      download_info[:linux]['url']
    end
  end

  # Helper method to get platform-specific file paths and extensions
  def platform_specific_paths
    if platform?('windows')
      {
        archive_extension: '.zip',
        executable_name: 'migrate-ice.exe',
        cache_path: Chef::Config[:file_cache_path].tr('/', '\\'),
      }
    else
      {
        archive_extension: '.tar',
        executable_name: 'migrate-ice',
        cache_path: Chef::Config[:file_cache_path],
      }
    end
  end

  # Helper method to get archive file name
  def archive_filename
    "migrate-ice#{platform_specific_paths[:archive_extension]}"
  end

  # Helper method to get migrate executable path
  def migrate_executable_path
    ::File.join(platform_specific_paths[:cache_path], platform_specific_paths[:executable_name])
  end

  # Helper method to check if migrate tool exists
  def migrate_tool_exists?
    ::File.exist?(migrate_executable_path)
  end

  # Helper method to schedule deferred cleanup for Linux
  def create_deferred_cleanup_linux(script_path)
    # Skip cleanup if preserve_omnibus is true
    if new_resource.preserve_omnibus
      Chef::Log.info('preserve_omnibus is true, skipping old installation cleanup')
      return
    end

    # Make script executable
    file script_path do
      mode '0755'
      action :create
    end

    # Try to schedule using 'at' command (most universal across distros)
    if shell_out('which at').exitstatus.zero?
      Chef::Log.info('Using at command to schedule cleanup')
      bash 'schedule-cleanup-with-at' do
        code <<~BASH
          echo "bash #{script_path}" | at now + 1 minute 2>&1 | tee -a #{::File.join(Chef::Config[:file_cache_path], 'chef-cleanup.log')}
        BASH
        action :run
      end
    # Fallback: Use systemd-run if available
    elsif shell_out('which systemd-run').exitstatus.zero?
      Chef::Log.info('Using systemd-run to schedule cleanup')
      bash 'schedule-cleanup-with-systemd' do
        code "systemd-run --on-active=60s --unit=chef-client-cleanup bash #{script_path}"
        action :run
      end
    # Final fallback: Background process with nohup
    else
      Chef::Log.info('Using background process to schedule cleanup')
      bash 'schedule-cleanup-with-nohup' do
        code "nohup bash #{script_path} > /dev/null 2>&1 &"
        action :run
      end
    end

    Chef::Log.info('Old Chef installation cleanup has been scheduled to run after this Chef run completes.')
    Chef::Log.info("Monitor cleanup progress in: #{::File.join(Chef::Config[:file_cache_path], 'chef-cleanup.log')}")
  end

  # Helper method to create scheduled task for deferred cleanup
  def create_deferred_cleanup_windows(script_path)
    # Skip cleanup if preserve_omnibus is true
    if new_resource.preserve_omnibus
      Chef::Log.info('preserve_omnibus is true, skipping old installation cleanup')
      return
    end

    task_name = 'ChefClientCleanup'

    # Remove existing task if present (ignore errors if task doesn't exist)
    powershell_script 'remove-existing-cleanup-task' do
      code "Unregister-ScheduledTask -TaskName '#{task_name}' -Confirm:$false -ErrorAction SilentlyContinue; exit 0"
      action :run
    end

    # Create new scheduled task that runs immediately
    powershell_script 'create-deferred-cleanup-task' do
      code <<~POWERSHELL
        $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-ExecutionPolicy Bypass -NoProfile -File "#{script_path}"'
        $trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddSeconds(5)
        $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable

        Register-ScheduledTask -TaskName '#{task_name}' -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null

        Write-Output "Scheduled task '#{task_name}' created successfully"
      POWERSHELL
      action :run
    end

    Chef::Log.info('Old Chef installation cleanup has been scheduled to run after this Chef run completes.')
    Chef::Log.info("Cleanup will execute via scheduled task '#{task_name}' after the current Chef process exits.")
    Chef::Log.info("Monitor cleanup progress in: #{::File.join(Chef::Config[:file_cache_path], 'chef-cleanup.log')}")
  end
end

action :upgrade do
  # Validate required properties
  validate_properties!

  # Resolve and parse desired version
  resolved_version = resolved_target_version
  target_version = Gem::Version.new(resolved_version)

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

    # Get migrate-ice download URL
    migrate_url = get_migrate_download_url
    Chef::Log.info("Migrate-ice download URL: #{migrate_url}")

    # Download migrate-ice
    remote_file "#{Chef::Config[:file_cache_path]}/#{archive_filename}" do
      source migrate_url
    end

    # Extract the migrate-ice using the archive_file resource
    archive_file 'extract-migrate-ice' do
      path "#{Chef::Config[:file_cache_path]}/#{archive_filename}"
      destination Chef::Config[:file_cache_path]
      overwrite true
      action :extract
    end

    # Make migrate-ice executable (Unix/Linux only)
    file migrate_executable_path do
      mode '0755'
      action :touch
      only_if { migrate_tool_exists? }
      not_if { platform?('windows') }
    end

    # Build the command with conditional parameters
    migrate_command = []

    # Use proper executable path - PowerShell requires & operator for quoted paths
    migrate_command << if platform?('windows')
                         "& \"#{migrate_executable_path}\" apply #{new_resource.mode}"
                       else
                         "#{migrate_executable_path} apply #{new_resource.mode}"
                       end

    # Add optional parameters only if they are provided
    if new_resource.version
      migrate_command << "--chef-version #{resolved_version}"
      migrate_command << "--license-key #{new_resource.license_key}" if new_resource.license_key
      migrate_command << "--license-server #{new_resource.license_server}" if new_resource.license_server != 'https://services.chef.io'
    elsif new_resource.chef_client_download_url
      migrate_command << "--download-url \"#{new_resource.chef_client_download_url}\""
    end

    # Always preserve the old installation during migration to avoid file lock issues
    # The cleanup will be handled separately based on the preserve_omnibus attribute
    migrate_command << '--preserve-omnibus=true'
    migrate_command << "--symlink=#{new_resource.symlink}"

    # Skip Unix-specific options on Windows
    unless platform?('windows')
      migrate_command << "--fstab #{new_resource.fstab}"
      migrate_command << "--selinux-profile #{new_resource.selinux_profile}" if new_resource.selinux_profile
      migrate_command << "--selinux-ignore-warnings=#{new_resource.selinux_ignore_warnings}"
    end

    migrate_command << "--process-config #{new_resource.process_config}"
    migrate_command << "--habitat-upgrade=#{new_resource.habitat_upgrade}"
    migrate_command << '--debug' if new_resource.debug

    # Log the complete migrate command for debugging
    Chef::Log.info("Executing migrate command: #{migrate_command.join(' ')}")

    # Log cleanup behavior based on preserve_omnibus setting
    if new_resource.preserve_omnibus
      Chef::Log.info('The old installation directory will be preserved (preserve_omnibus=true)')
    else
      Chef::Log.info('The old installation will be cleaned up after this Chef run completes')
    end

    # Run migrate tool using platform-appropriate command
    if platform?('windows')
      Chef::Log.info('Running Chef Infra Client upgrade on Windows with preserve-omnibus enabled')

      # Run migrate-ice with preserve-omnibus=true to avoid DLL lock issues during upgrade
      # If this resource fails (non-zero exit code), Chef will stop execution automatically
      # and the cleanup resources below will never execute, preserving /opscode
      powershell_script 'run-migrate-ice' do
        code migrate_command.join(' ')
        action :run
      end

      Chef::Log.info('migrate-ice completed successfully')

      # Schedule deferred cleanup of old installation directory (only if migration succeeded)
      Chef::Log.info('Scheduling cleanup of old Chef installation directory (C:\\opscode)')

      # Create the PowerShell cleanup script from template
      script_path = ::File.join(Chef::Config[:file_cache_path], 'chef-cleanup-deferred.ps1')

      template script_path do
        source 'chef-cleanup-windows.ps1.erb'
        cookbook 'chef_client_updater_enterprise'
        variables(
          chef_pid: Process.pid,
          log_path: ::File.join(Chef::Config[:file_cache_path], 'chef-cleanup.log').tr('/', '\\'),
          old_install_path: 'C:\\opscode'
        )
        action :create
      end

      # Create scheduled task for deferred cleanup
      create_deferred_cleanup_windows(script_path)

    else
      Chef::Log.info('Running Chef Infra Client upgrade on Linux with preserve-omnibus enabled')

      # Run migrate-ice with preserve-omnibus=true to avoid file lock issues during upgrade
      # If this resource fails (non-zero exit code), Chef will stop execution automatically
      # and the cleanup resources below will never execute, preserving /opt/chef
      bash 'run-migrate-ice' do
        code migrate_command.join(' ')
        action :run
        live_stream true
      end

      Chef::Log.info('migrate-ice completed successfully')

      # Schedule deferred cleanup of old installation directory (only if migration succeeded)
      Chef::Log.info('Scheduling cleanup of old Chef installation directory (/opt/chef)')

      # Create the bash cleanup script from template
      script_path = ::File.join(Chef::Config[:file_cache_path], 'chef-cleanup-deferred.sh')

      template script_path do
        source 'chef-cleanup-linux.sh.erb'
        cookbook 'chef_client_updater_enterprise'
        mode '0755'
        variables(
          chef_pid: Process.pid,
          log_path: ::File.join(Chef::Config[:file_cache_path], 'chef-cleanup.log'),
          old_install_path: '/opt/chef'
        )
        action :create
      end

      # Schedule deferred cleanup
      create_deferred_cleanup_linux(script_path)

    end

    Chef::Log.info('Chef Infra Client upgrade completed successfully!')
    if new_resource.preserve_omnibus
      Chef::Log.info('Old installation directory has been preserved (preserve_omnibus=true).')
    else
      Chef::Log.info('Old installation directory will be removed after Chef exits.')
    end

    # Run post-install hooks
    run_post_install_hooks
  end
end
