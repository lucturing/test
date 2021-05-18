require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Bills do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:bill) do
    create(
      :bill,
      creator: user,
      account: account,
      day_one: 1,
      frequency: 'monthly',
      starts_on: Date.today
    )
  end
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq Bill.none
      end
    end

    context 'with an authenticated user' do
      it 'returns bill info for the users last active relationship' do
        expect(subject.resolve.to_a).to eq [bill]
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query bills($transactionId: ID) {
          bills {
            id
            billPaymentForTransactionId(transactionId: $transactionId) {
              id
            }
          }
        }
      GRAPHQL
    end

    context 'bills type' do
      let(:response) do
        query(
          query_string,
          variables: { transaction_id: create(:tran, account: account).id },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['bills'][0]['id']).to eq bill.id.to_s
      end
    end
  end
end
