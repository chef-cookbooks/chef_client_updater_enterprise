# cleanup_omnibus_chef_client Resource

Removes old omnibus-based Chef Infra Client installations after successfully upgrading to a Habitat-based version.

**Safety:** Automatically verifies new Habitat-based Chef is installed before cleanup (unless `force=true`).

## Actions

- `:cleanup` - (default) Removes old omnibus Chef installation

## Properties

| Property | Type | Default | Required | Description |
|----------|------|---------|----------|-------------|
| `old_install_path` | String | `/opt/chef` (Linux)<br>`C:\opscode` (Windows) | No | Path to old omnibus installation directory |
| `force` | Boolean | `false` | No | Force cleanup even if new Habitat Chef not detected (use with caution) |

## What It Cleans Up

**Linux:**
- Removes Chef RPM/DEB package from system package manager
- Removes `/opt/chef` directory (or custom path)

**Windows:**
- Uninstalls Chef MSI package
- Removes `C:\opscode` directory (or custom path)

## Examples

### Basic Usage

```ruby
# After verifying upgrade was successful
cleanup_omnibus_chef_client 'cleanup' do
  action :cleanup
end
```

### Custom Path

```ruby
cleanup_omnibus_chef_client 'custom_cleanup' do
  old_install_path '/custom/path/to/old/chef'
  action :cleanup
end
```

### Force Cleanup

```ruby
# WARNING: Only use if you know what you're doing
cleanup_omnibus_chef_client 'force_cleanup' do
  force true
  action :cleanup
end
```

### Conditional Cleanup

```ruby
# Only cleanup if verification file exists
cleanup_omnibus_chef_client 'conditional_cleanup' do
  action :cleanup
  only_if { ::File.exist?('/etc/chef/upgrade_verified') }
end
```

### Complete Upgrade Workflow

```ruby
# Week 1: Upgrade Chef
chef_client_updater_enterprise 'upgrade' do
  version '19.1.164'
  license_key 'your-license-key'
  action :upgrade
end

# Week 2-3: Monitor and verify
# (Add monitoring, testing, verification)

# Week 4: After successful verification
cleanup_omnibus_chef_client 'cleanup' do
  action :cleanup
end
```

## How It Works

1. **Safety Check** - Verifies new Habitat-based Chef is installed (unless `force=true`)
2. **Check for Old Installation** - Determines if old omnibus installation exists
3. **Remove Package** - Uninstalls Chef package using native package resource
4. **Remove Directory** - Deletes old installation directory
5. **Verify** - Confirms cleanup completed successfully

## Safety Features

- **Automatic Detection**: Checks for `/hab/bin/chef-client` before cleanup
- **Idempotent**: Safe to run multiple times, skips if nothing to clean
- **Force Override**: Optional `force` property to bypass safety checks
- **Platform-Aware**: Handles RPM/DEB packages on Linux, MSI on Windows

## When to Use This Resource

**Recommended Timeline:**

1. **Immediately after upgrade**: Old installation preserved for safety
2. **2-4 weeks later**: After verifying new Chef works correctly
3. **Run cleanup**: Remove old installation to free disk space

**You might keep both installations if:**
- You want a permanent rollback option
- Disk space is not a concern
- You have compliance requirements for keeping old software

## Verifying Before Cleanup

**Check new Chef is working:**
```bash
# Verify new Chef version
chef-client --version

# Verify Chef is running from /hab
which chef-client  # Should show /hab/bin/chef-client

# Test Chef run
chef-client --why-run
```

**Check old installation:**
```bash
# Linux
ls -la /opt/chef
rpm -q chef  # or dpkg -l chef

# Windows
Test-Path C:\opscode
Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like '*Chef*' }
```

## Manual Cleanup Alternative

If you prefer manual cleanup instead of using the resource:

**Linux:**
```bash
sudo systemctl stop chef-client
sudo pkill -9 chef-client
sleep 5
sudo rpm -e chef  # or dpkg --purge chef
sudo rm -rf /opt/chef
```

**Windows:**
```powershell
Stop-Service chef-client -ErrorAction SilentlyContinue
Get-Process chef-client -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 5
Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like '*Chef*' } | ForEach-Object { $_.Uninstall() }
Remove-Item C:\opscode -Recurse -Force -ErrorAction SilentlyContinue
```

## Troubleshooting

**Resource warns "New Habitat-based Chef not detected":**
- Verify `/hab/bin/chef-client` exists
- Check upgrade completed successfully
- Use `force=true` only if you're certain new Chef is installed

**Old installation not removed:**
- Check logs for errors
- Verify you have permissions (root/Administrator)
- Try manual cleanup commands above

**Package removal fails:**
- Ensure Chef is not running: `systemctl stop chef-client` or `Stop-Service chef-client`
- Check if package manager is locked
- Try force removal: `rpm -e --nodeps chef` or `dpkg --purge --force-all chef`

## See Also

- [chef_client_updater_enterprise](chef_client_updater_enterprise.md) - Upgrade Chef to version 19+
- [Chef 19 Migration Documentation](https://docs.chef.io/client/19.1/install/migration_tool/)
