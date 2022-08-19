require 'rails_helper'

RSpec.describe Transfers::Responders::Cleared do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.second }
  let(:counterparty) do
    create(:counterparty, :check, creator: user, name: 'Ya Mom')
  end
  let!(:transfer) do
    create(
      :transfer,
      creator: user,
      from: account,
      to: counterparty,
      amount_in_cents: 500_00,
      tp_id: 'check_123',
      status: 'cleared',
      context: 'paysomeone'
    )
  end

  let(:subject) { described_class.new(xfer: transfer) }

  describe '#new' do
    it 'requires the transfer' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'generates the correct activity event for account owners' do
      expect(
        user.activity_events.find_by(
          event: Activity::PaySomeone::CheckIssue::Cleared::EVENT
        )
      ).to be_nil
      subject.process
      evt =
        user.activity_events.find_by(
          event: Activity::PaySomeone::CheckIssue::Cleared::EVENT
        )
      expect(evt.meta).to eq(
        { id: transfer.id, source_type: 'transfer' }.stringify_keys
      )
    end

    it 'creates an activty event for each user' do
      expect { subject.process }.to change { ActivityEvent.count }.by(2)
    end
  end
end
