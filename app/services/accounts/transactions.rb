module Accounts
  class Transactions
    attr_reader :account, :data

    delegate :current_balance, :available_balance, to: :data

    def initialize(account:)
      @account = account
    end

    def client
      @client ||= Treasury::Transaction.new(id: account.tp_id)
    end

    def fetch(from:, to: Time.now.utc)
      if HiddenTemple::Client.online?
        HiddenTemple::Transaction.new(id: account.tp_id).retrieve(
          from: from, to: to
        )
      else
        client.retrieve(from: from, to: to)
      end
    end
  end
end
