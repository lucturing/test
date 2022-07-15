require 'rails_helper'

RSpec.describe Transfers::Responders::AccountLockChecker,
               :include_vault_client do
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:rel) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let(:from) do
    create(:counterparty, creator: account.users.first, payment_method: 'ach')
  end
  let!(:transfer) do
    create(
      :transfer,
      creator: user,
      from: from,
      to: account,
      amount_in_cents: 50_000,
      tp_id: 'ach_123',
      limit_type: 'ach_debit'
    )
  end

  let(:subject) { described_class.new(xfer: transfer) }

  let(:account_locked_event) do
    user.activity_events.find_by(event: Activity::Users::AccountLocked::EVENT)
  end

  let(:bank_lock_reason) { 'transactions_being_investigated_ACH' }

  let(:allow_lock_api) do
    allow(vault_client.account_api).to receive(:request_lock).and_return(
      Vault::Responses::TreasuryPrime.new(
        OpenStruct.new(
          status: 200,
          body: { account: account, errors: [] }.to_json
        )
      )
    )
  end

  describe '#new' do
    it 'requires the transfer' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    let(:account) { create(:account, lock_type: 'hard') }

    it 'does nothing if there is no tp error present' do
      account.update(lock_type: nil)
      expect(subject).to_not receive(:is_first_incoming_xfer_and_failed?)
      subject.process
    end

    it 'does nothing if the account is already hard locked' do
      transfer.update(tp_error: 'R02', status: 'returned')
      expect(subject).to_not receive(:is_first_incoming_xfer_and_failed?)
      subject.process
    end

    it 'exits gracefully if the account is miser' do
      account.update(bank_client: 'miser', lock_type: nil)
      expect(subject).to_not receive(:lock_account)
      subject.process
      expect(account_locked_event).to be_nil
    end

    context 'it calls the accounts locker service' do
      let(:account) { create(:account) }

      before do
        allow_lock_api
        allow_any_instance_of(CxEmail).to receive(:deliver).and_return true
        allow_any_instance_of(CanaryMailer).to receive(:notify).and_return true
      end

      context 'bank lock' do
        it 'with code R09' do
          transfer.update(tp_error: 'R09')
          expect(vault_client.account_api).to receive(:request_lock)
            .with({ id: account.tp_id, reason: bank_lock_reason })
            .and_return(
              Vault::Responses::TreasuryPrime.new(
                OpenStruct.new(
                  status: 200,
                  body: { account: account, errors: [] }.to_json
                )
              )
            )
          subject.process
        end

        it 'with code R10' do
          transfer.update(tp_error: 'R10')
          expect(vault_client.account_api).to receive(:request_lock)
            .with({ id: account.tp_id, reason: bank_lock_reason })
            .and_return(
              Vault::Responses::TreasuryPrime.new(
                OpenStruct.new(
                  status: 200,
                  body: { account: account, errors: [] }.to_json
                )
              )
            )
          subject.process
        end

        it 'with code R16' do
          transfer.update(tp_error: 'R16')
          expect(vault_client.account_api).to receive(:request_lock)
            .with({ id: account.tp_id, reason: bank_lock_reason })
            .and_return(
              Vault::Responses::TreasuryPrime.new(
                OpenStruct.new(
                  status: 200,
                  body: { account: account, errors: [] }.to_json
                )
              )
            )
          subject.process
        end

        it 'wont lock at the bank level unless error code R10 or R16' do
          transfer.update(tp_error: 'R11')
          expect(vault_client.account_api).to_not receive(:request_lock)
          subject.process
        end
      end

      it 'continues if the account is already soft locked' do
        account.update(lock_type: 'soft')
        transfer.update(tp_error: 'R02')
        r = subject.process
        expect(r.event).to eq 'account_auto_locked'
        expect(r.context).to eq 'warn'
      end

      it 'when the first transfer is returned with a corresponding r code' do
        transfer.update(tp_error: 'R02', status: 'returned')
        r = subject.process
        expect(r.event).to eq 'account_auto_locked'
        expect(r.context).to eq 'warn'
      end

      it 'still locks if the actual first is not a ach_debit, but this first one is' do
        goal = create(:goal, account: account, creator: user)
        create(
          :transfer,
          creator: user,
          from: account,
          to: goal,
          created_at: 1.week.ago,
          amount_in_cents: 50_000
        )
        transfer.update(tp_error: 'R02', status: 'returned')
        r = subject.process
        expect(r.event).to eq 'account_auto_locked'
        expect(r.context).to eq 'warn'
      end
    end
  end
end
