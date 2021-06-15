# == Schema Information
#
# Table name: recurring_transfers
#
#  id                   :bigint           not null, primary key
#  amount_in_cents      :integer          not null
#  canary_reviewer_type :integer
#  day_one              :integer
#  day_two              :integer
#  deleted_at           :datetime
#  frequency            :string           not null
#  from_type            :string           not null
#  month_one            :integer
#  month_two            :integer
#  starts_at            :datetime         not null
#  to_type              :string           not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  canary_reviewer_id   :integer
#  creator_id           :integer          not null
#  deleted_by_id        :integer
#  from_id              :integer          not null
#  to_id                :integer          not null
#
# Indexes
#
#  index_recurring_transfers_on_creator_id             (creator_id)
#  index_recurring_transfers_on_frequency              (frequency)
#  index_recurring_transfers_on_from_id_and_from_type  (from_id,from_type)
#  index_recurring_transfers_on_to_id_and_to_type      (to_id,to_type)
#  recur_transfers_canary_reviewed                     (canary_reviewer_id,canary_reviewer_type)
#

FactoryBot.define do
  factory :recurring_transfer do
    frequency { 'onetime' }
    amount_in_cents { 10_000 }
    from { create(:counterparty) }
    to { create(:account) }
    day_one { 1 }
    month_one { 1 }
    creator { create(:user) }
  end
end
