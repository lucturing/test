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
          alert_id: a_kind_of(Integer),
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

    it 'creates an alert for the user' do
      Timecop.freeze do
        expect { subject.process }.to change(Alert, :count).by(1)
        a = user.reload.alerts.last
        expect(a.title).to eq 'Happy Anniversary'
        expect(a.subtitle).to eq "We're all celebrating you and #{
             partner.first_name
           } today! 🍾"
        expect(a.event).to eq Activity::Users::Anniversary::EVENT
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
