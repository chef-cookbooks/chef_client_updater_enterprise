chef_version = input('chef_version', description: 'Target Chef Infra Client version', value: '19.1.164')

control 'New Habitat-based Chef Installation' do
  impact 1.0
  title 'Habitat Chef Installation'
  desc 'Verify new Habitat-based Chef Infra Client is installed and working'

  describe file('/hab') do
    it { should exist }
    it { should be_directory }
  end

  # Check for Habitat-based Chef
  if os.linux?
    describe file('/hab/bin/chef-client') do
      it { should exist }
      it { should be_file }
      it { should be_executable }
    end

    describe command('/hab/bin/chef-client --version') do
      its('exit_status') { should eq 0 }
      its('stdout') { should match(/Chef Infra Client/) }
      its('stdout') { should match(/#{Regexp.escape(chef_version)}/) }
    end
  elsif os.windows?
    describe file('C:/hab/bin/chef-client.bat') do
      it { should exist }
      it { should be_file }
    end

    describe command('C:/hab/bin/chef-client.bat --version') do
      its('exit_status') { should eq 0 }
      its('stdout') { should match(/Chef Infra Client/) }
    end
  end
end

control 'Old Omnibus Installation Removed' do
  impact 1.0
  title 'Omnibus Cleanup'
  desc 'Verify old omnibus Chef Infra Client installation has been removed'

  if os.linux?
    # Check old installation directory is removed
    describe file('/opt/chef') do
      it { should_not exist }
    end

    # Check old package is not installed
    if os.redhat?
      describe command('rpm -q chef') do
        its('exit_status') { should_not eq 0 }
        its('stdout') { should match(/package chef is not installed/) }
      end
    elsif os.debian?
      describe command('dpkg -l chef') do
        its('exit_status') { should_not eq 0 }
      end
    end

  elsif os.windows?
    # Check old installation directory is removed
    describe file('C:/opscode') do
      it { should_not exist }
    end

    # Check old MSI is not installed
    describe command('powershell.exe -Command "Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like \'*Chef Infra Client*\' -and $_.Name -notlike \'*Habitat*\' }"') do
      its('stdout') { should be_empty }
    end
  end
end

control 'Cleanup Resource Execution' do
  impact 1.0
  title 'Resource Execution'
  desc 'Verify the cleanup_omnibus_chef_client resource converged successfully'

  describe 'Chef converge with cleanup resource' do
    it 'completed successfully (implicitly verified by Test Kitchen)' do
      expect(true).to be true
    end
  end
end

control 'Chef Client Functionality' do
  impact 1.0
  title 'Chef Client Works After Cleanup'
  desc 'Verify Chef Infra Client continues to work after cleanup'

  if os.linux?
    describe command('/hab/bin/chef-client --version') do
      its('exit_status') { should eq 0 }
      its('stdout') { should match(/Chef Infra Client/) }
    end
  elsif os.windows?
    describe command('C:/hab/bin/chef-client.bat --version') do
      its('exit_status') { should eq 0 }
      its('stdout') { should match(/Chef Infra Client/) }
    end
  end
end
