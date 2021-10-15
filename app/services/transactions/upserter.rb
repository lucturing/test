module Transactions
  class Upserter
    attr_reader :data, :account

    def initialize(data:, account:)
      @data = OpenStruct.new(data)
      @account = account
    end

    # When changing, please update https://docs.google.com/drawings/d/1JixJl1VKCXUhvY-nptV4laYbiCno0_Bnl4JHR-9VVfw/edit
    def process
      tx = Tran.find_by(account: account, tp_id: data.id)

      # these handlers must return the transaction object
      if tx
        Handlers::Updater.new(tx: tx, data: data).process
      else
        begin
          Handlers::Creator.new(account: account, data: data).process
        rescue ActiveRecord::RecordNotUnique
          tx = Tran.find_by(account: account, tp_id: data.id)
          Handlers::Updater.new(tx: tx, data: data).process
        end
      end
    end
  end
end
