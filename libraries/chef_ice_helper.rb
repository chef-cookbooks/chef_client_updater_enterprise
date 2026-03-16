require 'net/http'
require 'uri'

module ChefClientUpdaterEnterprise
  module ChefIceHelper
    VERSIONS_BASE_URL = 'https://chefdownload-commercial.chef.io/stable/chef-ice/versions/latest'.freeze

    # Fetches the latest version of chef-ice
    # @param license_id [String] The license ID for authentication
    # @return [String] The latest version number
    def self.fetch_latest_version(license_id)
      uri = URI(VERSIONS_BASE_URL)
      uri.query = URI.encode_www_form(license_id: license_id)

      response = Net::HTTP.get_response(uri)

      unless response.is_a?(Net::HTTPSuccess)
        raise "Failed to fetch latest chef-ice version: #{response.code} #{response.message}"
      end

      response.body.strip.delete('"')
    end
  end
end
