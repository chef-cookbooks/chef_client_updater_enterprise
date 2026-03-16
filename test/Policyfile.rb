# Policyfile for chef_client_updater_enterprise cookbook testing
# This file is ONLY used by Test Kitchen - not part of the resource library itself

name 'chef_client_updater_enterprise'

default_source :supermarket

# Dummy run_list - Test Kitchen will override this with suite-specific run_lists
run_list 'test::default'

# Include the test fixtures cookbook which has recipes demonstrating resource usage
cookbook 'test', path: 'fixtures/cookbooks/test'

# Include the main cookbook (parent directory since we're in test/)
cookbook 'chef_client_updater_enterprise', path: '..'
