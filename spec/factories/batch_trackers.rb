# == Schema Information
#
# Table name: batch_trackers
#
#  id            :bigint           not null, primary key
#  batch_type    :string           not null
#  completed_at  :datetime
#  notes         :string
#  schedule_date :date             not null
#  scope         :string
#  started_at    :datetime
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :integer
#
# Indexes
#
#  index_batch_trackers_on_account_id                              (account_id)
#  index_batch_trackers_on_schedule_date                           (schedule_date)
#  index_batch_trackers_on_schedule_date_and_scope_and_batch_type  (schedule_date,scope,batch_type)
#
FactoryBot.define do
  factory :batch_tracker do
    batch_type { 'oh_boy_a_batch' }
    schedule_date { Date.current }
  end
end
