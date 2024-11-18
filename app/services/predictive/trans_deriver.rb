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

      if source.is_a?(PaycheckStream)
        return PaycheckStreamCreator.new(stream: source).process
      end

      # whats below only has 1 possible tran per item
      return if item.possible_trans.present?

      if source.is_a?(CheckDeposit)
        spawn_check_deposit
      elsif source.is_a?(Transfer)
        spawn_transfer
      elsif source.is_a?(BillPayment)
        spawn_bill_payment
      end
    end

    def spawn_check_deposit
      return false if item.possible_trans.present?

      PossibleTran.create(
        account:,
        occurred_at: source.completion_estimate || 1.day.from_now,
        name: Namers::CheckDeposit.new(source:).predictive_name,
        description: 'Deposited Check',
        check_deposit_id: source.id,
        prediction_item: item,
        amount_in_cents:,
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
        end

      namer = Namers::Transfer.new(source:)

      # used for sign reversal for credit vs debit
      amount_multiplier = if source.to.is_a?(Counterparty)
                            -1
                          elsif source.from.is_a?(Account) && source.from.id == account.id
                            -1
                          elsif source.from.is_a?(Subaccount) && source.from.id.in?(account.subaccounts.map(&:id))
                            -1
                          else
                            1
                          end

      PossibleTran.create(
        account:,
        occurred_at: source.completion_estimate,
        expire_on: source.completion_estimate,
        transfer_id: source.id,
        goal_id: goal&.id,
        prediction_item: item,
        amount_in_cents: amount_in_cents * amount_multiplier,
        name: namer.predictive_name,
        description: namer.description,
        owner_id: source.source&.is_a?(BillPayment) ? nil : source.creator_id,
        # if the transfer is recurring or bill autopay, zeta did it
        zeta_ownership: source.source&.is_a?(BillPayment)
      )
    end

    def spawn_bill_payment
      namer = Namers::BillPayment.new(source:)
      PossibleTran.create(
        account:,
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
  end
end
