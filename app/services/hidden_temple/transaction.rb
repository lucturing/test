module HiddenTemple
  class Transaction < Base
    attr_reader :id

    def initialize(id:)
      @id = id
    end

    def retrieve(from: 1.week.ago.beginning_of_day, to: Time.now.utc)
      if online?
        JSON.parse(
          client.get(
            resource: 'txes',
            data: {
              external_id: id,
              from: from.strftime('%Y-%m-%d'),
              to: to.strftime('%Y-%m-%d')
            }
          ).body
        )
      else
        []
      end
    end
  end
end
