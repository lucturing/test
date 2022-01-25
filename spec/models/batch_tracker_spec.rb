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
require 'rails_helper'

RSpec.describe BatchTracker, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
