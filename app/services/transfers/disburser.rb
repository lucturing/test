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
      return unless transfer.to_type == 'Goal' || transfer.from_type == 'Goal'
      direction = transfer.from_type == 'Goal' ? 'from' : 'to'
      goal_id = direction == 'from' ? transfer.from_id : transfer.to_id
      goal =
        Goal.find_by(
          id: goal_id, creator_id: [user.id, user.partner&.id].compact
        )

      unless goal
        ErrorLog.create(
          source: tx,
          message:
            "Attempted disbursement #{direction} Goal ##{
              goal_id
            } but could not be found"
        )
        return
      end
      amount_in_cents =
        direction == 'to' ? transfer.amount_in_cents : -transfer.amount_in_cents
      target = direction == 'to' ? transfer.to : transfer.from

      if PendingDisbursement.where(target: target, tran: tx, transfer: transfer)
           .exists?
        return
      end

      pd =
        PendingDisbursement.create!(
          amount_in_cents: amount_in_cents,
          target: target,
          tran: tx,
          transfer: transfer,
          process_on: transfer.completion_estimate
        )

      # outgoing transfers should not be deferred to remove funds
      pd.process if transfer.from_type == 'Goal'
    end

    def process_disbursements
      return false unless disbursements.present?
      disbursements.map do |disbursement|
        next if disbursement.processed_at
        user = disbursement.creator
        disbursement.effects.map do |effect|
          next unless effect['to_type'] == 'Goal'
          goal =
            Goal.find_by(
              id: effect['to_id'],
              creator_id: [user.id, user.partner&.id].compact
            )
          unless goal
            ErrorLog.create(
              source: tx,
              message:
                "Attempted disbursement to Goal ##{
                  effect['to_id']
                } but could not be found"
            )
            next
          end
          if PendingDisbursement.where(
               target: goal, tran: tx, transfer: transfer
             ).exists?
            next
          end
          PendingDisbursement.create!(
            amount_in_cents: effect['amount_in_cents'],
            target: goal,
            tran: tx,
            transfer: transfer,
            process_on: transfer.completion_estimate
          )
        end
        disbursement.update(processed_at: Time.now.utc)
      end
    end
  end
end
