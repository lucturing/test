
require 'rails_helper'

RSpec.describe Transactions::FilteredQuery do
  let(:user) { create(:user) }
  let(:account) { create(:account, user: user) }
  let!(:pending) { create(:pending_tran, account: account) }
  let!(:posted) { create(:posted_tran, account: account) }
  let!(:other_user) { create(:user) }
  let!(:other_user_account) { create(:account, user: other_user) }
  let!(:other_posted) { create(:posted_tran, account: other_user_account) }

  describe '#new' do
    it 'expects a user argument' do
      expect{ described_class.new }.to raise_error ArgumentError
      expect{ described_class.new(user: user) }.to_not raise_error
    end

    it 'optionally takes from, to, and status args' do
      expect do
        described_class.new(
          user: user,
          from: 1.month.ago,
          to: Time.now.utc,
          status: :pending
        )
      end
    end
  end

  describe '#transactions' do
    it 'returns the expected results for :all status' do
      expect(
        described_class.new(user: user, status: :all).transactions.pluck(:id)
      ).to match_array [pending.id, posted.id]
    end

    it 'returns the expected results for :posted status' do
      expect(
        described_class.new(user: user, status: :posted).transactions.pluck(:id)
      ).to match_array [posted.id]
    end

    it 'returns the expected results for :pending status' do
      expect(
        described_class.new(user: user, status: :pending).transactions.pluck(:id)
      ).to match_array [pending.id]
    end
  end
end