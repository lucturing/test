module Predictive
  class TransDeriver
    attr_reader :item

    delegate :source, :source_type, :code, :confidence_score, to: :item

    def initialize(item:)
      @item = item
    end

    def process
      spawn_check_deposit if source_type == 'CheckDeposit'
      spawn_transfer_tx if source_type == 'Transfer'
      spawn_paycheck if source_type == 'Tran' && code == 'paycheck'
    end

    def spawn_check_deposit
      PossibleTran.create(
        account: item.account,
        occurred_at: source.completion_estimate,
        name: 'Mobile Check Deposit',
        description: 'Deposited Check',
        check_deposit_id: source.id,
        prediction_item: item
      )
    end

    def spawn_transfer_tx
      tx =
        PossibleTran.new(
          account: item.account,
          occurred_at: source.completion_estimate,
          name: '',
          description: '',
          transfer_id: source.id
        )
      transfer_processor = Transactions::Processors::Transfer.new(tx: tx)
      tx.name = transfer_processor.name
      tx.description = transfer_processor.description
    end

    def spawn_paycheck
      # for now assume its monthly
      # tx = PossibleTran.create
    end
  end
end
