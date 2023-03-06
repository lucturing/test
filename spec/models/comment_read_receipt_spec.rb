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

require 'rails_helper'

RSpec.describe CommentReadReceipt, type: :model do
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }
  let!(:conversation) { create(:conversation, chat_enabled: true) }
  let!(:user_convo) do
    UserConversation.create(conversation: conversation, user: user)
  end
  let!(:partner_convo) do
    UserConversation.create(conversation: conversation, user: partner)
  end
  let!(:comment) do
    create(
      :comment,
      conversation: conversation,
      creator: partner,
      body: 'what up homie'
    )
  end
  let(:read_receipt) do
    build(:comment_read_receipt, comment: comment, user: user)
  end

  describe '#expire_active_alerts' do
    it 'is called on create' do
      expect(read_receipt).to receive(:expire_active_alerts)
      read_receipt.save
    end

    it 'is not called on non-creation saving' do
      expect(read_receipt).to receive(:expire_active_alerts)
      read_receipt.save!
      expect(read_receipt).to_not receive(:expire_active_alerts)
      read_receipt.save
    end

    it 'expires active alerts for the user' do
      Alert.create(
        user: user,
        event: Activity::Conversations::NewComment::EVENT,
        meta: {
          id: comment.id,
          convo_id: conversation.id
        },
        source: conversation,
        title: 'new comment'
      )
      alert =
        user
          .alerts
          .where(event: Activity::Conversations::NewComment::EVENT)
          .last
      expect(alert.status).to eq 'active'
      read_receipt.save
      expect(alert.reload.status).to_not eq 'active'
    end
  end
end
