require 'rails_helper'

RSpec.describe Accounts::Balance do
  let!(:account) { create(:account) }

  let(:subject) { described_class.new(account: account) }

  describe '#new' do
    it 'expects an account' do
      expect { described_class.new }.to raise_error ArgumentError
    end
  end

  describe '#update_snapshot' do
    before do
      allow(HiddenTemple::Client).to receive(:online?).and_return true
      allow_any_instance_of(HiddenTemple::Account).to receive(
        :fetch_balances
      ).and_return OpenStruct.new(
                                            current_balance: '100.00',
                                            available_balance: '99.00'
                                          )
    end

    it 'triggers an upstream query if data isnt set' do
      expect(subject).to receive(:query_upstream_data).and_call_original
      subject.update_snapshot
    end

    it 'doesnt refetch upstream if data is available' do
      subject.query_upstream_data
      expect(subject).to_not receive(:query_upstream_data)
      subject.update_snapshot
    end

    it 'updates the account snapshot fields' do
      expect(account.last_available_balance).to eq 0
      expect(account.last_current_balance).to eq 0
      expect(account.last_balance_updates_at).to eq nil
      subject.update_snapshot
      expect(account.reload.last_available_balance).to eq 9900
      expect(account.last_current_balance).to eq 10_000
      expect(account.last_balance_updates_at).to_not eq nil
    end

    it 'records analytics of the balance change' do
      account.users.last.destroy
      expect { subject.update_snapshot }.to change(AnalyticsEvent, :count).by(1)
      ae = AnalyticsEvent.last
      expect(ae.user).to eq account.users.first
      expect(ae.name).to eq 'balance-updated'
      expect(ae.data).to eq(
        {
          account_id: account.id,
          old_available: 0,
          old_current: 0,
          available: 9900,
          current: 10_000
        }.stringify_keys
      )
      expect(ae.target).to eq 'system'
    end

    it 'only updates the account timestamp if data is an empty openstruct' do
      expect(HiddenTemple::Client).to receive(:online?).and_return false
      t = 10.minutes.ago
      account.update(
        last_available_balance: 10_000,
        last_current_balance: 10_000,
        last_balance_updates_at: t
      )
      expect(account.vault_client).to receive_message_chain(:account_api, :get)
        .with(id: account.tp_id).and_return OpenStruct.new
      subject.update_snapshot
      expect(account.reload.last_available_balance).to eq 10_000
      expect(account.last_current_balance).to eq 10_000
      expect(account.last_balance_updates_at > t).to eq true
    end

    it 'only updates the account timestamp if the data is missing the available balance' do
      expect(HiddenTemple::Client).to receive(:online?).and_return false
      t = 10.minutes.ago
      account.update(
        last_available_balance: 100,
        last_current_balance: 100,
        last_balance_updates_at: t
      )
      expect(account.vault_client).to receive_message_chain(:account_api, :get)
        .with(id: account.tp_id).and_return OpenStruct.new(current_balance: 150)
      subject.update_snapshot
      expect(account.reload.last_available_balance).to eq 100
      expect(account.last_current_balance).to eq 100
      expect(account.last_balance_updates_at).to_not eq t
      expect(account.last_balance_updates_at > t).to eq true
    end
  end

  describe '#trigger_overdraft' do
    before { allow(HiddenTemple::Client).to receive(:online?).and_return true }

    it 'does nothing if data hasnt been queried' do
      expect { subject.trigger_overdraft }.to_not change(ActivityEvent, :count)
      subject.trigger_overdraft
    end

    it 'creates an activity event for each user' do
      allow_any_instance_of(HiddenTemple::Account).to receive(
        :fetch_balances
      ).and_return OpenStruct.new(
                                            current_balance: '-200.00',
                                            available_balance: '-100.00'
                                          )
      subject.update_snapshot
      expect(ActivityEvent).to receive(:create).with(
        user: account.users.first,
        event: Activity::Accounts::NegativeBalanceTriggered::EVENT,
        meta: {
          id: account.id,
          available_balance: -10_000,
          current_balance: -20_000
        }
      )
      expect(ActivityEvent).to receive(:create).with(
        user: account.users.last,
        event: Activity::Accounts::NegativeBalanceTriggered::EVENT,
        meta: {
          id: account.id,
          available_balance: -10_000,
          current_balance: -20_000
        }
      )
      subject.trigger_overdraft
    end
  end

  describe '#query_upstream_data' do
    it 'calls retrieve on the client if in non HT mode' do
      expect(HiddenTemple::Client).to receive(:online?).and_return false
      expect(account.vault_client).to receive_message_chain(:account_api, :get)
        .with(id: account.tp_id).and_return OpenStruct.new
      subject.query_upstream_data
    end

    it 'gets data from HT if enabled' do
      expect(HiddenTemple::Client).to receive(:online?).and_return true
      ht = HiddenTemple::Account.new(account: account)
      expect(ht).to receive(:fetch_balances).and_return OpenStruct.new
      expect(HiddenTemple::Account).to receive(:new).with(
        account: account
      ).and_return ht
      subject.query_upstream_data
    end
  end

  describe '#fetch' do
    let(:t) { 10.minutes.ago }

    before do
      allow(HiddenTemple::Client).to receive(:online?).and_return false
      account.update(
        last_available_balance: 100,
        last_current_balance: 100,
        last_balance_updates_at: t
      )
    end

    it 'calls to update the snapshot' do
      expect(subject).to receive(:update_snapshot)
      subject.fetch
    end

    it 'returns the account last data if data from retrieval is an empty OpenStruct' do
      Timecop.freeze do
        expect(account.vault_client).to receive_message_chain(
          :account_api,
          :get
        ).with(id: account.tp_id).and_return OpenStruct.new
        expect(subject.fetch).to eq OpenStruct.new(
             available_balance: 100,
             current_balance: 100,
             last_balance_updates_at: Time.current.utc
           )
      end
    end

    it 'returns the account last data if data from retrieval is missing available balance' do
      Timecop.freeze do
        expect(account.vault_client).to receive_message_chain(
          :account_api,
          :get
        ).with(id: account.tp_id).and_return OpenStruct.new(
                                                                                     data:
                                                                                       OpenStruct
                                                                                         .new(
                                                                                         current_balance:
                                                                                           '150.00'
                                                                                       )
                                                                                   )
        expect(subject.fetch).to eq OpenStruct.new(
             available_balance: 100,
             current_balance: 100,
             last_balance_updates_at: Time.current.utc
           )
      end
    end

    it 'returns the account last data if data from retrieval is good' do
      Timecop.freeze do
        expect(account.vault_client).to receive_message_chain(
          :account_api,
          :get
        ).with(id: account.tp_id).and_return OpenStruct.new(
                                                                                     data:
                                                                                       OpenStruct
                                                                                         .new(
                                                                                         current_balance:
                                                                                           '0.29',
                                                                                         available_balance:
                                                                                           '0.28'
                                                                                       )
                                                                                   )
        expect(subject.fetch).to eq OpenStruct.new(
             available_balance: 28,
             current_balance: 29,
             last_balance_updates_at: Time.current.utc
           )
      end
    end
  end
end
