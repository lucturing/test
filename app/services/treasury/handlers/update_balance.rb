module Treasury
  module Handlers
    class UpdateBalance
      attr_reader :account, :data

      def initialize(account:, data:)
        @account = account
        @data = data
      end

      def process
        account.update(last_available_balance: data.available_balance)
      end
    end
  end
end
