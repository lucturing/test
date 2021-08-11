require 'rails_helper'

RSpec.describe Activity::Conversations::NewAdminComment do
  let!(:admin) { create(:admin) }
  let!(:user) { create(:user, pfm_user: create(:pfm_user, first_name: 'Dave')) }
  let!(:conversation) { create(:conversation, subject: 'Family Goal') }
  let!(:user_convo) do
    create(:user_conversation, conversation: conversation, user: user)
  end

  let!(:comment) do
    create(
      :comment,
      conversation: conversation,
      creator: admin,
      body: 'I made dis comment and its mine'
    )
  end

  let!(:event) do
    ActivityEvent.create(
      user: user,
      event: Activity::Conversations::NewAdminComment::EVENT,
      meta: {
        id: comment.id,
        async: true
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Conversations::NewAdminComment::EVENT
      ).to eq 'new_admin_comment'
    end
  end

  describe '#process' do
    context 'push notification' do
      it 'generates a push notification' do
        creator =
          PushNotifications::Creator.new(
            user: user,
            title: '',
            body: '',
            event: ''
          )
        expect(creator).to receive(:create)
        expect(PushNotifications::Creator).to receive(:new).with(
          user: user,
          title: 'Zeta sent you a message',
          body: comment.body,
          event: Activity::Conversations::NewAdminComment::EVENT,
          meta: {
            :grouping => 'messages',
            'async' => true,
            'id' => comment.id
          }
        ).and_return creator
        subject.process
      end
    end

    it 'doesnt create a push notif if there is no comment' do
      comment.destroy
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    context 'message digest' do
      it 'creates a new message digest' do
        Timecop.freeze do
          expect { subject.process }.to change(MessageDigest, :count)
          expect(subject.digest.user_id).to eq user.id
          expect(subject.digest.comment_ids).to eq [comment.id.to_s]
          expect(subject.digest.deliver_after.to_i).to eq 10.minutes.from_now
               .to_i
          expect(subject.digest.scope).to eq 'admin'
        end
      end

      it 'updates an existing digest if one is in flight' do
        initial_time = 2.minutes.from_now
        digest =
          MessageDigest.create(
            user: user,
            comment_ids: %w[123],
            deliver_after: initial_time,
            scope: 'admin'
          )
        expect { subject.process }.to change(MessageDigest, :count).by(0)
        expect(subject.digest.id).to eq digest.id
        expect(subject.digest.comment_ids).to match_array [
                      '123',
                      comment.id.to_s
                    ]
        expect(subject.digest.deliver_after).to_not eq initial_time
        expect(subject.digest.scope).to eq 'admin'
      end
    end
  end

  describe '#process_async' do
    it 'enqueues the async processing job' do
      expect(Activity::AsyncProcessJob).to receive(:perform_later).with(
        activity_event_id: event.id
      )
      subject.process_async
    end
  end

  describe '#comment' do
    it 'returns the associated comment' do
      expect(subject.comment.id).to eq comment.id
    end
  end
end
