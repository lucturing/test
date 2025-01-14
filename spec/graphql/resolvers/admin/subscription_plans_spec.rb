require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::SubscriptionPlans do
  let(:admin) { create(:admin) }
  let(:context) { { current_admin: admin } }
  let!(:plans) do
    [
      create(:subscription_plan,
             active: true,
             amount_in_cents: 100_00,
             frequency: 'monthly',
             code: SubscriptionPlan::TIER_TWO_MONTHLY_KEY),
      create(:subscription_plan,
             active: true,
             amount_in_cents: 100_00,
             frequency: 'yearly',
             code: SubscriptionPlan::TIER_TWO_YEARLY_KEY),
      create(:subscription_plan,
             active: false,
             amount_in_cents: 100_00,
             frequency: 'yearly',
             code: SubscriptionPlan::TIER_TWO_MONTHLY_RESUB_KEY)
    ]
  end
  let(:subject) do
    described_class.new(object: nil, context:, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        r =
          described_class
          .new(object: nil, context: {}, field: nil)
          .resolve
        expect(r).to eq []
      end
    end

    context 'with an authenticated user' do
      it 'returns active subscription plans' do
        expect(subject.resolve).to contain_exactly(
          plans.first,
          plans.second
        )
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentAdmin' }
    let(:query_string) { <<-GRAPHQL }
      query adminSubscriptionPlans {
        adminSubscriptionPlans {
          id
        }
      }
    GRAPHQL

    context 'bill type' do
      let(:response) do
        query(
          query_string,
          variables: {},
          context:
        )
      end

      it 'should return the expected response' do
        puts response.inspect if response.errors.present?
        expect(response.data['adminSubscriptionPlans']).to eq(
          [
            { 'id' => plans.first.id.to_s },
            { 'id' => plans.second.id.to_s }
          ]
        )
      end
    end
  end
end
