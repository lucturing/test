require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateGoals do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) do
    {
      goals: [{
        nickname: 'My goal',
        goal_type: 'custom',
        target_amount_in_cents: 120000,
        target_date: 1.year.from_now.to_date,
        autosave: true,
        auto_amount_in_cents: 10000,
        auto_frequency: 'monthly',
        auto_start_date: 1.week.from_now.to_date,
        auto_day_one: 1
        }]
    }
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(args)).to eq OpenStruct.new(
        goals: [],
        errors: [{
          path: ['attributes', 'user'],
          message: 'must be signed in'
        }]
      )
    end
  end

  context 'with a logged in user' do
    it 'returns the expected goals when theyre valid and created' do
      resp = subject.resolve(args)
      expect(resp.goals).to_not be_empty
      expect(resp.errors).to be_empty
    end

    it 'returns formatted errors if theyre present' do
      data = args[:goals][0]
      data[:auto_day_one] = 0
      resp = subject.resolve(goals: [data])
      expect(resp.goals).to eq []
      expect(resp.errors).to eq [{ path: ['attributes', 'autoDayOne'], message: 'must be between 1 and 31' }]
    end
  end
end