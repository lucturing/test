# == Schema Information
#
# Table name: prediction_items
#
#  id               :bigint           not null, primary key
#  amount_in_cents  :integer          not null
#  amount_type      :string           not null
#  code             :string           not null
#  confidence_score :integer
#  meta             :jsonb            not null
#  resolution       :string
#  resolved_at      :datetime
#  resolver_type    :string
#  source_type      :string
#  status           :string           default("inactive"), not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  account_id       :integer          not null
#  resolver_id      :integer
#  source_id        :integer
#
# Indexes
#
#  index_prediction_items_on_account_id                 (account_id)
#  index_prediction_items_on_resolved_at                (resolved_at)
#  index_prediction_items_on_source_type_and_source_id  (source_type,source_id) UNIQUE
#  index_prediction_items_on_status                     (status)
#
FactoryBot.define do
  factory :prediction_item do
    source_id { 1 }
    source_type { "MyString" }
    account_id { 1 }
    meta { "" }
    status { "MyString" }
    confidence_score { 1 }
  end
end
