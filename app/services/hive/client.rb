module Hive
  class Client
    def connection
      @connection ||=
        Faraday.new(url: ENV['HIVE_URL']) do |conn|
          conn.adapter Faraday.default_adapter
          conn.options[:open_timeout] = 4
          conn.options[:read_timeout] = 12
          conn.options[:timeout] = 12
          conn.request(
            :retry,
            { methods: %i[post], exceptions: [Faraday::TimeoutError] }
          )
        end
    end

    def upsert(email:, data:)
      true
      # connection.post do |req|
      #   req.url '/subscribers/upsert'
      #   req.headers['Content-Type'] = 'application/json'
      #   req.body = data.to_h.merge(email: email).to_json
      # end
    end

    def send_with_love(email:, card_type:, note:, sender_name:, sender_email:)
      true
      # connection.post do |req|
      #   req.url '/subscribers/send_with_love'
      #   req.headers['Content-Type'] = 'application/json'
      #   req.body = {
      #     email: email,
      #     card_type: card_type,
      #     note: note,
      #     sender_name: sender_name,
      #     sender_email: sender_email
      #   }.to_json
      # end
    end
  end
end
