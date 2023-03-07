require 'rails_helper'

RSpec.describe Bills::Creator do
  let_it_be(:feature) { create(:team_feature, name: TeamFeature::SMART_BILLS) }
  let_it_be(:account) { create(:account) }
  let_it_be(:user) { account.users.first }
  let_it_be(:cp) { create :counterparty, :ach, creator: user }
  let(:data) do
    {
      amount_in_cents: 10_000,
      frequency: 'semi_yearly',
      day_one: 1,
      month_one: 1,
      day_two: 1,
      month_two: 6,
      starts_on: 1.month.from_now.to_date.iso8601,
      name: 'Verizon',
      account_id: account.id,
      autopay: true,
      counterparty_id: cp.id,
      from: account
    }
  end

  let(:creator) { described_class.new(user: user, data: data) }

  describe '#new' do
    it 'expects arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(user: user) }.to raise_error ArgumentError
      expect { described_class.new(user: user, data: {}) }.to_not raise_error
    end

    it 'instantiates a new bill with expected attributes' do
      creator = described_class.new(user: user, data: data)
      data.map do |key, value|
        if key == :starts_on
          expect(creator.bill.send(key)).to eq value.to_date
        else
          expect(creator.bill.send(key)).to eq value
        end
      end
      expect(creator.bill.creator_id).to eq user.id
    end

    it 'downcases the frequency name' do
      data[:frequency] = 'YEARLY'
      creator = described_class.new(user: user, data: data)
      expect(creator.bill.frequency).to eq 'yearly'
    end
  end

  describe '#validate_amount' do
    context 'external transfer' do
      let(:data) do
        {
          name: 'verizon',
          amount_in_cents: nil,
          frequency: 'semi_yearly',
          day_one: 1,
          month_one: 1,
          day_two: 1,
          month_two: 6,
          account_id: account.id,
          starts_on: 1.month.from_now.to_date.iso8601
        }
      end

      it 'appends errors if the amount is invalid' do
        creator.validate_amount
        expect(creator.errors).to eq [
             { field: 'amount_in_cents', error: 'Must be present' }
           ]
      end
    end
  end

  describe '#create' do
    it 'validates the necessary fields' do
      expect_any_instance_of(Account).to receive(
        :available_balance
      ).and_return 100_00
      expect(creator).to receive(:validate_schedule)
      expect(creator).to receive(:validate_amount)
      creator.create
    end

    it 'creates a bill counterparty to keep mobile happy' do
      expect_any_instance_of(Account).to receive(
        :available_balance
      ).and_return 100_00
      expect { creator.create }.to change(BillCounterparty, :count).by(1)
      expect(creator.bill.bill_counterparty.name).to eq creator.bill.name
      expect(creator.bill.bill_counterparty.account).to eq creator.bill.account
      expect(creator.bill.bill_counterparty.creator).to eq creator.bill.creator
    end

    it 'doesnt create the bill if there are validation errors' do
      creator.errors << { field: 'random', error: 'is not valid' }
      creator.create
      expect(creator.bill.persisted?).to eq false
    end

    it 'appends model errors to the errors attr if present' do
      creator.bill.creator_id = nil
      creator.create
      expect(creator.bill.persisted?).to eq false
      expect(creator.errors).to(
        match_array(
          [
            { field: 'creator_id', error: "can't be blank" },
            { field: 'creator', error: 'must exist' }
          ]
        )
      )
    end

    it 'enables the team for smart bills b/c if they can create a smart bill, they need access' do
      expect_any_instance_of(Account).to receive(
        :available_balance
      ).and_return 100_00
      expect(
        account.team.features.map(&:name).include?(TeamFeature::SMART_BILLS)
      ).to eq false
      creator.create
      expect(
        account
          .team
          .reload
          .features
          .map(&:name)
          .include?(TeamFeature::SMART_BILLS)
      ).to eq true
    end
  end

  describe '#validate_amount' do
    it 'returns an error if the amount is nil' do
      data[:amount_in_cents] = nil
      creator = described_class.new(user: user, data: data)
      creator.validate_amount
      expect(creator.errors).to eq [
           { field: 'amount_in_cents', error: 'Must be present' }
         ]
    end

    it 'returns an error if the amount is negative' do
      data[:amount_in_cents] = -10_000
      creator = described_class.new(user: user, data: data)
      creator.validate_amount
      expect(creator.errors).to eq [
           { field: 'amount_in_cents', error: 'Must be a positive integer' }
         ]
    end
  end

  describe '#validate_schedule' do
    %w[weekly every_other_week].map do |freq|
      context "#{freq} recurring_transfer day range" do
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

        it 'returns an error if the day_one is nil' do
          data[:day_one] = nil
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq [
               { field: 'day_one', error: 'must be present' }
             ]
        end

        it 'doesnt raise an error if day_one is 5' do
          data[:day_one] = 5
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq []
        end

        it 'returns an error if the frequency is nil' do
          data[:frequency] = nil
          creator = described_class.new(user: user, data: data)
          creator.validate_schedule
          expect(creator.errors).to eq [
               { field: 'frequency', error: 'must be present' }
             ]
        end
      end
    end

    %w[monthly semi_monthly yearly semi_yearly].map do |freq|
      context "#{freq} recurring_transfer day range" do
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

    context 'semi_monthly bill' do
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

    context 'semi_yearly bill' do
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

    context 'yearly bill' do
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
