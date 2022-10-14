require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::RemoveAsset do
  let(:user) { create(:user) }
  let(:parent) { user.profile }
  let!(:asset) { create(:asset, creator: user, parent: parent) }
  let(:ctx) { { current_user: user } }
  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'marks assets belonging to parent as deleted' do
      expect do
        subject.resolve(parent_type: parent.class.name, parent_id: parent.id)
      end.to(change { parent.reload.avatar }.from(a_kind_of(Asset)).to(nil))
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
    mutation removeAsset($input: RemoveAssetInput!) {
      removeAsset(input: $input) {
        parent {
          ... on Profile { id }
          ... on Team { id }
        }
        errors {
          path
          message
        }
      }
    }
    GRAPHQL

    let(:input) { { parent_id: parent.id, parent_type: Profile.name } }

    let(:response) do
      mutation(
        query_string,
        variables: {
          input: input
        },
        context: {
          current_user: user
        }
      )
    end

    before do
      allow(SecureFiles::UserUpload).to receive(
        :proxy_download_url
      ) { |file_key:| "proxy/#{file_key}" }
    end

    it 'should return the expected response', :aggregate_failures do
      expect { response }.to change { asset.reload.deleted? }
        .from(false)
        .to(true)
      expect(response.data).to eq(
        'removeAsset' => {
          'errors' => [],
          'parent' => {
            'id' => parent.id.to_s
          }
        }
      )
    end
  end
end
