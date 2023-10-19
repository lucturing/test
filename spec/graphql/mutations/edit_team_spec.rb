require 'rails_helper'

describe Mutations::EditTeam do
  let(:user) { create(:user) }
  let(:team) { create(:team, members: [user]) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(id: team.id, name: 'Test')).to eq OpenStruct.new(
             team: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the team cant be found' do
        expect(subject.resolve(id: 123, name: 'Test')).to eq OpenStruct.new(
             team: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'updates the name' do
        expect(team.name).to_not eq 'Test'
        subject.resolve(id: team.id, name: 'Test')
        expect(team.reload.name).to eq 'Test'
      end

      it 'updates the balance preference' do
        expect {
          subject.resolve(id: team.id, balance_preference: 'available_to_spend')
        }.to change { team.reload.team_memberships.first.balance_preference }
          .from('balance')
          .to('available_to_spend')
      end
    end
  end
end
