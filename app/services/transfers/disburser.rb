module Transfers
  class Disburser
    include ::TransferrableLookup

    attr_reader :tx, :transfer

    delegate :disbursements, to: :transfer

    def initialize(tx:)
      @tx = tx.reload
      @transfer = tx.transfer
    end

    def user
      @user ||= transfer.creator
    end

    def process
      return false unless transfer && transfer.persisted?
      unless transfer.transaction_appeared_at
        transfer.update(transaction_appeared_at: tx.created_at)
      end

      transfer.update_completion_estimate

      disbursements.present? ? process_disbursements : process_single_target
    end

    def process_single_target
      unless transfer.to_type == 'Subaccount' ||
               transfer.from_type == 'Subaccount'
        return
      end
      direction = transfer.from_type == 'Subaccount' ? 'from' : 'to'
      subaccount_id = direction == 'from' ? transfer.from_id : transfer.to_id
      subaccount =
        Subaccount.active.find_by(
          id: subaccount_id, creator_id: [user.id, user.partner&.id].compact
        )
      return unless subaccount

      amount_in_cents =
        direction == 'to' ? transfer.amount_in_cents : -transfer.amount_in_cents
      target = direction == 'to' ? transfer.to : transfer.from

      if PendingDisbursement.where(target: target, tran: tx, source: transfer)
           .exists?
        return
      end

      pd =
        PendingDisbursement.create!(
          amount_in_cents: amount_in_cents,
          target: target,
          tran: tx,
          source: transfer,
          process_on: transfer.completion_estimate
        )

      # outgoing transfers should not be deferred to remove funds
      pd.process if transfer.from_type == 'Subaccount'
    end

    def process_disbursements
      return false unless disbursements.present?
      disbursements.map do |disbursement|
        next if disbursement.processed_at
        user = disbursement.creator
        disbursement.effects.map do |effect|
          next unless effect['to_type'] == 'Subaccount'
          subaccount =
            Subaccount.active.find_by(
              id: effect['to_id'],
              creator_id: [user.id, user.partner&.id].compact
            )
          next unless subaccount
          if PendingDisbursement.where(
               target: subaccount, tran: tx, source: transfer
             ).exists?
            next
          end
          PendingDisbursement.create!(
            amount_in_cents: effect['amount_in_cents'],
            target: subaccount,
            tran: tx,
            source: transfer,
            process_on: transfer.completion_estimate
          )
        end
        disbursement.update(processed_at: Time.now.utc)
      end
    end
  end
end
