# Policyfile for chef_client_updater_enterprise cookbook testing
# This file is ONLY used by Test Kitchen - not part of the resource library itself

name 'chef_client_updater_enterprise'

default_source :supermarket

# Placeholder run_list - Test Kitchen overrides this with suite-specific run_lists
# Policyfile requires at least one entry for validation
run_list 'test::airgap'

# Include the test fixtures cookbook which has recipes demonstrating resource usage
cookbook 'test', path: 'test/fixtures/cookbooks/test'

# Include the main cookbook
cookbook 'chef_client_updater_enterprise', path: '.'
