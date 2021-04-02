require 'rails_helper'

RSpec.describe Activity::Users::AddAnniversary do
  let!(:user) { create(:user) }
  let(:event) { ActivityEvent.new(user: user, event: 'add_anniversary') }
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Users::AddAnniversary::EVENT).to eq 'add_anniversary'
    end
  end

  describe '#process' do
    it 'creates an alert for the user' do
      expect { subject.process }.to change(Alert, :count).by(1)
      a = user.reload.alerts.last
      expect(a.title).to eq "When's your anniversary?"
      expect(
        a.subtitle
      ).to eq "Tell us your love story and we'll share the love."
      expect(a.event).to eq Activity::Users::AddAnniversary::EVENT
      expect(a.expires_at.to_i).to eq 15.days.from_now.to_i
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
