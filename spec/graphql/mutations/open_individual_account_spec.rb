require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::OpenIndividualAccount, :include_vault_client do
  let!(:user) { create(:user, :with_profile, :with_partner, :with_account) }
  let(:ctx) { { current_user: user } }
  let(:params) { { idempotency_key: '123abc' } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(**params)).to have_attributes(
          account_application: nil,
          errors: [{ path: %w[attributes user], message: 'must be signed in' }]
        )
      end
    end

    context 'with an authenticated user' do
      context 'user can open an individual account' do
        let!(:pa) { create :person_application, user: user }
        let!(:aa) do
          create :account_application,
                 person_application_ids: [pa.id],
                 account: user.accounts.first
        end

        it 'returns the expected response' do
          expect(subject.resolve(**params)).to have_attributes(
            account_application: AccountApplication.last,
            errors: []
          )
        end

        context 'idempotency key conflict' do
          let!(:idem_key) { create :idempotency_key, user: user }

          it 'returns the expected response' do
            expect(
              subject.resolve(idempotency_key: idem_key.key)
            ).to have_attributes(
              account_application: nil,
              errors: [
                {
                  message: 'opening is already in progress',
                  path: %w[attributes account]
                }
              ]
            )
          end
        end

        context 'user already has an open an individual account' do
          let!(:individual_account) do
            create(:account, owners: [user], account_type: 'individual')
          end

          it 'returns the expected response' do
            expect(subject.resolve(**params)).to have_attributes(
              account_application: nil,
              errors: [
                {
                  message:
                    'could not be opened, as an individual account already exists',
                  path: %w[attributes account]
                }
              ]
            )
          end
        end
      end
    end
  end

  describe 'integration' do
    let!(:pa) { create :person_application, user: user }
    let!(:aa) do
      create :account_application,
             person_application_ids: [pa.id],
             account: user.accounts.first
    end
    let(:gql_string) { <<-GRAPHQL }
      mutation openIndividualAccount($input: OpenIndividualAccountInput!) {
        openIndividualAccount(input: $input) {
          accountApplication { id }
          errors {
            path
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(
        gql_string,
        variables: {
          input: {
            idempotency_key: SecureRandom.hex
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      expect(response.data['openIndividualAccount']).to match(
        'accountApplication' => {
          'id' => AccountApplication.last.id.to_s
        },
        'errors' => []
      )
    end
  end
end
