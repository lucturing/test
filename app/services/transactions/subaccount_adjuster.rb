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

    def apply(allow_credit: false, bypass_association_check: false)
      RedisMutex.with_lock("SubaccountAdjuster.apply.#{subaccount.id}") do
        unless valid?
          @errors << {
            subaccount.type.underscore.to_sym =>
              'Does not have access to that account'
          }
          return false
        end

        unless bypass_association_check
          if tx.subaccount_id && tx.subaccount&.active?
            @errors << {
              tx:
                "already belongs to a #{tx.subaccount.type.for_user_messaging}"
            }
            return false
          end
        end

        unless allow_credit
          if tx.credit?
            @errors << {
              tx:
                "Credit transactions can't be applied to #{subaccount_type.pluralize}. Please transfer funds instead"
            }
            return false
          end
        end

        if tx.chargeback_type.present?
          @errors << {
            tx: 'Transactions in dispute cannot be associated to subaccounts.'
          }
          return false
        end

        unless tx.archived? || tx.amount_in_cents == 0
          if tx.debit?
            if tx.amount_in_cents.abs > subaccount.balance_in_cents
              @errors << {
                tx:
                  "Cannot be associated - transaction amount exceeds #{subaccount_type} balance"
              }
              return false
            end

            # reload the subaccount just to make super sure about the balance
            if (subaccount.reload.balance_in_cents - amount_in_cents.abs) < 0
              @errors << {
                tx:
                  "Cannot be associated - #{subaccount_type} balance would be in the negative after applying"
              }
              return false
            end

            apply_debit
          else
            apply_credit
          end
        end

        tx.update(subaccount_id: subaccount.id)
      end
    rescue RedisMutex::LockError
      @errors << {
        subaccount:
          'Unable to process at this time. Please try again in a few minutes'
      }
      return false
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

        finder_count = 0

        # find the last LI for this tx. Try this up to five times cuz things are
        # moving quite fast in distributed workers so the WAL in the db might not be
        # caught up
        li_to_revert = nil
        while !li_to_revert && finder_count < 5
          li_to_revert =
            LedgerItem
              .where(subaccount: subaccount, source: tx)
              .where.not(debit_amount_in_cents: 0, credit_amount_in_cents: 0)
              .order(:created_at)
              .last

          # wait a few just to see if there is a persistence delay
          sleep(1) unless li_to_revert
          finder_count += 1
        end

        # if theres no existing LI to re dvert, dont do anything
        unless li_to_revert
          @errors << {
            tx: "There is no ledger item to revert for Tx ##{tx.id}"
          }
          return false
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
          end

        if amount_to_revert == 0
          @errors << { tx: "Cannot revert a $0 amount for Tx ##{tx.id}" }
          return false
        end

        if li_to_revert.credit_amount_in_cents != 0
          remainder = subaccount.balance_in_cents - amount_to_revert.abs
          subaccount.ledger_items.create!(
            source: tx,
            credit_amount_in_cents: 0,
            debit_amount_in_cents: amount_to_revert.abs,
            ending_balance_in_cents: remainder < 0 ? 0 : remainder,
            originated_from: 'SubaccountAdjuster#revert.credit',
            notes: "Reverts #{li_to_revert.id}"
          )
        else
          remainder = subaccount.balance_in_cents + amount_to_revert.abs
          subaccount.ledger_items.create!(
            source: tx,
            credit_amount_in_cents: amount_to_revert.abs,
            debit_amount_in_cents: 0,
            ending_balance_in_cents: remainder,
            originated_from: 'SubaccountAdjuster#revert.debit',
            notes: "Reverts #{li_to_revert.id}"
          )
        end

        tx.update(subaccount_id: nil)
      end
    rescue RedisMutex::LockError
      @errors << {
        subaccount:
          'Unable to process at this time. Please try again in a few minutes'
      }
      return false
    end

    def apply_credit
      subaccount.ledger_items.create!(
        source: tx,
        credit_amount_in_cents: amount_in_cents.abs,
        debit_amount_in_cents: 0,
        ending_balance_in_cents:
          subaccount.balance_in_cents + amount_in_cents.abs,
        originated_from: 'SubaccountAdjuster#apply_credit'
      )
    end

    def apply_debit
      remainder = subaccount.balance_in_cents - amount_in_cents.abs
      subaccount.ledger_items.create!(
        source: tx,
        credit_amount_in_cents: 0,
        debit_amount_in_cents: amount_in_cents.abs,
        ending_balance_in_cents: remainder < 0 ? 0 : remainder,
        originated_from: 'SubaccountAdjuster#apply_debit'
      )
    end

    def subaccount_type
      @subaccount_type ||= subaccount.type.for_user_messaging
    end
  end
end
