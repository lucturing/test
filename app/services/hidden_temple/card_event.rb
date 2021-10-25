module HiddenTemple
  class CardEvent < Base
    attr_reader :id

    def initialize(card_id:)
      @id = card_id
    end

    def retrieve(from: 1.week.ago.beginning_of_day, to: nil)
      if online?
        JSON.parse(
          client.get(
            resource: 'card_events',
            data: {
              card_id: id,
              from: from.strftime('%Y-%m-%d'),
              to: to&.strftime('%Y-%m-%d') || Time.now.utc
            }
          ).body
        )
      else
        []
      end
    end
  end
end
