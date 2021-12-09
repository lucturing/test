require 'rails_helper'

RSpec.describe Accounts::Updater do
  let!(:account) { create(:account) }

  describe '.enqueue' do
    before do
      @accounts = []
      5.times { @accounts << create(:account, last_updated_at: 8.hours.ago) }
    end

    it 'it enqueues a job for the expected slice size plus any never updated accounts' do
      expected_ids = [account.id] + @accounts.map(&:id)
      expected_ids.map do |id|
        expect(Accounts::UpdaterJob).to receive(:perform_later).with(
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
        .and_return(OpenStruct.new)
    end

    it 'gets balance data from the treasury adapter' do
      allow_any_instance_of(Transactions::Sync).to receive(
        :process
      ).and_return true
      allow_any_instance_of(Accounts::Holds).to receive(:refresh)
      allow_any_instance_of(CardEvents::Sync).to receive(:process)
      balance_data = OpenStruct.new(available_balance: 100.00)
      treasury = Accounts::Balance.new(account: account)
      expect(treasury).to receive(:fetch).and_return balance_data
      expect(Accounts::Balance).to receive(:new).with(
        account: account
      ).and_return treasury
      subject.process(force_refresh: false)
    end

    it 'refreshes holds on a miser account' do
      account.update(bank_client: 'miser')
      allow_any_instance_of(Accounts::Balance).to receive(:fetch)
      allow_any_instance_of(Transactions::Sync).to receive(
        :process
      ).and_return true
      allow_any_instance_of(CardEvents::Sync).to receive(:process)
      holder = Accounts::Holds.new(account: account)
      expect(holder).to receive(:refresh)
      expect(Accounts::Holds).to receive(:new).with(
        account: account
      ).and_return holder
      subject.process(force_refresh: false)
    end

    it 'syncs transactions with the correct day if trans have never syncd' do
      allow_any_instance_of(Accounts::Holds).to receive(:refresh)
      allow_any_instance_of(Accounts::Balance).to receive(:fetch)
      allow_any_instance_of(CardEvents::Sync).to receive(:process)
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
      subject.process(force_refresh: false)
    end

    it 'doesnt call the closer if the account isnt pending closure' do
      allow_any_instance_of(Accounts::Holds).to receive(:refresh)
      allow_any_instance_of(Accounts::Balance).to receive(:fetch)
      allow_any_instance_of(Transactions::Sync).to receive(
        :process
      ).and_return true
      allow_any_instance_of(CardEvents::Sync).to receive(:process)
      expect(Accounts::Closer).to_not receive(:new)
      subject.process(force_refresh: false)
    end

    context 'an account pending closure' do
      before do
        allow_any_instance_of(Accounts::Holds).to receive(:refresh)
        allow_any_instance_of(Transactions::Sync).to receive(
          :process
        ).and_return true
        allow_any_instance_of(Accounts::Balance).to receive(:fetch)
        allow_any_instance_of(CardEvents::Sync).to receive(:process)
        expect(account).to receive(:pending_close?).and_return true
        allow(account).to receive(:status).and_return 'closed'
      end

      it 'doesnt call the closer if theres still a balance' do
        account.update(last_available_balance: 100, last_current_balance: 100)
        expect(Accounts::Closer).to_not receive(:new)
        subject.process(force_refresh: false)
      end

      it 'calls the closer if theres no balance' do
        closer =
          Accounts::Closer.new(account: account, by: Admin.system_account)
        expect(closer).to receive(:mark_closed)
        expect(Accounts::Closer).to receive(:new).with(
          account: account,
          by: Admin.system_account
        ).and_return closer
        subject.process(force_refresh: false)
      end
    end
  end
end
