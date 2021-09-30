module Fraud
  class CounterpartySync
    attr_reader :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def process
      true
    end

    def tx_data
      @tx_data ||=
        counterparty
          .external_transactions
          .order(date: :desc)
          .find_each do |tx|
            {
              'account_id': tx.account_id,
              'amount': (tx.amount_in_cents.to_f / 100),
              'iso_currency_code': tx.iso_currency_code,
              'unofficial_currency_code': null,
              'category': tx.categories,
              'category_id': tx.category_id,
              'check_number': tx.check_number,
              'date': tx.date,
              'datetime': null,
              'authorized_date': null,
              'authorized_datetime': null,
              'location': tx.location,
              'name': tx.name,
              'merchant_name': null,
              'payment_meta': tx.payment_meta,
              'payment_channel': tx.payment_channel,
              'pending': tx.pending,
              'pending_transaction_id': tx.pending_transaction_id,
              'account_owner': null,
              'transaction_id': tx.transaction_id,
              'transaction_code': null,
              'transaction_type': tx.transaction_type
            }
          end
    end
  end
end
