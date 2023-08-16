require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditPaycheck do
  let(:user) { create :user }
  let!(:account) { create :account, owners: [user] }
  let(:automation) { create(:automation, account: account) }

  let(:ctx) { { current_user: user } }

  let(:data) do
    {
      name: 'MoneyMoney',
      amount_in_cents: 800_00,
      starts_on: 1.week.from_now.to_date.iso8601,
      frequency: 'monthly',
      day_one: 4,
      active: true
    }
  end

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'edits the paycheck' do
      expect(automation.name).to_not eq data[:name]
      expect(automation.amount_in_cents).to_not eq data[:amount_in_cents]
      expect(automation.starts_on).to_not eq data[:starts_on]
      expect(automation.frequency).to_not eq data[:frequency]
      expect(automation.day_one).to_not eq data[:day_one]

      result = subject.resolve(id: automation.id, **data)
      expect(result.paycheck.id).to eq automation.id
      expect(automation.reload.name).to eq data[:name]
      expect(automation.amount_in_cents).to eq data[:amount_in_cents]
      expect(automation.starts_on).to eq Date.parse(data[:starts_on])
      expect(automation.frequency).to eq data[:frequency]
      expect(automation.day_one).to eq data[:day_one]
    end

    it 'returns errors if the creator has them' do
      result =
        subject.resolve(id: automation.id, **data.merge(amount_in_cents: 0))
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
      mutation editPaycheck($input: EditPaycheckInput!) {
        editPaycheck(input: $input) {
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
      mutation(
        query_string,
        variables: {
          input: data.merge(id: automation.id)
        },
        context: ctx
      )
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?
      expect(response.data['editPaycheck']['paycheck']['id']).to eq automation
           .id.to_s
      expect(response.data['editPaycheck']['errors']).to be_empty
    end
  end
end
