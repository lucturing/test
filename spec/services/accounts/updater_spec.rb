require 'rails_helper'

RSpec.describe Accounts::Updater do
  let!(:account) { create(:account) }

  describe '.ids_to_update' do
    it 'returns all account ids if there are less than 50' do
      expected = []
      20.times { expected << create(:account, last_updated_at: 8.hours.ago).id }
      expect(described_class.ids_to_update).to match_array(expected)
    end

    it 'returns the ids of the 20 minute slice of total accounts if more than 50' do
      accounts = []
      60.times { accounts << create(:account, last_updated_at: 8.hours.ago) }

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
      60.times { @accounts << create(:account, last_updated_at: 8.hours.ago) }
    end

    it 'it enqueues a job for the expected slice size plus any never updated accounts' do
      expected_slice_size = (Account.count.to_f / 4 * 60 / 20).ceil
      expected_ids =
        [account.id] + @accounts.map(&:id).first(expected_slice_size)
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
    let!(:system_account) { create(:system_account_admin) }

    it 'gets balance data from the treasury adapter' do
      balance_data = OpenStruct.new(available_balance: 100.00)
      VCR.use_cassette('treasury/balance') do
        treasury = Treasury::Account.new(account: account)
        expect(treasury).to receive(:fetch_balance).and_return balance_data
        expect(Treasury::Account).to receive(:new).with(
          account: account
        ).and_return treasury
        ub =
          Treasury::Handlers::UpdateBalance.new(
            account: account, data: balance_data
          )
        expect(ub).to receive(:process)
        expect(Treasury::Handlers::UpdateBalance).to receive(:new).with(
          account: account, data: balance_data
        ).and_return ub
        subject.process
      end
    end
  end
end
