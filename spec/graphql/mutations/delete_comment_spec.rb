require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeleteComment do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:comment) do
    create(
      :comment,
      body: 'body',
      creator: user,
      conversation: create(:conversation)
     )
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve(id: comment.id)).to eq OpenStruct.new(
        errors: [{
          path: ['attributes', 'user'],
          message: 'must be signed in'
        }]
      )
    end
  end

  context 'with valid arguments' do
    it 'delets the comment if the user authored it' do
      expect(comment.deleted_at).to eq nil
      expect{ subject.resolve(id: comment.id) }.to change(Comment, :count).by(0)
      expect(comment.reload.deleted_at).to_not eq nil
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        mutation deleteComment($input: DeleteCommentInput!) {
          deleteComment(input: $input) {
            errors {
              path
              message
            }
          }
        }
      GRAPHQL
    end

    context 'transaction type' do
      let(:response) do
        mutation(
          query_string,
          variables: { input: { id: comment.id } },
          context: { current_user: user }
        )
      end

      it 'should return the expected response' do
        expect(response.data['errors']).to eq nil
      end
    end
  end
end
