# chef_client_updater_enterprise

This cookbook provides a custom resource for upgrading Chef Infra Client in enterprise environments. It follows Chef best practices and provides an idempotent way to upgrade Chef Infra Client versions 19.0.0 and above.

## 🏗️ Architecture

This is a **resource-only cookbook** (no recipes). Use the custom resource directly in your wrapper cookbooks or recipes.

## 🚀 Quick Start

```ruby
chef_client_updater_enterprise 'upgrade_chef_client' do
  version '19.1.164'
  license_key 'your-license-key-here'
  action :upgrade
end
```

That's it! The resource automatically:
- ✅ Fetches the latest migrate-ice tool version
- ✅ Downloads the correct package for your platform (Linux/Windows)
- ✅ Runs the upgrade during your Chef run
- ✅ Handles platform-specific quirks automatically

## 📋 Requirements

### Platforms
- Ubuntu / Debian
- Red Hat Enterprise Linux / CentOS / Oracle Linux
- Amazon Linux / Fedora
- Windows Server 2016+ / Windows 10+

### Chef
- Chef Infra Client 16.0+

## 🎯 How It Works

### Intelligent Deferred Cleanup (Cross-Platform)

Both Windows and Linux use a smart approach to avoid file locking issues:

1. **During Chef Run**: The upgrade installs the new Chef version alongside the old one (always using `--preserve-omnibus=true` with migrate-ice)
2. **You see everything**: Full progress and feedback during the Chef run - no mystery!
3. **After Chef Exits**: The old installation directory is automatically cleaned up (unless `preserve_omnibus=true`)
4. **Next Chef Run**: Your node is running the new version!

**Why this approach?**
- ✅ You get immediate feedback - you know the upgrade happened
- ✅ No file lock errors during migration (Windows DLLs, Linux binaries)
- ✅ The new Chef version is installed and working immediately
- ✅ Only the cleanup is deferred (not the actual upgrade)
- ✅ Works consistently across all platforms
- ✅ Optional: Preserve old installation by setting `preserve_omnibus=true`

### Linux: Universal Cleanup Scheduling

On Linux, the cleanup is scheduled using the most appropriate method for your system:
- **`at` command** (preferred): Universal, works on all distros
- **`systemd-run`** (fallback): For systemd-based systems
- **Background process** (final fallback): Always works

**Default behavior (preserve_omnibus=false):**
```
[Chef Run]
  ├─ Downloads migrate-ice tool
  ├─ Runs migration with --preserve-omnibus=true
  ├─ New Chef 19.1.164 installed alongside old version ✓
  ├─ Schedules cleanup (at/systemd-run/background)
  └─ Chef run completes

[1 minute later]
  └─ Cleanup task removes /opt/opscode (old installation)

[Next Chef Run]
  └─ Running new Chef 19.1.164 ✓
```

**With preserve_omnibus=true:**
```
[Chef Run]
  ├─ Downloads migrate-ice tool
  ├─ Runs migration with --preserve-omnibus=true
  ├─ New Chef 19.1.164 installed alongside old version ✓
  ├─ Detects preserve_omnibus=true → Skips cleanup scheduling
  └─ Chef run completes (both installations remain)

[Next Chef Run]
  └─ Running new Chef 19.1.164 ✓
  └─ Old installation preserved at /opt/opscode
```

**Monitor cleanup progress:**
```bash
# Watch the cleanup log
tail -f /var/chef/cache/chef-cleanup.log

# Check if cleanup completed
ls -la /opt/opscode 2>/dev/null && echo "Old installation still present" || echo "Cleanup completed"
```

### Windows: Scheduled Task Cleanup

On Windows, cleanup uses a scheduled task that runs after Chef exits.

**Default behavior (preserve_omnibus=false):**
```
[Chef Run]
  ├─ Downloads migrate-ice tool
  ├─ Runs migration with --preserve-omnibus=true
  ├─ New Chef 19.1.164 installed alongside old version ✓
  ├─ Schedules cleanup task
  └─ Chef run completes

[5 seconds later]
  └─ Scheduled task removes C:\opscode (old installation)

[Next Chef Run]
  └─ Running new Chef 19.1.164 ✓
```

**With preserve_omnibus=true:**
```
[Chef Run]
  ├─ Downloads migrate-ice tool
  ├─ Runs migration with --preserve-omnibus=true
  ├─ New Chef 19.1.164 installed alongside old version ✓
  ├─ Detects preserve_omnibus=true → Skips cleanup scheduling
  └─ Chef run completes (both installations remain)

[Next Chef Run]
  └─ Running new Chef 19.1.164 ✓
  └─ Old installation preserved at C:\opscode
```

