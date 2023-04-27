require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::ExpungeUserData do
  let!(:user) { create :user }
  let!(:invitation) do
    create :invitation,
           sender: create(:user),
           phone_number: '1111111111',
           email: user.email
  end
  let(:admin) { create :admin }
  let(:ctx) { { current_admin: admin } }
  let(:params) { { email: 'an@email.co' } }

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  before { allow(Heimdall::User).to receive(:update) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(**params)).to have_attributes(
          ok: false,
          errors: [{ path: %w[attributes admin], message: 'must be signed in' }]
        )
      end
    end

    context 'with an authenticated admin' do
      it 'returns the expected response if successful' do
        expect(subject.resolve(**params)).to have_attributes(
          ok: true,
          errors: []
        )
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
      mutation adminExpungeUserData($input: AdminExpungeUserDataInput!) {
        adminExpungeUserData(input: $input) {
          ok
          results {
            ... on AdminUser {
              id
              __typename
            }
            ... on Invitation {
              id
              __typename
            }
          }
          errors {
            path
            message
          }
        }
      }
    GRAPHQL

    let(:params) { { email: user.email } }

    let(:response) do
      mutation(gql_string, variables: { input: params }, context: ctx)
    end

    it 'should return the expected response' do
      expect(response.data['adminExpungeUserData']).to match(
        'ok' => true,
        'results' => [
          { '__typename' => 'AdminUser', 'id' => user.id.to_s },
          { '__typename' => 'Invitation', 'id' => invitation.id.to_s }
        ],
        'errors' => []
      )
    end
  end
end
