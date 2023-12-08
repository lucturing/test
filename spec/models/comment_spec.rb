# == Schema Information
#
# Table name: comments
#
#  id                          :bigint           not null, primary key
#  asset_deleted_at            :datetime
#  asset_key                   :string
#  asset_type                  :string
#  body                        :string           not null
#  comment_type                :string
#  creator_type                :string           not null
#  cx_feedback_text            :string
#  cx_rating                   :integer
#  deleted_at                  :datetime
#  flagged_for_sam             :boolean          default(FALSE), not null
#  format                      :string           default("text"), not null
#  link_target                 :string
#  receipt_verification_run_at :datetime
#  sam_processed_at            :datetime
#  sam_responded               :boolean          default(FALSE), not null
#  stripped_body               :string
#  user_rated_at               :datetime
#  user_rating                 :integer
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  asset_deleted_by_id         :integer
#  asset_id                    :integer
#  conversation_id             :integer
#  creator_id                  :integer          not null
#  deleted_by_id               :datetime
#  external_api_log_id         :integer
#
# Indexes
#
#  index_comments_on_asset_id                     (asset_id)
#  index_comments_on_comment_type                 (comment_type)
#  index_comments_on_conversation_id              (conversation_id)
#  index_comments_on_creator_type_and_creator_id  (creator_type,creator_id)
#  index_comments_on_deleted_at                   (deleted_at)
#

require 'rails_helper'

RSpec.describe Comment, type: :model do
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }
  let!(:conversation) { create(:conversation) }
  let!(:user_convo) do
    create(:user_conversation, conversation: conversation, user: user)
  end
  let!(:partner_convo) do
    create(:user_conversation, conversation: conversation, user: partner)
  end
  let(:comment) { build(:comment, conversation: conversation, creator: user) }

  before do
    allow_any_instance_of(Pusher::Client).to receive(:trigger).and_return true
  end

  describe '#instrument_create' do
    it 'is called on create' do
      expect(comment).to receive(:instrument_create)
      comment.save!
    end

    it 'is not called on non-creation saving' do
      expect(comment).to receive(:instrument_create)
      comment.save!
      expect(comment).to_not receive(:instrument_create)
      comment.save!
    end

    it 'instruments an event for each user in the conversation' do
      expect(Notifications::Event).to receive(:instrument).with(
        Notifications::Event::COMMENT_CREATED,
        id: a_kind_of(Integer),
        user_id: user.id
      )
      expect(Notifications::Event).to receive(:instrument).with(
        Notifications::Event::COMMENT_CREATED,
        id: a_kind_of(Integer),
        user_id: partner.id
      )
      comment.save!
    end
  end

  describe '#instrument_update' do
    it 'is called on update' do
      comment.save!
      expect(comment).to receive(:instrument_update)
      comment.update!(deleted_at: Time.current + 1.second)
    end

    it 'is not called on non-update saving' do
      expect(comment).to receive(:instrument_update).once
      comment.save!
      comment.update!(asset_type: 'deleted')
    end

    it 'instruments an event for each user in the conversation' do
      comment.save!
      expect(Notifications::Event).to receive(:instrument).with(
        Notifications::Event::COMMENT_UPDATED,
        id: a_kind_of(Integer),
        user_id: user.id
      )
      expect(Notifications::Event).to receive(:instrument).with(
        Notifications::Event::COMMENT_UPDATED,
        id: a_kind_of(Integer),
        user_id: partner.id
      )
      comment.update!(body: 'nothing nevermind')
    end
  end

  describe 'format' do
    context 'with a link target' do
      let(:comment) do
        create(
          :comment,
          conversation: conversation,
          creator: user,
          body: 'lol',
          link_target: 'zeta:lol'
        )
      end

      it 'is "link"' do
        expect(comment.link?).to be true
      end
    end

    context 'an asset url & type' do
      let(:comment) do
        create(
          :comment,
          conversation: conversation,
          creator: user,
          asset_key: 'cat.png',
          asset_type: 'image'
        )
      end

      it 'is "asset"' do
        expect(comment.asset?).to be true
      end
    end

    context 'no link target or asset properties' do
      let(:comment) do
        create(
          :comment,
          conversation: conversation,
          creator: user,
          body: 'Hi there frendo'
        )
      end

      it 'is "text"' do
        expect(comment.text?).to be true
      end
    end
  end

  describe '#send_notifications' do
    it 'is called on create' do
      expect(comment).to receive(:send_notifications)
      comment.save!
    end

    it 'is not called on non-creation saving' do
      expect(comment).to receive(:send_notifications)
      comment.save!
      expect(comment).to_not receive(:send_notifications)
      comment.save!
    end

    context 'when the creator is a user' do
      it 'creates an activity event for the non-creator if the convo is chat enabled' do
        conversation.update(chat_enabled: true)
        expect { comment.save }.to change(ActivityEvent, :count).by(1)
        evt =
          ActivityEvent.where(event: Activity::Conversations::NewComment::EVENT)
            .last
        expect(evt.user).to eq partner
        expect(evt.meta).to eq(
          { 'id' => comment.id, 'async' => true, 'convo_id' => conversation.id }
        )
      end

      it 'creates an activity event for the non-creator if the body includes an @' do
        comment.body = "Hello @#{partner.first_name}"
        expect { comment.save }.to change(ActivityEvent, :count).by(1)
        evt =
          ActivityEvent.where(event: Activity::Conversations::NewComment::EVENT)
            .last
        expect(evt.user).to eq partner
        expect(evt.meta).to eq(
          { 'id' => comment.id, 'async' => true, 'convo_id' => conversation.id }
        )
      end

      it 'doesnt create an activity event if there is no mention and the convo isnt chat enabled' do
        expect { comment.save }.to change(ActivityEvent, :count).by(0)
      end

      it 'skips notifications when specified' do
        comment.body = "Hello @#{partner.first_name}"
        comment.skip_notifications = true
        expect { comment.save }.to change(ActivityEvent, :count).by(0)
      end
    end

    context 'when the creator is an admin' do
      let(:admin) { create(:admin) }
      let(:comment) do
        build(:comment, conversation: conversation, creator: admin)
      end
      before { partner_convo.destroy }
      it 'creates an activity event for the non-creator' do
        expect { comment.save }.to change(ActivityEvent, :count).by(1)
        evt =
          ActivityEvent.where(
            event: Activity::Conversations::NewAdminComment::EVENT
          ).last
        expect(evt.user).to eq user
        expect(evt.meta).to eq(
          { 'id' => comment.id, 'async' => true, 'convo_id' => conversation.id }
        )
      end

      it 'skips notifications when specified' do
        comment.skip_notifications = true
        expect { comment.save }.to change(ActivityEvent, :count).by(0)
      end
    end
  end
end
