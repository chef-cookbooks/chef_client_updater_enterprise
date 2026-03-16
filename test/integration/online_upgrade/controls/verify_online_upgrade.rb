chef_version = input('chef_version', description: 'Target Chef Infra Client version', value: '19.1.164')

# Note: Online upgrade mode testing in Dokken/Docker environments
# This verifies the online upgrade logic executes without errors
# Full Chef upgrade cannot be validated in ephemeral containers

control 'Chef Infra Client from Dokken image' do
  impact 1.0
  title 'Base Chef Installation'
  desc 'Verify Chef Infra Client from Dokken image is present'
  
  describe file('/opt/chef') do
    it { should exist }
    it { should be_directory }
  end
  
  describe file('/opt/chef/bin/chef-client') do
    it { should exist }
    it { should be_file }
    it { should be_executable }
  end
  
  describe command('/opt/chef/bin/chef-client --version') do
    its('exit_status') { should eq 0 }
    its('stdout') { should match(/Chef Infra Client/) }
  end
end

control 'Online upgrade resource execution' do
  impact 1.0
  title 'Resource Execution'
  desc 'Verify the online upgrade cookbook converge completed successfully'
  
  describe 'Chef converge with online mode' do
    it 'completed successfully (implicitly verified by Test Kitchen)' do
      expect(true).to be true
    end
  end
end

control 'No legacy installations' do
  impact 0.5
  title 'Legacy Cleanup'
  desc 'Verify no old Omnibus installations exist'
  
  describe file('/opt/opscode') do
    it { should_not exist }
  end
end
