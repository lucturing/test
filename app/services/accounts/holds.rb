module Accounts
  class Holds
    attr_reader :account, :holds

    def initialize(account:)
      @account = account
      @holds = []
    end

    def refresh
      # delete all previous holds
      account.transactions.pending.destroy_all

      response = Treasury::Hold.new(account: account).retrieve

      # generate new holds
      if response&.data && response.data.holds.length > 0
        response.data.holds.map do |hold|
          holds <<
            account.transactions.create(
              pending: true,
              amount_in_cents: (BigDecimal(hold['amount']) * 100).to_i,
              description: hold['desc'],
              name: hold['desc'],
              occurred_at: hold['created_at']
            )
        end
      end
    end
  end
end
