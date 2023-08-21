# == Schema Information
#
# Table name: limit_restrictions
#
#  id                          :bigint           not null, primary key
#  amount_in_cents             :integer          not null
#  amount_updated_at           :datetime
#  last_synced_at              :datetime
#  limit_type                  :string           not null
#  limited_object_type         :string           not null
#  period                      :string           not null
#  restricted_mccs             :text             default([]), is an Array
#  revert_on                   :date
#  user_set_limit_at           :datetime
#  user_set_restricted_mccs_at :datetime
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  admin_overrider_id          :integer
#  limited_object_id           :integer          not null
#
# Indexes
#
#  index_limit_restrictions_on_limit_type  (limit_type)
#  index_limit_restrictions_on_period      (period)
#  index_limit_restrictions_on_revert_on   (revert_on)
#  unique_limit_restriction_lockout        (limited_object_type,limited_object_id,limit_type,period) UNIQUE
#
FactoryBot.define do
  factory :limit_restriction do
    limit_type { 'physical_card' }
    limited_object { create(:card) }
    period { 'day' }
    amount_in_cents { 50_000 }
  end
end
