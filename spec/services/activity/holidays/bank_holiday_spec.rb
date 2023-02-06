require 'rails_helper'

RSpec.describe Activity::Holidays::BankHoliday do
  let(:user) { create :user }
  let(:event) do
    ActivityEvent.new(user: user, event: Activity::Holidays::NewYearsDay::EVENT)
  end
  let(:subject) { described_class.new(activity_event: event) }
  let(:today) { Date.parse('2023-02-03') }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Holidays::BankHoliday::EVENT).to eq 'bank_holiday'
    end
  end

  describe '#process' do
    context 'tomorrow is not a holiday' do
      it 'does not send a notification' do
        Timecop.freeze(today) do
          expect(PushNotifications::Creator).to_not receive(:new)
          subject.process
        end
      end
    end

    context 'tomorrow is a holiday' do
      let(:today) { Date.parse('2023-02-19') }

      it 'creates a push notification to the user' do
        Timecop.freeze(today) do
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
            title: 'Tomorrow is a bank holiday',
            body:
              'Transfers in and out of your Zeta account may be delayed by up to one business day.',
            event: Activity::Holidays::BankHoliday::EVENT,
            meta: {},
            no_rollup: true,
            priority: 'high'
          ).and_return creator
          subject.process
        end
      end
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
