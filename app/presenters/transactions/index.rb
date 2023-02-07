module Transactions
  class Index
    class SerializedTx
      attr_reader :tx, :attributes

      # Allow TransactionType to accept field arguments
      delegate :owner_avatar_url,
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
               to: :tx

      def initialize(tx:, attributes:)
        @tx = tx
        attributes.each do |key, value|
          singleton_class.instance_eval { define_method(key) { value } }
        end
      end
    end

    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def present(base_query:)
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
          :memories
        )
        .map do |t|
          SerializedTx.new(
            tx: t,
            attributes: {
              id: t.id,
              account: t.account,
              account_id: t.account_id,
              amount_in_cents: t.amount_in_cents,
              applied_rules: t.applied_rules,
              bill_payment_id: t.bill_payment_id,
              bill_payment: t.bill_payment,
              category_name: t.category&.name,
              category: t.category,
              check_deposit: t.check_deposit,
              code: t.code,
              comments: t.comments,
              description: t.description,
              direct_deposit: t.direct_deposit,
              display_date: t.display_date,
              goal: t.goal,
              subaccount: t.subaccount,
              interest: t.interest,
              hold_type: t.hold_type,
              hold_release_date: t.hold_release_date,
              memories: t.memories,
              name: t.name,
              notes: t.notes,
              occurred_at: t.occurred_at,
              originated_bills: t.originated_bills.not_deleted,
              original_category: t.original_category,
              original_name: t.original_name,
              parent: t.parent,
              pending: t.pending,
              transfer: t.transfer,
              user_accessible_transfer: t.user_accessible_transfer,
              transfer_completion_estimate: t.transfer_completion_estimate,
              tp_id: t.tp_id,
              tp_ach_id: t.tp_ach_id,
              check_deposit_completion_estimate:
                t.check_deposit_completion_estimate,
              source_type: t.source_type,
              source_id: t.source_id,
              owner: t.owner,
              owner_id: t.owner_id,
              recurring_transfer_frequency: t.recurring_transfer_frequency,
              card_events: t.card_events,
              card: t.card,
              merchant_location: t.merchant_location,
              support_conversation: t.support_conversation,
              transaction_type: t.transaction_type,
              status_timeline: t.status_timeline,
              zeta_ownership: t.is_zeta_ownership?,
              is_zeta_ownership?: t.is_zeta_ownership?
            }
          )
        end
    end
  end
end
