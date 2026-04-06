# chef_client_updater_enterprise

[![License](https://img.shields.io/badge/License-Apache%202.0-green.svg)](https://opensource.org/licenses/Apache-2.0)

This cookbook provides custom resources for upgrading Chef Infra Client from Omnibus-based versions (17-18) to Habitat-based versions (19.0+) in enterprise environments. It uses the [migrate-ice tool](https://docs.chef.io/client/19.1/install/migration_tool/) to perform safe, idempotent upgrades with built-in safety mechanisms.

## Requirements

### Platforms
- Ubuntu / Debian
- Red Hat Enterprise Linux / CentOS / Oracle Linux / Amazon Linux / Fedora
- Windows Server 2019+ / Windows 10+

### Chef
- Chef Infra Client 16.0+

## Resources

This cookbook provides two custom resources:

- **`chef_client_updater_enterprise`** - Upgrades Chef Infra Client to version 19.0+
- **`cleanup_omnibus_chef_client`** - Removes old omnibus Chef installations (optional)

See [documentation/](documentation/) for detailed resource documentation.

## Usage

### Basic Upgrade

```ruby
chef_client_updater_enterprise 'upgrade_to_chef_19' do
  version '19.1.164'
  license_key 'your-license-key-here'
  action :upgrade
end
```

### Important: Two-Phase Approach

This cookbook follows a **safe, two-phase approach** to Chef upgrades:

**Phase 1: Upgrade (Always Preserves Old Installation)**

The old omnibus installation at `/opt/chef` (Linux) or `C:\opscode` (Windows) is **always preserved** during upgrade to avoid file locking issues. This means:

- No file lock errors during migration (Windows DLLs, Linux binaries in use)
- Zero downtime - new Chef works immediately after upgrade
- Safe rollback option if something goes wrong
- You control when (or if) to remove the old installation

```ruby
# Step 1: Upgrade Chef (old installation preserved automatically)
chef_client_updater_enterprise 'upgrade' do
  version '19.1.164'
  license_key 'your-license-key'
  action :upgrade
end
```

**Phase 2: Cleanup (Optional, User-Controlled)**

After verifying the new Chef version works correctly, optionally clean up the old installation:

```ruby
# Step 2: Clean up old installation (only after verification)
cleanup_omnibus_chef_client 'cleanup' do
  action :cleanup
end
```

This separation gives you:
- Time to verify the upgrade was successful
- Ability to roll back if needed
- Control over when cleanup happens
- Option to keep both installations permanently

### Complete Workflow Example

```ruby
# Week 1: Upgrade Chef on all nodes
chef_client_updater_enterprise 'upgrade' do
  version '19.1.164'
  license_key 'tmns-xxxxx-xxxxx-xxxxx'
  action :upgrade
end

# Week 2-3: Monitor and verify new Chef works correctly
# (Old installation remains at /opt/chef or C:\opscode)

# Week 4: After successful verification, clean up
cleanup_omnibus_chef_client 'cleanup' do
  action :cleanup
end
```

### Advanced Usage

For advanced configuration options, platform-specific settings, and troubleshooting, see the [documentation/](documentation/) directory.

## License and Authors

- **Copyright**: 2025, The Authors
- **License**: Apache License, Version 2.0

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes with tests
4. Run the test suite
5. Submit a pull request

