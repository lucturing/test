require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeleteGoal do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:goal) { create(:goal, account: account, users: [user], creator: user) }
  let(:unrelated_user) { create :user }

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
      goal.update(users: [unrelated_user])
      expect(subject.resolve(id: goal.id)).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes id], message: 'could not be found' }]
         )
    end

    it 'processes the archiver' do
      arch = Goals::Archiver.new(goal: goal, user: user)
      expect(arch).to receive(:process).and_call_original
      expect(Goals::Archiver).to receive(:new).with(
        goal: goal, user: user
      ).and_return arch
      expect(subject.resolve(id: goal.id)).to eq OpenStruct.new(
           ok: true, errors: []
         )
    end

    it 'returns a generic error if archiving failed' do
      expect_any_instance_of(Goals::Archiver).to receive(
        :process
      ).and_return false
      expect(subject.resolve(id: goal.id)).to eq OpenStruct.new(
           ok: false,
           errors: [
             { path: %w[attributes id], message: 'could not be destroyed' }
           ]
         )
    end
  end
end
