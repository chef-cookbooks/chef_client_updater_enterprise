# chef_client_updater_enterprise

This cookbook provides a custom resource for upgrading Chef Infra Client in enterprise environments. It follows Chef best practices and provides an idempotent way to upgrade Chef Infra Client versions 19.0.0 and above.

## Requirements

### Platforms
- Ubuntu
- Debian
- Red Hat Enterprise Linux
- CentOS
- Oracle Linux
- Scientific Linux
- Amazon Linux
- Fedora
- Windows Server 2016+
- Windows 10+

### Chef
- Chef Infra Client 16.0+

### Cookbooks
- `archive` (>= 6.0.0) - For extracting the migrate tool

## Platform Support

This cookbook supports both Unix/Linux and Windows platforms with platform-specific handling:

### Unix/Linux
- Uses `.tgz` archive format for migrate tool
- Supports all configuration options including SELinux and fstab settings
- Uses `bash` resource for command execution
- Sets executable permissions with `chmod`

### Windows
- Uses `.tgz` archive format for migrate tool
- Automatically excludes Unix-specific options (fstab, SELinux)
- Uses `powershell_script` resource for command execution
- Handles Windows file paths and executable extensions

## Custom Resource

### `chef_client_updater_enterprise_chef_client`

Provides an idempotent resource to upgrade Chef Infra Client using the migrate tool for versions 19.0.0 and above.

#### Actions
- `:upgrade` - (default) Upgrades Chef Infra Client to the specified version

#### Properties

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `desired_version` | String | - | **Required.** The desired version of Chef Infra Client to upgrade to |
| `mode` | String | `'online'` | Installation mode. Valid values: `'online'`, `'offline'` |
| `migrate_download_url` | String | `nil` | **Required for online mode.** URL to download the migrate tool (platform-specific format) |
| `chef_client_download_url` | String | `nil` | Override URL for downloading Chef Infra Client |
| `license_key` | String | `nil` | License key for Chef Infra Client (sensitive) |
| `license_server` | String | `'https://services.chef.io'` | License server URL |
| `preserve` | Boolean | `false` | Whether to preserve existing configuration |
| `symlink` | Boolean | `false` | Whether to create symlinks |
| `fstab` | String | `'apply'` | **Unix/Linux only.** How to handle fstab entries. Valid values: `'apply'`, `'ignore'`, `'error'` |
| `process_config` | String | `'error'` | How to process configuration files. Valid values: `'apply'`, `'ignore'`, `'error'` |
| `selinux_profile` | String | `nil` | **Unix/Linux only.** SELinux profile to use |
| `selinux_ignore_warnings` | Boolean | `false` | **Unix/Linux only.** Whether to ignore SELinux warnings |
| `habitat_upgrade` | Boolean | `false` | Whether to upgrade Habitat |
| `pre_install_script` | Array | `[]` | Array of scripts to run before installation (platform-specific commands) |
| `post_install_script` | Array | `[]` | Array of scripts to run after installation (platform-specific commands) |

## Usage

### Basic Usage

```ruby
chef_client_updater_enterprise 'upgrade_chef_client' do
  desired_version '19.1.0'
  mode 'online'
  migrate_download_url 'https://example.com/migrate-tool.tgz'  # Both Linux/Unix and Windows
  action :upgrade
end
```

### Platform-Specific Examples

#### Linux/Unix Example
```ruby
chef_client_updater_enterprise 'linux_upgrade' do
  desired_version '19.1.0'
  mode 'online'
  migrate_download_url 'https://packages.chef.io/files/stable/chef-migrate/latest/ubuntu/22.04/chef-migrate_latest_amd64.tar.gz'
  preserve true
  fstab 'apply'
  selinux_profile 'chef-client'
  pre_install_script [
    'systemctl stop chef-client',
    'ps aux | grep chef-client'
  ]
  post_install_script [
    'systemctl start chef-client',
    'chef-client --version'
  ]
  action :upgrade
end
```

#### Windows Example
```ruby
chef_client_updater_enterprise 'windows_upgrade' do
  desired_version '19.1.0'
  mode 'online'
  migrate_download_url 'https://packages.chef.io/files/stable/chef-migrate/latest/windows/2019/chef-migrate_latest_x64.tar.gz'
  preserve true
  pre_install_script [
    'Stop-Service chef-client -ErrorAction SilentlyContinue',
    'Get-Process chef-client -ErrorAction SilentlyContinue | Stop-Process -Force'
  ]
  post_install_script [
    'Start-Service chef-client',
    'chef-client --version'
  ]
  action :upgrade
end
```

### Advanced Usage with All Options

```ruby
chef_client_updater_enterprise_chef_client 'advanced_upgrade' do
  desired_version '19.1.0'
  mode 'online'
  migrate_download_url 'https://example.com/migrate-tool.tgz'
  chef_client_download_url 'https://custom-repo.example.com/chef-client'
  license_key 'your-license-key-here'
  license_server 'https://custom-license-server.example.com'
  preserve true
  symlink false
  fstab 'apply'
  process_config 'error'
  selinux_profile 'chef-client'
  selinux_ignore_warnings false
  habitat_upgrade false
  pre_install_script [
    'echo "Starting Chef Client upgrade"',
    'systemctl stop chef-client'
  ]
  post_install_script [
    'systemctl start chef-client',
    'echo "Chef Client upgrade completed"'
  ]
  action :upgrade
end
```

### Using Attributes

You can set default values using attributes in your wrapper cookbook:

