require 'rails_helper'

RSpec.describe Activity::Users::PartnerClaimed do
  let!(:user) { create(:user) }
  let(:event) { ActivityEvent.new(user: user, event: 'partner_claimed') }
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Users::PartnerClaimed::EVENT).to eq 'partner_claimed'
    end
  end

  describe '#process' do
    it 'generates a push notification' do
      allow(UserMailer).to receive_message_chain(:partner_claimed, :deliver)
      partner = create(:user, pfm_user: create(:pfm_user, first_name: 'Dave'))
      expect(user).to receive(:partner).at_least(2).times.and_return partner
      creator =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Dave is on board!',
        body: 'Welcome to Zeta. Your account is now open.',
        event: Activity::Users::PartnerClaimed::EVENT,
        no_rollup: true,
        meta: { grouping: 'overview', alert_id: a_kind_of(Integer) }
      ).and_return creator
      subject.process
    end

    it 'creates an alert for the user' do
      allow(UserMailer).to receive_message_chain(:partner_claimed, :deliver)
      partner = create(:user, pfm_user: create(:pfm_user, first_name: 'Dave'))
      expect(user).to receive(:partner).at_least(2).times.and_return partner
      expect { subject.process }.to change(Alert, :count).by(2)
      alert = user.reload.alerts.last
      expect(alert.title).to eq 'Dave is on board!'
      expect(
        alert.subtitle
      ).to eq 'Team work makes the dream work. Zeta makes it easy to send Dave a note.'
      expect(alert.event).to eq Activity::Users::PartnerClaimed::EVENT
    end

    it 'sends the partner claimed mailer' do
      expect(user).to receive(:partner).at_least(1).times.and_return(
        build(:user)
      )
      mailer_obj = UserMailer.partner_claimed(user: user)
      expect(mailer_obj).to receive(:deliver)
      expect(UserMailer).to receive(:partner_claimed).with(
        user: user
      ).and_return mailer_obj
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
