require 'rails_helper'

describe Resolvers::Transaction do
  let(:user) { create(:user) }
  let!(:posted) { create(:posted_tran, account: create(:account, user: user)) }
  let!(:other_posted) { create(:posted_tran) }

  let(:context) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: context, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(
            object: nil,
            context: {},
            field: nil
          ).resolve(id: posted.id)
        ).to eq Tran.none
      end
    end

    context 'with an authenticated user' do
      it 'expects an id' do
        expect{ subject.resolve }.to raise_error ArgumentError
      end

      it 'returns returns a specific transaction the user can see' do
        expect(subject.resolve(id: posted.id)).to eq posted
      end

      it 'returns nil if the user doesnt own the transaction' do
        expect(subject.resolve(id: other_posted.id)).to eq nil
      end

      it 'returns nil if the transaction doesnt exist' do
        expect(subject.resolve(id: 1234)).to eq nil
      end
    end
  end
end
