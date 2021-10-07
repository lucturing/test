require 'rails_helper'

RSpec.describe Transfers::Responders::AccountLockChecker do
  let(:account) { create(:account, bank_client: 'fbo') }
  let(:user) { account.users.first }
  let(:counterparty) do
    create(:counterparty, creator: user, name: 'Bank of Kev')
  end
  let!(:transfer) do
    create(
      :transfer,
      creator: user,
      from: counterparty,
      to: account,
      amount_in_cents: 50_000,
      tp_id: 'ach_123'
    )
  end

  let!(:transfer2) do
    create(
      :transfer,
      creator: user,
      from: counterparty,
      to: account,
      amount_in_cents: 50_000,
      tp_id: 'ach_456',
      tp_error: nil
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
    it 'does nothing if there is no tp error present' do
      subject.process
      expect(
        user.activity_events.find_by(
          event: Activity::Users::AccountLocked::EVENT
        )
      ).to be_nil
    end

    context 'it calls the accounts locker server' do
      it 'if the first transfer is returned with a corresponding r-code' do
        transfer.update(tp_error: 'R01', status: 'returned')
        subject.process
        evt =
          user.activity_events.find_by(
            event: Activity::Users::AccountLocked::EVENT
          )
        binding.pry
        expect(evt.meta).to eq({ id: account.id }.stringify_keys)
      end
    end
  end
end
