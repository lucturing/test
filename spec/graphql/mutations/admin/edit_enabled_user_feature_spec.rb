require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditEnabledUserFeature do
  let(:admin) { create(:admin) }
  let(:user) { create :user }

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:feature) { 'personal_account' }
  let!(:user_feature) { create :user_feature, name: feature }
  let(:resolve) do
    subject.resolve(user_id: user.id, feature: feature, enabled: true)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { { current_admin: nil } }

      it 'returns an error response' do
        ctx.update(current_admin: nil)
        expect(resolve).to eq OpenStruct.new(
             account: ::Account.none,
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end

    context 'with an authenticated admin' do
      it 'enables the user feature' do
        expect(user.enabled_user_features).to be_empty

        resolve

        expect(
          user.reload.enabled_user_features
        ).to contain_exactly user_feature
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminEditEnabledUserFeature($input: EditEnabledUserFeatureInput!) {
          adminEditEnabledUserFeature(input: $input) {
            user { 
              features
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    let(:response) do
      mutation(
        query_string,
        variables: {
          input: {
            user_id: user.id,
            feature: feature,
            enabled: true
          }
        },
        context: {
          current_admin: admin
        }
      )
    end

    it 'should return the expected response' do
      r = response.data['adminEditEnabledUserFeature']
      expect(r['user']['features']).to eq [feature]
      expect(r['errors']).to eq []
    end
  end
end
