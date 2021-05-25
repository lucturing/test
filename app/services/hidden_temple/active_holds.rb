module HiddenTemple
  class ActiveHolds < Base
    attr_reader :id

    def initialize(id:)
      @id = id
    end

    def retrieve
      if online?
        holds =
          JSON.parse(
            client.get(resource: 'txes/holds', data: { external_id: id }).body
          )
        OpenStruct.new(data: OpenStruct.new(error: nil, holds: holds))
      else
        {}
      end
    end
  end
end
