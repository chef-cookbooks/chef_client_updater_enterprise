require 'net/http'
require 'json'
require 'uri'
require 'rbconfig'

module ChefClientUpdaterEnterprise
  module MigrateIceHelper
    # Base URLs for the migrate-ice API
    VERSIONS_BASE_URL = 'https://chefdownload-commercial.chef.io/current/migrate-ice/versions/latest'.freeze
    PACKAGES_BASE_URL = 'https://chefdownload-commercial.chef.io/current/migrate-ice/packages'.freeze

    # Fetches the latest version of migrate-ice
    # @param license_id [String] The license ID for authentication
    # @return [String] The latest version number
    def self.fetch_latest_version(license_id)
      uri = URI(VERSIONS_BASE_URL)
      uri.query = URI.encode_www_form(license_id: license_id)

      response = Net::HTTP.get_response(uri)

      unless response.is_a?(Net::HTTPSuccess)
        raise "Failed to fetch latest version: #{response.code} #{response.message}"
      end

      # The API returns the version as a quoted string, so we need to strip quotes
      response.body.strip.delete('"')
    end

    # Fetches download URLs for all platforms for a given version
    # @param version [String] The version to fetch download URLs for
    # @param license_id [String] The license ID for authentication
    # @return [Hash] Parsed JSON response containing download URLs for all platforms
    def self.fetch_download_info(version, license_id)
      uri = URI(PACKAGES_BASE_URL)
      uri.query = URI.encode_www_form(v: version, license_id: license_id)

      response = Net::HTTP.get_response(uri)

      unless response.is_a?(Net::HTTPSuccess)
        raise "Failed to fetch download info: #{response.code} #{response.message}"
      end

      JSON.parse(response.body)
    end

    # Returns the Linux CPU architecture string used by the migrate-ice download API.
    # On ARM64 hosts (e.g. Apple Silicon running linux/arm64 containers) this returns
    # 'aarch64'; on x86_64 it returns 'x86_64'. Falls back to x86_64 for unknown archs.
    def self.linux_arch
      cpu = RbConfig::CONFIG['host_cpu']
      cpu =~ /aarch64|arm64/ ? 'aarch64' : 'x86_64'
    end

    # Detects the current platform and returns the appropriate download URL
    # @param download_info [Hash] The parsed JSON response from fetch_download_info
    # @return [Hash] Hash containing :url, :sha256, :sha1, :version, :platform, and :package_type
    def self.get_platform_download_url(download_info)
      if RUBY_PLATFORM =~ /mswin|mingw|windows/
        # Windows platform
        windows_info = download_info.dig('windows', 'x86_64', 'zip')
        unless windows_info
          raise 'Windows download information not found in response'
        end

        {
          url: windows_info['url'],
          sha256: windows_info['sha256'],
          sha1: windows_info['sha1'],
          version: windows_info['version'],
          platform: 'windows',
          package_type: 'zip',
        }
      else
        # Linux/Unix platform — prefer native arch, fall back to x86_64
        arch = linux_arch
        linux_info = download_info.dig('linux', arch, 'tar')
        linux_info ||= download_info.dig('linux', 'x86_64', 'tar')
        unless linux_info
          raise 'Linux download information not found in response'
        end

        {
          url: linux_info['url'],
          sha256: linux_info['sha256'],
          sha1: linux_info['sha1'],
          version: linux_info['version'],
          platform: 'linux',
          package_type: 'tar',
        }
      end
    end

    # Convenience method to get the latest version and platform-specific download URL
    # @param license_id [String] The license ID for authentication
    # @return [Hash] Hash containing version and download information
    # @example
    #   result = ChefClientUpdaterEnterprise::MigrateIceHelper.get_latest_download_url('license-id')
    #   # => {
    #   #   version: "1.2.25",
    #   #   download: {
    #   #     url: "https://...",
    #   #     sha256: "...",
    #   #     sha1: "...",
    #   #     version: "1.2.25",
    #   #     platform: "linux",
    #   #     package_type: "tar"
    #   #   }
    #   # }
    def self.get_latest_download_url(license_id)
      version = fetch_latest_version(license_id)
      download_info = fetch_download_info(version, license_id)
      platform_info = get_platform_download_url(download_info)

      {
        version: version,
        download: platform_info,
      }
    end

    # Returns download URLs for both Linux and Windows platforms
    # @param version [String] The version to fetch download URLs for
    # @param license_id [String] The license ID for authentication
    # @return [Hash] Hash containing download information for both platforms
    # @example
    #   result = ChefClientUpdaterEnterprise::MigrateIceHelper.get_all_platform_urls('1.2.25', 'license-id')
    #   # => {
    #   #   linux: { url: "...", sha256: "...", sha1: "...", version: "1.2.25" },
    #   #   windows: { url: "...", sha256: "...", sha1: "...", version: "1.2.25" }
    #   # }
    def self.get_all_platform_urls(version, license_id)
      download_info = fetch_download_info(version, license_id)

      arch = linux_arch
      {
        linux: download_info.dig('linux', arch, 'tar') || download_info.dig('linux', 'x86_64', 'tar'),
        windows: download_info.dig('windows', 'x86_64', 'zip'),
      }
    end
  end
end
