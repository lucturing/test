require 'rails_helper'

RSpec.describe Accounts::Updater do
  let!(:account) { create(:account) }

  describe '.ids_to_update' do
    it 'returns all account ids if there are less than 50' do
      expected = []
      20.times do
        expected << create(:account, last_updated_at: 8.hours.ago).id
      end
      expect(described_class.ids_to_update).to match_array(expected)
    end

    it 'returns the ids of the 20 minute slice of total accounts if more than 50' do
      accounts = []
      60.times do
        accounts << create(:account, last_updated_at: 8.hours.ago)
      end

      expected_slice_size = (61.to_f / 4 * 60 / 20).ceil
      expect(described_class.ids_to_update).to match_array(
        accounts.map(&:id).first(expected_slice_size)
      )
    end

    it 'doesnt return the ids of accounts that havent been updated yet' do
      expect(described_class.ids_to_update).to_not include account.id
    end
  end

  describe '.enqueue' do
    before do
      @accounts = []
      60.times do
        @accounts << create(:account, last_updated_at: 8.hours.ago)
      end
    end

    it 'it enqueues a job for the expected slice size plus any never updated accounts' do
      expected_slice_size = (Account.count.to_f / 4 * 60 / 20).ceil
      expected_ids = [account.id] + @accounts.map(&:id).first(expected_slice_size)
      expected_ids.map do |id|
        expect(Accounts::UpdaterJob).to receive(:perform_later).with(account_id: id)
      end
      described_class.enqueue
    end
  end

  describe '#new' do
    it 'requires an account' do
      expect{ described_class.new }.to raise_error ArgumentError
      expect{ described_class.new(account: account) }.to_not raise_error
    end
  end

  describe '#process' do
    subject { described_class.new(account: account) }
    let!(:system_account) { create(:system_account_admin) }

    it 'gets balance data from the galileo adapter' do
      balance_data = OpenStruct.new(
        balance: 100.00,
        balance_without_pending: 82.00,
        pending_adjustments: 8.00,
        pending_billpay: 0.00,
        pending_purchase: 10.00
      )
      VCR.use_cassette('galileo/balance') do
        gb = Galileo::Balance.new(account: account)
        expect(gb).to receive(:fetch_balance).and_return balance_data
        expect(Galileo::Balance).to receive(:new).with(account: account).and_return gb
        ub = Galileo::Handlers::UpdateBalance.new(account: account, data: balance_data)
        expect(ub).to receive(:process)
        expect(Galileo::Handlers::UpdateBalance).to receive(:new).with(
          account: account,
          data: balance_data
        ).and_return ub
        subject.process
      end
    end
  end
end