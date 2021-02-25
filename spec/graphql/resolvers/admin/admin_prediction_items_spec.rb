require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::AdminPredictionItems do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end
  let!(:prediction_item) do
    create(
      :prediction_item,
      account_id: account.id,
      amount_in_cents: 1000,
      amount_type: 'debit',
      code: 'BillPayment',
      status: 'active'
    )
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve(
            account_id: account.id
          ).count
        ).to eq 0
      end
    end
  end
  context 'with an authenticated admin' do
    it 'returns the prediction items for the user' do
      r = subject.resolve(account_id: account.id)
      expect(r.predictive_items.to_a).to eq [prediction_item]
      expect(r.page_count).to eq 1
    end
  end
end
