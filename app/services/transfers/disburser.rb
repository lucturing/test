module Transfers
  class Disburser
    include ::TransferrableLookup

    attr_reader :tx, :transfer

    delegate :disbursements,
             :from,
             :to,
             :from_type,
             :to_type,
             :from_id,
             :to_id,
             :amount_in_cents,
             to: :transfer

    def initialize(tx:)
      @tx = tx.reload
      @transfer = tx.transfer
    end

    def user
      @user ||= transfer.creator
    end

    def generated_name(from:, to:)
      "From #{from.respond_to?(:nickname) ? from.nickname : from.name} > #{
        to.respond_to?(:nickname) ? to.nickname : to.name
      }"
    end

    def process
      return false unless transfer && transfer.persisted?
      unless transfer.transaction_appeared_at
        transfer.update(transaction_appeared_at: tx.created_at)
      end

      transfer.update_completion_estimate

      if disbursements.present?
        disbursements.map { |disbursement| handle_disbursement(disbursement) }
      else
        handle_direct
      end
    end

    # Some transfers are direct from and to w/o multi-disbursements
    def handle_direct
      return unless to_type == 'Goal' || from_type == 'Goal'
      direction = from_type == 'Goal' ? 'from' : 'to'
      subaccount_id = direction == 'from' ? from_id : to_id
      subaccount =
        Subaccount.active.find_by(
          id: subaccount_id,
          creator_id: tx.account.user_ids
        )
      return unless subaccount

      amt = direction == 'to' ? amount_in_cents : -amount_in_cents
      target = direction == 'to' ? to : from

      return if tx.children.where(account: target).exists?
      name = generated_name(from: from, to: to)
      child =
        Tran.create(
          child_base_attributes.merge(
            name: name,
            description: name,
            amount_in_cents: amt,
            goal: subaccount
          )
        )

      # outgoing transfers should apply now
      if transfer.from_type == 'Goal'
        Transactions::HoldReleaser.new(tx: child).process
      end
    end

    # Some transfers arent direct from to to target, they have multiple
    # disbursements, each to a different target
    def handle_disbursement(disbursement)
      next if disbursement.processed_at
      user = disbursement.creator

      disbursement.effects.map do |effect|
        unless effect['to_type'] == 'Goal' || effect['to_type'] == 'Subaccount'
          next
        end
        subaccount = tx.account.subaccounts.active.find_by(id: effect['to_id'])
        next unless subaccount

        name = generated_name(from: from, to: subaccount)

        child =
          Tran.create(
            child_base_attributes.merge(
              name: name,
              description: name,
              amount_in_cents: effect['amount_in_cents'],
              goal: subaccount
            )
          )
      end
      disbursement.update(processed_at: Time.now.utc)
    end

    def child_base_attributes
      {
        occurred_at: tx.occurred_at,
        processed_data_at: Time.now.utc,
        code: 'disbursement',
        account: tx.account,
        original_category: 'transfer',
        category: transfer.creator.categories.find_by(name: 'transfer'),
        pending: true,
        release_hold_on: transfer.completion_estimate,
        parent: tx
      }
    end
  end
end
