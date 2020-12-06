require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::ContentUpdates do
  let(:admin) { create(:admin) }
  let!(:cu1) { create(:content_update, app_version: 100, creator: admin) }
  let!(:cu2) { create(:content_update, app_version: 101, creator: admin) }
  let!(:cu3) { create(:content_update, app_version: 104, creator: admin) }
  let!(:cu4) { create(:content_update, app_version: 301, creator: admin) }
  let!(:cu5) { create(:content_update, app_version: 302, creator: admin) }
  let!(:cu6) { create(:content_update, app_version: 303, creator: admin) }

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
            .count
        ).to eq 0
      end
    end

    context 'with an authenticated admin' do
      it 'returns the expected content updates' do
        expect(subject.resolve.to_a).to eq [cu6, cu5, cu4, cu3, cu2, cu1]
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query adminContentUpdates {
          adminContentUpdates {
            id
            title
            body
            appVersion
            creator {
              id
              email
            }
          }
        }
      GRAPHQL
    end

    context 'adminContentUpdates type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        expect(response.data['adminContentUpdates'][0]).to eq(
          {
            'id' => cu6.id.to_s,
            'title' => cu6.title,
            'body' => cu6.body,
            'appVersion' => 303,
            'creator' => { 'id' => admin.id.to_s, 'email' => admin.email }
          }
        )
      end
    end
  end
end
