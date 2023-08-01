module Accounts
  class FeePresenter
    attr_reader :account
    def initialize(account:)
      @account = account
    end

    def present
      return [] unless account

      Fee::FEES.map do |name, amt|
        OpenStruct.new(
          id: name,
          amount_in_cents: fee_amount_in_cents(name, amt)
        )
      end
    end

    def fee_amount_in_cents(fee_name, amt)
      case fee_name
      when Fee::CHECK_ISSUE_KEY
        account.is_vip? ? 0 : amt
      else
        amt
      end
    end
  end
end
