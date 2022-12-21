require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Teams do
  describe '#resolve' do
    let!(:account) { create(:account) }
    let!(:team) { account.team }
    let(:user) { account.users.first }
    let(:admin) { create(:admin) }
    let(:ctx) { { current_admin: admin } }
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
    let(:resolve) { subject.resolve(user_ids: [user.id]) }

    let!(:account2) { create(:account) }
    let!(:team2) { account2.team }
    let(:user2) { account2.users.first }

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

      it 'should return teams beloning to a user_id' do
        expect(resolve).to eq [team]
      end

      it 'should return an empty array if no teams are found' do
        expect(subject.resolve(user_ids: [999])).to eq []
      end

      context 'with multiple users' do
        it 'should return the teams' do
          expect(subject.resolve(user_ids: [user.id, user2.id])).to eq [
               team,
               team2
             ]
        end

        it 'should not return duplicate teams' do
          expect(subject.resolve(user_ids: [user.id, user.id])).to eq [team]
        end

        it 'should not return teams for users that do not exist' do
          expect(subject.resolve(user_ids: [user.id, 999])).to eq [team]
        end
      end
    end
  end
end
