require 'rails_helper'

RSpec.describe Transfers::BalanceChecker do
  let(:account) { create(:account, bank_client: 'fbo') }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let(:goal) { create(:goal, creator: user, account: account) }
  let(:cp) do
    create(
      :counterparty,
      creator: user,
      name: 'My Counterparty',
      last_current_balance: 1200_00,
      plaid_provided_balance: true
    )
  end
  let(:xfer) do
    create(
      :transfer,
      account: account,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 100_00,
      require_balance_check: true
    )
  end

  let(:subject) { described_class.new(transfer: xfer) }

  describe '#should_cancel?' do
    it 'returns false if the from is a goal' do
      xfer.from = goal
      expect(subject.should_cancel?).to eq false
    end

    it 'returns false if the from is an account' do
      xfer.from = account
      xfer.to = goal
      expect(subject.should_cancel?).to eq false
    end

    context 'when from is a counterparty' do
      context 'with sufficient funds' do
        it 'returns true if last_current_balance is >= the amount' do
          cp.update(last_current_balance: 12_000, last_available_balance: 10)
          expect(subject.should_cancel?).to eq false
        end

        it 'returns true if last_available_balance is >= the amount' do
          cp.update(last_current_balance: 10, last_available_balance: 12_000)
          expect(subject.should_cancel?).to eq false
        end
      end

      context 'with insufficient funds' do
        before do
          cp.update(last_current_balance: 10, last_available_balance: 10)
        end

        context 'and institution is in denylist' do
          before do
            cp.update(
              plaid_institution_id:
                Transfers::BalanceChecker::DENYLIST.values.first
            )
          end

          it 'returns true' do
            expect(subject.should_cancel?).to eq true
          end

          it 'records a system log' do
            expect { subject.should_cancel? }.to change(SystemLog, :count).by(1)
            log = SystemLog.last
            expect(log).to have_attributes(
              source: xfer,
              context: 'info',
              event: 'transfer_nsf_expected'
            )
          end
        end

        context 'and institution is not in denylist' do
          before { cp.update(plaid_institution_id: 'abc_123') }

          it 'returns true cuz they all cancel now.' do
            expect(subject.should_cancel?).to eq true
          end

          it 'records a system log' do
            expect { subject.should_cancel? }.to change(SystemLog, :count).by(1)
            log = SystemLog.last
            expect(log).to have_attributes(
              source: xfer,
              context: 'info',
              event: 'transfer_nsf_expected'
            )
          end
        end
      end
    end
  end
end
