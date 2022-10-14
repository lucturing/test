module Transfers
  class BalanceChecker
    DENYLIST = {
      'chime' => 'ins_35',
      'dave' => 'ins_117179',
      'found' => 'ins_129418',
      'one' => 'ins_129417',
      'varo' => 'ins_129229',
      'jelli' => 'ins_130259',
      'goldman' => 'ins_52',
      'aspiration' => 'ins_117321',
      'albert' => 'ins_129291'
    }

    attr_reader :transfer, :use_cached_balance, :logging_enabled

    delegate :from, :amount_in_cents, :require_balance_check, to: :transfer

    def initialize(transfer:, use_cached_balance: false, logging_enabled: true)
      @transfer = transfer
      @use_cached_balance = use_cached_balance
      @logging_enabled = logging_enabled
    end

    def should_cancel?
      return false unless eligible_for_checking?

      unless use_cached_balance
        if from.linked? &&
             (
               from.last_balance_updates_at.nil? ||
                 from.last_balance_updates_at < 6.hours.ago
             )
          from.update_balances(realtime_balances: true)
        end
      end

      unless from.plaid_provided_balance
        if logging_enabled
          ErrorLog.create(
            location: "#{self.class}#validate_transfer",
            message:
              'Transfer requires balance check but counterparty balance is not available',
            data: {
              transfer_id: transfer.id,
              from_id: from.id
            },
            source: transfer
          )
        end

        return false
      end

      if is_nsf?
        log_nsf if logging_enabled

        # if in denylist, return true to cancel, if not, false to continue

        # This gets enabled eventually when we want to drop the hammer
        # !transfer.account.ach_trusted_at?
        in_denylist?
      else
        # do not cancel
        return false
      end
    end

    private

    def log_nsf
      SystemLog.create(
        object: transfer,
        context: 'info',
        event: 'transfer_nsf_expected',
        message: 'Transfer is possible NSF',
        data: {
          counterparty_id: from.id,
          last_current_balance: from.last_current_balance,
          transfer_amount: amount_in_cents,
          in_denylist: in_denylist?
        }
      )
    end

    def in_denylist?
      # all Plaid counterparties are in the denylist when in an NSF condition
      return true
      # from.plaid_institution_id.in? DENYLIST.values
    end

    def is_nsf?
      if from.last_current_balance >= amount_in_cents ||
           from.last_available_balance >= amount_in_cents
        false
      else
        true
      end
    end

    def eligible_for_checking?
      require_balance_check && from.is_a?(Counterparty)
    end
  end
end
