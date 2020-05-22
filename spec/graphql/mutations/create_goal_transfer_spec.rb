require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateGoalTransfer do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:source) { create(:goal, creator: user, user_ids: [user.id]) }
  let(:target) { create(:goal, creator: user, user_ids: [user.id]) }

  describe '#resolve' do
    it 'expects arguments' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect {
        subject.resolve(source_goal_id: source.id)
      }.to raise_error ArgumentError
      expect {
        subject.resolve(source_goal_id: source.id, target_goal_id: target.id)
      }.to raise_error ArgumentError
      expect {
        subject.resolve(
          source_goal_id: source.id,
          target_goal_id: target.id,
          amount_in_cents: 100
        )
      }.to_not raise_error
    end

    describe 'error states' do
      it 'returns an error if there is no logged in user' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve(
            source_goal_id: source.id,
            target_goal_id: target.id,
            amount_in_cents: 100
          )
        ).to eq OpenStruct.new(
             source_goal: nil,
             target_goal: nil,
             network_transfer: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end

      it 'returns an error if the source goal cant be found' do
        expect(
          subject.resolve(
            source_goal_id: 100, target_goal_id: target.id, amount_in_cents: 100
          )
        ).to eq OpenStruct.new(
             source_goal: nil,
             target_goal: nil,
             network_transfer: nil,
             errors: [
               {
                 path: %w[attributes sourceGoalId],
                 message: 'could not be found'
               }
             ]
           )
      end

      it 'returns an error if the target goal cant be found' do
        expect(
          subject.resolve(
            source_goal_id: source.id, target_goal_id: 100, amount_in_cents: 100
          )
        ).to eq OpenStruct.new(
             source_goal: nil,
             target_goal: nil,
             network_transfer: nil,
             errors: [
               {
                 path: %w[attributes targetGoalId],
                 message: 'could not be found'
               }
             ]
           )
      end

      it 'returns an error if the amount is invalid' do
        expect(
          subject.resolve(
            source_goal_id: source.id,
            target_goal_id: target.id,
            amount_in_cents: 0
          )
        ).to eq OpenStruct.new(
             source_goal: nil,
             target_goal: nil,
             network_transfer: nil,
             errors: [
               {
                 path: %w[attributes amountInCents],
                 message: 'must be greater than 0'
               }
             ]
           )
      end

      it 'returns an error if the amount is nil' do
        expect(
          subject.resolve(
            source_goal_id: source.id,
            target_goal_id: target.id,
            amount_in_cents: nil
          )
        ).to eq OpenStruct.new(
             source_goal: nil,
             target_goal: nil,
             network_transfer: nil,
             errors: [
               {
                 path: %w[attributes amountInCents],
                 message: 'must be greater than 0'
               }
             ]
           )
      end

      it 'returns an error if the source amount is less than the transfer amount' do
        expect(
          subject.resolve(
            source_goal_id: source.id,
            target_goal_id: target.id,
            amount_in_cents: 50_000
          )
        ).to eq OpenStruct.new(
             source_goal: nil,
             target_goal: nil,
             network_transfer: nil,
             errors: [
               {
                 path: %w[attributes sourceGoalId],
                 message: 'has insufficient funds'
               }
             ]
           )
      end
    end

    describe 'valid arguments' do
      # source needs a balance
      let!(:source_starting_ledger_item) do
        source.goal_ledger_items.create(
          credit_amount_in_cents: 50_000,
          ending_balance_in_cents: 50_000,
          source: source
        )
      end

      it 'creates a network transfer with expected values' do
        response =
          subject.resolve(
            source_goal_id: source.id,
            target_goal_id: target.id,
            amount_in_cents: 10_000
          )
        expect(response.network_transfer.id).to_not be_nil
        expect(response.network_transfer.source).to eq source
        expect(response.network_transfer.target).to eq target
        expect(response.network_transfer.amount_in_cents).to eq 10_000
        expect(response.network_transfer.initiator).to eq user
      end

      it 'returns the source and target with updated balances' do
        response =
          subject.resolve(
            source_goal_id: source.id,
            target_goal_id: target.id,
            amount_in_cents: 10_000
          )
        expect(response.source_goal.balance_in_cents).to eq 40_000
        expect(response.target_goal.balance_in_cents).to eq 10_000
      end
    end
  end
end
