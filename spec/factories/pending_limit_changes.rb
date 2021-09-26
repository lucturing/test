# == Schema Information
#
# Table name: pending_limit_changes
#
#  id                   :bigint           not null, primary key
#  amount_in_cents      :integer
#  creator_type         :string
#  notes                :string
#  process_on           :date
#  processed_at         :datetime
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  creator_id           :integer
#  limit_restriction_id :bigint
#
# Indexes
#
#  by_lre_and_processed_at                      (limit_restriction_id,processed_at)
#  index_pending_limit_changes_on_process_on    (process_on)
#  index_pending_limit_changes_on_processed_at  (processed_at)
#
FactoryBot.define do
  factory :pending_limit_change do
    amount_in_cents { 1 }
    activate_on { "2021-09-26" }
    limit_restriction_id { 1 }
    notes { "MyString" }
    processed_at { "2021-09-26 11:27:47" }
  end
end
