require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::AttachAsset do
  let(:user) { create(:user) }
  let(:parent) { user.profile }
  let(:asset) { OpenStruct.new(key: '1234', type: 'image') }
  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  context 'when parent is a profile' do
    context 'profile has other attached asset' do
      let!(:preexisting) { create(:asset, creator: user, parent: parent) }

      it 'deletes old assets' do
        expect do
          subject.resolve(
            asset: asset,
            parent_type: Profile.name,
            parent_id: parent.id
          )
        end.to change { preexisting.reload.deleted_at }
          .from(nil)
          .to(a_kind_of(Time))
      end
    end
  end

  context 'when parent is a team' do
    let(:parent) { create(:team, members: [user]) }

    context 'team has other attached asset' do
      let!(:preexisting) { create(:asset, creator: user, parent: parent) }

      it 'deletes old assets' do
        expect do
          subject.resolve(
            asset: asset,
            parent_type: Team.name,
            parent_id: parent.id
          )
        end.to change { preexisting.reload.deleted_at }
          .from(nil)
          .to(a_kind_of(Time))
      end
    end
  end

  context 'when asset key or type is null' do
    it 'returns an error' do
      expect(
        subject.resolve(
          asset: OpenStruct.new,
          parent_type: Profile.name,
          parent_id: parent.id
        )
      ).to have_attributes(
        asset: nil,
        parent: nil,
        errors: [
          {
            path: %w[attributes asset],
            message: 'must define values for both key and type'
          }
        ]
      )
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
    mutation attachAsset($input: AttachAssetInput!) {
      attachAsset(input: $input) {
        asset {
          url
          type
        }
        parent {
          ... on Profile { id }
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
      allow(SecureFiles::UserUpload).to receive(:proxy_download_url).and_return(
        'proxy/dog.jpg'
      )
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
