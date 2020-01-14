require 'rails_helper'

describe Mutations::EditMemo do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:memo) do
    create(
      :memo,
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
      id: memo.id,
      body: 'This is my memo!'
    }
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(args)).to eq OpenStruct.new(memo: nil, errors: [])
    end
  end

  context 'with valid arguments' do
    it 'edits the memo' do
      expect(memo.body).to_not eq args[:body]
      expect{ subject.resolve(args) }.to change(Memo, :count).by(0)
      expect(memo.reload.body).to eq args[:body]
    end

    it 'returns the memo' do
      response = subject.resolve(args)
      expect(response[:memo].class).to eq Memo
      expect(response[:memo].id).to eq args[:id]
    end
  end
end
