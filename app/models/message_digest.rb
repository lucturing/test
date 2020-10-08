# == Schema Information
#
# Table name: message_digests
#
#  id            :bigint           not null, primary key
#  comment_ids   :text             default([]), not null, is an Array
#  deliver_after :datetime         not null
#  delivered_at  :datetime
#  scope         :string           default("user")
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  user_id       :integer          not null
#
# Indexes
#
#  index_message_digests_on_deliver_after_and_delivered_at  (deliver_after,delivered_at)
#  index_message_digests_on_scope                           (scope)
#  index_message_digests_on_user_id                         (user_id)
#

class MessageDigest < ApplicationRecord
  belongs_to :user

  scope :undelivered, -> { where(delivered_at: nil) }

  def self.ready_to_deliver
    undelivered.where('deliver_after <= ?', Time.now.utc)
  end

  def comments
    @comments ||= Comment.where(id: comment_ids)
  end

  def deliver
    return false if delivered_at || comments.empty?
    if scope == 'user'
      MessageMailer.message_digest(digest: self).deliver
    else
      MessageMailer.admin_message_digest(digest: self).deliver
    end
    update(delivered_at: Time.now.utc)
  rescue StandardError
    update(delivered_at: Time.now.utc)
  end
end
