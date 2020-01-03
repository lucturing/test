require 'rails_helper'

describe Resolvers::Accounts do
  let!(:user) { create(:user) }
  let(:context) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: context, field: nil) }
  let!(:account) { create(:account, user: user) }

  describe '#resolve' do

    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(described_class.new(object: nil, context: {}, field: nil).resolve.count).to eq 0
      end
    end

    context 'with an authenticated user' do
      it 'returns accounts a user has' do
        expect(subject.resolve.to_a).to eq [account]
      end

      context 'with a partner with an account also' do
        let(:partner) { create(:user) }
        let!(:relationship) { Relationship.create_couple(user: user, partner: partner) }
        let!(:partner_account) { create(:account, user: partner) }

        it 'returns both accounts' do
          expect(subject.resolve.to_a).to match_array [account, partner_account]
        end
      end
    end
  end
end
