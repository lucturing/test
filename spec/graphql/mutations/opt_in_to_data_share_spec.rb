require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::OptInToDataShare, :include_vault_client do
  let(:user) { create(:user, :with_partner, :with_account) }
  let(:ctx) { { current_user: user } }
  let(:params) { { partner: 'affirm' } }

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(**params)).to have_attributes(
          data_sharing_opt_in: nil,
          errors: [{ path: %w[attributes user], message: 'must be signed in' }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'returns the expected response if successful' do
        expect(subject.resolve(**params)).to have_attributes(
          data_sharing_opt_in: a_kind_of(DataSharingOptIn),
          errors: []
        )
      end

      context 'when an error occurs' do
        let(:affirm_create_response) do
          build :api_response, status: 500, body: { error: 'oh no' }
        end

        it 'returns an error response' do
          expect(subject.resolve(**params)).to have_attributes(
            data_sharing_opt_in: nil,
            errors: [
              {
                message:
                  'We were unable to share your data with Affirm at this time. Please try again later',
                path: %w[attributes dataSharingOptIn]
              }
            ]
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
      mutation optInToDataShare($input: OptInToDataShareInput!) {
        optInToDataShare(input: $input) {
          dataSharingOptIn {
            state
          }
          errors {
            path
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(gql_string, variables: { input: params }, context: ctx)
    end

    it 'should return the expected response' do
      expect(response.data['optInToDataShare']).to match(
        'dataSharingOptIn' => {
          'state' => 'NEEDS_CREATION'
        },
        'errors' => []
      )
    end
  end
end
