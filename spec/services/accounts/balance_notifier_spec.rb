require 'rails_helper'

RSpec.describe Accounts::BalanceNotifier do
  let!(:account) { create(:account, initially_funded_at: Time.now.utc) }
  let(:user) { account.users.first }
  let(:subject) { described_class.new(account: account) }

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

    it 'does nothing if the account users dont want balance updates' do
      user.update(push_balance_updates: false)
      expect(Accounts::BalancePresenter).to_not receive(:new)
      expect(subject.process).to eq false
    end

    it 'triggers a low balance update when the total account balance is zero' do
      expect_any_instance_of(Accounts::BalancePresenter).to receive(
        :present
      ).and_return OpenStruct.new(total_balance: 0)
      expect { subject.process }.to change(ActivityEvent, :count).by(1)
      evt = ActivityEvent.last
      expect(evt.event).to eq 'low_balance_update'
      expect(evt.user).to eq user
      expect(evt.meta).to eq(
        {
          'id' => account.id,
          'balance' => 0,
          'transfers_on_hold' => false,
          'check_deposits_on_hold' => false
        }
      )
    end

    it 'triggers a low bill reserve update when the total is greater than zero but the bill reserve is short' do
      expect_any_instance_of(Accounts::BalancePresenter).to receive(
        :present
      ).and_return OpenStruct.new(
                                     available_checking_balance: 15_000,
                                     total_balance: 25_000,
                                     bill_reserve_balance: 15_000,
                                     bill_reserve_target_balance: 30_000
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
        account: account, range_end: 2.days.from_now.end_of_day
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
          'transfers_on_hold' => false,
          'check_deposits_on_hold' => true
        }
      )
    end
  end
end
