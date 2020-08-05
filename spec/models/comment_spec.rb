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

require 'rails_helper'

RSpec.describe Comment, type: :model do
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }
  let!(:conversation) { create(:conversation)}
  let!(:user_convo) { create(:user_conversation, conversation: conversation, user: user) }
  let!(:partner_convo) { create(:user_conversation, conversation: conversation, user: partner) }
  let(:comment) { build(:comment, conversation: conversation, creator: user) }

  describe '#notify_partner' do
    it 'is called on create' do
      expect(comment).to receive(:notify_partner)
      comment.save!
    end

    it 'is not called on non-creation saving' do
      expect(comment).to receive(:notify_partner)
      comment.save!
      expect(comment).to_not receive(:notify_partner)
      comment.save!
    end

    it 'creates an activity event for the non-creator if the convo is chat enabled' do
      conversation.update(chat_enabled: true)
      expect{ comment.save }.to change(ActivityEvent, :count).by(1)
      evt = ActivityEvent.where(event: 'new_comment').last
      expect(evt.user).to eq partner
      expect(evt.meta).to eq({ 'id' => comment.id, 'async' => true })
    end

    it 'creates an activity event for the non-creator if the body includes an @' do
      comment.body = "Hello @#{partner.first_name}"
      expect{ comment.save }.to change(ActivityEvent, :count).by(1)
      evt = ActivityEvent.where(event: 'new_comment').last
      expect(evt.user).to eq partner
      expect(evt.meta).to eq({ 'id' => comment.id, 'async' => true })
    end

    it 'doesnt create an activity event if there is no mention and the convo isnt chat enabled' do
      expect{ comment.save }.to change(ActivityEvent, :count).by(0)
    end
  end
end
