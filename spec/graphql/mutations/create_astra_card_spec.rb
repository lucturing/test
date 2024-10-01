require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateAstraCard, :include_vault_client do
  let(:account) { user.accounts.first }
  let!(:user) { create :user, :registered_with_astra, :with_account }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:expiration) { (Date.today + 1.year).beginning_of_month }

  let(:args) do
    {
      tokenized_card_number: 'tkn_1234567890',
      tokenized_cvv: 'tkn_0987654321',
      expiry_month: expiration.month,
      expiry_year: expiration.year,
      first_name: 'John',
      last_name: 'Doe',
      street_line_1: '123 Main St',
      street_line_2: 'Apt 1',
      city: 'Anytown',
      state: 'NY',
      zip_code: '12345'
    }
  end

  describe '#resolve' do
    context 'user is not signed in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(**args)).to eq OpenStruct.new(
          counterparty: nil,
          errors: [
            { path: %w[attributes user], message: 'must be signed in' }
          ]
        )
      end
    end

    context 'with a logged in user' do
      it 'returns the expected counterparty if valid and persisted',
         :aggregate_failures do
        resp = subject.resolve(**args)
        expect(resp.counterparty).to have_attributes(
          id: a_kind_of(Integer),
          tokenized_card_number: 'tkn_1234567890',
          tokenized_card_security_code: 'tkn_0987654321'
        )
        expect(resp.errors).to be_empty
      end

      it 'returns formatted errors if present' do
        user.update!(
          astra_access_token: nil,
          astra_access_token_expires_at: nil,
          astra_id: nil,
          astra_refresh_token: nil,
          astra_refresh_token_expires_at: nil,
          astra_user_intent_id: nil
        )
        expect(subject.resolve(**args)).to eq OpenStruct.new(
          counterparty: nil,
          errors: [
            {
              path: %w[attributes message],
              message: 'User has not authorized with Astra'
            }
          ]
        )
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createAstraCard($input: CreateAstraCardInput!) {
        createAstraCard(input: $input) {
          counterparty {
            id
          }
          errors {
            path
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(mutation_string, variables: { input: args }, context: ctx)
    end

    it 'should return the expected response' do
      puts response.inspect if response.errors.present?

      expect(response.data).to match(
        'createAstraCard' => {
          'counterparty' => {
            'id' => Counterparty.last.id.to_s
          },
          'errors' => []
        }
      )
    end
  end
end
