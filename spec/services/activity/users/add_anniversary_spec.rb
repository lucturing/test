require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Users::AddAnniversary do
  let!(:user) { create(:user, :with_partner) }
  let(:event) { ActivityEvent.new(user: user, event: 'add_anniversary') }
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Users::AddAnniversary::EVENT).to eq 'add_anniversary'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) do
        "When's your & #{user.onboarding_partner.first_name.possessive} special day? 🗓️"
      end
      let(:body) do
        'Tell us your anniversary date so we can mark our calendar!'
      end
      let(:expires_at) { 15.days.from_now }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) do
        "When's your & #{user.onboarding_partner.first_name.possessive} special day? 🗓️"
      end
      let(:body) do
        'Tell us your anniversary date so we can mark our calendar!'
      end
      let(:meta) { event.meta.merge(alert_id: alert.id, grouping: 'overview') }
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
