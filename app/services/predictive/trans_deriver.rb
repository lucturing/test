module Predictive
  class TransDeriver
    attr_reader :item

    delegate :source, to: :item

    def initialize(item:)
      @item = item
    end

    def process
      spawn_check_deposit if item.source_type == 'CheckDeposit'
    end

    def spawn_check_deposit
      Tran.create(
        account: source.account,
        occurred_at: source.completion_estimate,
        name: 'Mobile Check Deposit',
        description: 'Deposited Check',
        check_deposit_id: source.id
      )
    end
  end
end
