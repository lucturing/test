require 'rails_helper'

RSpec.describe Activity::Users::Birthday do
  let!(:user) { create(:user) }
  let(:event) { ActivityEvent.new(user: user, event: 'birthday') }
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Users::Birthday::EVENT).to eq 'birthday'
    end
  end

  describe '#process' do
    it 'generates a push notification and an email' do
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
        title: "Happy Birthday #{user.first_name}",
        body: "And you thought we forgot. Here's to more cake! 🍰",
        event: Activity::Users::Birthday::EVENT,
        no_rollup: true,
        meta: {
          grouping: 'overview',
          alert_id: a_kind_of(Integer)
        }
      ).and_return creator
      mail_obj = Mailchimp::Journeys.new(user: user, journey_name: 'birthday')
      expect(mail_obj).to receive(:process)
      expect(Mailchimp::Journeys).to receive(:new).with(
        user: user,
        journey_name: 'birthday'
      ).and_return mail_obj
      subject.process
    end

    it 'creates an alert for the user' do
      Timecop.freeze do
        expect { subject.process }.to change(Alert, :count).by(1)
        a = user.reload.alerts.last
        expect(a.title).to eq "Happy Birthday #{user.first_name}"
        expect(
          a.subtitle
        ).to eq "And you thought we forgot. Here's to more cake! 🍰"
        expect(a.event).to eq Activity::Users::Birthday::EVENT
        expect(a.expires_at.to_i).to eq 7.days.from_now.to_i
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
