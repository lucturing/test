require 'rails_helper'

RSpec.describe Accounts::Updater do
  let!(:account) { create(:account, last_current_balance: 100) }

  describe '.enqueue' do
    before do
      @accounts = []
      5.times do
        @accounts <<
          create(
            :account,
            last_updated_at: 8.hours.ago,
            last_current_balance: 100
          )
      end
    end

    it 'it enqueues a job for the expected slice size plus any never updated accounts' do
      expected_ids = [account.id] + @accounts.map(&:id)
      expected_ids.map do |id|
        expect(Accounts::LowUpdaterJob).to receive(:perform_later).with(
          account_id: id
        )
      end
      described_class.enqueue
    end
  end

  describe '#new' do
    it 'requires an account' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(account: account) }.to_not raise_error
    end
  end

  describe '#process' do
    subject { described_class.new(account: account) }

    before do
      expect(account).to receive(:tp_data)
        .at_least(1)
        .times
        .and_return(OpenStruct.new(id: SecureRandom.uuid))
    end

    it 'gets balance data from the treasury adapter' do
      allow_any_instance_of(Transactions::Sync).to receive(
        :process
      ).and_return true
      allow_any_instance_of(CardEvents::Sync).to receive(:process)
      allow_any_instance_of(IncomingAches::Sync).to receive(:process)
      balance_data = OpenStruct.new(available_balance: 100.00)
      treasury = Accounts::BalanceUpdater.new(account: account)
      expect(treasury).to receive(:fetch).and_return balance_data
      expect(Accounts::BalanceUpdater).to receive(:new).with(
        account: account
      ).and_return treasury
      subject.process
    end

    it 'syncs transactions with the correct day if trans have never syncd' do
      allow_any_instance_of(Accounts::BalanceUpdater).to receive(:fetch)
      allow_any_instance_of(CardEvents::Sync).to receive(:process)
      allow_any_instance_of(IncomingAches::Sync).to receive(:process)
      sync =
        Transactions::Sync.new(
          account: account,
          from: account.created_at.beginning_of_day - 5.days
        )
      expect(sync).to receive(:process)
      expect(Transactions::Sync).to receive(:new).with(
        account: account,
        from: subject.trans_sync_range_start
      ).and_return sync
      subject.process
    end

    it 'doesnt call the closer if the account isnt pending closure' do
      allow_any_instance_of(Accounts::BalanceUpdater).to receive(:fetch)
      allow_any_instance_of(Transactions::Sync).to receive(
        :process
      ).and_return true
      allow_any_instance_of(IncomingAches::Sync).to receive(:process)
      allow_any_instance_of(CardEvents::Sync).to receive(:process)
      expect(Accounts::Closer).to_not receive(:new)
      subject.process
    end

    context 'when an inbound transfer scheduled for settlement within the past 24 hours is found' do
      let!(:transfer) do
        create(
          :transfer,
          :ach_debit,
          account: account,
          scheduled_settlement: 1.hour.ago,
          creator: account.users.first,
          transaction_appeared_at: 2.days.ago
        )
      end
      let!(:rt) do
        create(
          :recurring_transfer,
          frequency: :monthly,
          from: transfer.from,
          to: transfer.to,
          account: transfer.account,
          creator: transfer.creator,
          amount_in_cents: transfer.amount_in_cents
        )
      end
      let!(:tx) do
        create(
          :tran,
          transfer: transfer,
          amount_in_cents: transfer.amount_in_cents,
          occurred_at: 2.days.ago
        )
      end
      let!(:auto_instance) do
        create(
          :automation_instance,
          :with_automation,
          account: account,
          process_on: Date.current
        )
      end

      before do
        transfer.update(recurring_transfer: rt)
        auto_instance.automation.update(
          created_at: 2.weeks.ago,
          source: rt,
          type: RecurringDeposit.name
        )
        allow_any_instance_of(Transactions::Sync).to receive(
          :process
        ).and_return true
        allow_any_instance_of(CardEvents::Sync).to receive(:process)
        allow_any_instance_of(IncomingAches::Sync).to receive(:process)
        balance_data = OpenStruct.new(available_balance: 100.00)
        treasury = Accounts::BalanceUpdater.new(account: account)
        expect(treasury).to receive(:fetch).and_return balance_data
        expect(Accounts::BalanceUpdater).to receive(:new).with(
          account: account
        ).and_return treasury
      end
      it 'runs transfers related transactions through the automation processing qualifier' do
        expect { subject.process }.to change {
            tx.reload.related_automation_instance_id
          }
          .from(nil)
          .to(auto_instance.id)
      end
    end

    context 'an account pending closure' do
      before do
        allow_any_instance_of(Transactions::Sync).to receive(
          :process
        ).and_return true
        allow_any_instance_of(Accounts::BalanceUpdater).to receive(:fetch)
        allow_any_instance_of(CardEvents::Sync).to receive(:process)
        allow_any_instance_of(IncomingAches::Sync).to receive(:process)
        expect(account).to receive(:pending_close?).and_return true
        allow(account).to receive(:status).and_return 'closed'
      end

      it 'doesnt call the closer if theres still a balance' do
        account.update(last_available_balance: 100, last_current_balance: 100)
        expect(Accounts::Closer).to_not receive(:new)
        subject.process
      end

      it 'calls the closer if theres no balance' do
        account.update(last_current_balance: 0)
        closer =
          Accounts::Closer.new(account: account, by: Admin.system_account)
        expect(closer).to receive(:mark_closed)
        expect(Accounts::Closer).to receive(:new).with(
          account: account,
          by: Admin.system_account
        ).and_return closer
        subject.process
      end
    end
  end
end
