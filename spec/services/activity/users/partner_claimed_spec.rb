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
      partner = create(:user, pfm_user: create(:pfm_user, first_name: 'Dave'))
      expect(user).to receive(:partner).and_return partner
      creator = PushNotifications::Creator.new(user: user, title: '', body: '', event: '')
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: "Dave is on board!",
        body: "Welcome them to Zeta.",
        event: Activity::Users::PartnerClaimed::EVENT,
        no_rollup: true
      ).and_return creator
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