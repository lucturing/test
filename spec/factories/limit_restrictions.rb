# == Schema Information
#
# Table name: limit_restrictions
#
#  id                  :bigint           not null, primary key
#  activate_on         :date             not null
#  activated_at        :datetime
#  amount_in_cents     :integer          not null
#  creator_notes       :string           not null
#  creator_type        :string           not null
#  deactivate_on       :date
#  deactivated_at      :datetime
#  limit_type          :string           not null
#  limited_object_type :string           not null
#  period              :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  creator_id          :integer          not null
#  limited_object_id   :integer          not null
#
# Indexes
#
#  index_limit_restrictions_on_activate_on                      (activate_on)
#  index_limit_restrictions_on_activated_at                     (activated_at)
#  index_limit_restrictions_on_activated_at_and_deactivated_at  (activated_at,deactivated_at)
#  index_limit_restrictions_on_deactivate_on                    (deactivate_on)
#  index_limit_restrictions_on_deactivated_at                   (deactivated_at)
#  index_limit_restrictions_on_limit_type                       (limit_type)
#  index_limit_restrictions_on_period                           (period)
#  limit_restrictions_type_lookup                               (limited_object_type,limited_object_id,limit_type)
#
FactoryBot.define do
  factory :limit_restriction do
    limit_type { 'Card' }
    limited_object_id { 1 }
    association :creator, factory: :user
    association :limited_object, factory: :card
    period { 'day' }
    creator_notes { 'automated card limit' }
    amount_in_cents { 50_000 }
    creator_id { create(:user).id }
    activate_on { 1.days.from_now }
  end
end
