require 'rails_helper'

RSpec.describe Activity::Accounts::Approved do
  let!(:user) do
    create(:user, pfm_user: create(:pfm_user, first_name: 'Brian'))
  end
  let!(:partner) do
    create(:user, pfm_user: create(:pfm_user, first_name: 'Dave'))
  end
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:event) do
    ActivityEvent.new(user: user, event: 'account_created_as_partner')
  end
  let!(:system_account) { create(:system_account_admin) }
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    let(:msg) do
      "Hi Brian so excited to be a part of your financial journey! I’m your dedicated Zeta Concierge and am here for any and all questions you may have.
      \n\nYou can message me if you get stuck or are curious about how something works. I’ll check in with you from time to time to see how things are going and can even do an onboarding session to help you and Dave
         get acquainted with Zeta.
      \n\nFeel free to say hi back. 👋🏾"
    end
    it 'sends the approved mailer' do
      mailer = AccountApplicationMailer.approved(user)
      expect(mailer).to receive(:deliver)
      expect(AccountApplicationMailer).to receive(:approved).with(
        user
      ).and_return mailer
      subject.process
    end

    it 'creates an analytics event for the user' do
      subject.process
      expect(user.analytics_events.count).to eq 1
      evt = user.analytics_events.last
      expect(evt.name).to eq 'application-submitted'
      expect(evt.data).to eq({ 'response' => 'pass' })
      expect(evt.source).to eq 'ruby'
      expect(evt.target).to eq 'mixpanel'
    end

    it 'creates a conversation with the user' do
      subject.process
      expect(
        user.conversations.last.comments.first.body
      ).to eq "Hi Brian, so excited to be a part of your financial journey! I’m your dedicated Zeta Concierge and am here for any and all questions you may have.\n\nYou can message me if you get stuck or are curious about how something works. I’ll check in with you from time to time to see how things are going and can even do an onboarding session to help you and Dave get acquainted with Zeta.\n\nFeel free to say hi back. 👋🏾"
    end

    it 'creates an alert for the user if they dont have a matching one' do
      user.alerts.destroy_all
      expect(user.alerts.count).to eq 0
      expect { subject.process }.to change(Alert, :count).by(1)
      alert = user.reload.alerts.last
      expect(alert.title).to eq 'Welcome to Zeta Joint Cards'
      expect(
        alert.subtitle
      ).to eq "We can't wait to make your life a whole lot easier."
      expect(alert.event).to eq 'messages'
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
