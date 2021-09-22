module Analytics
  class Branch
    API_BASE = 'https://api.branch.io/v2/event'

    class << self
      def online?
        ENV['BRANCH_KEY'].present?
      end

      def track_standard(global_id:, event:, ip: nil)
        return false unless online?
        data = {
          name: event,
          user_data: {
            developer_identity: global_id,
            ip: ip
          }
          branch_key: ENV['BRANCH_KEY']
        }
        
        connection.post do |req|
          req.url('/standard')
          req.body = data.to_json
        end
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
        return {}
      end

      def track_custom(global_id:, event:, ip: nil)
        return false unless online?
        data = {
          name: event,
          user_data: {
            developer_identity: global_id,
            ip: ip
          }
          branch_key: ENV['BRANCH_KEY']
        }
        connection.post do |req|
          req.url('/custom')
          req.body = data.to_json
        end
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
        return {}
      end

      def connection
        Faraday.new(url: API_BASE)
      end
    end
  end
end

"branch_key": "key_live_cjYo37Bsy1nlMU6wQD1bkcnhDxefm1Bo" }' 