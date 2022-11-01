require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditComment do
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

  let(:args) { { id: comment.id, body: 'This is my comment!' } }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(**args)).to eq OpenStruct.new(
           comment: nil,
           errors: []
         )
    end
  end

  context 'with valid arguments' do
    it 'edits the comment' do
      expect(comment.body).to_not eq args[:body]
      expect { subject.resolve(**args) }.to change(Comment, :count).by(0)
      expect(comment.reload.body).to eq args[:body]
    end

    it 'returns the comment' do
      response = subject.resolve(**args)
      expect(response[:comment].class).to eq Comment
      expect(response[:comment].id).to eq args[:id]
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation editComment($input: EditCommentInput!) {
          editComment(input: $input) {
            comment {
              id
              body
              asset {
                url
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

    context 'transaction type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              id: comment.id,
              body: '',
              asset: {
                type: 'deleted'
              }
            }
          },
          context: {
            current_user: user
          }
        )
      end

      it 'should return the expected response' do
        expect(comment.body).to_not eq 'changed name'
        expect(response.data['errors']).to eq nil
        expect(response.data['editComment']['comment']).to eq(
          'id' => comment.id.to_s,
          'body' => '',
          'asset' => {
            'url' => nil,
            'type' => 'deleted'
          }
        )
      end
    end
  end
end
