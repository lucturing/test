require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Fees do
  let(:user) { create(:user) }
  let(:subject) do
    described_class.new(
      object: nil,
      context: {
        current_user: user
      },
      field: nil
    )
  end

  describe '#resolve' do
    it 'returns the expected response' do
      expect(subject.resolve).to match_array(
        [
          OpenStruct.new(id: 'wire_fee', amount_in_cents: 2000),
          OpenStruct.new(id: 'card_replacement_fee', amount_in_cents: 500),
          OpenStruct.new(id: 'check_issue_fee', amount_in_cents: 200),
          OpenStruct.new(id: 'premium_taxes_fee', amount_in_cents: 2000),
          OpenStruct.new(id: 'out_of_network_atm_fee', amount_in_cents: 250),
          OpenStruct.new(
            id: 'foreign_out_of_network_atm_fee',
            amount_in_cents: 250
          ),
          OpenStruct.new(
            id: 'foreign_transaction_fee_percent',
            amount_in_cents: 0.0275
          ),
          OpenStruct.new(
            id: 'astra_ach_credit_fee_percent',
            amount_in_cents: 0.0175
          )
        ]
      )
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query fees {
          fees {
            id
            amountInCents
            percentage
          }
        }
      GRAPHQL

    let(:response) do
      query(query_string, variables: {}, context: { current_user: user })
    end

    it 'should return the expected response' do
      r = response.data['fees']
      expect(r).to match_array(
        [
          { 'id' => 'wire_fee', 'amountInCents' => 2000, 'percentage' => nil },
          {
            'id' => 'card_replacement_fee',
            'amountInCents' => 500,
            'percentage' => nil
          },
          {
            'id' => 'check_issue_fee',
            'amountInCents' => 200,
            'percentage' => nil
          },
          {
            'id' => 'premium_taxes_fee',
            'amountInCents' => 2000,
            'percentage' => nil
          },
          {
            'id' => 'out_of_network_atm_fee',
            'amountInCents' => 250,
            'percentage' => nil
          },
          {
            'id' => 'foreign_out_of_network_atm_fee',
            'amountInCents' => 250,
            'percentage' => nil
          },
          {
            'id' => 'foreign_transaction_fee_percent',
            'amountInCents' => 0,
            'percentage' => 0.0275
          },
          {
            'id' => 'astra_ach_credit_fee_percent',
            'amountInCents' => 0,
            'percentage' => 0.0175
          }
        ]
      )
    end
  end
end
