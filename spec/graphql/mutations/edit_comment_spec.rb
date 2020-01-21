require 'rails_helper'

describe Mutations::EditComment do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:comment) do
    create(
      :comment,
      body: 'body',
      source: create(
        :tran,
        account: create(
          :account,
          user: user
        )
      ),
      creator: user
     )
  end

  let(:args) do
    {
      id: comment.id,
      body: 'This is my comment!'
    }
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(args)).to eq OpenStruct.new(comment: nil, errors: [])
    end
  end

  context 'with valid arguments' do
    it 'edits the comment' do
      expect(comment.body).to_not eq args[:body]
      expect{ subject.resolve(args) }.to change(Comment, :count).by(0)
      expect(comment.reload.body).to eq args[:body]
    end

    it 'returns the comment' do
      response = subject.resolve(args)
      expect(response[:comment].class).to eq Comment
      expect(response[:comment].id).to eq args[:id]
    end
  end
end
