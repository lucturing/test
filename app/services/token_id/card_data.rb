module TokenId
  class CardData < TokenId::Base
    attr_reader :tokenized_pan, :tokenized_cvv

    def self.tokenize(pan:, cvv:)
      new(pan: pan, cvv: cvv).tokenize
    end

    def initialize(pan:, cvv:)
      @pan = pan
      @cvv = cvv
    end

    def tokenize
      body = OpenStruct.new(JSON.parse(response.body))
      if body.error_code == DATA_ERROR
        raise ApiFailure, 'Invalid data'
      else
        raise ValidationFailure, { status: response.status, body: body }
      end

      body
        .data
        .tokens
        .each do |token|
          case token['type']
          when 'card-number'
            @tokenized_pan = token['id']
          when 'card-cvv'
            @tokenized_cvv = token['id']
          end
        end
    rescue JSON::ParserError,
           Faraday::ConnectionFailed,
           Faraday::TimeoutError => e
      raise ApiFailure, e
    end

    private

    attr_reader :cvv, :pan

    def response
      @response ||=
        api.post(
          '/tokens',
          [
            { type: 'card-number', data: pan },
            { type: 'card-cvv', data: cvv }
          ].reject { |obj| obj[:data].blank? }.to_json
        )
    end
  end
end
