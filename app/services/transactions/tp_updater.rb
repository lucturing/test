module Transactions
  class TpUpdater
    attr_reader :tx

    delegate :account, to: :tx
    delegate :vault_client, to: :account

    def initialize(tx:)
      @tx = tx
    end

    def process
      r =
        vault_client.transaction_api.update(
          id: tx.tp_id,
          data: {
            category:
          }
        )
      r.data.id.present?
    end

    def category
      if tx.interest?
        'interest'
      elsif tx.fee?
        'fees'
      end
    end
  end
end
