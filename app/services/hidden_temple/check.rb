module HiddenTemple
  class Check < Base
    attr_reader :transfer
    def initialize(transfer:)
      @transfer = transfer
    end

    def retrieve
      JSON.parse(client.get(resource: "/checks_issued/#{transfer.tp_id}").body)[
        'check'
      ]
    end

    def create(params:)
      if online?
        client.post(
          resource: 'checks_issued',
          data: params.merge(external_id: transfer.tp_id)
        )
      else
        true
      end
    end
  end
end
