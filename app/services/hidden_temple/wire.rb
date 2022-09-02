module HiddenTemple
  class Wire < Base
    attr_reader :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def retrieve
      resp = client.get(resource: "/wires/#{transfer.tp_id}").body
      JSON.parse(resp)['wire']
    end

    def params
      {
        account_id: transfer.account.tp_id,
        amount: '%.2f' % (transfer.amount_in_cents.to_f / 100),
        counterparty_id:
          transfer
            .to
            .external_key_for(client: transfer.account.bank_client)
            &.token,
        sec_code: Transfer::DEFAULT_SEC_CODE,
        service: transfer.service,
        direction: transfer.direction,
        instructions: transfer.memo
      }
    end

    def create
      if online?
        client.post(
          resource: 'wires',
          data: params.merge(external_id: transfer.tp_id)
        )
      else
        true
      end
    end
  end
end
