require 'rails_helper'

describe Resolvers::Transactions do
  let(:user) { create(:user) }
  let(:account) { create(:account, user: user) }
  let!(:pending) { create(:pending_tran, account: account) }
  let!(:posted) { create(:posted_tran, account: account) }
  let!(:other_user) { create(:user) }
  let!(:other_user_account) { create(:account, user: other_user) }
  let!(:other_posted) { create(:posted_tran, account: other_user_account) }

  let(:context) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: context, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(described_class.new(object: nil, context: {}, field: nil).resolve.count).to eq 0
      end
    end

    context 'with an authenticated user' do
      it 'returns all transactions a user has' do
        expect(subject.resolve.to_a).to eq [pending.id, posted.id]
      end

    end
  end
end
