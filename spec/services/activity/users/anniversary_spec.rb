require 'rails_helper'

RSpec.describe Activity::Users::Anniversary do
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:event) { ActivityEvent.new(user: user, event: 'anniversary') }
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Users::Anniversary::EVENT).to eq 'anniversary'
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
        title: 'Happy Anniversary',
        body: "We're all celebrating you and #{partner.first_name} today! 🍾",
        event: Activity::Users::Anniversary::EVENT,
        meta: {
          grouping: 'overview'
        },
        no_rollup: true,
        priority: 'high'
      ).and_return creator
      mail_obj =
        Mailchimp::Journeys.new(user: user, journey_name: 'anniversary')
      expect(mail_obj).to receive(:process)
      expect(Mailchimp::Journeys).to receive(:new).with(
        user: user,
        journey_name: 'anniversary'
      ).and_return mail_obj
      subject.process
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
