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
      user_ids = [user.id, user.partner&.id].compact

      base = Transfer.where(creator_id: user_ids, context: CONTEXT).not_canceled

      if filter == 'upcoming'
        base.where(transaction_appeared_at: nil)
      else
        base.where.not(transaction_appeared_at: nil)
      end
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
