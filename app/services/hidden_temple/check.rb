module HiddenTemple
  class Check < Base
    attr_reader :transfer
    def initialize(transfer:)
      @transfer = transfer
    end

    def retrieve
      JSON.parse(client.get(resource: "/issued_checks/#{transfer.tp_id}").body)[
        'check'
      ]
    end

    def create
      if online?
        client.post(
          resource: 'issued_checks',
          data:
            Transfers::Handlers::Check
              .new(transfer: transfer)
              .create_params
              .merge(external_id: transfer.tp_id)
        )
      else
        true
      end
    end
  end
end
