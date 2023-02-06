require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditInfoChangeRequest do
  let(:admin) { create(:admin) }
  let(:user) { create(:user) }
  let(:ctx) { { current_admin: admin } }
  let(:address) { build :address }
  let!(:existing_req) do
    create(
      :info_change_request,
      user: user,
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
      apply_to: ['legal']
    )
  end

  let(:params) do
    {
      id: existing_req.id,
      street_address_1: '123 New Street ',
      street_address_2: 'Apt #345 ',
      city: 'Windchime ',
      state: 'FL',
      zipcode: '12345',
      apply_to: %w[legal mailing],
      status: 'denied'
    }
  end

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(**params)).to have_attributes(
          info_change_request: nil,
          errors: [{ path: %w[attributes admin], message: 'must be signed in' }]
        )
      end
    end

    context 'with an authenticated admin' do
      it 'returns the expected response if successful' do
        expect(subject.resolve(**params)).to have_attributes(
          info_change_request: a_kind_of(::InfoChangeRequest),
          errors: []
        )
      end

      context 'convo' do
        let(:params) do
          {
            id: existing_req.id,
            conversation_body: 'Hi i have questions',
            conversation_subject: 'Your request'
          }
        end

        it 'creates a new convo with the user' do
          expect { subject.resolve(**params) }.to(
            change { existing_req.reload.conversation }
              .from(nil)
              .to(a_kind_of(Conversation))
          )

          expect(existing_req.reload.conversation).to have_attributes(
            users: [user],
            subject: 'Your request'
          )

          expect(existing_req.conversation.comments.map(&:body)).to eq [
               'Hi i have questions'
             ]
        end
      end

      context 'approval' do
        let(:params) { { id: existing_req.id, status: 'approved' } }

        it 'updates the correct fields' do
          expect { subject.resolve(**params) }.to(
            change do
                [
                  existing_req.reload.status,
                  existing_req.approved_by,
                  existing_req.completed_on
                ]
              end
              .from(['pending', nil, nil])
              .to(['approved', a_kind_of(Admin), a_kind_of(Time)])
          )
        end
      end

      context 'invalid address' do
        let(:params) do
          {
            id: existing_req.id,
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

        it 'does not update existing record' do
          expect { subject.resolve(**params) }.to_not(
            change { existing_req.reload.attributes }
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
      mutation adminEditInfoChangeRequest($input: AdminEditInfoChangeRequestInput!) {
        adminEditInfoChangeRequest(input: $input) {
          infoChangeRequest { id }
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
      expect(response.data['adminEditInfoChangeRequest']).to match(
        'infoChangeRequest' => {
          'id' => ::InfoChangeRequest.last.id.to_s
        },
        'errors' => []
      )
    end
  end
end
