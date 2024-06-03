module HiddenTemple
  class Ach < Base
    attr_reader :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def retrieve
      resp = client.get(resource: "/aches/#{transfer.tp_id}").body
      JSON.parse(resp)['ach']
    end

    def params
      if transfer.astra?
        return(
          Transfers::Handlers::AstraAccountToCard.new(transfer: transfer)
            .tp_create_params
        )
      end

      if transfer.internal_ach?
        Transfers::Handlers::InternalAch
      else
        Transfers::Handlers::Ach
      end.new(transfer: transfer).create_params
    end

    def create
      if online?
        d = params.merge(external_id: transfer.tp_id)

        client.post(resource: 'aches', data: d)

        # auto mark ACH pulls as sent in TP, dont wait for their batch
        if transfer.direction == 'debit'
          transfer.vault_client.ach_api.simulate(
            id: transfer.tp_id,
            type: 'ach.processing_sent'
          )
        end
      else
        true
      end
    end
  end
end
