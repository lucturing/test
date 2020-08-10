require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Transaction do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:posted) { create(:posted_tran, account: account) }
  let!(:other_posted) { create(:posted_tran) }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve(
            id: posted.id
          )
        ).to eq Tran.none
      end
    end

    context 'with an authenticated user' do
      it 'expects an id' do
        expect { subject.resolve }.to raise_error ArgumentError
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
            amountInCents
            occurredAt
            comments {
              id
            }
            name
            description
            pending
            goal {
              id
            }
            ownership
            pending
            transfer {
              id
            }
          }
        }
      GRAPHQL
    end

    let(:response) do
      query(query_string, variables: { id: posted.id }, context: context)
    end

    it 'should return the expected response' do
      expect(response.data).to eq (
           { 'transaction' => TypeMutators::Tran.present(posted) }
         )
    end
  end
end
