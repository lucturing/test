require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::AdminEditComment do
  let!(:admin) { create(:admin) }
  let!(:user) { create(:user) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:comment) do
    create(
      :comment,
      body: 'body',
      creator: user,
      asset_type: 'image',
      conversation: create(:conversation)
    )
  end

  let(:args) { { id: comment.id, asset_type: 'deleted' } }

  context 'admin is not signed in' do
    let(:ctx) { { current_admin: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(**args)).to eq OpenStruct.new(
           comment: nil,
           errors: []
         )
    end
  end

  context 'with a logged in admin' do
    it 'expects arguments' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { subject.resolve(**args) }.to_not raise_error
    end

    it 'returns an error if the comment cannot be found' do
      expect(
        subject.resolve(id: 39_483_948, asset_type: 'image')
      ).to eq OpenStruct.new(
           comment: nil,
           errors: [path: %w[attributes comment], message: 'could not be found']
         )
    end

    it 'updates the asset type with valid args provided' do
      res = subject.resolve(**args)
      expect(res.comment.asset_type).to eq 'deleted'
    end

    it 'appends the asset type and key' do
      comment.update(asset_type: 'upload_in_progress')
      subject.resolve(
        id: comment.id,
        asset: OpenStruct.new(key: 'abcsoeasyas123', type: 'image')
      )

      c = comment.reload
      expect(c.asset_key).to eq 'abcsoeasyas123'
      expect(c.asset_type).to eq 'image'
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminEditComment($input: AdminEditCommentInput!) {
          adminEditComment(input: $input) {
            comment {
              id
              asset {
                type
              }
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'comment type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              id: comment.id,
              assetType: 'deleted'
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminEditComment']['errors']).to eq []
        updated_comment = response.data['adminEditComment']['comment']
        expect(updated_comment).to eq(
          'id' => comment.id.to_s,
          'asset' => {
            'type' => 'deleted'
          }
        )
      end
    end
  end
end
