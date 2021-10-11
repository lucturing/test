require 'rails_helper'

RSpec.describe Transfers::Responders::AccountLockChecker do
  let!(:account) { create(:account, bank_client: 'fbo') }
  let!(:user) { account.users.first }

  let!(:transfer) do
    create(
      :transfer,
      creator: user,
      to: account,
      amount_in_cents: 50_000,
      tp_id: 'ach_123'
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

    it 'exits gracefully if the account is miser' do
      account.update(bank_client: 'miser')
      subject.process
      expect(
        user.activity_events.find_by(
          event: Activity::Users::AccountLocked::EVENT
        )
      ).to be_nil
    end

    context 'it calls the accounts locker service' do
      it 'if the first transfer is returned with a corresponding r-code' do
        transfer.update(tp_error: 'R01', status: 'returned')
        allow_any_instance_of(CxEmail).to receive(:deliver).and_return true
        allow_any_instance_of(CanaryMailer).to receive(:notify).and_return true
        Timecop.freeze do
          subject.process
          user.reload
          expect(user.locked_at).to eq Time.current
        end
      end
    end
  end
end
