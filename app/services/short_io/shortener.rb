module ShortIo
  class Shortener
    attr_reader :url

    def initialize(url:)
      @url = url
    end

    def short_url
      return url unless ENV['SHORT_IO_KEY'].present?
      response_obj.secureShortURL
    end

    def response_obj
      @response_obj ||= OpenStruct.new(JSON.parse(response.body))
    rescue JSON::ParserError
      OpenStruct.new
    end

    def response
      @response ||=
        connection.post do |req|
          req.url('/links')
          req.headers['authorization'] = ENV['SHORT_IO_KEY']
          req.headers['Content-Type'] = 'application/json'
          req.body = {
            originalURL: url,
            domain: ENV['SHORT_IO_DOMAIN']
          }.to_json
        end
    end

    def client
      @client ||= connection
    end

    def connection
      Faraday.new(url: ENV['SHORT_IO_API_URL']) { |connection| }
    end
  end
end
