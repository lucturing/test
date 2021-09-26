# == Schema Information
#
# Table name: limit_restrictions
#
#  id                  :bigint           not null, primary key
#  amount_in_cents     :integer          not null
#  limit_type          :string           not null
#  limited_object_type :string           not null
#  period              :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  limited_object_id   :integer          not null
#
# Indexes
#
#  index_limit_restrictions_on_limit_type  (limit_type)
#  index_limit_restrictions_on_period      (period)
#  limit_restrictions_type_lookup          (limited_object_type,limited_object_id,limit_type)
#
FactoryBot.define do
  factory :limit_restriction do
    limit_type { 'card' }
    limited_object { create(:card) }
    period { 'day' }
    amount_in_cents { 50_000 }
  end
end
