module PaySomeone
  class Query
    CONTEXT = 'paysomeone'
    ZETA_PAY_CONTEXT = 'zeta_pay'
    BILL_CONTEXT = 'checkbook'

    attr_reader :user, :filter, :account, :include_zeta_pay

    def initialize(
      user:,
      account: user.accounts.open.first,
      filter: 'upcoming',
      include_zeta_pay: false
    )
      @user = user
      @account = account
      @filter = filter
      @include_zeta_pay = include_zeta_pay
    end

    def results
      transfers.to_a + bill_payments.to_a
    end

    def transfers
      Transfers::Filtered
        .new(user: user, filter: actual_filter, account: account)
        .transfers
        .where(context: transfer_contexts)
    end

    def actual_filter
      return 'current_and_future' if filter == 'upcoming'
      filter
    end

    def transfer_contexts
      include_zeta_pay ? [CONTEXT, ZETA_PAY_CONTEXT] : [CONTEXT]
    end

    def bill_payments
      base = BillPayment.where(account: account, context: BILL_CONTEXT)

      if filter == 'upcoming'
        base
          .where(transaction_appeared_at: nil)
          .where(status: %w[pending processed sent])
      else
        ids = [base.where.not(transaction_appeared_at: nil).pluck(:id)]
        ids << base.where(status: %w[canceled error]).pluck(:id)
        BillPayment.where(id: ids.flatten)
      end
    end
  end
end
