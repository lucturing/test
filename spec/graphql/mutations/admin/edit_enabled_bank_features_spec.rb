require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditEnabledBankFeatures do
  let(:admin) { create(:admin) }
  let(:account) do
    create(
      :account,
      enabled_bank_features: %w[billpay_ach check_issue wires mrdc]
    )
  end

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:feature) { 'mrdc' }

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
      let(:toggler) do
        Accounts::FeatureGate::Toggler.new(account: account, feature: feature)
      end

      it 'removes the banking feature if the feature is currently enabled' do
        expect(resolve).to eq OpenStruct.new(account: account, errors: [])
        expect(account.reload.enabled_bank_features).to eq %w[
             billpay_ach
             check_issue
             wires
           ]
      end

      it 'adds the banking feature if the feature is not currently enabled' do
        account.update(enabled_bank_features: %w[billpay_ach check_issue wires])
        expect(resolve).to eq OpenStruct.new(account: account, errors: [])
        expect(account.reload.enabled_bank_features).to eq %w[
             billpay_ach
             check_issue
             wires
             mrdc
           ]
      end

      it 'calls the Accounts::FeatureGate::Toggler service' do
        expect(toggler).to receive(:process)
        expect(Accounts::FeatureGate::Toggler).to receive(:new).with(
          account: account,
          feature: feature
        ).and_return toggler
        resolve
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
