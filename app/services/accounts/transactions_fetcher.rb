module Accounts
  class TransactionsFetcher
    attr_reader :account, :data

    delegate :current_balance, :available_balance, to: :data

    def initialize(account:)
      @account = account
    end

    def fetch(from:, to: nil)
      if HiddenTemple::Client.online?
        HiddenTemple::Transaction
          .new(id: account.tp_id)
          .retrieve(from: from, to: to)
      else
        account.vault_client.transaction_api.get(
          account_id: account.tp_id,
          from: from,
          to: to
        )
      end
    end
  end
end
