# == Schema Information
#
# Table name: comments
#
#  id              :bigint           not null, primary key
#  body            :string           not null
#  creator_type    :string           not null
#  deleted_at      :datetime
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  conversation_id :integer
#  creator_id      :integer          not null
#  deleted_by_id   :datetime
#
# Indexes
#
#  index_comments_on_conversation_id              (conversation_id)
#  index_comments_on_creator_type_and_creator_id  (creator_type,creator_id)
#  index_comments_on_deleted_at                   (deleted_at)
#

class Comment < ApplicationRecord
  belongs_to :creator, polymorphic: true, optional: true
  belongs_to :conversation
  has_many :comment_read_receipts

  after_create :notify_subscriber_of_create
  after_create :notify_partner

  def notify_subscriber_of_create
    conversation.user_ids.map do |user_id|
      WasabiSchema.subscriptions.trigger(
        'conversation',
        {},
        self,
        scope: user_id
      )
    end
  end

  def notify_partner
    if conversation.chat_enabled || body.to_s.include?('@')
      User.where(id: (conversation.user_ids.map(&:to_i) - [creator_id]))
        .map do |user|
        ActivityEvent.create(
          user: user, event: 'new_comment', meta: { id: id, async: true }
        )
      end
    end
  end
end
