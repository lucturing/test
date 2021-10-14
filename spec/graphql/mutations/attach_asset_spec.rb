require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::AttachAsset do
  let(:user) { create(:user) }
  let(:parent) { user.profile }

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
    mutation attachAsset($input: AttachAssetInput!) {
      attachAsset(input: $input) {
        asset {
          url
          type
        }
        parent {
          id  
        }
        errors {
          path
          message
        }
      }
    }
    GRAPHQL

    let(:input) do
      {
        parent_id: parent.id,
        parent_type: parent.class.to_s,
        asset: {
          key: 'dog.jpg',
          type: 'image'
        }
      }
    end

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
      expect { response }.to change(Asset, :count).by(1)

      expect(response.data).to eq(
        'attachAsset' => {
          'asset' => {
            'type' => 'image',
            'url' => 'proxy/dog.jpg'
          },
          'errors' => [],
          'parent' => {
            'id' => parent.id.to_s
          }
        }
      )
    end
  end
end
