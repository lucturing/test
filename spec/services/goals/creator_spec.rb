require 'rails_helper'

RSpec.describe Goals::Creator do
  let!(:user) { create(:user) }
  let(:data) do
    {
      nickname: 'My goal',
      goal_type: 'custom',
      target_amount_in_cents: 120_000,
      target_date: 1.year.from_now.to_date,
      autosave: true,
      auto_amount_in_cents: 10_000,
      auto_frequency: 'semi_yearly',
      auto_start_date: 1.week.from_now.to_date,
      auto_day_one: 1,
      auto_month_one: 1,
      auto_day_two: 1,
      auto_month_two: 6
    }
  end

  describe '#new' do
    it 'expects two arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(user: user) }.to raise_error ArgumentError
      expect { described_class.new(user: user, data: {}) }.to_not raise_error
    end

    it 'instantiates a new goal with expected attributes' do
      creator = described_class.new(user: user, data: data)
      data.map { |key, value| expect(creator.goal.send(key)).to eq value }
      expect(creator.goal.user_ids).to eq [user.id.to_s]
      expect(creator.goal.creator_id).to eq user.id
    end

    it 'safely handles string dates' do
      orig_target = data[:target_date]
      orig_start = data[:auto_start_date]
      data[:target_date] = orig_target.strftime('%Y-%m-%d')
      data[:auto_start_date] = orig_start.strftime('%Y-%m-%d')
      creator = described_class.new(user: user, data: data)
      data.map do |key, value|
        if key == :target_date
          expect(creator.goal.send(key)).to eq orig_target
        elsif key == :auto_start_date
          expect(creator.goal.send(key)).to eq orig_start
        else
          expect(creator.goal.send(key)).to eq value
        end
      end
      expect(creator.goal.user_ids).to eq [user.id.to_s]
      expect(creator.goal.creator_id).to eq user.id
    end

    it 'downcases the auto_frequency name' do
      data[:auto_frequency] = 'YEARLY'
      creator = described_class.new(user: user, data: data)
      expect(creator.goal.auto_frequency).to eq 'yearly'
    end

    it 'defaults the auto start date to now if autosave is true but auto start date is nil' do
      data[:auto_start_date] = nil
      Timecop.freeze do
        creator = described_class.new(user: user, data: data)
        expect(creator.goal.auto_start_date).to eq Time.now.utc.to_date
      end
    end
  end

  describe '#create' do
    it 'validates the built goal' do
      creator = described_class.new(user: user, data: data)
      expect(creator).to receive(:validate_autosave)
      creator.create
    end

    it 'creates the goal if there are no validation errors' do
      creator = described_class.new(user: user, data: data)
      expect(creator).to receive(:validate_autosave).and_return true
      expect(creator.goal).to receive(:save)
      creator.create
    end

    it 'doesnt create the goal if there are validation errors' do
      data[:auto_day_one] = 0
      creator = described_class.new(user: user, data: data)
      expect(creator.goal).to_not receive(:save)
      creator.create
    end

    it 'appends model errors to the errors attr if present' do
      data[:nickname] = nil
      creator = described_class.new(user: user, data: data)
      creator.create
      expect(creator.goal.persisted?).to eq false
      expect(creator.errors).to match_array [
                    { field: 'nickname', error: "can't be blank" }
                  ]
    end
  end

  describe '#validate_autosave' do
    it 'returns nil if the goal isnt autosaved' do
      data[:autosave] = false
      creator = described_class.new(user: user, data: data)
      expect(creator.validate_autosave).to eq nil
      expect(creator.errors).to eq []
    end

    %w[weekly every_other_week].map do |freq|
      context "#{freq} goal day range" do
        let(:data) do
          {
            nickname: 'My goal',
            goal_type: 'custom',
            target_amount_in_cents: 120_000,
            target_date: 1.year.from_now.to_date,
            autosave: true,
            auto_amount_in_cents: 10_000,
            auto_frequency: freq,
            auto_start_date: 1.week.from_now.to_date,
            auto_day_one: 1
          }
        end

        it 'records an error if the day is above range' do
          data[:auto_day_one] = 8
          creator = described_class.new(user: user, data: data)
          creator.validate_autosave
          expect(creator.errors).to eq [
               { field: 'auto_day_one', error: 'must be between 1 and 7' }
             ]
        end

        it 'records an error if the day is 0' do
          data[:auto_day_one] = 0
          creator = described_class.new(user: user, data: data)
          creator.validate_autosave
          expect(creator.errors).to eq [
               { field: 'auto_day_one', error: 'must be between 1 and 7' }
             ]
        end

        it 'doesnt raise an error if auto_day_one is 5' do
          data[:auto_day_one] = 5
          creator = described_class.new(user: user, data: data)
          creator.validate_autosave
          expect(creator.errors).to eq []
        end
      end
    end

    %w[monthly semi_monthly yearly semi_yearly].map do |freq|
      context "#{freq} goal day range" do
        let(:data) do
          {
            nickname: 'My goal',
            goal_type: 'custom',
            target_amount_in_cents: 120_000,
            target_date: 1.year.from_now.to_date,
            autosave: true,
            auto_amount_in_cents: 10_000,
            auto_frequency: freq,
            auto_start_date: 1.week.from_now.to_date,
            auto_day_one: 1,
            auto_month_one: 1,
            auto_day_two: 15,
            auto_month_two: 6
          }
        end

        it 'records an error if the day is above range' do
          data[:auto_day_one] = 32
          creator = described_class.new(user: user, data: data)
          creator.validate_autosave
          expect(creator.errors).to eq [
               { field: 'auto_day_one', error: 'must be between 1 and 31' }
             ]
        end

        it 'records an error if the day is 0' do
          data[:auto_day_one] = 0
          creator = described_class.new(user: user, data: data)
          creator.validate_autosave
          expect(creator.errors).to eq [
               { field: 'auto_day_one', error: 'must be between 1 and 31' }
             ]
        end

        it 'doesnt raise an error if auto_day_one is 5' do
          data[:auto_day_one] = 5
          creator = described_class.new(user: user, data: data)
          creator.validate_autosave
          expect(creator.errors).to eq []
        end
      end
    end

    context 'semi_monthly goal' do
      let(:data) do
        {
          nickname: 'My goal',
          goal_type: 'custom',
          target_amount_in_cents: 120_000,
          target_date: 1.year.from_now.to_date,
          autosave: true,
          auto_amount_in_cents: 10_000,
          auto_frequency: 'semi_monthly',
          auto_start_date: 1.week.from_now.to_date,
          auto_day_one: 1
        }
      end

      it 'records an error if auto_day_two is out of bounds' do
        data[:auto_day_two] = nil
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_day_two', error: 'must be present' }]
        data[:auto_day_two] = 0
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_day_two', error: 'must be between 1 and 31' }]
        data[:auto_day_two] = 32
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_day_two', error: 'must be between 1 and 31' }]
        data[:auto_day_two] = 5
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq []
      end
    end

    context 'semi_yearly goal' do
      let(:data) do
        {
          nickname: 'My goal',
          goal_type: 'custom',
          target_amount_in_cents: 120_000,
          target_date: 1.year.from_now.to_date,
          autosave: true,
          auto_amount_in_cents: 10_000,
          auto_frequency: 'semi_yearly',
          auto_start_date: 1.week.from_now.to_date,
          auto_day_one: 1
        }
      end

      it 'records an error if auto_day_two is out of bounds' do
        data[:auto_day_two] = nil
        data[:auto_month_one] = 1
        data[:auto_month_two] = 6
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_day_two', error: 'must be present' }]
        data[:auto_day_two] = 0
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_day_two', error: 'must be between 1 and 31' }]
        data[:auto_day_two] = 32
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_day_two', error: 'must be between 1 and 31' }]
        data[:auto_day_two] = 5

        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq []
      end

      it 'records an error if auto_month_one is out of bounds' do
        data[:auto_month_one] = nil
        data[:auto_month_two] = 6
        data[:auto_day_two] = 1
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_month_one', error: 'must be present' }]
        data[:auto_month_one] = 0
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_month_one', error: 'must be between 1 and 12' }]
        data[:auto_month_one] = 13
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_month_one', error: 'must be between 1 and 12' }]
        data[:auto_month_one] = 1

        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq []
      end

      it 'records an error if auto_month_two is out of bounds' do
        data[:auto_month_two] = nil
        data[:auto_day_two] = 1
        data[:auto_month_one] = 1
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_month_two', error: 'must be present' }]
        data[:auto_month_two] = 0
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_month_two', error: 'must be between 1 and 12' }]
        data[:auto_month_two] = 13
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_month_two', error: 'must be between 1 and 12' }]
        data[:auto_month_two] = 1
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq []
      end
    end

    context 'yearly goal' do
      let(:data) do
        {
          nickname: 'My goal',
          goal_type: 'custom',
          target_amount_in_cents: 120_000,
          target_date: 1.year.from_now.to_date,
          autosave: true,
          auto_amount_in_cents: 10_000,
          auto_frequency: 'yearly',
          auto_start_date: 1.week.from_now.to_date,
          auto_day_one: 1
        }
      end

      it 'records an error if auto_month_one is out of bounds' do
        data[:auto_month_one] = nil
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_month_one', error: 'must be present' }]
        data[:auto_month_one] = 0
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_month_one', error: 'must be between 1 and 12' }]
        data[:auto_month_one] = 13
        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq [{ field: 'auto_month_one', error: 'must be between 1 and 12' }]
        data[:auto_month_one] = 1

        expect(
          described_class.new(user: user, data: data).validate_autosave.errors
        ).to eq []
      end
    end
  end
end
