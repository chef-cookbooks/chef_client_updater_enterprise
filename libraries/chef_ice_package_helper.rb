require 'net/http'
require 'json'
require 'uri'

module ChefClientUpdaterEnterprise
  # Helper module for Chef-ice package installation using mixlib-install
  # Handles version resolution and native package URL generation
  module ChefIcePackageHelper
    # Base URLs for the Chef-ice commercial API
    VERSIONS_LATEST_URL = 'https://chefdownload-commercial.chef.io/stable/chef-ice/versions/latest'.freeze
    PACKAGES_URL = 'https://chefdownload-commercial.chef.io/stable/chef-ice/packages'.freeze

    # Fetches the latest version of chef-ice
    # @param license_id [String] The license ID for authentication
    # @return [String] The latest version number (e.g., "19.2.12")
    # @raise [RuntimeError] if API request fails
    def self.fetch_latest_version(license_id)
      uri = URI(VERSIONS_LATEST_URL)
      uri.query = URI.encode_www_form(license_id: license_id)

      Chef::Log.debug("Fetching latest chef-ice version from: #{uri}")
      response = Net::HTTP.get_response(uri)

      unless response.is_a?(Net::HTTPSuccess)
        raise "Failed to fetch latest chef-ice version: #{response.code} #{response.message}\nResponse body: #{response.body}"
      end

      # API returns version as quoted string: "19.2.12"
      version = response.body.strip.delete('"')
      Chef::Log.info("Latest chef-ice version from API: #{version}")
      version
    end

    # Fetches package download information for a specific version
    # @param version [String] The version to fetch packages for
    # @param license_id [String] The license ID for authentication
    # @return [Hash] Parsed JSON response containing platform-specific package URLs and checksums
    # @raise [RuntimeError] if API request fails
    # @example Response structure:
    #   {
    #     "linux" => {
    #       "x86_64" => {
    #         "deb" => {"url" => "...", "sha256" => "...", "version" => "19.2.12"},
    #         "rpm" => {"url" => "...", "sha256" => "...", "version" => "19.2.12"}
    #       }
    #     },
    #     "windows" => {
    #       "x86_64" => {
    #         "msi" => {"url" => "...", "sha256" => "...", "version" => "19.2.12"}
    #       }
    #     }
    #   }
    def self.fetch_package_info(version, license_id)
      uri = URI(PACKAGES_URL)
      uri.query = URI.encode_www_form(v: version, license_id: license_id)

      Chef::Log.debug("Fetching package info for version #{version} from: #{uri}")
      response = Net::HTTP.get_response(uri)

      unless response.is_a?(Net::HTTPSuccess)
        raise "Failed to fetch package info for version #{version}: #{response.code} #{response.message}\nResponse body: #{response.body}"
      end

      package_info = JSON.parse(response.body)
      Chef::Log.debug("Received package info: #{package_info}")
      package_info
    end

    # Determines the native package type based on platform family
    # @param node [Chef::Node] The Chef node object
    # @return [String] Package type ('rpm', 'deb', or 'msi')
    def self.determine_package_type(node)
      if node['platform_family'] == 'windows'
        'msi'
      elsif node['platform_family'] == 'rhel' || node['platform_family'] == 'fedora' || node['platform_family'] == 'suse' || node['platform_family'] == 'amazon'
        'rpm'
      elsif node['platform_family'] == 'debian'
        'deb'
      else
        raise "Unsupported platform family: #{node['platform_family']}. Supported: windows, rhel, fedora, suse, amazon, debian"
      end
    end

    # Extracts the platform-specific package URL and checksum from package info
    # @param package_info [Hash] The parsed JSON response from fetch_package_info
    # @param node [Chef::Node] The Chef node object for platform detection
    # @return [Hash] Hash containing :url, :sha256, :version, :platform, :package_type
    # @raise [RuntimeError] if package info not found for platform
    def self.get_platform_package_url(package_info, node)
      package_type = determine_package_type(node)

      if node['platform_family'] == 'windows'
        # Windows platform
        package_data = package_info.dig('windows', 'x86_64', package_type)
        platform = 'windows'
        arch = 'x86_64'
      else
        # Linux platform - try x86_64 first, fallback to other architectures if needed
        # Most common case is x86_64
        arch = node['kernel']['machine'] || 'x86_64'
        package_data = package_info.dig('linux', arch, package_type)

        # Fallback to x86_64 if current arch not found
        package_data ||= package_info.dig('linux', 'x86_64', package_type)
        arch = 'x86_64' unless package_data

        platform = 'linux'
      end

      unless package_data
        available_platforms = package_info.keys.join(', ')
        raise "Package not found for platform: #{platform}/#{arch}/#{package_type}. Available platforms: #{available_platforms}"
      end

      {
        url: package_data['url'],
        sha256: package_data['sha256'],
        version: package_data['version'],
        platform: platform,
        architecture: arch,
        package_type: package_type,
      }
    end

    # Main method to get the package URL for installation
    # Handles both 'latest' and specific version requests
    # @param version_or_latest [String] Either 'latest' or a specific version like '19.2.12'
    # @param license_id [String] The license ID for authentication
    # @param node [Chef::Node] The Chef node object
    # @return [Hash] Hash containing :url, :checksum, :version for use with mixlib-install
    # @raise [RuntimeError] if version is < 19.0.0 or API calls fail
    def self.resolve_package_url(version_or_latest, license_id, node)
      # Determine actual version
      resolved_version = if version_or_latest.to_s.strip.casecmp('latest').zero?
                           Chef::Log.info('Version set to "latest", fetching from API')
                           fetch_latest_version(license_id)
                         else
                           version_or_latest.to_s.strip
                         end

      # Validate version is 19.0.0 or above
      begin
        version_obj = Gem::Version.new(resolved_version)
        if version_obj < Gem::Version.new('19.0.0')
          raise "Chef-ice package installation only supports versions 19.0.0 and above. Requested: #{resolved_version}"
        end
      rescue ArgumentError => e
        raise "Invalid version format: #{resolved_version}. Error: #{e.message}"
      end

      Chef::Log.info("Resolved chef-ice version: #{resolved_version}")

      # Fetch package information from API
      package_info = fetch_package_info(resolved_version, license_id)

      # Extract platform-specific package URL
      package_details = get_platform_package_url(package_info, node)

      Chef::Log.info("Package URL for #{node['platform_family']}/#{package_details[:architecture]}/#{package_details[:package_type]}: #{package_details[:url]}")
      Chef::Log.info("Package SHA256: #{package_details[:sha256]}")

      {
        url: package_details[:url],
        checksum: package_details[:sha256],
        version: package_details[:version],
        package_type: package_details[:package_type],
      }
    end
  end
end
