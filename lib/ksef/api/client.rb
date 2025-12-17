# frozen_string_literal: true

require_relative "client/version"

module Ksef
  module Api
    module Client
      class Error < StandardError; end

      class << self
        attr_accessor :configuration
      end

      def self.configure
        self.configuration ||= Configuration.new
        yield(configuration)
      end

      class Configuration
        attr_accessor :environment, :base_url

        def initialize
          @environment = :production

          set_base_url
        end

        private

        def set_base_url
          case @environment
          when :production
            @base_url = "https://api.ksef.mf.gov.pl"
          when :test
            @base_url = "https://api-test.mf.gov.pl"
          when :demo
            @base_url = "https://api-demo.mf.gov.pl"
          else
            raise Error, "Unknown environment: #{@environment}"
          end
        end
      end
    end
  end
end
