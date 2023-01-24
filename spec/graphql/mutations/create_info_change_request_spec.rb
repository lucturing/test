require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateInfoChangeRequest do
  let(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:address) { build :address }
  let(:params) do
    {
      street_address_1: address.street_line_1,
      street_address_2: address.street_line_2,
      city: address.city,
      state: address.state,
      zipcode: address.postal_code,
      mailing_street_address_1: address.street_line_1,
      mailing_street_address_2: address.street_line_2,
      mailing_city: address.city,
      mailing_state: address.state,
      mailing_zipcode: address.postal_code,
      apply_to: %w[legal mailing]
    }
  end

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(**params)).to have_attributes(
          info_change_request: nil,
          errors: [{ path: %w[attributes user], message: 'must be signed in' }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'returns the expected response if successful' do
        expect(subject.resolve(**params)).to have_attributes(
          info_change_request: a_kind_of(::InfoChangeRequest),
          errors: []
        )
      end

      it 'creates a new record' do
        expect { subject.resolve(**params) }.to(
          change { ::InfoChangeRequest.count }.by(1)
        )
        expect(
          user.reload.info_change_requests.most_recent_incomplete
        ).to have_attributes(status: 'pending', **params)
      end

      context 'invalid address' do
        let(:params) do
          {
            mailing_city: '123!@#',
            mailing_state: 'New York',
            mailing_street_address_1: '@_@',
            mailing_street_address_2: '🚀',
            mailing_zipcode: '12'
          }
        end

        it 'returns error response' do
          expect(subject.resolve(**params)).to have_attributes(
            info_change_request: nil,
            errors: [
              {
                message:
                  'Your mailing street address contains unpermitted characters.',
                path: %w[attributes mailingStreetAddress1]
              },
              {
                message:
                  'Your mailing street address contains unpermitted characters.',
                path: %w[attributes mailingStreetAddress2]
              },
              {
                message:
                  'Your mailing city name contains unpermitted characters.',
                path: %w[attributes mailingCity]
              },
              {
                message:
                  'Your mailing state abbreviation has an invalid format.',
                path: %w[attributes mailingState]
              },
              {
                message: 'Your mailing zip code has an invalid format.',
                path: %w[attributes mailingZipcode]
              }
            ]
          )
        end

        it 'does not create a new record' do
          expect { subject.resolve(**params) }.to_not(
            change { ::InfoChangeRequest.count }
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
      mutation createInfoChangeRequest($input: CreateInfoChangeRequestInput!) {
        createInfoChangeRequest(input: $input) {
          infoChangeRequest { id, applyTo }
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
      expect(response.data['createInfoChangeRequest']).to match(
        'infoChangeRequest' => {
          'id' => ::InfoChangeRequest.last.id.to_s,
          'applyTo' => %w[legal mailing]
        },
        'errors' => []
      )
    end
  end
end