```ruby
# In your wrapper cookbook's attributes file

# Platform-specific URLs
case node['platform_family']
when 'windows'
  default['chef_client_updater']['migrate_download_url'] = 'https://packages.chef.io/files/stable/chef-migrate/latest/windows/2019/chef-migrate_latest_x64.tar.gz'
  default['chef_client_updater']['pre_install_script'] = [
    'Stop-Service chef-client -ErrorAction SilentlyContinue',
    'Get-Process chef-client | Stop-Process -Force -ErrorAction SilentlyContinue'
  ]
  default['chef_client_updater']['post_install_script'] = [
    'Start-Service chef-client',
    'chef-client --version'
  ]
else
  default['chef_client_updater']['migrate_download_url'] = 'https://packages.chef.io/files/stable/chef-migrate/latest/ubuntu/22.04/chef-migrate_latest_amd64.tar.gz'
  default['chef_client_updater']['pre_install_script'] = [
    'systemctl stop chef-client',
    'ps aux | grep chef-client'
  ]
  default['chef_client_updater']['post_install_script'] = [
    'systemctl start chef-client',
    'chef-client --version'
  ]
end

default['chef_client_updater']['desired_version'] = '19.1.0'
default['chef_client_updater']['mode'] = 'online'
default['chef_client_updater']['license_key'] = 'your-license-key'
default['chef_client_updater']['preserve'] = true
```

Then in your recipe:

```ruby
chef_client_updater_enterprise 'upgrade_chef_client' do
  desired_version node['chef_client_updater']['desired_version']
  mode node['chef_client_updater']['mode']
  migrate_download_url node['chef_client_updater']['migrate_download_url']
  license_key node['chef_client_updater']['license_key']
  preserve node['chef_client_updater']['preserve']
  action :upgrade
end
```

## Attributes

| Attribute | Type | Default | Description |
|-----------|------|---------|-------------|
| `node['chef_client_updater']['mode']` | String | `'online'` | Installation mode |
| `node['chef_client_updater']['migrate_download_url']` | String | `nil` | URL to download migrate tool |
| `node['chef_client_updater']['chef_client_download_url']` | String | `nil` | Override URL for Chef client download |
| `node['chef_client_updater']['license_key']` | String | `nil` | License key |
| `node['chef_client_updater']['license_server']` | String | `'https://services.chef.io'` | License server |
| `node['chef_client_updater']['preserve']` | Boolean | `false` | Preserve configuration |
| `node['chef_client_updater']['symlink']` | Boolean | `false` | Create symlinks |
| `node['chef_client_updater']['fstab']` | String | `'apply'` | Handle fstab entries |
| `node['chef_client_updater']['process_config']` | String | `'error'` | Process config files |
| `node['chef_client']['selinux_profile']` | String | `nil` | SELinux profile |
| `node['chef_client_updater']['selinux_ignore_warnings']` | Boolean | `false` | Ignore SELinux warnings |
| `node['chef_client_updater']['habitat_upgrade']` | Boolean | `false` | Upgrade Habitat |
| `node['chef_client_updater']['pre_install_script']` | Array | `[]` | Pre-install scripts |
| `node['chef_client_updater']['post_install_script']` | Array | `[]` | Post-install scripts |
| `node['chef_client_updater']['desired_version']` | String | `'19.0.0'` | Default desired version |

## Features

### Cross-Platform Support

The custom resource automatically handles platform differences:

#### Unix/Linux Systems
- Downloads `.tgz` archive format
- Uses `bash` resource for command execution
- Sets executable permissions with `chmod 0755`
- Supports all configuration options including:
  - SELinux settings (`selinux_profile`, `selinux_ignore_warnings`)
  - File system table handling (`fstab`)
- Uses Unix-style file paths

#### Windows Systems
- Downloads `.tgz` archive format  
- Uses `powershell_script` resource for command execution
- Handles Windows file paths and `.exe` extensions
- Automatically excludes Unix-specific options:
  - `fstab` (not applicable on Windows)
  - `selinux_profile` and `selinux_ignore_warnings` (not applicable on Windows)
- Uses Windows-style quoted paths for executables

### Pre and Post Install Hooks

The custom resource supports running scripts before and after the Chef client upgrade:

- **Pre-install hooks**: Run before the upgrade process starts
- **Post-install hooks**: Run after the upgrade completes

These can be specified either as resource properties or via node attributes.

**Platform-specific hook examples:**

Unix/Linux:
```ruby
pre_install_script: [
  'systemctl stop chef-client',
  'ps aux | grep chef-client'
]
```

Windows:
```ruby
pre_install_script: [
  'Stop-Service chef-client -ErrorAction SilentlyContinue',
  'Get-Process chef-client | Stop-Process -Force'
]
```

### Idempotency

The resource is designed to be idempotent:
- Downloads migrate tool only if missing
- Extracts only if not already extracted
- Validates required properties before execution

### Error Handling

- Validates that `migrate_download_url` is provided when mode is 'online'
- Only supports Chef Infra Client versions 19.0.0 and above
- Provides clear error messages for validation failures

### Security

- License key property is marked as sensitive
- File permissions are properly set on the migrate tool

## Testing

The cookbook includes test coverage with:
- Unit tests (ChefSpec)
- Integration tests (InSpec)

Run tests with:
```bash
# Unit tests
chef exec rspec

# Integration tests  
kitchen test
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for your changes
5. Run the test suite
6. Submit a pull request

## License and Authors

- **Authors**: The Authors
- **License**: All Rights Reserved

