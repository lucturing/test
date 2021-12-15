require 'rails_helper'

RSpec.describe Accounts::BalanceNotifier do
  let!(:account) do
    create(:account, initially_funded_at: 1.day.ago, team: create(:team))
  end
  let(:user) { account.users.first }
  let(:subject) { described_class.new(account: account, user: user) }

  before do
    account.users.last.destroy
    user.update(push_balance_updates: true)
  end

  describe '#process' do
    it 'does nothing if the account isnt funded' do
      account.update(initially_funded_at: nil)
      expect(Accounts::BalancePresenter).to_not receive(:new)
      expect(subject.process).to eq false
    end

    it 'does nothing if the account was just funded today' do
      account.update(initially_funded_at: Time.current)
      expect(Accounts::BalancePresenter).to_not receive(:new)
      expect(subject.process).to eq false
    end

    it 'does nothing if the account users dont want balance updates' do
      user.update(push_balance_updates: false)
      expect(Accounts::BalancePresenter).to_not receive(:new)
      expect(subject.process).to eq false
    end

    it 'triggers a low balance update when the total account balance is less than $40' do
      expect_any_instance_of(Accounts::BalancePresenter).to receive(
        :present
      ).and_return OpenStruct.new(total_balance: 3999)
      expect { subject.process }.to change(ActivityEvent, :count).by(1)
      evt = ActivityEvent.last
      expect(evt.event).to eq 'low_balance_update'
      expect(evt.user).to eq user
      expect(evt.meta).to eq(
        {
          'id' => account.id,
          'balance' => 3999,
          'transfers_on_hold' => false,
          'check_deposits_on_hold' => false
        }
      )
    end

    it 'triggers a regular balance update when the total account balance is less than $40 but team is feature limited' do
      account.team.update(feature_limited: true)
      expect_any_instance_of(Accounts::BalancePresenter).to receive(:present)
        .and_return(
        OpenStruct.new(
          available_checking_balance: 3999,
          total_balance: 3999,
          bill_reserve_balance: 0,
          bill_reserve_target_balance: 0
        )
      )
      expect { subject.process }.to change(ActivityEvent, :count).by(1)
      evt = ActivityEvent.last
      expect(evt.event).to eq Activity::Accounts::BalanceUpdate::EVENT
      expect(evt.user).to eq user
      expect(evt.meta).to eq(
        {
          'id' => account.id,
          'balance' => 3999,
          'transfers_on_hold' => false,
          'check_deposits_on_hold' => false
        }
      )
    end

    it 'triggers an account overdrawn reminder if the accounts balance is below zero' do
      expect_any_instance_of(Accounts::BalancePresenter).to receive(
        :present
      ).and_return OpenStruct.new(total_balance: -1200)
      expect { subject.process }.to change(ActivityEvent, :count).by(1)
      evt = ActivityEvent.last

      expect(evt.event).to eq 'overdrawn_reminder'
      expect(evt.user).to eq user
      expect(evt.meta).to eq(
        {
          'id' => account.id,
          'balance' => -1200,
          'transfers_on_hold' => false,
          'check_deposits_on_hold' => false
        }
      )
    end

    it 'triggers a low bill reserve update when the total is greater than zero but the bill reserve is short' do
      expect_any_instance_of(Accounts::BalancePresenter).to receive(:present)
        .and_return(
        OpenStruct.new(
          available_checking_balance: 15_000,
          total_balance: 25_000,
          bill_reserve_balance: 15_000,
          bill_reserve_target_balance: 30_000
        )
      )
      expect { subject.process }.to change(ActivityEvent, :count).by(1)
      evt = ActivityEvent.last
      expect(evt.event).to eq 'low_bill_reserve_update'
      expect(evt.user).to eq user
      expect(evt.meta).to eq(
        {
          'id' => account.id,
          'balance' => 25_000,
          'transfers_on_hold' => false,
          'check_deposits_on_hold' => false
        }
      )
    end

    context 'the bill reserve is low, but the user has a transfer processing' do
      let(:balances) do
        OpenStruct.new(
          available_checking_balance: 25_000,
          total_balance: 25_000,
          bill_reserve_balance: 25_000,
          bill_reserve_target_balance: 35_000
        )
      end

      let!(:pending_transfer) do
        create(
          :transfer,
          creator: user,
          account: account,
          amount_in_cents: 10_000,
          from: create(:counterparty, creator: user),
          to: account,
          process_on: Date.current
        )
      end

      before do
        expect_any_instance_of(Accounts::BalancePresenter).to receive(
          :present
        ).and_return balances
      end

      it 'triggers a normal balance update' do
        expect { subject.process }.to change(ActivityEvent, :count).by(1)

        expect(ActivityEvent.last).to have_attributes(
          event: 'balance_update',
          user: user,
          meta: {
            'id' => account.id,
            'balance' => 25_000,
            'transfers_on_hold' => false,
            'check_deposits_on_hold' => false
          }
        )
      end
    end

    context 'the bill reserve is low but the user has a transfer in bank hold' do
      let(:balances) do
        OpenStruct.new(
          available_checking_balance: 25_000,
          total_balance: 25_000,
          bill_reserve_balance: 25_000,
          bill_reserve_target_balance: 25_000
        )
      end

      before do
        expect(Transfer).to receive(:external_for_account_on_hold).with(
          account: account
        ).and_return [build(:transfer)]

        expect_any_instance_of(Accounts::BalancePresenter).to receive(
          :present
        ).and_return balances
      end

      it 'triggers a normal balance update' do
        expect { subject.process }.to change(ActivityEvent, :count).by(1)

        expect(ActivityEvent.last).to have_attributes(
          event: 'balance_update',
          user: user,
          meta: {
            'id' => account.id,
            'balance' => 25_000,
            'transfers_on_hold' => true,
            'check_deposits_on_hold' => false
          }
        )
      end
    end

    context 'the bill reserve is low but the user has a transfer in bank hold' do
      let(:balances) do
        OpenStruct.new(
          available_checking_balance: 25_000,
          total_balance: 25_000,
          bill_reserve_balance: 25_000,
          bill_reserve_target_balance: 25_000
        )
      end

      before do
        expect(Transfer).to receive(:external_for_account_on_hold).with(
          account: account
        ).and_return [build(:transfer)]

        expect_any_instance_of(Accounts::BalancePresenter).to receive(
          :present
        ).and_return balances
      end

      it 'triggers a normal balance update' do
        expect { subject.process }.to change(ActivityEvent, :count).by(1)

        expect(ActivityEvent.last).to have_attributes(
          event: 'balance_update',
          user: user,
          meta: {
            'id' => account.id,
            'balance' => 25_000,
            'transfers_on_hold' => true,
            'check_deposits_on_hold' => false
          }
        )
      end
    end

    context 'the bill reserve is low but the user has a check deposit in bank hold' do
      let(:balances) do
        OpenStruct.new(
          available_checking_balance: 25_000,
          total_balance: 25_000,
          bill_reserve_balance: 25_000,
          bill_reserve_target_balance: 25_000
        )
      end

      before do
        expect(CheckDeposit).to receive(:for_account_on_hold).with(
          account: account
        ).and_return [build(:check_deposit)]

        expect_any_instance_of(Accounts::BalancePresenter).to receive(
          :present
        ).and_return balances
      end

      it 'triggers a normal balance update' do
        expect { subject.process }.to change(ActivityEvent, :count).by(1)

        expect(ActivityEvent.last).to have_attributes(
          event: 'balance_update',
          user: user,
          meta: {
            'id' => account.id,
            'balance' => 25_000,
            'transfers_on_hold' => false,
            'check_deposits_on_hold' => true
          }
        )
      end
    end

    it 'triggers a normal balance update when the bill reserve is met and the balance is good' do
      expect_any_instance_of(Accounts::BalancePresenter).to receive(
        :present
      ).and_return OpenStruct.new(
                                     available_checking_balance: 25_000,
                                     total_balance: 25_000,
                                     bill_reserve_balance: 25_000,
                                     bill_reserve_target_balance: 25_000
                                   )
      expect { subject.process }.to change(ActivityEvent, :count).by(1)
      evt = ActivityEvent.last
      expect(evt.event).to eq 'balance_update'
      expect(evt.user).to eq user
      expect(evt.meta).to eq(
        {
          'id' => account.id,
          'balance' => 25_000,
          'transfers_on_hold' => false,
          'check_deposits_on_hold' => false
        }
      )
    end

    it 'triggers a normal balance update if the user has a transfer in bank hold' do
      expect(Transfer).to receive(:external_for_account_on_hold).with(
        account: account
      ).and_return [build(:transfer)]
      expect_any_instance_of(Accounts::BalancePresenter).to receive(
        :present
      ).and_return OpenStruct.new(
                                     available_checking_balance: 0,
                                     total_balance: 15_000,
                                     bill_reserve_balance: 0,
                                     bill_reserve_target_balance: 30_000
                                   )
      expect { subject.process }.to change(ActivityEvent, :count).by(1)
      evt = ActivityEvent.last
      expect(evt.event).to eq 'balance_update'
      expect(evt.user).to eq user
      expect(evt.meta).to eq(
        {
          'id' => account.id,
          'balance' => 0,
          'transfers_on_hold' => true,
          'check_deposits_on_hold' => false
        }
      )
    end

    it 'triggers a normal balance update if the user has a check deposit in bank hold' do
      expect(CheckDeposit).to receive(:for_account_on_hold).with(
        account: account
      ).and_return [build(:check_deposit)]
      expect_any_instance_of(Accounts::BalancePresenter).to receive(:present)
        .and_return(
        OpenStruct.new(
          available_checking_balance: 0,
          total_balance: 15_000,
          bill_reserve_balance: 0,
          bill_reserve_target_balance: 30_000
        )
      )
      expect { subject.process }.to change(ActivityEvent, :count).by(1)
      evt = ActivityEvent.last
      expect(evt.event).to eq 'balance_update'
      expect(evt.user).to eq user
      expect(evt.meta).to eq(
        {
          'id' => account.id,
          'balance' => 0,
          'transfers_on_hold' => false,
          'check_deposits_on_hold' => true
        }
      )
    end

    describe 'low balance counters' do
      let(:balances) do
        OpenStruct.new(
          available_checking_balance: 0,
          total_balance: total_balance,
          bill_reserve_balance: bill_reserve_balance,
          bill_reserve_target_balance: 30_000
        )
      end

      let(:low_balance_counter) do
        Caching::Counter.new(
          user,
          scope: Activity::Accounts::LowBalanceUpdate::EVENT
        )
      end

      let(:low_reserve_counter) do
        Caching::Counter.new(
          user,
          scope: Activity::Accounts::LowBillReserveUpdate::EVENT
        )
      end

      before do
        low_balance_counter.set(3)
        low_reserve_counter.set(3)
        expect_any_instance_of(Accounts::BalancePresenter).to receive(:present)
          .and_return(balances)
      end

      context 'when bill reserve balance is low' do
        let(:total_balance) { 10_000 }
        let(:bill_reserve_balance) { 10_000 }

        it 'does not reset counters' do
          expect { subject.process }.to_not(
            change { [low_reserve_counter.count, low_balance_counter.count] }
          )
        end
      end

      context 'when overall account balance is low' do
        let(:total_balance) { 3000 }
        let(:bill_reserve_balance) { 3000 }

        it 'does not reset counters' do
          expect { subject.process }.to_not(
            change { [low_reserve_counter.count, low_balance_counter.count] }
          )
        end
      end

      context 'when balances are not low' do
        let(:total_balance) { 100_000 }
        let(:bill_reserve_balance) { 30_000 }

        it 'resets any counters' do
          expect { subject.process }.to(
            change { [low_reserve_counter.count, low_balance_counter.count] }
              .from([3, 3])
              .to([0, 0])
          )
        end
      end
    end
  end
end
