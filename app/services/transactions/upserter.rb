module Transactions
  class Upserter
    attr_reader :data, :account

    def initialize(data:, account:)
      @data = OpenStruct.new(data)
      @account = account
    end

    def process
      tx = Tran.find_by(data.transaction_id)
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
        gal_id: "#{data.act_type}-#{data.source_id}",
        provider_id: data.provider_transaction_id,
        provider_timestamp: data.provider_timestamp ? DateTime.parse(data.provider_timestamp) : nil,
        activity_type: data.act_id,
        posted_at: data.post_ts ? DateTime.parse(data.post_ts) : nil,
        authorized_at: data.auth_ts ? DateTime.parse(data.auth_ts) : nil,
        amount_in_cents: (data.amt * 100),
        name: data.details,
        description: data.description,
        gal_source_id: data.source_id,
        gal_trans_code: data.trans_code,
        gal_ach_transaction_id: data.ach_transaction_id,
        gal_merchant_id: data.merchant_id,
        merchant_desc: data.formatted_merchant_desc,
        gal_terminal_id: data.terminal_id,
        external_trans_id: data.external_trans_id,
        gal_original_auth_id: data.original_auth_id,
        gal_card_id: data.card_id,
        settle_amount_in_cents: data.settle_amount ? (data.settle_amount.to_f * 100) : nil,
        settle_currency_code: data.settle_curr_code,
        billing_amount_in_cents: data.billing_amount ? (data.billing_amount.to_f * 100) : nil,
        billing_currency_code: data.billing_currency_code
      }
    end
  end
end

# data format:
# {
#   "pmt_ref_no"=>"999900034474",
#   "act_id"=>"1",
#   "act_type"=>"AD",
#   "post_ts"=>"2017-10-28 08:35:14",
#   "amt"=>"100.25",
#   "details"=>"Adjustment",
#   "description"=>"Adjustment",
#   "source_id"=>"1",
#   "bal_id"=>"101",
#   "prod_id"=>"5094",
#   "auth_ts"=>"2017-10-28 08:35:14",
#   "trans_code"=>"ADF",
#   "ach_transaction_id"=>nil,
#   "merchant_id"=>nil,
#   "formatted_merchant_desc"=>nil,
#   "terminal_id"=>nil,
#   "external_trans_id"=>"19681089",
#   "original_auth_id"=>"0",
#   "card_id"=>"0",
#   "network_code"=>nil,
#   "local_amt"=>nil,
#   "local_curr_code"=>nil,
#   "settle_amt"=>nil,
#   "settle_curr_code"=>nil,
#   "billing_amt"=>nil,
#   "billing_curr_code"=>nil
# }