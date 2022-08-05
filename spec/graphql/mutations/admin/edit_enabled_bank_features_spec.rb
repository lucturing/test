require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditEnabledBankFeatures do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:feature) { 'mrdc' }
  let(:bank_feature) { account.bank_features.find_by(name: feature) }
  let(:resolve) { subject.resolve(account_id: account.id, feature: feature) }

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
      it 'updates the account feature' do
        expect(bank_feature.active?).to eq true
        resolve
        expect(bank_feature.reload.active?).to eq false
        expect(bank_feature.admin_overrider_id).to eq admin.id
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminEditEnabledBankFeatures($input: EditEnabledBankFeaturesInput!) {
          adminEditEnabledBankFeatures(input: $input) {
            account { 
              enabledBankFeatures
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
            account_id: account.id,
            feature: feature
          }
        },
        context: {
          current_admin: admin
        }
      )
    end

    it 'should return the expected response' do
      r = response.data['adminEditEnabledBankFeatures']
      expect(r['account']['enabledBankFeatures']).to eq account.reload
           .enabled_bank_features
      expect(r['errors']).to eq []
    end
  end
end
