require 'rails_helper'

RSpec.describe Transfers::Responders::Refunded do
  let(:account) { create(:account, :with_team) }
  let(:user) { account.users.first }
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
      status: 'expired',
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
    it 'generates the correct activity event for the transfer creator' do
      expect(
        user.activity_events.find_by(
          event: Activity::PaySomeone::CheckIssue::Expired::EVENT
        )
      ).to be_nil
      subject.process
      evt =
        user.activity_events.find_by(
          event: Activity::PaySomeone::CheckIssue::Expired::EVENT
        )
      expect(evt.meta).to eq(
        { id: transfer.id, source_type: 'transfer' }.stringify_keys
      )
    end

    it 'creates an activty event for each user' do
      expect { subject.process }.to change { ActivityEvent.count }.by(2)
    end

    context 'dishonor on you, dishonor on your cow' do
      before { transfer.update!(status: 'dishonored') }

      it 'generates the correct activity event for the transfer creator' do
        expect(
          user.activity_events.find_by(
            event: Activity::PaySomeone::CheckIssue::Dishonored::EVENT
          )
        ).to be_nil
        subject.process
        evt =
          user.activity_events.find_by(
            event: Activity::PaySomeone::CheckIssue::Dishonored::EVENT
          )
        expect(evt.meta).to eq(
          { id: transfer.id, source_type: 'transfer' }.stringify_keys
        )
      end
    end
  end
end
