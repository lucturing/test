module Transactions
  class Index
    include ApplicationHelper
    attr_reader :user, :base_query, :rollup, :rollup_for_account

    def initialize(user:, base_query:, rollup:, rollup_for_account:)
      @user = user
      @base_query = base_query
      @rollup = rollup
      @rollup_for_account = rollup_for_account
    end

    def non_rollup_transactions
      base_query.where.not(id: rollup_transactions.pluck(:id))
    end

    def rollup_transactions
      return Tran.none unless rollup_for_account
      base_query
        .joins(:transfer)
        .where(
          id: base_query.pluck(:id), # some how this is escaping the date range filtering
          transfer: {
            source_type: AutomationInstance.name,
            account_id: rollup_for_account&.id
          }
        )
    end

    def rollups
      rollup_transactions
        .map { |t| t.transfer.source }
        .uniq
        .map do |automation_instance|
          txes =
            Tran
              .not_archived
              .where(
                account: automation_instance.automation.account,
                transfer: {
                  source: automation_instance
                }
              )
              .includes(
                :account,
                :transfer,
                :check_deposit,
                :goal,
                :card,
                :card_events,
                :comments,
                :notes,
                :bill,
                :bill_payment,
                :originated_bills,
                :owner,
                :memories,
                :recurring_item_stream,
                :related_automation_instance
              )
          tx = Tran.new(txes.first.attributes)
          tx.rollup = true
          tx.name = "#{automation_instance.automation.name} automation"
          tx.amount_in_cents = automation_instance.processed_amount_in_cents
          Serialized.new(tx: tx)
        end
    end

    def non_rollups
      non_rollup_transactions
        .includes(
          :account,
          :transfer,
          :check_deposit,
          :goal,
          :card,
          :card_events,
          :comments,
          :notes,
          :bill,
          :bill_payment,
          :originated_bills,
          :owner,
          :memories,
          :recurring_item_stream,
          :related_automation_instance
        )
        .map { |t| Serialized.new(tx: t) }
    end

    def present
      if rollup
        non_rollups + rollups
      else
        base_query
          .includes(
            :account,
            :transfer,
            :check_deposit,
            :goal,
            :card,
            :card_events,
            :comments,
            :notes,
            :bill,
            :bill_payment,
            :originated_bills,
            :owner,
            :memories,
            :recurring_item_stream,
            :related_automation_instance
          )
          .map { |t| Serialized.new(tx: t) }
      end
    end
  end
end
