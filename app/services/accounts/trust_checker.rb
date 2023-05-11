module Accounts
  class TrustChecker
    THRESHOLD = 5 # 5 good transfers makes the account a good boi
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def process
      if trusted?
        account.update(ach_trusted_at: Time.current)
      else
        account.update(ach_trusted_at: nil)
      end
    end

    private

    def trusted?
      xfers.count >= THRESHOLD
    end

    def xfers
      @xfers ||=
        Transfer
          .where(account: account, from_type: 'Counterparty')
          .where.not(transaction_appeared_at: nil)
          .where(status: 'sent')
    end
  end
end
