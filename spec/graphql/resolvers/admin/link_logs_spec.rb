require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::LinkLogs do
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:user_with_no_logs) { create(:user) }
  let!(:partner) { account.users.last }
  let!(:log) do
    create(
      :link_log,
      user_id: user.id,
      data: {
        expiration: '1-15-2022',
        link_token: 'abc123',
        request_id: 1337
      }
    )
  end

  let(:data) do
    { expiration: '1-15-2022', link_token: 'abc456', request_id: 90_210 }
  end

  let!(:partner_log) { create(:link_log, user_id: partner.id, data: data) }

  let(:admin) { create(:admin) }
  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end

  describe '#resolve' do
    context 'without an authentiated admin' do
      it 'returns an empty collection' do
        expect(
          described_class
            .new(object: nil, field: nil, context: {})
            .resolve(ids: [user.id])
        ).to eq OpenStruct.new(link_logs: [], page_count: 1)
      end
    end

    context 'with an authenticated admin' do
      it 'returns all plaid link logs associated with the user id' do
        expect(subject.resolve(ids: [user.id])).to eq OpenStruct.new(
             link_logs: [log],
             page_count: 1
           )
        expect(subject.resolve(ids: [partner.id])).to eq OpenStruct.new(
             link_logs: [partner_log],
             page_count: 1
           )
      end

      it 'returns all plaid link logs for both users when both ids are passed' do
        expect(subject.resolve(ids: [user.id, partner.id])).to eq OpenStruct
             .new(link_logs: [partner_log, log], page_count: 1)
      end

      it 'returns an empty collection for a user with no plaid link logs' do
        expect(subject.resolve(ids: [user_with_no_logs.id])).to eq OpenStruct
             .new(link_logs: [], page_count: 1)
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query adminLinkLogs($ids: [ID!]!) {
          adminLinkLogs(ids: $ids) {
            id
            linkLogs {
              id
              data
              fullName
            }
            pageCount
          }
        }
      GRAPHQL

    context 'link log type' do
      let(:response) do
        query(query_string, variables: { ids: [partner.id] }, context: context)
      end

      it 'should return the expected response' do
        expect(response.data['adminLinkLogs']['linkLogs']).to eq(
          [
            {
              'id' => partner_log.id.to_s,
              'data' => {
                'expiration' => '1-15-2022',
                'link_token' => 'abc456',
                'request_id' => 90_210
              },
              'fullName' => partner.name
            }
          ]
        )
      end
    end
  end
end
