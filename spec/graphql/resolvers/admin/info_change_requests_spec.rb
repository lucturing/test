require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::InfoChangeRequests do
  let(:admin) { create(:admin) }
  let(:user) { create :user }

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        ctx.update(current_admin: nil)
        expect(subject.resolve).to have_attributes(
          info_change_requests: ::InfoChangeRequest.none,
          page_count: 0,
          page: 1,
          status: :submitted
        )
      end
    end

    context 'with an authenticated admin' do
      let!(:pending) { create :info_change_request, :pending, user: user }
      let!(:submitted) { create :info_change_request, :submitted, user: user }

      it 'returns all submitted change requests by default' do
        expect(subject.resolve).to have_attributes(
          info_change_requests: [submitted],
          page_count: 1,
          page: 1,
          status: :submitted
        )
      end
    end
  end

  describe 'integration' do
    let!(:change_request) do
      create :info_change_request,
             :approved,
             user: user,
             conversation: create(:conversation),
             assets: create_list(:asset, 1),
             approved_by: admin,
             approved_at: Time.current
    end

    let(:query_string) { <<-GRAPHQL }
      query adminInfoChangeRequests($status: String) {
        adminInfoChangeRequests(status: $status) {
          page
          status
          pageCount
          infoChangeRequests {
            id
            createdAt
            updatedAt
            completedOn
            status
            user { id }
            approvedBy { id }
            assets { id }
            conversation { id }
            streetAddress1
            streetAddress2
            city
            state
            zipcode
            mailingStreetAddress1
            mailingStreetAddress2
            mailingCity
            mailingState
            mailingZipcode
          }
        }
      }
    GRAPHQL

    let(:response) do
      query(query_string, variables: { status: 'approved' }, context: ctx)
    end

    it 'should return the expected response' do
      expect(
        response.data['adminInfoChangeRequests']['infoChangeRequests']
      ).to match(
        [
          'id' => change_request.id.to_s,
          'createdAt' => change_request.created_at.iso8601,
          'updatedAt' => change_request.updated_at.iso8601,
          'completedOn' => change_request.approved_at.to_date.iso8601,
          'status' => change_request.status,
          'user' => {
            'id' => change_request.user.id.to_s
          },
          'approvedBy' => {
            'id' => change_request.approved_by.id.to_s
          },
          'assets' => change_request.assets.map { |a| { 'id' => a.id.to_s } },
          'conversation' => {
            'id' => change_request.conversation.id.to_s
          },
          'streetAddress1' => change_request.street_address_1,
          'streetAddress2' => change_request.street_address_2,
          'city' => change_request.city,
          'state' => change_request.state,
          'zipcode' => change_request.zipcode,
          'mailingStreetAddress1' => change_request.mailing_street_address_1,
          'mailingStreetAddress2' => change_request.mailing_street_address_2,
          'mailingCity' => change_request.mailing_city,
          'mailingState' => change_request.mailing_state,
          'mailingZipcode' => change_request.mailing_zipcode
        ]
      )
    end
  end
end
