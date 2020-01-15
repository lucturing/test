require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Transaction do
  let(:user) { create(:user) }
  let!(:posted) { create(:posted_tran, account: create(:account, user: user)) }
  let!(:other_posted) { create(:posted_tran) }

  let(:context) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: context, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(
            object: nil,
            context: {},
            field: nil
          ).resolve(id: posted.id)
        ).to eq Tran.none
      end
    end

    context 'with an authenticated user' do
      it 'expects an id' do
        expect{ subject.resolve }.to raise_error ArgumentError
      end

      it 'returns returns a specific transaction the user can see' do
        expect(subject.resolve(id: posted.id)).to eq posted
      end

      it 'returns nil if the user doesnt own the transaction' do
        expect(subject.resolve(id: other_posted.id)).to eq nil
      end

      it 'returns nil if the transaction doesnt exist' do
        expect(subject.resolve(id: 1234)).to eq nil
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query transaction($id: ID!) {
          transaction(id: $id) {
            id
            account {
              id
            }
            activityType
            amountInCents
            authorizedAt
            billingAmountInCents
            billingCurrencyCode
            description
            memos {
              id
            }
            merchantDesc
            name
            postedAt
            settleAmountInCents
            settleCurrencyCode
          }
        }
      GRAPHQL
    end

    let(:response) { query(query_string, variables: { id: posted.id}, context: context) }

    it 'should return the expected response' do
      expect(response.data).to eq ({
        "transaction" => TypeMutators::Tran.present(posted)
      })
    end
  end
end
