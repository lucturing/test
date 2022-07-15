require 'rails_helper'

describe Mutations::Admin::AdminEditCounterparty do
  include GraphQL::TestHelpers
  let(:counterparty) do
    create(:counterparty, creator: create(:user), risk_score: 'high')
  end
  let(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:risk_score) { 'low' }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(id: counterparty.id)).to eq OpenStruct.new(
             counterparty: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be logged in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      it 'returns an error response if the counterparty cannot be found' do
        expect(subject.resolve(id: nil)).to eq OpenStruct.new(
             counterparty: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'with a valid risk score update' do
        expect(counterparty.risk_score).to_not eq risk_score
        response = subject.resolve(id: counterparty.id, risk_score: risk_score)
        expect(response.counterparty.risk_score).to eq risk_score
      end

      it 'does not update with nil values' do
        expect_any_instance_of(Counterparty).to_not receive(:update_risk_score)
        subject.resolve(id: counterparty.id, risk_score: nil)
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation adminEditCounterparty($input: AdminEditCounterpartyInput!) {
        adminEditCounterparty(input: $input) {
          counterparty {
            id
            riskScore
            riskOverrider {
              id
            }
            riskUpdatedAt
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            id: counterparty.id,
            risk_score: risk_score
          }
        },
        context: {
          current_admin: admin
        }
      )
    end

    it 'should return the expected response' do
      Timecop.freeze do
        expect(response.data).to eq(
          {
            'adminEditCounterparty' => {
              'counterparty' => {
                'id' => counterparty.id.to_s,
                'riskScore' => 'low',
                'riskOverrider' => {
                  'id' => admin.id.to_s
                },
                'riskUpdatedAt' => Time.current.iso8601
              }
            }
          }
        )
      end
    end
  end
end
