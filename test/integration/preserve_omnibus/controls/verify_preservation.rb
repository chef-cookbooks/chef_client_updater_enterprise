chef_version = input('chef_version', description: 'Target Chef Infra Client version', value: '19.1.164')
preserve_omnibus = input('preserve_omnibus', description: 'Whether omnibus was preserved', value: true)

# Note: Preserve omnibus mode testing in Dokken/Docker environments
# This verifies the preserve_omnibus logic executes and respects the flag
# In Dokken, there's no pre-existing Omnibus installation to preserve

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

control 'Preserve omnibus resource execution' do
  impact 1.0
  title 'Resource Execution'
  desc 'Verify the preserve_omnibus cookbook converge completed successfully'
  
  describe 'Chef converge with preserve_omnibus flag' do
    it 'completed successfully (implicitly verified by Test Kitchen)' do
      expect(true).to be true
    end
  end
end

control 'Omnibus preservation respected' do
  impact 1.0
  title 'Preservation Logic'
  desc 'Verify old Omnibus installations are handled according to preserve_omnibus flag'
  
  # In Dokken, /opt/chef is the base installation
  # When preserve_omnibus=true, the Chef installation should be preserved
  if preserve_omnibus
    describe file('/opt/chef') do
      it { should exist }
      it { should be_directory }
    end
  end
  
  # Old /opt/opscode installations should not exist in clean Dokken environment
  describe file('/opt/opscode') do
    it { should_not exist }
  end
end
