require 'rails_helper'

RSpec.describe ScheduledTransfers::Creator do
  let(:to) { create(:account) }
  let!(:user) { to.users.first }
  let(:from) { create(:counterparty, creator: user) }
  let(:data) do
    {
      amount_in_cents: 10_000,
      frequency: 'semi_yearly',
      day_one: 1,
      month_one: 1,
      day_two: 1,
      month_two: 6,
      from_id: from.id,
      from_type: from.class.to_s,
      to_id: to.id,
      to_type: to.class.to_s
    }
  end

  describe '#new' do
    it 'expects two arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(user: user) }.to raise_error ArgumentError
      expect { described_class.new(user: user, data: {}) }.to_not raise_error
    end

    it 'instantiates a new scheduled transfer with expected attributes' do
      creator = described_class.new(user: user, data: data)
      data.map do |key, value|
        expect(creator.scheduled_transfer.send(key)).to eq value
      end
      expect(creator.scheduled_transfer.creator_id).to eq user.id
    end

    it 'downcases the frequency name' do
      data[:frequency] = 'YEARLY'
      creator = described_class.new(user: user, data: data)
      expect(creator.scheduled_transfer.frequency).to eq 'yearly'
    end
  end

  describe '#create' do
    it 'validates the built scheduled_transfer' do
      creator = described_class.new(user: user, data: data)
      expect(creator).to receive(:validate_schedule)
      creator.create
    end

    it 'creates the scheduled_transfer if there are no validation errors' do
      creator = described_class.new(user: user, data: data)
      expect(creator).to receive(:validate_schedule).and_return true
      expect(creator.scheduled_transfer).to receive(:save)
      creator.create
    end

    it 'doesnt create the scheduled_transfer if there are validation errors' do
      data[:day_one] = 0
      creator = described_class.new(user: user, data: data)
      expect(creator.scheduled_transfer).to_not receive(:save)
      creator.create
    end

    it 'appends model errors to the errors attr if present' do
      data[:amount_in_cents] = nil
      creator = described_class.new(user: user, data: data)
      creator.create
      expect(creator.scheduled_transfer.persisted?).to eq false
      binding.pry
      expect(creator.errors).to match_array [
                    { field: 'amountInCents', error: "can't be blank" }
                  ]
    end
  end

  describe '#validate_schedule' do
    %w[weekly every_other_week].map do |freq|
      context "#{freq} scheduled_transfer day range" do
        let(:data) { { amount_in_cents: 10_000, frequency: freq, day_one: 1 } }

        it 'records an error if the day is above range' do
          data[:day_one] = 8
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq [
               { field: 'day_one', error: 'must be between 1 and 7' }
             ]
        end

        it 'records an error if the day is 0' do
          data[:day_one] = 0
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq [
               { field: 'day_one', error: 'must be between 1 and 7' }
             ]
        end

        it 'doesnt raise an error if day_one is 5' do
          data[:day_one] = 5
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq []
        end
      end
    end

    %w[monthly semi_monthly yearly semi_yearly].map do |freq|
      context "#{freq} scheduled_transfer day range" do
        let(:data) do
          {
            amount_in_cents: 10_000,
            frequency: freq,
            day_one: 1,
            month_one: 1,
            day_two: 15,
            month_two: 6
          }
        end

        it 'records an error if the day is above range' do
          data[:day_one] = 32
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq [
               { field: 'day_one', error: 'must be between 1 and 31' }
             ]
        end

        it 'records an error if the day is 0' do
          data[:day_one] = 0
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq [
               { field: 'day_one', error: 'must be between 1 and 31' }
             ]
        end

        it 'doesnt raise an error if day_one is 5' do
          data[:day_one] = 5
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq []
        end
      end
    end

    context 'semi_monthly scheduled_transfer' do
      let(:data) do
        { amount_in_cents: 10_000, frequency: 'semi_monthly', day_one: 1 }
      end

      it 'records an error if day_two is out of bounds' do
        data[:day_two] = nil
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'day_two', error: 'must be present' }]
        data[:day_two] = 0
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'day_two', error: 'must be between 1 and 31' }]
        data[:day_two] = 32
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'day_two', error: 'must be between 1 and 31' }]
        data[:day_two] = 5
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq []
      end
    end

    context 'semi_yearly scheduled_transfer' do
      let(:data) do
        { amount_in_cents: 10_000, frequency: 'semi_yearly', day_one: 1 }
      end

      it 'records an error if day_two is out of bounds' do
        data[:day_two] = nil
        data[:month_one] = 1
        data[:month_two] = 6
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'day_two', error: 'must be present' }]
        data[:day_two] = 0
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'day_two', error: 'must be between 1 and 31' }]
        data[:day_two] = 32
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'day_two', error: 'must be between 1 and 31' }]
        data[:day_two] = 5

        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq []
      end

      it 'records an error if month_one is out of bounds' do
        data[:month_one] = nil
        data[:month_two] = 6
        data[:day_two] = 1
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_one', error: 'must be present' }]
        data[:month_one] = 0
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_one', error: 'must be between 1 and 12' }]
        data[:month_one] = 13
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_one', error: 'must be between 1 and 12' }]
        data[:month_one] = 1

        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq []
      end

      it 'records an error if month_two is out of bounds' do
        data[:month_two] = nil
        data[:day_two] = 1
        data[:month_one] = 1
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_two', error: 'must be present' }]
        data[:month_two] = 0
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_two', error: 'must be between 1 and 12' }]
        data[:month_two] = 13
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_two', error: 'must be between 1 and 12' }]
        data[:month_two] = 1
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq []
      end
    end

    context 'yearly scheduled_transfer' do
      let(:data) do
        { amount_in_cents: 10_000, frequency: 'yearly', day_one: 1 }
      end

      it 'records an error if month_one is out of bounds' do
        data[:month_one] = nil
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_one', error: 'must be present' }]
        data[:month_one] = 0
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_one', error: 'must be between 1 and 12' }]
        data[:month_one] = 13
        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq [{ field: 'month_one', error: 'must be between 1 and 12' }]
        data[:month_one] = 1

        expect(
          described_class.new(user: user, data: data).validate_schedule.errors
        ).to eq []
      end
    end
  end
end
