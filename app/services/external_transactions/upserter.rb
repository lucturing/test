module ExternalTransactions
  class Upserter
    attr_reader :source, :data

    def initialize(source:, data:)
      @source = source
      @data = OpenStruct.new(data)
    end

    def tx
      @tx ||= fresh_find
    end

    def process
      update
      tx
    rescue ActiveRecord::RecordNotUnique
      @tx = fresh_find
      update
      tx
    end

    def update
      tx.update(
        amount_in_cents: data.amount,
        categories: data.category,
        category_id: data.category_id,
        date: data.date,
        iso_currency_code: data.iso_currency_code,
        location: data.location.to_h,
        name: data.name,
        merchant_name: data.merchant_name,
        payment_channel: data.payment_channel,
        payment_meta: data.payment_meta.to_h,
        pending: data.pending,
        pending_transaction_id: data.pending_transaction_id,
        transaction_type: data.transaction_type,
        account_id: data.account_id
      )
    end

    private

    def fresh_find
      ExternalTransaction.find_or_initialize_by(
        source: source,
        transaction_id: data.transaction_id
      )
    end
  end
end

# <Plaid::Models::Transaction
# account_id="gO1e1VBboqHa5okneKkBHZyyp97K04Fqm091V"
# amount=-0.13
# category=["Transfer", "Payroll"]
# category_id="21009000"
# date="2021-09-02"
# iso_currency_code="USD"
# location=<Plaid::Models::TransactionLocation>
# name="DIASORIN MOLECUL (DIRECT DEP) 9340199423790JP"
# payment_channel="other"
# payment_meta=<Plaid::Models::TransactionPaymentMeta>
# pending=false
# transaction_id="bpdedXLJx6f9axPMVvPJFAwXLOv8PvIqOMa0Q"
# transaction_type="special"
# >
