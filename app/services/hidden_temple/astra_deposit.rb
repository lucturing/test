module HiddenTemple
  class AstraDeposit < Base
    attr_reader :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def params
      Astra::Routines::Creator
        .new(transfer: transfer)
        .deposit_params
        .merge(
          account_id: transfer.account.external_id,
          card_id:
            transfer.account.astra_debit_card_for(user: transfer.creator)&.tp_id
        )
    end

    def create
      if online?
        client.post(resource: 'card_to_card_transfers', data: params)
      else
        true
      end
    end
  end
end
