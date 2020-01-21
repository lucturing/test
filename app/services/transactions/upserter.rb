module Transactions
  class Upserter
    attr_reader :data, :account

    def initialize(data:, account:)
      @data = OpenStruct.new(data)
      @account = account
    end

    def process
      tx = Tran.find_by(account: account, gal_id: data.transaction_id)
      if tx
        tx.update(params_from_data)
      else
        tx = Tran.create(params_from_data)
      end
      tx
    end

    def params_from_data
      {
        account: account,
        gal_id: data.transaction_id,
        activity_type: data.transaction_type,
        amount_in_cents: (data.amount * 100),
        name: data.description,
        description: data.description,
        occurred_at: DateTime.parse(data.timestamp)
      }
    end
  end
end
