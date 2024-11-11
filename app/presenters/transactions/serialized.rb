module Transactions
  class Serialized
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

    def initialize(tx:)
      @tx = tx
      attributes.each do |key, value|
        singleton_class.instance_eval { define_method(key) { value } }
      end
    end

    def attributes
      {
        id: tx.id,
        account: tx.account,
        account_id: tx.account_id,
        amount_in_cents: tx.amount_in_cents,
        applied_rules: tx.applied_rules,
        associated_to_tran_stream?: tx.associated_to_tran_stream?,
        bill_payment_id: tx.bill_payment_id,
        bill_payment: tx.bill_payment,
        category_name: tx.category&.name,
        category: tx.category,
        check_deposit: tx.check_deposit,
        code: tx.code,
        comments: tx.comments,
        description: tx.description,
        direct_deposit: tx.direct_deposit,
        display_date: tx.display_date,
        envelope_amount_in_cents: tx.envelope_amount_in_cents,
        goal: tx.goal,
        subaccount: tx.subaccount,
        interest: tx.interest,
        hold_type: tx.hold_type,
        hold_release_date: tx.hold_release_date,
        memories: tx.memories,
        name: tx.name,
        notes: tx.notes,
        occurred_at: tx.occurred_at,
        originated_bills: tx.originated_bills.not_deleted,
        original_category: tx.original_category,
        original_name: tx.original_name,
        parent: tx.parent,
        pending: tx.pending,
        transfer: tx.transfer,
        user_accessible_transfer: tx.user_accessible_transfer,
        transfer_completion_estimate: tx.transfer_completion_estimate,
        tp_id: tx.tp_id,
        tp_ach_id: tx.tp_ach_id,
        check_deposit_completion_estimate: tx.check_deposit_completion_estimate,
        rollup: tx.rollup,
        source_type: tx.source_type,
        source_id: tx.source_id,
        owner: tx.owner,
        owner_id: tx.owner_id,
        owner_type: tx.owner_type,
        recurring_item_stream_id: tx.recurring_item_stream_id,
        recurring_item_stream: tx.recurring_item_stream,
        recurring_transfer_frequency: tx.recurring_transfer_frequency,
        related_automation_instance: tx.related_automation_instance,
        related_automation_instance_id: tx.related_automation_instance_id,
        card_events: tx.card_events,
        card: tx.card,
        merchant_location: tx.merchant_location,
        support_conversation: tx.support_conversation,
        transaction_type: tx.transaction_type,
        status_timeline: tx.status_timeline,
        zeta_ownership: tx.is_zeta_ownership?,
        is_zeta_ownership?: tx.is_zeta_ownership?,
        is_automated: tx.is_automated,
        scheduled_settlement_at: tx.scheduled_settlement_at
      }
    end
  end
end
