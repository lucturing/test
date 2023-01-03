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
class BatchTracker < ApplicationRecord
  SAMEDAY_TRANSFER_KEY = 'sameday_transfers'
  STANDARD_TRANSFER_KEY = 'standard_transfers'
  BATCH_TYPES = [STANDARD_TRANSFER_KEY, STANDARD_TRANSFER_KEY]
  GLOBAL_BATCH_KEY = 'global'

  belongs_to :account, optional: true

  class << self
    def xfer_batch_type_for(service)
      if service == Transfer::SAMEDAY_SERVICE
        BatchTracker::SAMEDAY_TRANSFER_KEY
      else
        BatchTracker::STANDARD_TRANSFER_KEY
      end
    end

    def processed?(batch_type:, date: Date.current)
      exists?(
        schedule_date: date,
        batch_type: batch_type,
        scope: GLOBAL_BATCH_KEY
      )
    end
  end
end
