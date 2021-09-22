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
      if transfer.from.is_a?(Subaccount) || transfer.to.is_a?(Subaccount)
        Transfers::Handlers::GoalAndCounterparty
      elsif transfer.internal_ach?
        Transfers::Handlers::InternalAch
      else
        Transfers::Handlers::AccountAndCounterparty
      end.new(transfer: transfer).create_params
    end

    def create
      if online?
        client.post(
          resource: 'aches',
          data: params.merge(external_id: transfer.tp_id)
        )
      else
        true
      end
    end
  end
end
