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
      return if item.possible_trans.present?
      if source.is_a?(CheckDeposit)
        spawn_check_deposit
      elsif source.is_a?(Transfer)
        spawn_transfer
      elsif source.is_a?(Tran) && code == 'paycheck'
        spawn_paycheck
      elsif source.is_a?(BillPayment)
        spawn_bill_payment
      else
        return nil
      end
    end

    def spawn_check_deposit
      return false if item.possible_trans.present?
      PossibleTran.create(
        account: account,
        occurred_at: source.completion_estimate || 1.day.from_now,
        name: Namers::CheckDeposit.new(source: source).predictive_name,
        description: 'Deposited Check',
        check_deposit_id: source.id,
        prediction_item: item,
        amount_in_cents: amount_in_cents,
        owner_id: source.creator_id,
        expire_on: source.completion_estimate || 1.day.from_now
      )
    end

    def spawn_transfer
      return unless source.is_a?(Transfer)

      goal =
        if source.to.is_a?(Subaccount)
          source.to
        elsif source.from.is_a?(Subaccount)
          source.from
        else
          nil
        end

      namer = Namers::Transfer.new(source: source)

      # used for sign reversal for credit vs debit
      amount_multiplier = source.to.is_a?(Counterparty) ? -1 : 1

      PossibleTran.create(
        account: account,
        occurred_at: source.completion_estimate,
        expire_on: source.completion_estimate,
        transfer_id: source.id,
        goal_id: goal&.id,
        prediction_item: item,
        amount_in_cents: amount_in_cents * amount_multiplier,
        name: namer.predictive_name,
        description: namer.description,
        owner_id:
          if source.recurring_transfer.present? ||
               source.source&.is_a?(BillPayment)
            nil
          else
            source.creator_id
          end,
        # if the transfer is recurring or bill autopay, zeta did it
        zeta_ownership:
          source.recurring_transfer.present? ||
            source.source&.is_a?(BillPayment)
      )
    end

    def spawn_bill_payment
      namer = Namers::BillPayment.new(source: source)
      PossibleTran.create(
        account: account,
        occurred_at: source.due_date,
        expire_on: source.due_date,
        name: namer.predictive_name,
        description: namer.description,
        bill_payment_id: source.id,
        prediction_item: item,
        amount_in_cents: -amount_in_cents,
        zeta_ownership: false # tracked only bills dont have an ownership indicator
      )
    end

    def spawn_paycheck
      if confidence_score > 80
        PossibleTran.create(
          account: account,
          occurred_at: source.occurred_at + 1.month,
          expire_on: source.occurred_at + 1.month,
          name: source.name,
          description: source.description,
          prediction_item: item,
          amount_in_cents: source.amount_in_cents,
          owner_id: source.owner_id
        )
      end
    end
  end
end
