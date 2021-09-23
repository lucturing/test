module Analytics
  class Branch
    API_BASE = 'https://api.branch.io/v2/event'

    class << self
      def online?
        ENV['BRANCH_KEY'].present?
      end

      def track_standard(global_id:, event:, ip: nil)
        track(
          '/standard',
          { name: event, user_data: { developer_identity: global_id, ip: ip } }
        )
      end

      def track_custom(global_id:, event:, ip: nil)
        track(
          '/custom',
          { name: event, user_data: { developer_identity: global_id, ip: ip } }
        )
      end

      def connection
        Faraday.new(url: API_BASE)
      end
    end

    def track(url, data)
      return false unless online?
      connection.post do |req|
        req.url(url)
        req.body = (data.merge(branch_key: ENV['BRANCH_KEY'])).to_json
      end
    rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
      return {}
    end
  end
end
