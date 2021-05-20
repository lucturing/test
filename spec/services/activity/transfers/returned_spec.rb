require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Transfers::Returned do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let(:counterparty) { create(:counterparty, creator: user) }

  let(:transfer) do
    create(
      :transfer,
      from: counterparty, to: account, amount_in_cents: 12_345, creator: user
    )
  end

  let(:event) do
    ActivityEvent.new(
      user: user, event: 'transfer_returned', meta: { id: transfer.id }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'sends the user an email' do
      mailer = TransferMailer.error(transfer: transfer, user: user)
      expect(mailer).to receive(:deliver)
      expect(TransferMailer).to receive(:error).with(
        transfer: transfer, user: user
      ).and_return mailer

      subject.process
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { '⚠️ Alert: Transfer returned' }
      let(:body) { 'Your transfer was returned. Tap here for more info.' }
      let(:meta) { event.meta.merge(grouping: 'transfers') }
      let(:source) { transfer }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { '⚠️ Alert: Transfer returned' }
      let(:body) { 'Tap for more details' }
      let(:meta) { event.meta.merge(alert_id: alert.id, grouping: 'transfers') }
      let(:no_rollup) { true }
      let(:priority) { 'high' }
    end
  end
end
