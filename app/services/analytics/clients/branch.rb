module Analytics
  module Clients
    class Branch
      OPEN_TIMEOUT = 4
      GET_READ_TIMEOUT = 12
      POST_READ_TIMEOUT = 15
      GET_TOTAL_TIMEOUT = 12
      POST_TOTAL_TIMEOUT = 20
      API_BASE = 'https://api.branch.io'

      class << self
        def online?
          ENV['BRANCH_KEY'].present?
        end

        def track_standard(global_id:, event:, ip: nil)
          track(
            '/v2/event/standard',
            {
              name: event,
              user_data: {
                developer_identity: global_id,
                ip: ip
              }
            }
          )
        rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
          return false
        end

        def track_custom(global_id:, event:, ip: nil)
          track(
            '/v2/event/custom',
            {
              name: event,
              user_data: {
                developer_identity: global_id,
                ip: ip
              }
            }
          )
        rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
          return false
        end

        def connection
          Faraday.new(url: API_BASE) do |connection|
            connection.adapter Faraday.default_adapter
            connection.options[:open_timeout] = OPEN_TIMEOUT
            connection.options[:read_timeout] = POST_READ_TIMEOUT
            connection.options[:timeout] = POST_TOTAL_TIMEOUT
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
  end
end
