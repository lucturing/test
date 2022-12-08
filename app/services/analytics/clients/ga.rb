module Analytics
  module Clients
    class Ga
      OPEN_TIMEOUT = 4
      GET_READ_TIMEOUT = 12
      POST_READ_TIMEOUT = 15
      GET_TOTAL_TIMEOUT = 12
      POST_TOTAL_TIMEOUT = 20
      API_BASE = 'https://www.google-analytics.com'

      def online?
        ENV['GA_ID'].present?
      end

      def log_event(event_name:, user:)
        track(
          "/collect?v=1&t=event&tid=#{ENV['GA_ID']}&uid=#{user.global_id}&ea=action&el=#{event_name}&ec=#{event_name}&dh=card.askzeta.com"
        )
      end

      def connection
        Faraday.new(url: API_BASE) do |connection|
          connection.adapter Faraday.default_adapter
          connection.options[:open_timeout] = OPEN_TIMEOUT
          connection.options[:read_timeout] = POST_READ_TIMEOUT
          connection.options[:timeout] = POST_TOTAL_TIMEOUT
        end
      end

      def track(url, data = {})
        return false unless online?
        connection.post do |req|
          req.url(url)
          req.body = data.to_json
          req.headers = { 'User-Agent' => 'Zeta/platform' }
        end
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
        return {}
      end
    end
  end
end
