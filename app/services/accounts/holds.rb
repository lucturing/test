module Accounts
  class Holds
    attr_reader :account, :holds

    def initialize(account:)
      @account = account
      @holds = []
    end

    def refresh
      # turning off hold syncing for now
      return true if ENV['SERVER_ENV'] == 'production'

      # delete all previous holds
      account.trans.pending.destroy_all

      response = Treasury::Hold.new(account: account).retrieve

      # generate new holds
      return unless response&.data
      if response.data.error.to_s.length > 0 ||
           (response.data.holds || []).empty?
        return
      end

      response.data.holds.map(&:with_indifferent_access).map do |hold|
        holds <<
          account.trans.create(
            pending: true,
            amount_in_cents: float_str_to_cents_int(hold[:amount]),
            description: hold[:desc],
            name: hold[:desc],
            occurred_at: hold[:created_at],
            merchant_hold_expires_at: hold[:expires_at]
          )
      end
    end

    def float_str_to_cents_int(amt)
      (BigDecimal(amt) * 100).to_i
    end
  end
end
