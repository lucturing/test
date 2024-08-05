module HiddenTemple
  class IncomingAch < Base
    def get(id:)
      if online?
        JSON.parse(
          client.get(
            resource: "incoming_ach_data/#{id}"
          ).body
        )
      else
        {}
      end
    end

    def all(from:, to:, account_id:)
      if online?
        JSON.parse(
          client.get(
            resource: 'incoming_ach_data',
            data: {
              account_id:,
              from: from.strftime('%Y-%m-%d'),
              to: to&.strftime('%Y-%m-%d')
            }
          ).body
        )
      else
        []
      end
    end
  end
end
