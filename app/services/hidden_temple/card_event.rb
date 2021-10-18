module HiddenTemple
  class CardEvent < Base
    attr_reader :id

    def initialize(id:)
      @id = id
    end

    def retrieve(from: 1.week.ago.beginning_of_day, to: nil)
      return [] # disable this once HT integration is built
      if online?
        JSON.parse(
          client.get(
            resource: 'txes',
            data: {
              external_id: id,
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
