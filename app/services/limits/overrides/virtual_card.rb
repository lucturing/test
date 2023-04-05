module Limits
  module Overrides
    class VirtualCard
      INITIAL_VIRTUAL_CARD_LIMIT = 1000_00 # $1k
      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def amount_in_cents
        INITIAL_VIRTUAL_CARD_LIMIT
      end

      def applicable?
        return false if account.first_direct_deposit_at? # if got dd, its good
        return true unless account.first_credit_tran

        return false if account.first_credit_tran.transfer.nil? # if first credit tran isnt from a transfer, its good

        return false if account.first_credit_tran.transfer&.odfi? == false # if first credit tran is from a transfer and we're not odfi - its good

        # keep this timing in sync with Account#update_virtual_card_initial_limits
        # if first credit timestamp occurs after 11 hours ago (value is > 11.hours.ago),
        # the override is applicable. Once the timestamp is a smaller time value than
        # the timestamp of 11 hours ago, it's no longer applicable.
        (
          account.first_credit_tran.bank_timestamp ||
            account.first_credit_tran.created_at
        ) > 11.hours.ago
      end
    end
  end
end
