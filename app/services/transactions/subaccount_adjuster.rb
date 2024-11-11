module Transactions
  class SubaccountAdjuster
    attr_reader :tx, :subaccount, :errors

    delegate :amount_in_cents, :account, to: :tx

    def initialize(tx:, subaccount:)
      @tx = tx
      @subaccount = subaccount.reload # to make sure we have fresh balance data
      @errors = []
    end

    def valid?
      tx.account_id == subaccount.account_id
    end

    def apply(allow_credit: false, bypass_association_check: false,
              envelope_amount_in_cents: nil)
      RedisMutex.with_lock("SubaccountAdjuster.apply.#{subaccount.id}") do
        @subaccount = subaccount.reload
        amount_to_apply = envelope_amount_in_cents || tx.amount_in_cents

        unless valid?
          @errors << {
            subaccount.type.underscore.to_sym =>
              'Does not have access to that account'
          }
          return false
        end

        if !bypass_association_check && (tx.subaccount_id && tx.subaccount&.active?)
          @errors << {
            tx:
              "already belongs to a #{tx.subaccount.type.for_user_messaging}"
          }
          return false
        end

        if !allow_credit && tx.credit?
          @errors << {
            tx:
              "Credit transactions can't be applied to #{subaccount_type.pluralize}. Please transfer funds instead"
          }
          return false
        end

        if tx.chargeback_type.present?
          @errors << {
            tx: 'Transactions in dispute cannot be associated to subaccounts.'
          }
          return false
        end

        unless tx.archived? || amount_to_apply.zero?
          if tx.debit?
            if amount_to_apply.abs > subaccount.balance_in_cents
              @errors << {
                tx:
                  "Cannot be associated - transaction amount exceeds #{subaccount_type} balance"
              }
              return false
            end

            if (subaccount.reload.balance_in_cents - amount_to_apply.abs) < 0
              @errors << {
                tx:
                  "Cannot be associated - #{subaccount_type} balance would be in the negative after applying"
              }
              return false
            end

            apply_debit(amount_to_apply:)
          else
            apply_credit(amount_to_apply:)
          end
          tx.update(subaccount_id: subaccount.id)
        end
      end
    rescue RedisMutex::LockError
      @errors << {
        subaccount:
          'Unable to process at this time. Please try again in a few minutes'
      }
      false
    end

    # when reverting, dont trust the amount on the transaction, it mutates
    # cuz of check deposit release schedules. so revert amount originally applied for the tx
    # not what the tx currently says its amount is
    def revert
      RedisMutex.with_lock("SubaccountAdjuster.revert.#{subaccount.id}") do
        unless tx.subaccount_id
          @errors << { tx: "doesnt have a #{subaccount_type} to unassociate" }
          return false
        end
        @subaccount = subaccount.reload

        finder_count = 0

        # find the last LI for this tx. Try this up to five times cuz things are
        # moving quite fast in distributed workers so the WAL in the db might not be
        # caught up
        li_to_revert = nil
        while !li_to_revert && finder_count < 5
          li_to_revert =
            LedgerItem
            .where(subaccount:, source: tx)
            .where.not(debit_amount_in_cents: 0, credit_amount_in_cents: 0)
            .order(:created_at)
            .last

          # wait a few just to see if there is a persistence delay
          sleep(1) unless li_to_revert
          finder_count += 1
        end

        # if theres no existing LI to revert, dont do anything
        unless li_to_revert
          tx.update(subaccount_id: nil, envelope_amount_in_cents: 0)
          return true
        end

        if li_to_revert.notes.to_s.downcase.include?('revert')
          @errors << { tx: "Last LedgerItem already reverted Tx ##{tx.id}" }
          return false
        end

        amount_to_revert =
          if li_to_revert.credit_amount_in_cents != 0
            li_to_revert.credit_amount_in_cents
          else
            li_to_revert.debit_amount_in_cents
          end.abs

        if amount_to_revert == 0
          @errors << { tx: "Cannot revert a $0 amount for Tx ##{tx.id}" }
          return false
        end

        if li_to_revert.credit_amount_in_cents != 0
          remainder = subaccount.balance_in_cents - amount_to_revert
          subaccount.ledger_items.create!(
            source: tx,
            credit_amount_in_cents: 0,
            debit_amount_in_cents: amount_to_revert,
            ending_balance_in_cents: remainder < 0 ? 0 : remainder,
            originated_from: 'SubaccountAdjuster#revert.credit',
            notes: "Reverts #{li_to_revert.id}"
          )
        else
          remainder = subaccount.balance_in_cents + amount_to_revert
          subaccount.ledger_items.create!(
            source: tx,
            credit_amount_in_cents: amount_to_revert,
            debit_amount_in_cents: 0,
            ending_balance_in_cents: remainder,
            originated_from: 'SubaccountAdjuster#revert.debit',
            notes: "Reverts #{li_to_revert.id}"
          )
        end

        if tx.amount_in_cents.zero?
          # if the tx amount is zero, then we can retain the envelope amount
          # in cents for the possibility of a clearance event
          tx.update(subaccount_id: nil)
        else
          tx.update(subaccount_id: nil, envelope_amount_in_cents: 0)
        end
      end
    rescue RedisMutex::LockError
      @errors << {
        subaccount:
          'Unable to process at this time. Please try again in a few minutes'
      }
      false
    end

    def apply_credit(amount_to_apply:)
      return false if amount_to_apply.zero?

      subaccount.ledger_items.create!(
        source: tx,
        credit_amount_in_cents: amount_to_apply.abs,
        debit_amount_in_cents: 0,
        ending_balance_in_cents:
          subaccount.balance_in_cents + amount_to_apply.abs,
        originated_from: 'SubaccountAdjuster#apply_credit'
      )
      tx.update(envelope_amount_in_cents: amount_to_apply.abs) # must be positive
    end

    def apply_debit(amount_to_apply:)
      return false if amount_to_apply.zero?

      remainder = subaccount.balance_in_cents - amount_to_apply.abs
      subaccount.ledger_items.create!(
        source: tx,
        credit_amount_in_cents: 0,
        debit_amount_in_cents: amount_to_apply.abs,
        ending_balance_in_cents: remainder < 0 ? 0 : remainder,
        originated_from: 'SubaccountAdjuster#apply_debit'
      )
      tx.update(envelope_amount_in_cents: amount_to_apply) # let this be negative.
    end

    def subaccount_type
      @subaccount_type ||= subaccount.type.for_user_messaging
    end
  end
end
