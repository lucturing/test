require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeleteGoal do
  let!(:user) { create(:user, :with_account) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:goal) { create(:goal, account: user.main_account, creator: user) }
  let(:unrelated_account) { create :account }

  describe 'resolve' do
    it 'expects an id' do
      expect { subject.resolve }.to raise_error ArgumentError
    end

    it 'returns an error if there is no logged in user' do
      expect(
        described_class
          .new(object: nil, context: {}, field: nil)
          .resolve(id: goal.id)
      ).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end

    it 'returns an error if the goal isnt for the signed in user' do
      goal.update(account: unrelated_account)
      expect(subject.resolve(id: goal.id)).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes id], message: 'could not be found' }]
         )
    end

    context 'processes the archiver' do
      it 'defaults to archive_type of hard' do
        arch = Goals::Archiver.new(goal: goal, user: user)
        expect(arch).to receive(:process).and_call_original
        expect(Goals::Archiver).to receive(:new).with(
          goal: goal,
          user: user,
          archive_type: 'hard'
        ).and_return arch
        expect(subject.resolve(id: goal.id)).to eq OpenStruct.new(
             ok: true,
             errors: []
           )
      end

      it 'soft archives' do
        arch = Goals::Archiver.new(goal: goal, user: user, archive_type: 'soft')
        expect(arch).to receive(:process).and_call_original
        expect(Goals::Archiver).to receive(:new).with(
          goal: goal,
          user: user,
          archive_type: 'soft'
        ).and_return arch
        expect(
          subject.resolve(id: goal.id, archive_type: 'soft')
        ).to eq OpenStruct.new(ok: true, errors: [])
      end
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
