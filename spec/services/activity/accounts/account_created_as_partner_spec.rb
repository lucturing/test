require 'rails_helper'

RSpec.describe Activity::Accounts::AccountCreatedAsPartner do
  let!(:user) { create(:user) }
  let!(:partner) { create(:user, pfm_user: create(:pfm_user, first_name: 'Dave')) }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:event) { ActivityEvent.new(user: user, event: 'account_created_as_partner') }
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'creates an alert for the user if they dont have a matching one for that card' do
      expect{ subject.process }.to change(Alert, :count).by(1)
      alert = user.reload.alerts.last
      expect(alert.title).to eq "Tell Dave you're here."
      expect(alert.event).to eq Activity::Accounts::AccountCreatedAsPartner::EVENT
      expect(alert.subtitle).to eq "Tap here to say 👋"
      expect(alert.expires_at).to_not eq nil
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end