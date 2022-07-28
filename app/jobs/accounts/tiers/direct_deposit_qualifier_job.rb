module Accounts
  module Tiers
    class DirectDepositQualifierJob < ActiveJob::Base
      queue_as :low

      def perform(tx_id:)
        tx = Tran.find_by(id: tx_id)
        Accounts::Tiers::DirectDepositQualifier.new(tx: tx).process if tx
      end
    end
  end
end
