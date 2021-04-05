module Hive
  class Client
    def connection
      @connection ||=
        Faraday.new(url: ENV['HIVE_URL']) do |conn|
          conn.adapter Faraday.default_adapter
        end
    end

    def upsert(email:, data:)
      connection.post do |req|
        req.url '/subscribers/upsert'
        req.headers['Content-Type'] = 'application/json'
        req.body = data.to_h.merge(email: email).to_json
      end
    end
  end
end
