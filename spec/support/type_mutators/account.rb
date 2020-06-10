module TypeMutators
  class Account
    def self.present(obj)
      balances = Accounts::BalancePresenter.new(account: obj).present
      {
        'id' => obj.id.to_s,
        'mask' => obj.mask,
        'balances' => {
          'totalBalance' => balances.total_balance,
          'checkingBalance' => balances.checking_balance,
          'savingsBalance' => balances.savings_balance,
          'billReserveBalance' => balances.bill_reserve_balance
        },
        'cards' => [],
        'initiallyFundedAt' => obj.initially_funded_at&.iso8601,
        'productName' => obj.account_application.product
      }
    end
  end
end
