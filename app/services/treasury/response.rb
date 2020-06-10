module Treasury
  class Response
    attr_reader :raw_response, :data

    delegate :status, to: :raw_response

    def initialize(response)
      @raw_response = response
      parse_response
    end

    def parse_response
      if raw_response.body.include?('<?xml')
        @data = OpenStruct.new(Hash.from_xml(raw_response.body))
      else
        @data = OpenStruct.new(JSON.parse(raw_response.body))
      end
    rescue StandardError
      raw_response.body
    end

    def msg
      data&.msg
    end

    def success?
      msg == 'Success' || data&.status == 'Success' ||
        (data && data.dig('response', 'status_code') == '0') || false
    end
  end
end
