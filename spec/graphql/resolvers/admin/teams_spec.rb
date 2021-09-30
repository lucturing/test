require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Teams do
  describe '#resolve' do
    let!(:account) { create(:account) }
    let!(:team) do
      create :team, members: user.main_account.users, accounts: user.accounts
    end
    let(:user) { account.users.first }
    let(:admin) { create(:admin) }
    let(:ctx) { { current_admin: admin } }
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
    let(:resolve) { subject.resolve(id: user.id) }

    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an empty response' do
        expect(resolve).to eq ::Team.none
      end
    end

    context 'with an authenticated admin' do
      it 'requires arguments' do
        expect { subject.resolve }.to raise_error ArgumentError
        expect { resolve }.to_not raise_error
      end

      it 'should return the team with valid args' do
        r = resolve
        expect(r).to eq [team]
      end
    end
  end
end
