require 'rails_helper'

RSpec.describe Transactions::Sync do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let!(:card) { create(:card, account: account, status: 'active') }

  let(:subject) do
    described_class.new(account: account, from: 1.day.ago, to: nil)
  end

  before do
    user.update(push_new_charges: true)
    partner.update(push_new_charges: true)
  end

  describe '#new' do
    it 'requires an account arg' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end

    it 'stores references to associated objects for memoized access' do
      expect(subject.transactions).to eq []
    end
  end

  describe '#process' do
    it 'asks the api client for transactions in the range provided' do
      Timecop.freeze do
        obj =
          described_class.new(
            account: account,
            from: 1.day.ago,
            to: 1.day.from_now
          )
        expect(obj.api_client).to receive(:fetch).with(
          from: 1.day.ago,
          to: 1.day.from_now
        ).and_return []
        obj.process
      end
    end

    it 'defaults the to arg as nil' do
      Timecop.freeze do
        expect(subject.api_client).to receive(:fetch).with(
          from: 1.day.ago,
          to: nil
        ).and_return []
        subject.process
      end
    end

    pending
    it 'calls the upserter with the provided data and records the transaction locally' do
    end
  end

  describe '#api_client' do
    it 'initializes and memoizes the treasury client' do
      expect(Accounts::TransactionsFetcher).to receive(:new)
        .with(account: account)
        .and_call_original
      subject.api_client
      expect(Accounts::TransactionsFetcher).to_not receive(:new)
      subject.api_client
    end
  end
end
