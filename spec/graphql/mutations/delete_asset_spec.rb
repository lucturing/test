require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeleteAsset do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:tx) { create(:tran, account: account) }
  let(:asset) { Asset.create(key: '1234', parent: tx, creator: user) }

  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  before do
    allow_any_instance_of(ShortIo::Shortener).to receive(:short_url).and_return(
      'https://www.askzeta.com'
    )
    asset
  end

  context 'without a logged in user' do
    it 'returns an error' do
      expect(
        described_class
          .new(object: nil, context: {}, field: nil)
          .resolve(id: asset.id)
      ).to eq OpenStruct.new(
           parent: nil,
           ok: false,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  context 'with a logged in user' do
    it 'returns an error if the asset cant be found' do
      expect(subject.resolve(id: '1234')).to eq OpenStruct.new(
           parent: nil,
           ok: false,
           errors: [
             {
               path: %w[attributes id],
               message: 'That asset could not be found'
             }
           ]
         )
    end

    it 'returns an error if the asset cant be deleted by this user' do
      expect_any_instance_of(Asset).to receive(:can_be_deleted_by?).with(
        user
      ).and_return false
      expect(subject.resolve(id: asset.id)).to eq OpenStruct.new(
           parent: nil,
           ok: false,
           errors: [
             {
               path: %w[attributes id],
               message: 'You do not have permission to delete that.'
             }
           ]
         )
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      mutation deleteAsset($input: DeleteAssetInput!) {
        deleteAsset(input: $input) {
          parent {
            ... on Transaction {
              id
            }
          }
          errors {
            path
            message
          }
          ok
        }
      }
      GRAPHQL

    let(:input) { { id: asset.id } }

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

    it 'should return the expected response' do
      puts response.inspect
      expect(response.data).to eq(
        'deleteAsset' => {
          'parent' => {
            'id' => tx.id.to_s
          },
          'errors' => [],
          'ok' => true
        }
      )
    end
  end
end
