require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::AccountApplications::ManualReview::DocumentationNeeded do
  let(:user) { create(:user, :with_partner) }
  let(:an_unrelated_account) { create(:account) }
  let(:an_unrelated_user) { an_unrelated_account.users.first }

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'manual_review_documentation_needed',
      meta: {
        push_part: 'pt_1'
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::AccountApplications::ManualReview::DocumentationNeeded::EVENT
      ).to eq 'manual_review_documentation_needed'
    end
  end

  describe '#process' do
    it 'does nothing if the user has no push tokens' do
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    context 'user who already has an account' do
      before do
        event.update(user: an_unrelated_user)
        allow(an_unrelated_user).to receive(:push_tokens).and_return(['1234'])
      end

      it 'wont generate a push notification' do
        expect(PushNotifications::Creator).to_not receive(:new)
        subject.process
      end
    end

    context 'user with push tokens' do
      before { allow(user).to receive(:push_tokens).and_return(['1234']) }

      it 'generates a push notification' do
        creator =
          PushNotifications::Creator.new(
            user: user,
            title: 'hilol',
            body: 'hilol',
            event: 'hilol'
          )
        expect(creator).to receive(:create)
        expect(PushNotifications::Creator).to receive(:new).with(
          user: user,
          title: subject.title,
          body: subject.body,
          event: event.event,
          no_rollup: true,
          meta: {
            grouping: 'overview'
          },
          priority: 'high'
        ).and_return creator
        subject.process
      end
    end
  end

  describe '#title' do
    it 'returns the correct copy for 2 days' do
      expect(subject.title).to eq '🚨 Action Required: Account Status Pending'
    end

    it 'returns the correct copy for 5 days' do
      event.update(meta: { push_part: 'pt_2' })
      expect(subject.title).to eq '🚨 Zeta: Account Info Incomplete'
    end

    it 'returns the correct copy for 7 days' do
      event.update(meta: { push_part: 'pt_3' })
      expect(subject.title).to eq "You're soooo close... 🤏"
    end
  end

  describe '#body' do
    it 'returns the correct copy for 2 days' do
      expect(subject.body).to eq(
        'Your application is being reviewed. Tap for next steps.'
      )
    end

    it 'returns the correct copy for 5 days' do
      event.update(meta: { push_part: 'pt_2' })
      expect(subject.body).to eq(
        "We're reviewing your Zeta application and need a little more info. Tap to read more."
      )
    end

    it 'returns the correct copy for 7 days' do
      event.update(meta: { push_part: 'pt_3' })
      expect(subject.body).to eq(
        'We need your help to finish processing your Zeta application.'
      )
    end
  end
end
