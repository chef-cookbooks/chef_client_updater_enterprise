# Test Fixtures

This directory contains test cookbooks that demonstrate proper usage of the `chef_client_updater_enterprise` resource.

## Structure

- `metadata.rb` - Test cookbook metadata with dependency on chef_client_updater_enterprise
- `recipes/` - Example recipes showing different use cases:
  - `default.rb` - Basic upgrade with minimal configuration
  - `online_upgrade.rb` - Online mode upgrade using license key
  - `preserve_omnibus.rb` - Upgrade while preserving old Omnibus installation
  - `with_hooks.rb` - Upgrade with pre/post install script hooks

## Usage in Test Kitchen

These recipes are used by Test Kitchen suites defined in `kitchen.yml`:

```yaml
suites:
  - name: default
    run_list:
      - recipe[test::default]
```

The Test Kitchen provisioner automatically makes this test cookbook available alongside the main cookbook being tested.
