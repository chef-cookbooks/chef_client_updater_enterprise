# chef_client_updater_enterprise

[![License](https://img.shields.io/badge/License-Apache%202.0-green.svg)](https://opensource.org/licenses/Apache-2.0)

This cookbook provides custom resources for upgrading Chef Infra Client to Habitat-based versions (19.0+) using native package installation (RPM, DEB, MSI). It leverages mixlib-install for reliable, idempotent upgrades with built-in safety mechanisms.

## Requirements

### Platforms
- Ubuntu / Debian (DEB packages)
- Red Hat Enterprise Linux / CentOS / Oracle Linux / Amazon Linux / Fedora (RPM packages)
- Windows Server 2019+ / Windows 10+ (MSI packages)

### Chef
- Chef Infra Client 16.0+

### Dependencies
- mixlib-install gem (~> 3.14) - automatically installed if not present

## Resources

This cookbook provides two custom resources:

- **`chef_client_updater_enterprise`** - Upgrades Chef Infra Client to version 19.0+ using native packages
- **`cleanup_omnibus_chef_client`** - Removes old omnibus Chef installations (optional)

See [documentation/](documentation/) for detailed resource documentation.

## Usage

The resource supports two installation modes:

### Mode 1: Online Installation (Chef Commercial API)

Download packages directly from Chef's commercial API. **Requires a license key**.

```ruby
# Using license_key property
chef_client_updater_enterprise 'upgrade_to_chef_19' do
  version '19.2.12'  # or 'latest'
  license_key 'your-license-key-here'
  action :upgrade
end

# OR using CHEF_LICENSE_KEY environment variable
# export CHEF_LICENSE_KEY='your-license-key-here'
chef_client_updater_enterprise 'upgrade_to_chef_19' do
  version '19.2.12'  # or 'latest'
  action :upgrade
end
```

### Mode 2: Airgap/Offline Installation

Use a custom package URL (internal mirror, S3, etc.). **Does NOT require a license key**.

```ruby
chef_client_updater_enterprise 'airgap_upgrade' do
  version '19.2.12'
  download_url_override 'https://internal-mirror.example.com/chef-ice-19.2.12-1.el9.x86_64.rpm'
  checksum 'abc123def456...'  # SHA-256 checksum (required for verification)
  action :upgrade
end
```

**Important**: When using `download_url_override`, you MUST provide the `checksum` property. The `license_key` is NOT needed in airgap mode.

### Installation Method

This cookbook uses **native package installation** via mixlib-install:

- **Linux**: Installs RPM (RHEL/CentOS/Fedora) or DEB (Ubuntu/Debian) packages using system package managers
- **Windows**: Installs MSI packages using Windows Installer

The installation is:
- **Idempotent**: Skips if already at target version
- **Safe**: Validates version requirements (19.0.0+)
- **Smart**: Automatically detects platform and architecture
- **Licensed**: Uses Chef commercial API for package downloads (online mode only)

### Important: Omnibus Cleanup

If upgrading from Chef Infra Client 17 or 18 (omnibus-based), the old installation at `/opt/chef` (Linux) or `C:\opscode` (Windows) may remain after installing Chef 19+. This is expected behavior as Habitat-based Chef 19 uses different installation paths.

**To clean up old omnibus installations:**

```ruby
# After verifying Chef 19 works correctly
cleanup_omnibus_chef_client 'cleanup' do
  action :cleanup
end
```

This separation allows you to:
- Verify the new Chef 19 installation works before removing old files
- Roll back if needed (by reinstalling old version)
- Control when cleanup happens

### Complete Workflow Example

```ruby
# 1. Upgrade to Chef 19 with hooks
chef_client_updater_enterprise 'upgrade_to_chef_19' do
  version 'latest'
  license_key 'your-license-key'
  install_timeout 1800

  # Pre-install: Stop services, backup configs, etc.
  pre_install_script [
    'echo "Stopping Chef client service..."',
    'systemctl stop chef-client || true',
  ]

  # Post-install: Verify installation, restart services
  post_install_script [
    'echo "Verifying Chef 19 installation..."',
    'chef-client --version',
    'systemctl start chef-client || true',
  ]

  action :upgrade
end

# 2. Cleanup old installation (after verifying Chef 19 works)
cleanup_omnibus_chef_client 'remove_old_chef' do
  action :cleanup
end
```

### Using Pre/Post Install Hooks

The resource supports running custom shell commands before and after installation:

```ruby
chef_client_updater_enterprise 'upgrade' do
  version '19.2.12'
  license_key 'your-license-key'

  # Platform-specific pre-install hooks
  pre_install_script(
    if platform?('windows')
      [
        'Write-Host "Preparing for upgrade..."',
        'Stop-Service chef-client -ErrorAction SilentlyContinue',
        'Get-Process chef-client | Stop-Process -Force -ErrorAction SilentlyContinue',
      ]
    else
      [
        'echo "Preparing for upgrade..."',
        'systemctl stop chef-client || true',
        '/opt/chef/bin/chef-client --version > /tmp/pre-upgrade-version.txt',
      ]
    end
  )

  # Post-install hooks for verification
  post_install_script(
    if platform?('windows')
      [
        'Write-Host "Verifying upgrade..."',
        'chef-client --version',
        'Test-Path C:\hab\bin\chef-client.bat',
      ]
    else
      [
        'echo "Verifying upgrade..."',
        'chef-client --version',
        'which chef-client',
        'ls -la /hab/bin/chef-client',
      ]
    end
  )

  action :upgrade
end
```

**Note**: All configuration is done via resource properties. The attributes file (`attributes/default.rb`) is deprecated and will be removed in a future version.


```ruby
# Step 1: Upgrade to Chef 19
chef_client_updater_enterprise 'upgrade' do
  version '19.2.12'
  license_key 'tmns-xxxxx-xxxxx-xxxxx'
  action :upgrade
end

# Step 2: Run Chef and verify everything works
# (Monitor for a few days/weeks)

# Step 3: Clean up old omnibus installation
cleanup_omnibus_chef_client 'cleanup' do
  action :cleanup
end
```

## License and Authors

- **Copyright**: 2025, The Authors
- **License**: Apache License, Version 2.0

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes with tests
4. Run the test suite
5. Submit a pull request

