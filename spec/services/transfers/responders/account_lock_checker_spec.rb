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

  let(:account_locked_event) do
    ActivityEvent.where(event: Activity::Users::AccountLocked::EVENT)
  end

  describe '#new' do
    it 'requires the transfer' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'does nothing if there is no tp error present' do
      expect(subject).to_not receive(:first_xfer_failed?)
      subject.process
    end

    it 'does nothing if the account is already hard locked' do
      account.update(lock_type: 'hard')
      expect(subject).to_not receive(:first_xfer_failed?)
      subject.process
    end

    it 'continues if the account is already soft locked' do
      transfer.update(tp_error: 'R01', status: 'returned')
      account.update(lock_type: 'soft')
      expect(subject).to receive(:first_xfer_failed?)
      subject.process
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
      before do
        allow_any_instance_of(CxEmail).to receive(:deliver).and_return true
        allow_any_instance_of(CanaryMailer).to receive(:notify).and_return true
      end
      it 'when the first transfer is returned with a corresponding r-code' do
        transfer.update(tp_error: 'R01', status: 'returned')
        expect(subject.process).to eq account_locked_event
      end

      it 'when it puts the balance in the negative' do
        transfer.update(tp_error: 'R01', status: 'returned')
        account.update(last_current_balance: -1)
        expect(subject.process).to eq account_locked_event
      end

      it 'when the tp_error is R10' do
        transfer.update(tp_error: 'R10', status: 'returned')
        expect(subject.process).to eq account_locked_event
      end

      it 'when the tp_error is R16' do
        transfer.update(tp_error: 'R16', status: 'returned')
        expect(subject.process).to eq account_locked_event
      end
    end
  end
end
