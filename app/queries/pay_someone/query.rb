module PaySomeone
  class Query
    CONTEXT = 'paysomeone'
    BILL_CONTEXT = 'checkbook'

    attr_reader :user, :filter

    def initialize(user:, filter: 'upcoming')
      @user = user
      @filter = filter
    end

    def results
      transfers.to_a + bill_payments.to_a
    end

    def transfers
      Transfers::Filtered.new(
        user: user, filter: filter == 'upcoming' ? 'current_and_future' : filter
      ).transfers.where(context: CONTEXT)
    end

    def bill_payments
      base = BillPayment.where(account: user.accounts, context: BILL_CONTEXT)

      if filter == 'upcoming'
        base.where(transaction_appeared_at: nil)
      else
        base.where.not(transaction_appeared_at: nil)
      end
    end
  end
end
