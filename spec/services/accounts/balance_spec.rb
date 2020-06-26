require 'rails_helper'

RSpec.describe Accounts::Balance do
  let!(:account) { create(:account) }

  let(:subject) { described_class.new(account: account) }

  describe '#new' do
    it 'expects an account' do
      expect { described_class.new }.to raise_error ArgumentError
    end
  end

  describe '#skip?' do
    before { allow(subject).to receive(:query_upstream_data).and_return true }

    it 'returns false if the ENV val isnt true' do
      expect(ENV).to receive(:[]).with(
        'SKIP_BALANCE_CHECKING'
      ).and_return 'false'
      expect(subject.skip?).to eq false
    end

    it 'returns false if the ENV val is nil' do
      expect(ENV).to receive(:[]).with('SKIP_BALANCE_CHECKING').and_return nil
      expect(subject.skip?).to eq false
    end

    it 'returns true if the ENV val is true' do
      expect(ENV).to receive(:[]).with(
        'SKIP_BALANCE_CHECKING'
      ).and_return 'true'
      expect(subject.skip?).to eq true
    end
  end

  describe '#client' do
    it 'instantiates a treasury account adapter' do
      expect(subject.client).to be_a Treasury::Account
      expect(subject.client.account).to eq account
    end
  end

  describe '#default_response' do
    it 'returns the expected response' do
      expect(subject.default_response).to eq OpenStruct.new(
           available_balance: 0,
           current_balance: 0,
           last_balance_updates_at: nil
         )
    end
  end

  describe '#update_snapshot' do
    before do
      allow(HiddenTemple::Client).to receive(:online?).and_return true
      allow_any_instance_of(HiddenTemple::Account).to receive(
        :fetch_balances
      ).and_return OpenStruct.new(current_balance: 100, available_balance: 99)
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
      expect(account.reload.last_available_balance).to eq 99
      expect(account.last_current_balance).to eq 100
      expect(account.last_balance_updates_at).to_not eq nil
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
                                            current_balance: -200,
                                            available_balance: -100
                                          )
      subject.query_upstream_data
      expect(ActivityEvent).to receive(:create).with(
        user: account.users.first,
        event: Activity::Accounts::NegativeBalanceTriggered::EVENT,
        meta: { id: account.id, available_balance: -100, current_balance: -200 }
      )
      expect(ActivityEvent).to receive(:create).with(
        user: account.users.last,
        event: Activity::Accounts::NegativeBalanceTriggered::EVENT,
        meta: { id: account.id, available_balance: -100, current_balance: -200 }
      )
      subject.trigger_overdraft
    end
  end

  describe '#query_upstream_data' do
    it 'calls retrive on the client if in non HT mode' do
      expect(HiddenTemple::Client).to receive(:online?).and_return false
      expect(subject.client).to receive(:retrieve).and_return OpenStruct.new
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
  end
end
