require 'rails_helper'

RSpec.describe RecurringTransfers::Schedule do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:counterparty) { create(:counterparty, creator: user) }
  let(:xfer) do
    create(
      :recurring_transfer,
      from: counterparty,
      to: account,
      creator: user,
      frequency: 'onetime',
      day_one: 5,
      month_one: 6
    )
  end

  let(:subject) { described_class.new(recurring_transfer: xfer) }

  describe '#new' do
    it 'expects an argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect {
        described_class.new(recurring_transfer: xfer)
      }.to_not raise_error
    end
  end

  describe '#date_one' do
    context 'weekly frequency' do
      let(:xfer) do
        create(
          :recurring_transfer,
          #friday
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'weekly',
          day_one: 6
        )
      end
      it 'doesnt care about the month_one value' do
        xfer.month_one = nil
        expect(subject.date_one).to_not eq nil
      end

      it 'returns the expected date' do
        d = Time.parse('2020-06-18 05:30:00 PST') # Thursday
        expected = d + 1.day #2020-06-19
        Timecop.freeze(d) { expect(subject.date_one).to eq expected }
      end
    end

    context 'every other week frequency' do
      let(:xfer) do
        create(
          :recurring_transfer,
          #wednesdays
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'every_other_week',
          day_one: 4
        )
      end
      it 'doesnt care about the month_one value' do
        xfer.month_one = nil
        expect(subject.date_one).to_not eq nil
      end

      it 'returns the expected date' do
        d = Time.parse('2020-06-18 05:30:00 PST') # Thursday
        expected = d + 6.day #2020-06-24
        Timecop.freeze(d) { expect(subject.date_one).to eq expected }
      end
    end

    %w[onetime monthly yearly semi_monthly semi_yearly].map do |freq|
      context "with a #{freq} frequency" do
        it 'returns nil if month_one isnt set' do
          xfer.month_one = nil
          expect(subject.date_one).to eq nil
        end

        it 'returns nil if day_one isnt set' do
          xfer.day_one = nil
          expect(subject.date_one).to eq nil
        end

        it 'returns the expected date' do
          expect(subject.date_one).to eq Time.parse(
               "#{Time.now.utc.year}-06-05 05:30:00 PST"
             )
        end
      end
    end
  end

  describe '#date_two' do
    %w[onetime weekly every_other_week monthly yearly].map do |freq|
      context "#{freq} frequency" do
        let(:xfer) do
          create(
            :recurring_transfer,
            #wednesdays
            from: counterparty,
            to: account,
            creator: user,
            frequency: freq,
            day_one: 4,
            month_one: 6
          )
        end
        it 'returns nil' do
          expect(subject.date_two).to eq nil
        end
      end
    end

    %w[semi_yearly semi_monthly].map do |freq|
      context "#{freq} frequency" do
        let(:xfer) do
          create(
            :recurring_transfer,
            #wednesdays
            from: counterparty,
            to: account,
            creator: user,
            frequency: freq,
            day_one: 4,
            month_one: 6,
            day_two: 8,
            month_two: 8
          )
        end
        it 'returns nil if theres no day_two' do
          xfer.day_two = nil
          expect(subject.date_two).to eq nil
        end

        it 'returns the expected date' do
          expect(subject.date_two).to eq Time.parse(
               "#{Time.now.utc.year}-08-08 05:30:00 PST"
             )
        end
      end
    end
  end

  describe '#modifier' do
    it 'returns nil for onetime' do
      xfer.frequency = 'onetime'
      expect(subject.modifier).to eq 0.days
    end
    it 'returns the correct modifier for weekly' do
      xfer.frequency = 'weekly'
      expect(subject.modifier).to eq 1.week
    end

    it 'returns the correct modifier for every_other_week' do
      xfer.frequency = 'every_other_week'
      expect(subject.modifier).to eq 2.weeks
    end

    it 'returns the correct modifier for monthly' do
      xfer.frequency = 'monthly'
      expect(subject.modifier).to eq 1.month
    end

    it 'returns the correct modifier for semi_monthly' do
      xfer.frequency = 'semi_monthly'
      expect(subject.modifier).to eq 1.month
    end

    it 'returns the correct modifier for yearly' do
      xfer.frequency = 'yearly'
      expect(subject.modifier).to eq 1.year
    end

    it 'returns the correct modifier for semi_yearly' do
      xfer.frequency = 'semi_yearly'
      expect(subject.modifier).to eq 1.year
    end
  end

  describe '#list' do
    let(:start_date) { Date.parse('2020-06-18') }

    context 'onetime' do
      let(:xfer) do
        create(
          :recurring_transfer,
          #wednesdays
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'onetime',
          day_one: 4,
          month_one: 6
        )
      end

      it 'returns the expected dates' do
        Timecop.freeze(start_date) do
          expect(subject.list).to eq [Time.parse('2020-06-04 05:30:00 PST')]
        end
      end
    end

    context 'weekly' do
      let(:xfer) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'weekly',
          day_one: 6
        )
      end

      it 'returns the expected dates' do
        Timecop.freeze(start_date) do
          expect(subject.list).to eq [
               Time.parse('2020-06-19 05:30:00 PST'),
               Time.parse('2020-06-26 05:30:00 PST'),
               Time.parse('2020-07-03 05:30:00 PST'),
               Time.parse('2020-07-10 05:30:00 PST'),
               Time.parse('2020-07-17 05:30:00 PST'),
               Time.parse('2020-07-24 05:30:00 PST'),
               Time.parse('2020-07-31 05:30:00 PST'),
               Time.parse('2020-08-07 05:30:00 PST'),
               Time.parse('2020-08-14 05:30:00 PST'),
               Time.parse('2020-08-21 05:30:00 PST'),
               Time.parse('2020-08-28 05:30:00 PST'),
               Time.parse('2020-09-04 05:30:00 PST'),
               Time.parse('2020-09-11 05:30:00 PST'),
               Time.parse('2020-09-18 05:30:00 PST'),
               Time.parse('2020-09-25 05:30:00 PST'),
               Time.parse('2020-10-02 05:30:00 PST'),
               Time.parse('2020-10-09 05:30:00 PST'),
               Time.parse('2020-10-16 05:30:00 PST'),
               Time.parse('2020-10-23 05:30:00 PST'),
               Time.parse('2020-10-30 05:30:00 PST'),
               Time.parse('2020-11-06 05:30:00 PST'),
               Time.parse('2020-11-13 05:30:00 PST'),
               Time.parse('2020-11-20 05:30:00 PST'),
               Time.parse('2020-11-27 05:30:00 PST'),
               Time.parse('2020-12-04 05:30:00 PST'),
               Time.parse('2020-12-11 05:30:00 PST'),
               Time.parse('2020-12-18 05:30:00 PST'),
               Time.parse('2020-12-25 05:30:00 PST'),
               Time.parse('2021-01-01 05:30:00 PST'),
               Time.parse('2021-01-08 05:30:00 PST'),
               Time.parse('2021-01-15 05:30:00 PST'),
               Time.parse('2021-01-22 05:30:00 PST'),
               Time.parse('2021-01-29 05:30:00 PST'),
               Time.parse('2021-02-05 05:30:00 PST'),
               Time.parse('2021-02-12 05:30:00 PST'),
               Time.parse('2021-02-19 05:30:00 PST'),
               Time.parse('2021-02-26 05:30:00 PST'),
               Time.parse('2021-03-05 05:30:00 PST'),
               Time.parse('2021-03-12 05:30:00 PST'),
               Time.parse('2021-03-19 05:30:00 PST'),
               Time.parse('2021-03-26 05:30:00 PST'),
               Time.parse('2021-04-02 05:30:00 PST'),
               Time.parse('2021-04-09 05:30:00 PST'),
               Time.parse('2021-04-16 05:30:00 PST'),
               Time.parse('2021-04-23 05:30:00 PST'),
               Time.parse('2021-04-30 05:30:00 PST'),
               Time.parse('2021-05-07 05:30:00 PST'),
               Time.parse('2021-05-14 05:30:00 PST'),
               Time.parse('2021-05-21 05:30:00 PST'),
               Time.parse('2021-05-28 05:30:00 PST'),
               Time.parse('2021-06-04 05:30:00 PST'),
               Time.parse('2021-06-11 05:30:00 PST')
             ]
        end
      end
    end

    context 'every_other_week' do
      let(:xfer) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'every_other_week',
          day_one: 6
        )
      end

      it 'returns the expected dates' do
        Timecop.freeze(start_date) do
          expect(subject.list).to eq [
               Time.parse('2020-06-19 05:30:00 PST'),
               Time.parse('2020-07-03 05:30:00 PST'),
               Time.parse('2020-07-17 05:30:00 PST'),
               Time.parse('2020-07-31 05:30:00 PST'),
               Time.parse('2020-08-14 05:30:00 PST'),
               Time.parse('2020-08-28 05:30:00 PST'),
               Time.parse('2020-09-11 05:30:00 PST'),
               Time.parse('2020-09-25 05:30:00 PST'),
               Time.parse('2020-10-09 05:30:00 PST'),
               Time.parse('2020-10-23 05:30:00 PST'),
               Time.parse('2020-11-06 05:30:00 PST'),
               Time.parse('2020-11-20 05:30:00 PST'),
               Time.parse('2020-12-04 05:30:00 PST'),
               Time.parse('2020-12-18 05:30:00 PST'),
               Time.parse('2021-01-01 05:30:00 PST'),
               Time.parse('2021-01-15 05:30:00 PST'),
               Time.parse('2021-01-29 05:30:00 PST'),
               Time.parse('2021-02-12 05:30:00 PST'),
               Time.parse('2021-02-26 05:30:00 PST'),
               Time.parse('2021-03-12 05:30:00 PST'),
               Time.parse('2021-03-26 05:30:00 PST'),
               Time.parse('2021-04-09 05:30:00 PST'),
               Time.parse('2021-04-23 05:30:00 PST'),
               Time.parse('2021-05-07 05:30:00 PST'),
               Time.parse('2021-05-21 05:30:00 PST'),
               Time.parse('2021-06-04 05:30:00 PST')
             ]
        end
      end
    end

    context 'monthly' do
      let(:xfer) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'monthly',
          day_one: 6,
          month_one: 6
        )
      end

      it 'returns the expected dates' do
        Timecop.freeze(start_date) do
          expect(subject.list).to eq [
               Time.parse('2020-07-06 05:30:00 PST'),
               Time.parse('2020-08-06 05:30:00 PST'),
               Time.parse('2020-09-06 05:30:00 PST'),
               Time.parse('2020-10-06 05:30:00 PST'),
               Time.parse('2020-11-06 05:30:00 PST'),
               Time.parse('2020-12-06 05:30:00 PST'),
               Time.parse('2021-01-06 05:30:00 PST'),
               Time.parse('2021-02-06 05:30:00 PST'),
               Time.parse('2021-03-06 05:30:00 PST'),
               Time.parse('2021-04-06 05:30:00 PST'),
               Time.parse('2021-05-06 05:30:00 PST'),
               Time.parse('2021-06-06 05:30:00 PST')
             ]
        end
      end
    end

    context 'semi_monthly' do
      let(:xfer) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'semi_monthly',
          day_one: 1,
          month_one: 6,
          month_two: 6,
          day_two: 18
        )
      end

      it 'returns the expected dates' do
        Timecop.freeze(start_date) do
          expect(subject.list).to eq [
               Time.parse('2020-06-18 05:30:00 PST'),
               Time.parse('2020-07-01 05:30:00 PST'),
               Time.parse('2020-07-18 05:30:00 PST'),
               Time.parse('2020-08-01 05:30:00 PST'),
               Time.parse('2020-08-18 05:30:00 PST'),
               Time.parse('2020-09-01 05:30:00 PST'),
               Time.parse('2020-09-18 05:30:00 PST'),
               Time.parse('2020-10-01 05:30:00 PST'),
               Time.parse('2020-10-18 05:30:00 PST'),
               Time.parse('2020-11-01 05:30:00 PST'),
               Time.parse('2020-11-18 05:30:00 PST'),
               Time.parse('2020-12-01 05:30:00 PST'),
               Time.parse('2020-12-18 05:30:00 PST'),
               Time.parse('2021-01-01 05:30:00 PST'),
               Time.parse('2021-01-18 05:30:00 PST'),
               Time.parse('2021-02-01 05:30:00 PST'),
               Time.parse('2021-02-18 05:30:00 PST'),
               Time.parse('2021-03-01 05:30:00 PST'),
               Time.parse('2021-03-18 05:30:00 PST'),
               Time.parse('2021-04-01 05:30:00 PST'),
               Time.parse('2021-04-18 05:30:00 PST'),
               Time.parse('2021-05-01 05:30:00 PST'),
               Time.parse('2021-05-18 05:30:00 PST'),
               Time.parse('2021-06-01 05:30:00 PST')
             ]
        end
      end
    end

    context 'semi_yearly' do
      let(:xfer) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'semi_yearly',
          day_one: 1,
          month_one: 3,
          month_two: 9,
          day_two: 1
        )
      end

      it 'returns the expected dates' do
        Timecop.freeze(start_date) do
          expect(subject.list).to eq [
               Time.parse('2020-09-01 05:30:00 PST'),
               Time.parse('2021-03-01 05:30:00 PST')
             ]
        end
      end
    end

    context 'yearly' do
      let(:start_date) { Date.parse('2020-03-01') }
      let(:xfer) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'yearly',
          day_one: 1,
          month_one: 3
        )
      end

      it 'returns the expected dates' do
        Timecop.freeze(start_date) do
          expect(subject.list).to eq [Time.parse('2020-03-01 05:30:00 PST')]
        end
      end
    end
  end

  describe '#next_date' do
    let(:start_date) { Date.parse('2020-06-18') }

    let(:xfer) do
      create(
        :recurring_transfer,
        from: counterparty,
        to: account,
        creator: user,
        frequency: 'onetime',
        day_one: 1,
        month_one: 3
      )
    end
    it 'returns the expected date for a onetime if its in the future' do
      Timecop.freeze(start_date) {}
    end
  end
end