**Monitor cleanup progress:**
```powershell
# Watch the cleanup log
Get-Content C:\chef\cache\chef-cleanup.log -Wait

# Check if cleanup task completed
Get-ScheduledTask -TaskName "ChefClientCleanup" -ErrorAction SilentlyContinue
# (Task should not exist after successful cleanup)
```

## 📚 Custom Resource

### `chef_client_updater_enterprise`

Provides an idempotent resource to upgrade Chef Infra Client using the migrate-ice tool for versions 19.0.0 and above.

#### Actions
- `:upgrade` - (default) Upgrades Chef Infra Client to the specified version

#### Properties

Based on [migrate-ice CLI reference](https://docs.chef.io/client/19.1/install/migration_tool/reference/)

| Property | Type | Default | Required | migrate-ice Flag | Description |
|----------|------|---------|----------|------------------|-------------|
| `version` | String | - | ✅ Yes | `--chef-version` | Target Chef Infra Client version (format: `19.x.x`, e.g., `19.1.164`). Mutually exclusive with `chef_client_download_url` |
| `license_key` | String | `nil` | ⚠️ Conditional | `--license-key` | Progress Chef License key (required for downloading Chef Infra Client). Required if `migrate_download_url` not provided |
| `migrate_download_url` | String | `nil` | ⚠️ Conditional | N/A | URL to download migrate-ice tool. If not provided, fetched automatically using `license_key` |
| `mode` | String | `'online'` | No | N/A | Installation mode: `online` (network download) or `airgap` (pre-downloaded bundles) |
| `chef_client_download_url` | String | `nil` | No | `--download-url` | **DEPRECATED:** Override URL for Chef client package. Use `version` instead |
| `license_server` | String | `'https://services.chef.io'` | No | `--license-server` | URL of private or public Chef licensing service (optional) |
| `preserve_omnibus` | Boolean | `false` | No | `--preserve-omnibus` | Controls post-upgrade cleanup. `false` = remove old installation after Chef exits (default), `true` = preserve permanently. **Note:** migrate-ice always runs with `--preserve-omnibus=true` during upgrade to avoid file locks |
| `symlink` | Boolean | `false` | No | `--symlink` | Replace symlinks to essential binaries (ruby, chef-client, openssl) from Omnibus to Habitat-based paths. **Linux only** |
| `fstab` | String | `'apply'` | No | `--fstab` | Remount Chef from `/opt/chef` to `/hab`. Values: `apply` (perform migration), `fail` (check only), `ignore` (skip). **Linux only** |
| `process_config` | String | `'error'` | No | `--process-config` | Analyzes `client.rb` for `/opt/chef` references. Values: `ignore` (skip check), `warn` (log warning), `error` (abort if found - default) |
| `selinux_profile` | String | `nil` | No | `--selinux-profile` | Install SELinux profile. Values: `default` or custom profile path. **Linux only** |
| `selinux_ignore_warnings` | Boolean | `false` | No | `--selinux-ignore-warnings` | Ignore warnings related to SELinux handling. **Linux only** |
| `habitat_upgrade` | Boolean | `false` | No | `--habitat-upgrade` | Whether to upgrade Chef Habitat to the latest version |
| `debug` | Boolean | `false` | No | `--debug` | Enable debug logs (saved to `/var/log/chef19migrate.log`) |
| `pre_install_script` | Array | `[]` | No | N/A | Array of shell commands to run before installation (cookbook-specific, not a migrate-ice flag) |
| `post_install_script` | Array | `[]` | No | N/A | Array of shell commands to run after installation (cookbook-specific, not a migrate-ice flag) |

**Note:** The migrate-ice tool always runs with `--preserve-omnibus=true` to avoid file locking issues during upgrade. The `preserve_omnibus` attribute controls whether the old installation is cleaned up after Chef exits (default: cleanup happens).

## 💡 Usage Examples

### Automatic Download (Recommended)

The simplest approach - just provide your license key and version:

```ruby
chef_client_updater_enterprise 'upgrade' do
  version '19.1.164'
  license_key 'tmns-xxxxx-xxxxx-xxxxx'
  action :upgrade
end
```

The resource automatically:
- Fetches the latest migrate-ice version from the API
- Downloads the correct package (Linux tar or Windows zip)
- Detects your platform and uses the right URL

### Manual Download URL

If you prefer to specify the download URL manually:

```ruby
chef_client_updater_enterprise 'upgrade' do
  version '19.1.164'
  migrate_download_url 'https://your-cdn.com/migrate-ice-1.2.25-Linux-x86_64.tar'
  license_key 'tmns-xxxxx-xxxxx-xxxxx'  # Still needed for Chef license
  action :upgrade
end
```

### Linux/Unix Example with All Options

```ruby
chef_client_updater_enterprise 'linux_upgrade' do
  version '19.1.164'
  license_key 'tmns-xxxxx-xxxxx-xxxxx'
  mode 'online'
  
  # Optional: Customize behavior
  preserve_omnibus false
  symlink false
  fstab 'apply'
  selinux_profile 'chef-client'
  selinux_ignore_warnings false
  process_config 'error'
  habitat_upgrade false
  debug true
  
  # Run scripts before and after
  pre_install_script [
    'systemctl stop chef-client',
    'echo "Starting Chef upgrade..."'
  ]
  post_install_script [
    'systemctl start chef-client',
    'chef-client --version',
    'echo "Upgrade complete!"'
  ]
  
  action :upgrade
end
```

### Windows Example

```ruby
chef_client_updater_enterprise 'windows_upgrade' do
  version '19.1.164'
  license_key 'tmns-xxxxx-xxxxx-xxxxx'
  mode 'online'
  
  # Optional: Windows hooks
  pre_install_script [
    'Stop-Service chef-client -ErrorAction SilentlyContinue',
    'Write-Host "Preparing for Chef upgrade..."'
  ]
  post_install_script [
    'Write-Host "Chef upgraded successfully!"',
    'chef-client --version'
  ]
  
  action :upgrade
end
```

**Note:** Deferred cleanup is now automatic on all platforms. The old installation is always preserved during upgrade and cleaned up after Chef exits.

### Using Attributes

Configure defaults in your attributes file:

```ruby
# attributes/default.rb

# Required settings
default['chef_client_updater']['version'] = '19.1.164'
default['chef_client_updater']['license_key'] = 'tmns-xxxxx-xxxxx-xxxxx'

# Optional: Specify custom migrate-ice URL
# If not set, will be fetched automatically via API
# default['chef_client_updater']['migrate_download_url'] = 'https://your-cdn.com/migrate-ice.tar'

# Other optional settings
default['chef_client_updater']['mode'] = 'online'
default['chef_client_updater']['preserve_omnibus'] = false
default['chef_client_updater']['debug'] = false

# Platform-specific hooks
if platform_family?('windows')
  default['chef_client_updater']['pre_install_script'] = [
    'Stop-Service chef-client -ErrorAction SilentlyContinue'
  ]
  default['chef_client_updater']['post_install_script'] = [
    'Write-Host "Upgrade complete!"'
  ]
else
  default['chef_client_updater']['pre_install_script'] = [
    'systemctl stop chef-client'
  ]
  default['chef_client_updater']['post_install_script'] = [
    'systemctl start chef-client'
  ]
end
```

Then in your recipe:

```ruby
chef_client_updater_enterprise 'upgrade' do
  version node['chef_client_updater']['version']
  license_key node['chef_client_updater']['license_key']
  mode node['chef_client_updater']['mode']
  pre_install_script node['chef_client_updater']['pre_install_script']
  post_install_script node['chef_client_updater']['post_install_script']
  action :upgrade
end
```

## 🎨 Features

### ✨ Automatic Platform Detection
- Automatically detects Linux vs Windows
- Downloads correct migrate-ice package format (`.tar` for Linux, `.zip` for Windows)
- Uses platform-appropriate execution methods
- Schedules cleanup using best available method per platform

### 🔄 Automatic Version Fetching
- Fetches latest migrate-ice version from API using your license key
- No need to manually track migrate-ice versions
- Always uses the latest compatible tool

### 🛡️ Smart Cross-Platform File Lock Handling
- **Preserves old installation** during upgrade to avoid file locks
- **Shows progress** during Chef run so you know what's happening
- **Deferred cleanup** removes old installation after Chef exits
- **Works on all platforms**: Windows (scheduled task), Linux (at/systemd-run/background)
- **No mysterious failures** from locked files

### 🔒 Idempotent Design
- Checks current version before upgrading
- Skips upgrade if already at target version
- Won't downgrade (warns and skips if current > target)
- Downloads once, extracts once

### 🪝 Pre/Post Install Hooks
- Run custom scripts before and after upgrade
- Platform-specific commands supported
- Great for stopping/starting services or custom validations

### 🔐 Security
- License key marked as sensitive (won't appear in logs)
- Proper file permissions set on executables
- HTTPS URLs for all downloads

## 🐛 Troubleshooting

### Linux: Check Cleanup Status

```bash
# View cleanup log
tail -f /var/chef/cache/chef-cleanup.log

# Check if old installation still exists
ls -la /opt/opscode 2>/dev/null

# Check scheduled cleanup jobs
# For 'at' command
atq
# For systemd
systemctl list-units --all | grep chef-client-cleanup
```

### Linux: Manual Cleanup

If the scheduled cleanup doesn't run, you can manually remove the old installation:

```bash
# Stop any running Chef processes
sudo systemctl stop chef-client
sudo pkill -9 chef-client

# Wait a few seconds
sleep 5

# Remove old installation
sudo rm -rf /opt/chef
```

### Windows: Check Cleanup Status

```powershell
# View cleanup log
Get-Content C:\chef\cache\chef-cleanup.log -Tail 50

# Check if cleanup task exists (should be gone after completion)
Get-ScheduledTask -TaskName "ChefClientCleanup" -ErrorAction SilentlyContinue

# Check if old installation still exists
Test-Path C:\opscode
```

### Windows: Manual Cleanup

If the scheduled cleanup task fails, you can manually remove the old installation:

```powershell
# Stop any running Chef processes
Stop-Service chef-client -ErrorAction SilentlyContinue
Get-Process chef-client -ErrorAction SilentlyContinue | Stop-Process -Force

# Wait a few seconds
Start-Sleep -Seconds 5

# Remove old installation
Remove-Item C:\opscode -Recurse -Force -ErrorAction SilentlyContinue
```

### Linux: Check Upgrade Status

```bash
# Check current Chef version
chef-client --version

# Check migrate-ice logs (official log location per Chef documentation)
cat /var/log/chef19migrate.log 2>/dev/null

# Check legacy log location (if exists)
cat /var/chef/cache/migrate-ice-upgrade.log 2>/dev/null
```

### Common Issues

**Issue**: "Either migrate_download_url or license_key is required"
- **Solution**: Provide at least one of these properties. License key is recommended for automatic download.

**Issue**: Upgrade shows file lock errors
- **Solution**: This shouldn't happen with the new deferred cleanup approach. The old installation is preserved during upgrade. If you still see errors, check the cleanup log.

**Issue**: Cleanup seems not to run
- **Linux Solution**: Check `/var/chef/cache/chef-cleanup.log` for errors. Verify `at`, `systemd-run`, or background process scheduling worked.
- **Windows Solution**: Check `C:\chef\cache\chef-cleanup.log` for progress. Verify scheduled task exists with `Get-ScheduledTask`.

**Issue**: "This resource only supports Chef Infra Client versions 19.0.0 and above"
- **Solution**: This cookbook is designed for Chef 19+. For older versions, use a different upgrade method.

## 📖 Attributes Reference

Based on [migrate-ice CLI reference](https://docs.chef.io/client/19.1/install/migration_tool/reference/)

| Attribute | Type | Default | migrate-ice Flag | Description |
|-----------|------|---------|------------------|-------------|
| `node['chef_client_updater']['version']` | String | `'19.1.164'` | `--chef-version` | Target Chef Infra Client version (format: `19.x.x`) |
| `node['chef_client_updater']['mode']` | String | `'online'` | N/A | Installation mode: `online` (network) or `airgap` (offline) |
| `node['chef_client_updater']['license_key']` | String | - | `--license-key` | Progress Chef License key (required for downloads) |
| `node['chef_client_updater']['migrate_download_url']` | String | `nil` | N/A | URL for migrate-ice tool (optional, auto-fetched if not set) |
| `node['chef_client_updater']['license_server']` | String | `nil` | `--license-server` | Custom license server URL (default: `https://services.chef.io`) |
| `node['chef_client_updater']['preserve_omnibus']` | Boolean | `false` | `--preserve-omnibus` | Controls cleanup: `false` = remove old installation after upgrade, `true` = preserve permanently |
| `node['chef_client_updater']['symlink']` | Boolean | `false` | `--symlink` | Replace symlinks from Omnibus to Habitat paths (**Linux only**) |
| `node['chef_client_updater']['fstab']` | String | `'apply'` | `--fstab` | Remount `/opt/chef` to `/hab`. Values: `apply`, `fail`, `ignore` (**Linux only**) |
| `node['chef_client_updater']['process_config']` | String | `'error'` | `--process-config` | Check `client.rb` for `/opt/chef`. Values: `ignore`, `warn`, `error` |
| `node['chef_client']['selinux_profile']` | String | `nil` | `--selinux-profile` | SELinux profile: `default` or custom path (**Linux only**) |
| `node['chef_client_updater']['selinux_ignore_warnings']` | Boolean | `false` | `--selinux-ignore-warnings` | Ignore SELinux warnings (**Linux only**) |
| `node['chef_client_updater']['habitat_upgrade']` | Boolean | `false` | `--habitat-upgrade` | Upgrade Chef Habitat to latest version |
| `node['chef_client_updater']['debug']` | Boolean | `false` | `--debug` | Enable debug logs (saved to `/var/log/chef19migrate.log`) |
| `node['chef_client_updater']['pre_install_script']` | Array | `[]` | N/A | Shell commands to run before upgrade (cookbook feature) |
| `node['chef_client_updater']['post_install_script']` | Array | `[]` | N/A | Shell commands to run after upgrade (cookbook feature) |

## 🧪 Testing

This cookbook follows the modern Sous Chefs testing pattern for resource-only cookbooks using **Policyfile**.

### Prerequisites

```bash
# Install Policyfile dependencies
chef install Policyfile.rb
```

### Test Structure

```
test/
├── fixtures/cookbooks/test/    # Test cookbook demonstrating resource usage
│   ├── metadata.rb
│   └── recipes/
│       ├── default.rb          # Basic upgrade test
│       ├── online_upgrade.rb   # Online mode with license key
│       ├── preserve_omnibus.rb # Test omnibus preservation
│       └── with_hooks.rb       # Test pre/post install scripts
└── integration/                # InSpec integration tests
    ├── default/                # Basic upgrade tests
    │   ├── inspec.yml
    │   └── controls/
    │       └── verify_upgrade.rb
    ├── online_upgrade/         # Online upgrade verification
    │   ├── inspec.yml
    │   └── controls/
    │       └── verify_online_upgrade.rb
    └── preserve_omnibus/       # Omnibus preservation tests
        ├── inspec.yml
        └── controls/
            └── verify_preservation.rb
```

### Running Tests

```bash
# Lint the code
cookstyle

# Lint YAML files
yamllint .

# Lint Markdown files
markdownlint-cli2 '**/*.md'

# Run unit tests (if any)
chef exec rspec
```

### Test Kitchen with Dokken (Docker)

**Fast Docker-based testing**

```bash
# Prerequisites: Docker must be running
docker --version

# List all test suites
kitchen list

# Test a specific suite on a specific platform
kitchen test default-ubuntu-2404

# Test all suites (full test matrix)
kitchen test

# Converge and verify without destroying (for debugging)
kitchen converge default-ubuntu-2404
kitchen verify default-ubuntu-2404
kitchen destroy default-ubuntu-2404
```

### Choosing a Driver

The cookbook uses **Dokken (Docker)** driver by default for fast, efficient testing.

**Why Dokken?**
- ⚡ Fast (uses Docker containers)
- 💾 Low resource usage
- 🔄 Perfect for CI/CD pipelines
- 🐳 Requires Docker to be running

**Note:** Docker must be running before executing Test Kitchen commands.

### Test Suites

The cookbook includes multiple Test Kitchen suites:

- **default**: Basic upgrade test with minimal configuration
- **online-upgrade**: Tests online mode with license key API
- **preserve-omnibus**: Verifies old installation is preserved when `preserve_omnibus=true`
- **with-hooks**: Tests pre and post install script hooks

### Example Test Usage

Test recipes in `test/fixtures/cookbooks/test/recipes/` show proper resource usage:

```ruby
# test/fixtures/cookbooks/test/recipes/default.rb
chef_client_updater_enterprise 'basic_upgrade' do
  version '19.1.164'
  license_key node['license_key']
  action :upgrade
end
```

InSpec tests verify the upgrade succeeded:

```ruby
# test/integration/default/controls/verify_upgrade.rb
control 'Chef Infra Client version' do
  describe command('chef-client --version') do
    its('stdout') { should match(/19.1.164/) }
  end
end
```

## 📝 License and Authors

- **Authors**: The Authors
- **Copyright**: 2025, The Authors
- **License**: All Rights Reserved

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes with tests
4. Run the test suite
5. Submit a pull request

