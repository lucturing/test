module Vault
  module Responses
    class Sardine
      attr_reader :raw_response, :data

      delegate :status, to: :raw_response

      def initialize(response)
        @raw_response = response
        parse_response
      end

      def parse_response
        @data =
          begin
            OpenStruct.new(JSON.parse(raw_response.body))
          rescue StandardError
            raw_response.body
          end
      end

      def success?
        status == 200
      end

      def to_h
        { status: status, data: data }
      end
    end
  end
end
