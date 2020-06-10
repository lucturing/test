require 'rails_helper'

RSpec.describe Transactions::FilteredQuery do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:pending) { create(:pending_tran, account: account) }
  let!(:posted) { create(:posted_tran, account: account) }
  let!(:other_user_account) { create(:account) }
  let!(:other_user) { account.users.first }
  let!(:other_posted) { create(:posted_tran, account: other_user_account) }

  describe '#new' do
    it 'expects a user argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(user: user) }.to_not raise_error
    end

    it 'optionally takes from, to, and status args' do
      expect do
        described_class.new(
          user: user, from: 1.month.ago, to: Time.now.utc, status: :pending
        )
      end
    end
  end

  describe '#transactions' do
    context 'status filters' do
      it 'returns the expected results for :all status' do
        expect(
          described_class.new(user: user, status: :all).transactions.pluck(:id)
        ).to match_array [pending.id, posted.id]
      end

      it 'returns the expected results for :posted status' do
        expect(
          described_class.new(user: user, status: :posted).transactions.pluck(
            :id
          )
        ).to match_array [posted.id]
      end

      it 'returns the expected results for :pending status' do
        expect(
          described_class.new(user: user, status: :pending).transactions.pluck(
            :id
          )
        ).to match_array [pending.id]
      end
    end

    # @todo - fix these once we figure out attribution
    # context 'ownership filters' do
    #   let(:partner) { create(:user) }
    #   let!(:relationship) do
    #     Relationship.create_couple(user: user, partner: partner)
    #   end
    #   let(:partner_account) { create(:account, user_ids: [partner.id]) }
    #   let!(:partner_posted) { create(:posted_tran, account: partner_account) }

    #   it 'returns expected transactions for all ownership' do
    #     expect(
    #       described_class.new(user: user, ownership: :all).transactions.pluck(
    #         :id
    #       )
    #     ).to match_array [pending.id, posted.id, partner_posted.id]
    #   end

    #   it 'returns expected transactions for all personal' do
    #     expect(
    #       described_class.new(user: user, ownership: :personal).transactions
    #         .pluck(:id)
    #     ).to match_array [pending.id, posted.id]
    #   end

    #   it 'returns expected transactions for all partner' do
    #     expect(
    #       described_class.new(user: user, ownership: :partner).transactions
    #         .pluck(:id)
    #     ).to match_array [partner_posted.id]
    #   end
    # end
  end
end
