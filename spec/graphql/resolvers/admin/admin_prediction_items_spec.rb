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
      expect(subject.resolve(account_id: account.id).to_a).to match_array []
    end
  end
end
