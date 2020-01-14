require 'rails_helper'

describe Mutations::CreateMemo do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:source) { create(:tran, account: create(:account, user: user)) }
  let(:args) do
    {
      source_id: source.id,
      source_type: source.class.to_s,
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
    it 'creates the memo' do
      expect(source.memos.count).to eq 0
      expect{ subject.resolve(args) }.to change(Memo, :count).by(1)
      expect(source.reload.memos.count).to eq 1
    end

    it 'returns the memo' do
      response = subject.resolve(args)
      expect(response[:memo].class).to eq Memo
      expect(response[:memo].body).to eq args[:body]
    end
  end
end
