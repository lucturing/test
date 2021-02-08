module Transfers
  class Disburser
    include ::TransferrableLookup

    attr_reader :tx, :transfer

    delegate :disbursements, to: :transfer

    def initialize(tx:)
      @tx = tx.reload
      @transfer = tx.transfer
    end

    def process
      return false unless transfer && transfer.persisted?
      unless transfer.transaction_appeared_at
        transfer.update(transaction_appeared_at: tx.created_at)
      end

      return false unless disbursements.present?

      disbursements.map do |disbursement|
        next if disbursement.processed_at
        user = disbursement.creator
        disbursement.effects.map do |effect|
          if effect['to_type'] == 'Goal'
            goal =
              Goal.find_by(
                id: effect['to_id'],
                creator_id: [user.id, user.partner&.id].compact
              )
            if !goal
              ErrorLog.create(
                source: tx,
                message:
                  "Attempted disbursement to Goal ##{
                    effect['to_id']
                  } but could not be found"
              )
              next
            end
            # reloading the goal just to be super sure to get the most up to date balance
            goal.reload.goal_ledger_items.create(
              source: tx,
              credit_amount_in_cents: effect['amount_in_cents'],
              debit_amount_in_cents: 0,
              ending_balance_in_cents:
                goal.balance_in_cents + effect['amount_in_cents']
            )
          elsif effect['to_type'] == 'Account'
            # do nothing because this is a proxy for 'available to spend'
          elsif effect['to_type'] == 'Counterparty'
            # do absolutely nothing. this is wrong
            ErrorLog.create!(
              source: tx,
              message:
                "Attempted disbursement to Counterparty ##{
                  effect['to_id']
                } could not be processed"
            )
          end
        end
        disbursement.update(processed_at: Time.now.utc)
      end
    end
  end
end
