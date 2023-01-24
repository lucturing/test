require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::AccountApplications::Reminder do
  let(:user) { create(:user) }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'account_application_reminder',
      meta: {
        push_part: 'pt_1'
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::AccountApplications::Reminder::EVENT
      ).to eq 'account_application_reminder'
    end
  end

  describe '#process' do
    it 'does nothing if the user has no push tokens' do
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    context 'user with push tokens' do
      before { allow(user).to receive(:push_tokens).and_return(['1234']) }

      it 'does nothing if theres no valid title' do
        expect(subject).to receive(:title).and_return nil
        expect(PushNotifications::Creator).to_not receive(:new)
        subject.process
      end

      it 'does nothing if theres no valid body' do
        expect(subject).to receive(:body).and_return nil
        expect(PushNotifications::Creator).to_not receive(:new)
        subject.process
      end

      it 'generates a push notification if things are good' do
        creator =
          PushNotifications::Creator.new(
            user: user,
            title: 'hi',
            body: 'hi',
            event: 'hi'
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
    it 'returns the correct copy for pt_1' do
      expect(subject.title).to eq '🚨 Action Required: Account Status Pending'
    end

    it 'returns the correct copy for pt_2' do
      event.update(meta: { push_part: 'pt_2' })
      expect(
        subject.title
      ).to eq '🔒 Unlock a happier financial life in just 2 minutes'
    end

    it 'returns the correct copy for pt_3' do
      event.update(meta: { push_part: 'pt_3' })
      expect(subject.title).to eq "You're soooo close... 🤏 "
    end

    it 'returns the correct copy for pt_4' do
      event.update(meta: { push_part: 'pt_4' })
      expect(subject.title).to eq "Don't forget about your Zeta application!"
    end
  end

  describe '#body' do
    it 'returns the correct copy for pt_1' do
      expect(
        subject.body
      ).to eq "You're just steps away from your shiny new Zeta joint account - built specifically for families."
    end

    it 'returns the correct copy for pt_2' do
      event.update(meta: { push_part: 'pt_2' })
      expect(
        subject.body
      ).to eq 'Submit your Zeta app and take the stress out of managing your shared finances.'
    end

    it 'returns the correct copy for pt_3' do
      event.update(meta: { push_part: 'pt_3' })
      expect(
        subject.body
      ).to eq 'Complete your Zeta app in less than 5 minutes.'
    end

    it 'returns the correct copy for pt_4' do
      event.update(meta: { push_part: 'pt_4' })
      expect(
        subject.body
      ).to eq "You and #{user.onboarding_partner&.first_name || 'your partner'} are just steps away from managing your money as a team with Zeta."
    end
  end

  describe '#process_async' do
    it 'calls process' do
      Timecop.freeze(DateTime.parse('2022-05-25 05:00:00')) do
        j = Activity::AsyncProcessJob.set(wait_until: Time.current)

        expect(Activity::AsyncProcessJob).to receive(:set).with(
          wait_until: subject.delivery_time
        ).and_return j

        expect(j).to receive(:perform_later)
          .with(activity_event_id: event.id)
          .and_call_original
        subject.process_async
      end
    end
  end

  describe '#delivery_time' do
    it 'returns the expected datetime for no timezone' do
      expect(user.formatted_timezone).to eq nil
      expected =
        DateTime.parse("#{Date.today} 09:00:00 Pacific Time (US & Canada)")
      expect(subject.delivery_time).to eq expected
    end

    it 'returns the expected datetime for an east coast tz' do
      Timecop.freeze('2022-05-25 14:00:00') do
        user.update(timezone: 'America/New_York')
        expect(user.formatted_timezone).to eq 'EDT'
        expected = DateTime.parse("#{Date.today} 09:00:00 EDT")
        expect(subject.delivery_time).to eq expected
      end
    end
  end
end
