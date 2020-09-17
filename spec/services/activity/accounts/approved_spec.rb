require 'rails_helper'

RSpec.describe Activity::Accounts::Approved do
  let!(:user) { create(:user) }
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
      ).to eq "We're excited to be a part of your financial journey! Just as an FYI, you can use messages to chat with your partner or ask Team Zeta for help. Feel free to say 'hi' to us to test it out!"
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
