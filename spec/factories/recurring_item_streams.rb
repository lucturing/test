# == Schema Information
#
# Table name: recurring_item_streams
#
#  id                                 :bigint           not null, primary key
#  archived_at                        :datetime
#  average_amount_in_cents            :integer
#  bureau_category                    :string
#  bureau_emoji                       :string
#  bureau_enriched_at                 :datetime
#  category                           :text             default([]), not null, is an Array
#  description                        :string           not null
#  first_date                         :date
#  flow                               :string           default("bill"), not null
#  frequency                          :string
#  is_active                          :boolean          default(TRUE), not null
#  last_amount_in_cents               :integer
#  last_date                          :date
#  merchant_name                      :string           not null
#  personal_finance_detailed_category :string
#  personal_finance_primary_category  :string
#  promoted_at                        :datetime
#  result_type                        :string
#  source_type                        :string           not null
#  status                             :string
#  transaction_ids                    :text             default([]), not null, is an Array
#  created_at                         :datetime         not null
#  updated_at                         :datetime         not null
#  account_id                         :string
#  bureau_vendor_id                   :integer
#  bureau_vendor_matcher_id           :integer
#  category_id                        :integer
#  result_id                          :integer
#  source_id                          :integer          not null
#  stream_id                          :string           not null
#
# Indexes
#
#  index_recurring_item_streams_on_archived_at                (archived_at)
#  index_recurring_item_streams_on_flow                       (flow)
#  index_recurring_item_streams_on_promoted_at                (promoted_at)
#  index_recurring_item_streams_on_result_id_and_result_type  (result_id,result_type)
#  index_recurring_item_streams_on_source_type_and_source_id  (source_type,source_id)
#  index_recurring_item_streams_on_stream_id                  (stream_id) UNIQUE
#
FactoryBot.define do
  factory :recurring_item_stream do
    source { create :account }
    description { 'Recurring' }
    merchant_name { 'Recurring' }
    stream_id { SecureRandom.hex }
    last_amount_in_cents { 10000_00 }

    trait :bill do
      flow { 'bill' }
      source { create(:counterparty, creator: create(:user)) }
    end

    trait :paycheck do
      flow { 'paycheck' }
      trans do
        create_list(
          :tran,
          2,
          account: source,
          direct_deposit: true,
          amount_in_cents: 50_000,
          name: 'Gusto Payroll'
        )
      end
      transaction_ids { trans.pluck(:id) }
    end

    trait :automation do
      # TODO: Recurring deposit??
      flow { 'paycheck' }
      trans do
        create_list(
          :tran,
          2,
          account: source,
          direct_deposit: true,
          amount_in_cents: 50_000,
          name: 'Gusto Payroll'
        )
      end
      transaction_ids { trans.pluck(:id) }
    end
  end
end
