# == Schema Information
#
# Table name: comment_read_receipts
#
#  id         :bigint           not null, primary key
#  read_at    :datetime         not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  comment_id :integer          not null
#  user_id    :integer          not null
#
# Indexes
#
#  index_comment_read_receipts_on_comment_id  (comment_id)
#  index_comment_read_receipts_on_user_id     (user_id)
#

class CommentReadReceipt < ApplicationRecord
  belongs_to :comment
  belongs_to :user

  after_create :expire_active_alerts

  def expire_active_alerts
    if user.cohort_features.include?('alert_rollups_v2')
      ::Alerts::Comment.new(user: user, comment: comment).dismiss
    else
      Alert
        .active
        .where(
          user_id: user_id,
          event: Activity::Conversations::NewComment::EVENT
        )
        .map(&:dismiss!)
    end
  end
end
