# Resource-Only Cookbook Testing Best Practices (Modern Policyfile Approach)

This cookbook follows the **modern industry standard pattern** for testing resource-only cookbooks using **Policyfile**.

## Why Policyfile?

Policyfile is Chef's modern dependency management solution:
- ✅ **Modern**: Replaces the older Berksfile approach
- ✅ **Deterministic**: Creates reproducible builds with lock files
- ✅ **Version controlled**: Policyfile.lock.json ensures consistency
- ✅ **Flexible**: Works perfectly with resource-only cookbooks

## The Pattern

### 1. **Policyfile.rb** (Modern Dependency Management)

```ruby
# Policyfile for chef_client_updater_enterprise cookbook
name 'chef_client_updater_enterprise'

default_source :supermarket

# Dummy run_list - Test Kitchen will override this with suite-specific run_lists
run_list 'test::default'

# Include the test fixtures cookbook which has recipes demonstrating resource usage
cookbook 'test', path: 'test/fixtures/cookbooks/test'

# Include the main cookbook
cookbook 'chef_client_updater_enterprise', path: '.'
```

**Key Points:**
- The `run_list` is a placeholder - Test Kitchen overrides it per suite
- Must reference the test fixtures cookbook which contains example recipes
- Must reference the main cookbook for the custom resources

### 2. **Test Fixtures Cookbook**

Location: `test/fixtures/cookbooks/test/`

```
test/fixtures/cookbooks/test/
├── metadata.rb          # depends 'chef_client_updater_enterprise'
└── recipes/
    ├── default.rb       # Basic usage example
    ├── online_upgrade.rb
    └── preserve_omnibus.rb
```

**Purpose:** Demonstrates how wrapper cookbooks should use your custom resource.

### 3. **kitchen.yml Configuration**

```yaml
provisioner:
  name: chef_zero
  chef_license: accept-no-persist
  # Use Policyfile for modern dependency management
  policyfile: Policyfile.rb
  policy_group: local

suites:
  - name: online-upgrade
    run_list:
      - recipe[test::online_upgrade]  # From test fixtures, not main cookbook
```

**Key Points:**
- Use `chef_zero` provisioner with `policyfile: Policyfile.rb`
- Reference test cookbook recipes: `recipe[test::recipe_name]`
- Never reference main cookbook recipes (they don't exist)

### 4. **InSpec Tests**

Location: `test/integration/<suite-name>/controls/`

Tests verify the resource worked correctly by checking system state.

## Workflow

```bash
# 1. Install Policyfile dependencies
chef install Policyfile.rb

# 2. Run linting
cookstyle

# 3. Run integration tests
kitchen test

# 4. For development
kitchen converge online-upgrade-almalinux-9
kitchen verify online-upgrade-almalinux-9
kitchen login online-upgrade-almalinux-9
```

## Common Mistakes to Avoid

❌ **DON'T:**
- ~~Use Berksfile (deprecated for new cookbooks)~~
- Reference recipes from the main cookbook in kitchen.yml
- Forget the dummy run_list in Policyfile.rb
- Put test recipes in the main cookbook

✅ **DO:**
- Use Policyfile for dependency management
- Create test fixtures cookbook with example recipes
- Use `provisioner: name: chef_zero` with `policyfile: Policyfile.rb`
- Reference test cookbook: `recipe[test::recipe_name]`
- Run `chef install Policyfile.rb` after changes

## File Structure

### ✅ Resource-Only Cookbook with Policyfile

```
cookbook/
├── resources/         # Contains custom resources only
├── test/
│   └── fixtures/cookbooks/test/
│       ├── metadata.rb
│       └── recipes/   # Example usage recipes
├── kitchen.yml        # Uses Policyfile, references test::recipes
├── Policyfile.rb      # Modern dependency management
└── Policyfile.lock.json  # Generated lock file (gitignored)
```

## Why Not Berksfile?

While Berksfile still works, Policyfile is the modern approach:

| Feature | Berksfile | Policyfile |
|---------|-----------|------------|
| **Status** | Legacy | Modern |
| **Lock Files** | Berksfile.lock | Policyfile.lock.json |
| **Deterministic** | ✅ Yes | ✅ Yes |
| **Recommended** | ❌ No (deprecated) | ✅ Yes |
| **Chef's Direction** | Maintenance mode | Active development |

## References

- [Policyfile Documentation](https://docs.chef.io/policyfile/)
- [Test Kitchen Documentation](https://kitchen.ci/)
- [Chef Best Practices](https://docs.chef.io/chef_best_practices/)

