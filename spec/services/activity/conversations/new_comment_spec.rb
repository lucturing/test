require 'rails_helper'

RSpec.describe Activity::Conversations::NewComment do
  let!(:user) { create(:user, pfm_user: create(:pfm_user, first_name: 'Dave')) }
  let!(:partner) { create(:user) }
  let!(:conversation) { create(:conversation, subject: 'Family Goal') }
  let!(:user_convo) do
    create(:user_conversation, conversation: conversation, user: user)
  end
  let!(:partner_convo) do
    create(:user_conversation, conversation: conversation, user: partner)
  end
  let!(:comment) do
    create(
      :comment,
      conversation: conversation, creator: user, body: 'I made dis'
    )
  end
  let!(:event) do
    ActivityEvent.create(
      user: partner, event: 'new_comment', meta: { id: comment.id, async: true }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Conversations::NewComment::EVENT).to eq 'new_comment'
    end
  end

  describe '#process' do
    context 'push notification' do
      it 'generates a push notification if the user is enrolled' do
        creator =
          PushNotifications::Creator.new(
            user: user, title: '', body: '', event: ''
          )
        expect(creator).to receive(:create)
        expect(PushNotifications::Creator).to receive(:new).with(
          user: partner,
          title: "#{user.first_name} sent you a message",
          body: 'I made dis',
          event: Activity::Conversations::NewComment::EVENT,
          meta: {
            grouping: 'messages',
            'async' => true,
            'id' => comment.id,
            badge_count: 0,
            alert_id: a_kind_of(Integer)
          }
        ).and_return creator
        subject.process
      end

      it 'doesnt generate a push notification if the user is not enrolled' do
        expect(PushNotifications::Creator).to_not receive(:new)
      end
    end

    context 'message digest' do
      before { partner.update(push_partner_alerts: false) }

      it 'creates a new message digest if the user is not enrolled in push notifications' do
        Timecop.freeze do
          expect { subject.process }.to change(MessageDigest, :count)
          expect(subject.digest.user_id).to eq partner.id
          expect(subject.digest.comment_ids).to eq [comment.id.to_s]
          expect(subject.digest.deliver_after.to_i).to eq 10.minutes.from_now
               .to_i
        end
      end

      it 'updates an existing digest if one is in flight' do
        initial_time = 2.minutes.from_now
        digest =
          MessageDigest.create(
            user: partner, comment_ids: %w[123], deliver_after: initial_time
          )
        expect { subject.process }.to change(MessageDigest, :count).by(0)
        expect(subject.digest.id).to eq digest.id
        expect(subject.digest.comment_ids).to match_array [
                      '123',
                      comment.id.to_s
                    ]
        expect(subject.digest.deliver_after).to_not eq initial_time
      end
    end

    it 'creates an alert for the user' do
      expect(Alert).to receive(:create).with(
        user: partner,
        title: "#{user.first_name} sent you a message",
        subtitle: 'I made dis',
        event: Activity::Conversations::NewComment::EVENT,
        meta: { 'id' => comment.id },
        source: conversation
      ).and_call_original

      subject.process
    end

    context 'alerts v2 flag enabled' do
      before { partner.update!(features: %w[alert_rollups_v2]) }

      it 'creates an alert for the user' do
        expect { subject.process }.to change { Alert.count }
        expect(Alert.last).to have_attributes(
          user: partner,
          title: "New 💌 from #{user.first_name}",
          subtitle: "#{conversation.subject}\nI made dis",
          event: Activity::Conversations::NewComment::EVENT,
          meta: { 'id' => comment.id },
          source: conversation
        )
      end
    end

    it 'doesnt create a push notif if there is no comment' do
      comment.destroy
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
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
