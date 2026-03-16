# Testing chef_client_updater_enterprise Cookbook

This cookbook uses a comprehensive testing approach following Sous Chefs standards for **resource-only cookbooks** using the **modern Policyfile approach**.

## Resource-Only Cookbook Testing Pattern

Since this is a **resource-only cookbook** (no recipes), we follow the modern industry best practice:

1. **Policyfile** (not Berksfile) for dependency management
2. **Test fixtures cookbook** at `test/fixtures/cookbooks/test` with example recipes
3. **chef_zero provisioner** in Test Kitchen configured to use Policyfile
4. **InSpec** for integration testing

**Why Policyfile?** It's Chef's modern, deterministic dependency management solution that replaced Berksfile.

## Prerequisites

### Required Tools

1. **Chef Workstation** (includes all Chef tools)
   ```bash
   # Install from https://downloads.chef.io/tools/workstation
   chef --version
   ```

2. **Docker** (required for Test Kitchen)
   ```bash
   docker --version
   docker ps  # Verify Docker is running
   ```

## Testing Levels

### 0. Dependency Resolution

**Install Policyfile dependencies:**
```bash
chef install Policyfile.rb
```

This resolves dependencies and generates `Policyfile.lock.json` from `Policyfile.rb`.

### 1. Linting

**Cookstyle** - Ruby and Chef linting
```bash
cookstyle
# Auto-fix issues
cookstyle -a
```

**YAML Lint**
```bash
yamllint .
```

**Markdown Lint**
```bash
markdownlint-cli2 '**/*.md'
```

### 2. Unit Tests (ChefSpec)

```bash
chef exec rspec
```

### 3. Integration Tests (Test Kitchen + InSpec)

#### Using Dokken (Docker)

**Why Dokken?**
- ⚡ Fast (uses Docker containers)
- 💾 Low resource usage
- 🔄 Perfect for CI/CD pipelines
- 🐳 Requires Docker to be running

**Commands:**
```bash
# List all test instances
kitchen list

# Test a specific suite on a specific platform
kitchen test default-ubuntu-2404

# Test just one suite across all platforms
kitchen test default

# Full test matrix (all suites × all platforms)
kitchen test

# For development/debugging:
kitchen create default-ubuntu-2404   # Create container
kitchen converge default-ubuntu-2404 # Run Chef
kitchen verify default-ubuntu-2404   # Run InSpec tests
kitchen login default-ubuntu-2404    # SSH into container
kitchen destroy default-ubuntu-2404  # Clean up
```

## Test Suites

The cookbook includes 4 test suites:

### 1. `default`
- **Purpose**: Basic upgrade with minimal configuration
- **Recipe**: `test::default`
- **Verifies**: Basic Chef upgrade functionality
- **InSpec Profile**: `test/integration/default`

### 2. `online-upgrade`
- **Purpose**: Test online mode with license key API
- **Recipe**: `test::online_upgrade`
- **Verifies**: License key authentication and online download
- **InSpec Profile**: `test/integration/online_upgrade`

### 3. `preserve-omnibus`
- **Purpose**: Test upgrade with old installation preserved
- **Recipe**: `test::preserve_omnibus`
- **Verifies**: Both old and new installations coexist
- **InSpec Profile**: `test/integration/preserve_omnibus`

### 4. `with-hooks`
- **Purpose**: Test pre/post install script execution
- **Recipe**: `test::with_hooks`
- **Verifies**: Hook scripts run successfully
- **InSpec Profile**: `test/integration/default`

## Platform Coverage

The cookbook is tested on:
- AlmaLinux 9
- Amazon Linux 2023
- CentOS Stream 9
- Debian 12
- Fedora (latest)
- OpenSUSE Leap 15
- Oracle Linux 9
- Rocky Linux 9
- Ubuntu 22.04
- Ubuntu 24.04

## Test Structure

```
test/
├── fixtures/cookbooks/test/    # Test cookbook
│   ├── metadata.rb
│   └── recipes/
│       ├── default.rb          # Basic test
│       ├── online_upgrade.rb   # Online mode test
│       ├── preserve_omnibus.rb # Preservation test
│       └── with_hooks.rb       # Hooks test
└── integration/                # InSpec tests
    ├── default/
    │   ├── inspec.yml
    │   └── controls/
    │       └── verify_upgrade.rb
    ├── online_upgrade/
    │   ├── inspec.yml
    │   └── controls/
    │       └── verify_online_upgrade.rb
    └── preserve_omnibus/
        ├── inspec.yml
        └── controls/
            └── verify_preservation.rb
```

## CI/CD Integration

### GitHub Actions Example

```yaml
name: CI

on: [push, pull_request]

jobs:
  dokken:
    runs-on: ubuntu-latest
    strategy:
      matrix:
        suite:
          - default
          - online-upgrade
          - preserve-omnibus
        platform:
          - ubuntu-2404
          - rockylinux-9
      fail-fast: false
    
    steps:
      - uses: actions/checkout@v3
      
      - name: Set up Docker
        uses: docker-practice/actions-setup-docker@master
      
      - name: Install Chef Workstation
        uses: actionshub/chef-install@main
      
      - name: Run Test Kitchen
        env:
          CHEF_LICENSE: accept-no-persist
        run: |
          kitchen test ${{ matrix.suite }}-${{ matrix.platform }}
```

## Troubleshooting

### Dokken Issues

**Issue**: "Cannot connect to Docker daemon"
```bash
# Solution: Start Docker
# On macOS: Open Docker Desktop
# On Linux: sudo systemctl start docker
```

**Issue**: Container fails to start
```bash
# Solution: Clean up Docker resources
docker system prune -a
kitchen destroy -y kitchen.dokken.yml
```

**Issue**: "Image not found"
```bash
# Solution: Pull the image manually
docker pull dokken/ubuntu-24.04
```

### Test Failures

**View logs:**
```bash
# Kitchen logs
kitchen diagnose default-ubuntu-2404

# InSpec output
kitchen verify default-ubuntu-2404
```

**Debug in container:**
```bash
kitchen converge default-ubuntu-2404
kitchen login default-ubuntu-2404
# Inside container:
chef-client --version
ls -la /hab
ls -la /opt/opscode
```

## Performance Tips

1. **Test specific suites** - Don't run full matrix during development
2. **Keep containers running** - Use `converge` + `verify` instead of `test`
3. **Parallel execution** - Use `kitchen test -c N` for concurrent tests (where N is number of parallel jobs)
4. **Use latest Docker** - Newer versions have better performance

## Best Practices

✅ **DO:**
- Run `cookstyle -a` before committing
- Test on at least one Debian-based and one RHEL-based platform
- Use Dokken for fast feedback
- Write descriptive InSpec control descriptions
- Ensure Docker is running before testing
❌ **DON'T:**
- Commit code with linting errors
- Skip CI tests
- Test only on one platform
- Hardcode sensitive data in test attributes

- Forget to start Docker before running tests
## Resources

- [Test Kitchen Documentation](https://kitchen.ci/)
- [Dokken Driver](https://github.com/chef/kitchen-dokken)
- [InSpec Documentation](https://docs.chef.io/inspec/)
- [Sous Chefs Testing Standards](https://github.com/sous-chefs/repo-management)
