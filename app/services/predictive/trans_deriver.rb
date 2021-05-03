module Predictive
  class TransDeriver
    attr_reader :item

    delegate :source,
             :source_type,
             :code,
             :confidence_score,
             :amount_in_cents,
             :amount_type,
             :account,
             to: :item

    def initialize(item:)
      @item = item
    end

    def process
      return unless source
      return spawn_check_deposit if source_type == 'CheckDeposit'

      if source_type == 'Transfer'
        if source.transfer_type == :book
          return spawn_book_transfer_tx
        else
          return spawn_external_transfer_tx
        end
      end

      return spawn_paycheck if source_type == 'Tran' && code == 'paycheck'
      return spawn_bill_payment if source_type == 'BillPayment'
      return nil
    end

    def spawn_check_deposit
      return false if item.possible_trans.present?
      PossibleTran.create(
        account: account,
        occurred_at: source.completion_estimate || 5.days.from_now,
        name: 'Mobile Check Deposit',
        description: 'Deposited Check',
        check_deposit_id: source.id,
        prediction_item: item,
        amount_in_cents: amount_in_cents
      )
    end

    def spawn_book_transfer_tx
      return false if item.possible_trans.present?
      return false unless source.to_type == 'Goal' || source.from_type == 'Goal'
      goal = source.to_type == 'Goal' ? source.to : source.from
      tx =
        PossibleTran.new(
          account: account,
          occurred_at: source.process_on,
          transfer_id: source.id,
          goal_id: goal.id,
          prediction_item: item,
          amount_in_cents: amount_in_cents
        )
      transfer_processor = Transactions::Processors::Transfer.new(tx: tx)
      tx.name =
        "From #{
          if source.from.respond_to?(:nickname)
            source.from.nickname
          else
            source.from.name
          end
        } > #{
          source.to.respond_to?(:nickanme) ? source.to.nickname : source.to.name
        }"
      tx.save!
    end

    def spawn_external_transfer_tx
      return false if item.possible_trans.present?
      occurrence_date =
        if amount_type == 'credit'
          source.completion_estimate || 5.days.from_now
        else
          source.process_on
        end

      tx =
        PossibleTran.new(
          account: account,
          occurred_at: occurrence_date,
          transfer_id: source.id,
          prediction_item: item,
          amount_in_cents:
            amount_type == 'credit' ? amount_in_cents : -amount_in_cents
        )
      transfer_processor = Transactions::Processors::Transfer.new(tx: tx)
      tx.name = transfer_processor.name
      tx.description = transfer_processor.description
      tx.save!
    end

    def spawn_bill_payment
      return false if item.possible_trans.present?
      PossibleTran.create(
        account: account,
        occurred_at: source.due_date,
        name:
          "#{
            source.bill ? source.bill.name : source.bill_counterparty.name
          } Payment",
        description: "Due #{source.due_date}",
        bill_payment_id: source.id,
        prediction_item: item,
        amount_in_cents: -amount_in_cents
      )
    end

    def spawn_paycheck
      if confidence_score > 80
        PossibleTran.create(
          account: account,
          occurred_at: source.occurred_at + 1.month,
          name: source.name,
          description: source.description,
          prediction_item: item,
          amount_in_cents: source.amount_in_cents
        )
      end
    end
  end
end
