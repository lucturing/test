module HiddenTemple
  class Wire < Base
    attr_reader :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def retrieve
      # TODO: Wire xfer support in HT @annarankin
      # resp = client.get(resource: "/aches/#{transfer.tp_id}").body
      # JSON.parse(resp)['ach']
    end

    def create
      # TODO: Wire xfer support in HT @annarankin
      # if online?
      #   client.post(
      #     resource: 'aches', data: params.merge(external_id: transfer.tp_id)
      #   )
      # else
      #   true
      # end
    end
  end
end
