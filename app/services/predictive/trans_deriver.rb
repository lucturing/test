module Predictive
  class TransDeriver
    attr_reader :item

    delegate :source,
             :source_type,
             :code,
             :confidence_score,
             :amount_in_cents,
             to: :item

    def initialize(item:)
      @item = item
    end

    def process
      spawn_check_deposit if source_type == 'CheckDeposit'
      spawn_transfer_tx if source_type == 'Transfer'
      spawn_paycheck if source_type == 'Tran' && code == 'paycheck'
      spawn_bill_payment if source_type == 'BillPayment'
    end

    def spawn_check_deposit
      PossibleTran.create(
        account: item.account,
        occurred_at: source.completion_estimate || 5.days.from_now,
        name: 'Mobile Check Deposit',
        description: 'Deposited Check',
        check_deposit_id: source.id,
        prediction_item: item,
        amount_in_cents: amount_in_cents
      )
    end

    def spawn_transfer_tx
      return false if item.possible_trans.present?
      tx =
        PossibleTran.new(
          account: item.account,
          occurred_at: source.completion_estimate || 5.days.from_now,
          transfer_id: source.id,
          prediction_item: item,
          amount_in_cents: amount_in_cents
        )
      transfer_processor = Transactions::Processors::Transfer.new(tx: tx)
      tx.name = transfer_processor.name
      tx.description = transfer_processor.description
      tx.save!
    end

    def spawn_bill_payment
      PossibleTran.create(
        account: item.account,
        occurred_at: source.due_date,
        name:
          "#{
            source.bill ? source.bill.name : source.bill_counterparty.name
          } Payment",
        description: "Due #{source.due_date}",
        bill_payment_id: source.id,
        prediction_item: item,
        amount_in_cents: amount_in_cents
      )
    end

    def spawn_paycheck
      # for now assume its monthly
      # tx = PossibleTran.create
    end
  end
end
