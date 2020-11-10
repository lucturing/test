# == Schema Information
#
# Table name: push_notification_logs
#
#  id             :bigint           not null, primary key
#  payload        :jsonb            not null
#  receipt        :jsonb
#  response       :jsonb            not null
#  token          :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  push_rollup_id :integer
#
# Indexes
#
#  index_push_notification_logs_on_push_rollup_id  (push_rollup_id)
#

class PushNotificationLog < ApplicationRecord
  belongs_to :push_rollup, optional: true

  after_create :enqueue_receipt_check

  def enqueue_receipt_check
    return unless push_rollup_id
    PushNotifications::ReceiptCheckJob.set(wait_until: 5.seconds.from_now)
      .perform_later(id: self.id)
  end
end
