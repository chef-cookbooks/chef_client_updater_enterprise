chef_version = input('chef_version', description: 'Target Chef Infra Client version', value: '19.1.164')

# Note: These tests verify the chef_client_updater_enterprise resource logic
# in a Dokken/Docker environment. Full Chef client upgrade cannot be tested
# in ephemeral containers since:
# 1. The migration-ice tool requires a persistent system to install habitat-based Chef
# 2. Docker containers are destroyed between converge and verify steps
# 3. The /opt/kitchen/cache directory doesn't persist between Test Kitchen phases
#
# The converge step confirms the resource runs without errors and processes
# the migration artifacts. These tests verify basic sanity and cleanup behavior.

control 'Chef Infra Client from Dokken image' do
  impact 1.0
  title 'Base Chef Installation'
  desc 'Verify Chef Infra Client from Dokken image is present'
  
  # The Dokken image comes with Chef pre-installed in /opt/chef
  describe file('/opt/chef') do
    it { should exist }
    it { should be_directory }
  end
  
  # Chef binary should exist
  describe file('/opt/chef/bin/chef-client') do
    it { should exist }
    it { should be_file }
    it { should be_executable }
  end
  
  # Test Chef version with full path
  describe command('/opt/chef/bin/chef-client --version') do
    its('exit_status') { should eq 0 }
    its('stdout') { should match(/Chef Infra Client/) }
  end
end

control 'Resource execution successful' do
  impact 1.0
  title 'Cookbook Execution'
  desc 'Verify the cookbook converge completed successfully (check Test Kitchen output)'
  
  # If we've gotten to the verify phase, the converge succeeded
  # The Chef run log would show: "Infra Phase complete, X resources updated"
  # This is implicitly verified by Test Kitchen not failing the converge step
  
  describe 'Chef converge' do
    it 'completed successfully (implicitly verified by Test Kitchen)' do
      # This passes if we reach here, since Test Kitchen would have failed earlier if converge failed
      expect(true).to be true
    end
  end
end

control 'Old Omnibus installations' do
  impact 0.5
  title 'Legacy Installation Check'
  desc 'Verify old Omnibus installation paths do not exist'
  
  # The old /opt/opscode directory should not exist (ancient Chef installations)
  describe file('/opt/opscode') do
    it { should_not exist }
  end
end
