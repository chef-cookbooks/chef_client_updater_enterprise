# chef_client_updater_enterprise Resource

Upgrades Chef Infra Client from Omnibus-based versions (17-18) to Habitat-based version 19.0+ using the migrate-ice tool.

**Important:** This resource always preserves the old omnibus installation during upgrade to avoid file locking issues.

## Actions

- `:upgrade` - (default) Upgrades Chef Infra Client to the specified version

## Properties

| Property | Type | Default | Required | Description |
|----------|------|---------|----------|-------------|
| `version` | String | - | Yes (conditional) | Target Chef version (e.g., `'19.1.164'`). Required if `chef_client_download_url` not provided |
| `license_key` | String | `nil` | Yes (conditional) | Progress Chef License key. Required if `migrate_download_url` not provided |
| `migrate_download_url` | String | `nil` | No | URL to download migrate-ice tool. Auto-fetched via API if not provided |
| `mode` | String | `'online'` | No | Installation mode: `'online'` or `'airgap'` |
| `chef_client_download_url` | String | `nil` | No | Override URL for Chef package (deprecated, use `version` instead) |
| `license_server` | String | `'https://services.chef.io'` | No | Custom license server URL |
| `symlink` | Boolean | `false` | No | Replace symlinks from Omnibus to Habitat paths (Linux only) |
| `fstab` | String | `'apply'` | No | Handle fstab remounting: `'apply'`, `'fail'`, or `'ignore'` (Linux only) |
| `process_config` | String | `'error'` | No | Check client.rb for `/opt/chef`: `'ignore'`, `'warn'`, or `'error'` |
| `selinux_profile` | String | `nil` | No | SELinux profile to install (Linux only) |
| `selinux_ignore_warnings` | Boolean | `false` | No | Ignore SELinux warnings (Linux only) |
| `habitat_upgrade` | Boolean | `false` | No | Upgrade Chef Habitat to latest version |
| `debug` | Boolean | `false` | No | Enable debug logging to `/var/log/chef19migrate.log` |
| `pre_install_script` | Array | `[]` | No | Commands to run before upgrade |
| `post_install_script` | Array | `[]` | No | Commands to run after upgrade |

## Examples

### Basic Usage

```ruby
chef_client_updater_enterprise 'upgrade' do
  version '19.1.164'
  license_key 'your-license-key'
  action :upgrade
end
```

### With Custom Options (Linux)

```ruby
chef_client_updater_enterprise 'linux_upgrade' do
  version '19.1.164'
  license_key 'tmns-xxxxx-xxxxx-xxxxx'
  mode 'online'
  symlink false
  fstab 'apply'
  selinux_profile 'chef-client'
  process_config 'error'
  debug true
  
  pre_install_script [
    'systemctl stop chef-client',
    'echo "Starting upgrade..."'
  ]
  
  post_install_script [
    'systemctl start chef-client',
    'chef-client --version'
  ]
  
  action :upgrade
end
```

### With Custom Options (Windows)

```ruby
chef_client_updater_enterprise 'windows_upgrade' do
  version '19.1.164'
  license_key 'tmns-xxxxx-xxxxx-xxxxx'
  
  pre_install_script [
    'Stop-Service chef-client -ErrorAction SilentlyContinue'
  ]
  
  post_install_script [
    'Start-Service chef-client',
    'chef-client --version'
  ]
  
  action :upgrade
end
```

### Using Attributes

```ruby
# attributes/default.rb
default['chef_client_updater']['version'] = '19.1.164'
default['chef_client_updater']['license_key'] = 'tmns-xxxxx-xxxxx-xxxxx'

# Recipe
chef_client_updater_enterprise 'upgrade' do
  version node['chef_client_updater']['version']
  license_key node['chef_client_updater']['license_key']
  action :upgrade
end
```

## How It Works

1. Validates version and license requirements
2. Downloads migrate-ice tool automatically (or uses provided URL)
3. Runs migration with `--preserve-omnibus=true` flag
4. Installs new Habitat-based Chef in `/hab` (Linux) or `C:\hab` (Windows)
5. Preserves old installation at `/opt/chef` (Linux) or `C:\opscode` (Windows)

**Result:** Both Chef installations coexist. New Chef runs from `/hab`, old installation preserved for safety.

## Why Preserve Old Installation?

- **No file locks**: Avoids DLL/binary locking issues during upgrade
- **Zero downtime**: New Chef works immediately
- **Safe rollback**: Old installation available if needed
- **User control**: You decide when (or if) to remove it

Use the separate [`cleanup_omnibus_chef_client`](cleanup_omnibus_chef_client.md) resource to remove the old installation after verifying the upgrade.

## Troubleshooting

**Check upgrade logs:**
```bash
# Linux
cat /var/log/chef19migrate.log

# Windows
Get-Content C:\chef\cache\migrate-ice-upgrade.log
```

**Verify new Chef is running:**
```bash
chef-client --version
which chef-client  # Should show /hab/bin/chef-client
```

**Check old installation:**
```bash
# Linux
ls -la /opt/chef

# Windows
Test-Path C:\opscode
```

## See Also

- [cleanup_omnibus_chef_client](cleanup_omnibus_chef_client.md) - Remove old omnibus installation
- [migrate-ice CLI Reference](https://docs.chef.io/client/19.1/install/migration_tool/reference/)
