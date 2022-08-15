module Transactions
  class Bureau
    def enrich(data:)
      d =
        data.map do |t|
          next unless t.original_name || t.name
          {
            id: t.id,
            name: t.original_name || t.name,
            amount_in_cents: t.amount_in_cents
          }
        end
      response =
        connection.get do |req|
          req.url '/enrich'
          req.headers['Content-Type'] = 'application/json'
          req.body = { data: d.to_json }.to_json
        end
      parsed_data =
        begin
          (JSON.parse(response.body)['data'] || {}).map do |d|
            OpenStruct.new(d)
          end
        rescue StandardError
          {}
        end
      OpenStruct.new(status: response.status, data: parsed_data)
    rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
      OpenStruct.new(status: 443, data: {}.to_json)
    end

    def connection
      @connection ||=
        Faraday.new(url: ENV.fetch('BUREAU_URL', '')) do |connection|
          connection.adapter Faraday.default_adapter
          connection.basic_auth(
            ENV.fetch('BUREAU_KEY', ''),
            ENV.fetch('BUREAU_SECRET', '')
          )
          connection.options[:open_timeout] = 3
          connection.options[:timeout] = 20
        end
    end
  end
end
