# == Schema Information
#
# Table name: batch_trackers
#
#  id            :bigint           not null, primary key
#  batch_type    :string           not null
#  completed_at  :datetime
#  notes         :string
#  schedule_date :date             not null
#  started_at    :datetime
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :integer
#
# Indexes
#
#  index_batch_trackers_on_account_id     (account_id)
#  index_batch_trackers_on_schedule_date  (schedule_date)
#
FactoryBot.define do
  factory :batch_tracker do
    batch { "MyString" }
    schedule_date { "2021-09-06" }
    started_at { "2021-09-06 16:22:05" }
    completed_at { "2021-09-06 16:22:05" }
  end
end
