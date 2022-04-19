module Transfers
  class Disburser
    include ::TransferrableLookup

    attr_reader :tx, :transfer, :user

    delegate :disbursements,
             :from,
             :to,
             :from_type,
             :to_type,
             :from_id,
             :to_id,
             :amount_in_cents,
             :account,
             to: :transfer

    def initialize(tx:)
      @tx = tx.reload
      @transfer = tx.transfer
      @user = tx.transfer&.creator
    end

    def process
      return false unless transfer && transfer.persisted?
      unless transfer.transaction_appeared_at?
        transfer.update(transaction_appeared_at: tx.created_at)
        if transfer.source.is_a?(BillPayment) && transfer.source.trans.blank?
          tx.update(bill_payment: transfer.source)
          transfer.source.update(
            transaction_appeared_at: tx.created_at,
            status: BillPayment::COMPLETED_STATUS
          )
        end
      end

      transfer.update_completion_estimate

      if disbursements.present?
        disbursements.map { |disbursement| handle_disbursement(disbursement) }
      else
        handle_direct
      end
    end

    # For transfers without multiple disbursement locations
    def handle_direct
      return unless [to_type, from_type].include? 'Goal'
      direction =
        if from_type == 'Goal'
          Transactions::Namer::DIRECTIONS[:outgoing]
        else
          Transactions::Namer::DIRECTIONS[:incoming]
        end
      target =
        direction == Transactions::Namer::DIRECTIONS[:incoming] ? to : from
      return unless account.subaccounts.active.find_by(id: target.id).present?

      amt =
        if direction == Transactions::Namer::DIRECTIONS[:incoming]
          amount_in_cents
        else
          -amount_in_cents
        end

      return if tx.children.where(account: target).exists?
      name =
        Transactions::Namer.name_from_transfer(
          from: from,
          to: to,
          direction: direction,
          amount_in_cents: amount_in_cents
        )
      child =
        Tran.create(
          child_base_attributes.merge(
            name: name,
            description: name,
            amount_in_cents: amt,
            goal: target
          )
        )

      # fbo transactions show up when the hold is released, so the funds should get
      # immediately disbursed
      Transactions::HoldReleaser.new(tx: child).process
    end

    # Some transfers arent direct from to to target, they have multiple
    # disbursements, each to a different target
    # This currently is only used for credits - only counterparty pull transfers
    # can have multiple disbursements
    def handle_disbursement(disbursement)
      return if disbursement.processed_at

      disbursement.effects.map do |effect|
        next unless effect && effect['to_type'].in?(%w[Goal Subaccount])
        subaccount = tx.account.subaccounts.active.find_by(id: effect['to_id'])
        next unless subaccount

        name =
          Transactions::Namer.name_from_transfer(
            from: from,
            to: subaccount,
            direction: Transactions::Namer::DIRECTIONS[:internal],
            amount_in_cents: effect['amount_in_cents'] || amount_in_cents
          )

        child =
          Tran.create(
            child_base_attributes.merge(
              name: name,
              description: name,
              amount_in_cents: effect['amount_in_cents'],
              goal: subaccount
            )
          )

        # instant release b/c of fbo it doesnt appear till after the hold is applied.
        Transactions::HoldReleaser.new(tx: child).process
      end
      disbursement.update(processed_at: Time.current)
    end

    private

    def child_base_attributes
      {
        occurred_at: tx.occurred_at,
        display_date: tx.display_date,
        processed_data_at: Time.current,
        code: 'subaccount_disbursement',
        account: tx.account,
        original_category: 'transfer',
        category: transfer.creator.categories.find_by(name: 'transfer'),
        pending: true,
        release_hold_on: transfer.completion_estimate,
        parent: tx,
        transfer_id: tx.transfer_id
      }
    end
  end
end
