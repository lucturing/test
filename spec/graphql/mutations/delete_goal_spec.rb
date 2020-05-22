require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeleteGoal do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:goal) { create(:goal, user_ids: [user.id], creator: user) }

  describe 'resolve' do
    it 'expects an id' do
      expect { subject.resolve }.to raise_error ArgumentError
    end

    it 'returns an error if there is no logged in user' do
      expect(
        described_class.new(object: nil, context: {}, field: nil).resolve(
          id: goal.id
        )
      ).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end

    it 'returns an error if the goal isnt for the signed in user' do
      goal.update(user_ids: [100])
      expect(subject.resolve(id: goal.id)).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes id], message: 'could not be found' }]
         )
    end

    it 'successfully archives the goal if valid' do
      expect(goal.archived_at).to eq nil
      expect(goal.archiver_id).to eq nil
      expect(subject.resolve(id: goal.id)).to eq OpenStruct.new(
           ok: true, errors: []
         )
      goal.reload
      expect(goal.archived_at).to_not eq nil
      expect(goal.archiver_id).to eq user.id
    end

    it 'returns a generic error if archiving failed' do
      expect_any_instance_of(Goal).to receive(:archive!).and_return false
      expect(subject.resolve(id: goal.id)).to eq OpenStruct.new(
           ok: false,
           errors: [
             { path: %w[attributes id], message: 'could not be destroyed' }
           ]
         )
    end
  end
end
