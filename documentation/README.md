# chef_client_updater_enterprise Documentation

## Overview

This cookbook provides two custom resources for managing Chef Infra Client upgrades from Omnibus-based versions (17-18) to Habitat-based versions (19.0+).

## Resources

### [chef_client_updater_enterprise](resources/chef_client_updater_enterprise.md)

Upgrades Chef Infra Client to version 19.0+. Always preserves old installation during upgrade.

**Quick Example:**
```ruby
chef_client_updater_enterprise 'upgrade' do
  version '19.1.164'
  license_key 'your-license-key'
  action :upgrade
end
```

### [cleanup_omnibus_chef_client](resources/cleanup_omnibus_chef_client.md)

Removes old omnibus Chef installation after upgrade verification.

**Quick Example:**
```ruby
cleanup_omnibus_chef_client 'cleanup' do
  action :cleanup
end
```

## Two-Phase Upgrade Strategy

This cookbook implements a **safe, two-phase approach**:

### Phase 1: Upgrade

- Installs new Habitat-based Chef in `/hab`
- **Preserves** old omnibus installation at `/opt/chef`
- No file locking issues
- Zero downtime
- Immediate feedback

### Phase 2: Cleanup (Optional)

- Run after verifying upgrade success
- Removes old packages and directories
- Frees disk space
- Completely optional

## Workflow Example

```ruby
# Week 1: Upgrade all nodes
chef_client_updater_enterprise 'upgrade' do
  version '19.1.164'
  license_key 'your-license-key'
  action :upgrade
end

# Week 2-3: Monitor and verify
# - Check logs
# - Run Chef runs
# - Verify functionality

# Week 4: Clean up after confirmation
cleanup_omnibus_chef_client 'cleanup' do
  action :cleanup
end
```

## Key Benefits

- **Safe**: Old installation preserved during upgrade
- **Zero Downtime**: New Chef works immediately
- **Flexible**: Clean up when (or if) you want
- **Idempotent**: Safe to run multiple times
- **Cross-Platform**: Works on Linux and Windows

## Further Reading

- [Resource Reference: chef_client_updater_enterprise](resources/chef_client_updater_enterprise.md)
- [Resource Reference: cleanup_omnibus_chef_client](resources/cleanup_omnibus_chef_client.md)
- [Chef 19 Migration Tool Documentation](https://docs.chef.io/client/19.1/install/migration_tool/)
- [Main README](../README.md)
