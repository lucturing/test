require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreatePaycheck do
  let(:user) { create :user }
  let!(:account) { create :account, owners: [user] }
  let(:stream) do
    create(:recurring_item_stream, source: account, flow: 'paycheck')
  end

  let(:ctx) { { current_user: user } }

  let(:data) do
    {
      account_id: account.id,
      amount_in_cents: 1000_00,
      name: 'MoneyMoney',
      starts_on: 1.week.from_now.to_date.iso8601,
      frequency: 'monthly',
      day_one: 1,
      recurring_stream_id: stream.id
    }
  end

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'creates a paycheck' do
      result = subject.resolve(**data)
      expect(result.paycheck.id).to_not eq nil
    end

    it 'returns errors if the creator has them' do
      result = subject.resolve(**data.merge(amount_in_cents: 0))
      expect(result.paycheck).to eq nil
      expect(result.errors).to eq(
        [
          {
            path: %w[attributes amountInCents],
            message: 'Must be a dollar amount greater than $0.'
          }
        ]
      )
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      mutation createPaycheck($input: CreatePaycheckInput!) {
        createPaycheck(input: $input) {
          paycheck {
            id
          }
          errors {
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(query_string, variables: { input: data }, context: ctx)
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?
      expect(response.data['createPaycheck']['paycheck']['id']).to_not be_nil
      expect(response.data['createPaycheck']['errors']).to be_empty
    end
  end
end
