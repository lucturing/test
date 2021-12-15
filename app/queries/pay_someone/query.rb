module PaySomeone
  class Query
    CONTEXT = 'paysomeone'
    BILL_CONTEXT = 'checkbook'

    attr_reader :user, :filter, :account

    def initialize(user:, account: user.accounts, filter: 'upcoming')
      @user = user
      @account = account
      @filter = filter
    end

    def results
      transfers.to_a + bill_payments.to_a
    end

    def transfers
      Transfers::Filtered
        .new(user: user, filter: actual_filter, account: account)
        .transfers
        .where(context: CONTEXT)
    end

    def actual_filter
      return 'current_and_future' if filter == 'upcoming'
      filter
    end

    def bill_payments
      base = BillPayment.where(account: account, context: BILL_CONTEXT)

      if filter == 'upcoming'
        base
          .where(transaction_appeared_at: nil)
          .where(tp_status: [nil, 'pending', 'hold', 'processing', 'sent'])
      else
        ids = [base.where.not(transaction_appeared_at: nil).pluck(:id)]
        ids << base.where(tp_status: %w[canceled error]).pluck(:id)
        BillPayment.where(id: ids.flatten)
      end
    end
  end
end
