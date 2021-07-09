require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Transaction do
  let(:account) { create(:account) }
  let(:admin) { create(:admin) }
  let(:context) { { current_admin: admin } }

  let!(:rel) do
    Relationship.create_couple(
      user: account.users.first, partner: account.users.last
    )
  end
  let(:user) { account.users.first }

  let!(:transaction) { create(:posted_tran, account: account) }

  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve(
            id: transaction.id
          )
        ).to eq nil
      end
    end

    context 'with an autenticated admin' do
      it 'expects an id' do
        expect { subject.resolve }.to raise_error ArgumentError
      end

      it 'returns the transaction associated with the id' do
        expect(subject.resolve(id: transaction.id)).to eq transaction
      end

      it 'returns nil if the transaction doesnt exist' do
        expect(subject.resolve(id: 1234)).to eq nil
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query adminTransaction($id: ID!) {
          adminTransaction(id: $id) {
            id
            account {
              id
            }
            amountInCents
            categoryName
            category {
              id
              name
            }
            comments {
              id
            }
            displayDate
            description
            goal {
              id
            }
            name
            occurredAt
            ownership
            pending
            transfer {
              id
            }
            transferCompletionEstimate
          }
        }
      GRAPHQL
    end

    let(:response) do
      query(query_string, variables: { id: transaction.id }, context: context)
    end

    it 'should return the expected response' do
      t = OpenStruct.new(response.data['adminTransaction'])
      expect(t.id).to eq transaction.id.to_s
      expect(t.account).to eq({ 'id' => account.id.to_s })
      expect(t.amountInCents).to eq transaction.amount_in_cents
      expect(t.categoryName).to eq 'other expense'
      expect(t.category).to eq(
        { 'id' => transaction.category.id.to_s, 'name' => 'other expense' }
      )
      expect(t.comments).to eq []
      expect(t.displayDate).to eq transaction.display_date&.iso8601
      expect(t.description).to eq transaction.description
      expect(t.goal).to eq nil
      expect(t.name).to eq transaction.name
      expect(t.occurredAt).to eq transaction.occurred_at.to_date.iso8601
      expect(t.ownership).to eq transaction.ownership
      expect(t.pending).to eq false
      expect(t.transfer).to eq nil
      expect(t.transferCompletionEstimate).to eq nil
    end
  end
end
