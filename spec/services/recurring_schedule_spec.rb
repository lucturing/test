require 'rails_helper'

RSpec.describe RecurringSchedule do
  let_it_be(:account) { create(:account) }
  let_it_be(:user) { account.users.first }
  let_it_be(:counterparty) { create(:counterparty, creator: user) }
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

  let(:subject) { described_class.new(obj: xfer) }

  describe '#new' do
    it 'expects an argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(obj: xfer) }.to_not raise_error
    end
  end

  describe '#date_one' do
    context 'weekly frequency' do
      let(:xfer) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'weekly',
          #friday
          day_one: 6
        )
      end

      it 'doesnt care about the month_one value' do
        xfer.month_one = nil
        expect(subject.date_one).to_not eq nil
      end

      it 'returns the expected date' do
        d = Date.parse('2020-06-18') # Thursday
        expected = d + 1.day #2020-06-19
        Timecop.freeze(d) { expect(subject.date_one).to eq expected }
      end
    end

    context 'daily frequency' do
      let(:xfer) do
        create(
          :recurring_transfer,
          #friday
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'daily',
          day_one: 6
        )
      end
      it 'doesnt care about the month_one value' do
        xfer.month_one = nil
        expect(subject.date_one).to_not eq nil
      end

      it 'returns the expected date' do
        d = Date.parse('2020-06-18')
        Timecop.freeze(d) { expect(subject.date_one).to eq d }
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
        d = Date.parse('2020-06-18') # Thursday
        expected = d + 6.day #2020-06-24
        Timecop.freeze(d) { expect(subject.date_one).to eq expected }
      end

      it 'returns the expected date on a bye week' do
        d = Date.parse('2021-02-26')
        xfer.update(starts_at: d, day_one: 6)
        Timecop.freeze(Date.parse('2021-02-27')) do
          expect(subject.date_one).to eq d
        end
      end
    end

    context 'semi_monthly' do
      it 'returns the expected date' do
        Timecop.freeze(Date.parse('2023-11-01')) do
          expect(
            RecurringSchedule.new(
              obj:
                OpenStruct.new(
                  frequency: 'semi_monthly',
                  day_one: 31,
                  day_two: 15,
                  starts_on: Date.parse('2023-11-15')
                ),
              exclude_today: false,
              use_prior_business_day: true
            ).date_one
          ).to eq Date.parse('2023-11-30')
        end
      end

      context 'when the day_one is the last day of the month and its a leap year in february' do
        it 'returns the expected date' do
          Timecop.freeze(Date.parse('2024-02-01')) do
            expect(
              RecurringSchedule.new(
                obj:
                  OpenStruct.new(
                    frequency: 'semi_monthly',
                    day_one: 31,
                    day_two: 15,
                    starts_on: Date.parse('2024-02-15')
                  ),
                exclude_today: false,
                use_prior_business_day: true
              ).date_one
            ).to eq Date.parse('2024-02-29')
          end
        end
      end

      context 'when the day_one is the last day of the month and its NOT a leap year but it is in february' do
        it 'returns the expected date' do
          Timecop.freeze(Date.parse('2023-02-01')) do
            expect(
              RecurringSchedule.new(
                obj:
                  OpenStruct.new(
                    frequency: 'semi_monthly',
                    day_one: 31,
                    day_two: 15,
                    starts_on: Date.parse('2023-02-15')
                  ),
                exclude_today: false,
                use_prior_business_day: true
              ).date_one
            ).to eq Date.parse('2023-02-28')
          end
        end
      end
    end

    %w[
      semi_monthly
      monthly
      every_other_month
      quarterly
      semi_yearly
      yearly
    ].map do |freq|
      let(:xfer) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: freq,
          day_one: 8,
          month_one: 6,
          starts_at: Date.parse("#{Time.now.utc.year}-06-05").beginning_of_day
        )
      end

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
          expected = {
            monthly: Date.parse("#{Time.now.utc.year}-06-08"),
            semi_monthly: Date.parse("#{Time.now.utc.year}-06-08"),
            every_other_month: Date.parse("#{Time.now.utc.year}-06-08"),
            quarterly: Date.parse("#{Time.now.utc.year}-06-08"),
            yearly: Date.parse("#{Time.now.utc.year}-06-08"),
            semi_yearly: Date.parse("#{Time.now.utc.year}-06-08")
          }
          expect(subject.date_one).to eq expected[freq.to_sym]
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
          Timecop.freeze(Date.parse('2020-08-01')) do
            expect(subject.date_two).to eq Date.parse(
                 "#{Time.now.utc.year}-08-08"
               )
          end
        end

        context 'when the day_two is the last day of the month and its a leap year in february' do
          it 'returns the expected date' do
            Timecop.freeze(Date.parse('2024-02-01')) do
              expect(
                RecurringSchedule.new(
                  obj:
                    OpenStruct.new(
                      frequency: 'semi_monthly',
                      day_one: 15,
                      day_two: 31,
                      starts_on: Date.parse('2024-02-01')
                    ),
                  exclude_today: false,
                  use_prior_business_day: true
                ).date_two
              ).to eq Date.parse('2024-02-29')
            end
          end
        end

        context 'when the day_two is the last day of the month and its NOT a leap year but it is in february' do
          it 'returns the expected date' do
            Timecop.freeze(Date.parse('2023-02-01')) do
              expect(
                RecurringSchedule.new(
                  obj:
                    OpenStruct.new(
                      frequency: 'semi_monthly',
                      day_one: 15,
                      day_two: 31,
                      starts_on: Date.parse('2023-02-01')
                    ),
                  exclude_today: false,
                  use_prior_business_day: true
                ).date_two
              ).to eq Date.parse('2023-02-28')
            end
          end
        end
      end
    end
  end

  describe '#modifier' do
    it 'returns nil for onetime' do
      xfer.frequency = 'onetime'
      expect(subject.modifier).to eq nil
    end

    it 'returns the correct modifier for weekly' do
      xfer.frequency = 'daily'
      expect(subject.modifier).to eq 1.day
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

    it 'returns the correct modifier for every_other_month' do
      xfer.frequency = 'every_other_month'
      expect(subject.modifier).to eq 2.months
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
    context 'onetime' do
      let(:xfer) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'onetime',
          day_one: 4,
          month_one: 6,
          starts_at: Date.parse('2020-06-01')
        )
      end

      it 'returns the expected dates' do
        Timecop.freeze(Date.parse('2020-06-01')) do
          expect(subject.list).to eq [Date.parse('2020-06-04')]
        end
      end

      it 'returns empty if the date was in the past' do
        Timecop.freeze(Date.parse('2020-06-06')) do
          expect(subject.list).to eq []
        end
      end
    end

    context 'daily' do
      let(:xfer) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'daily',
          day_one: 4,
          starts_at: Date.parse('2022-11-04')
        )
      end

      it 'returns the expected dates' do
        Timecop.freeze(Date.parse('2022-11-05')) do
          list = []
          d = Time.current.to_date
          while d <= 1.year.from_now.to_date
            list << d
            d += 1.day
          end
          expect(subject.list).to eq list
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
          day_one: 6,
          starts_at: Date.parse('2020-06-01')
        )
      end

      it 'returns the expected dates' do
        expected = [
          Date.parse('2020-06-05'),
          Date.parse('2020-06-12'),
          Date.parse('2020-06-19'),
          Date.parse('2020-06-26'),
          Date.parse('2020-07-03'),
          Date.parse('2020-07-10'),
          Date.parse('2020-07-17'),
          Date.parse('2020-07-24'),
          Date.parse('2020-07-31'),
          Date.parse('2020-08-07'),
          Date.parse('2020-08-14'),
          Date.parse('2020-08-21'),
          Date.parse('2020-08-28'),
          Date.parse('2020-09-04'),
          Date.parse('2020-09-11'),
          Date.parse('2020-09-18'),
          Date.parse('2020-09-25')
        ]
        Timecop.freeze(Date.parse('2020-06-01')) do
          expect(subject.list(limit: 4.months.from_now)).to eq expected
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
          day_one: 6,
          starts_at: Date.parse('2020-06-01')
        )
      end

      it 'returns the expected dates' do
        Timecop.freeze(Date.parse('2020-06-08')) do
          expected = [
            Date.parse('2020-06-19'),
            Date.parse('2020-07-03'),
            Date.parse('2020-07-17'),
            Date.parse('2020-07-31'),
            Date.parse('2020-08-14'),
            Date.parse('2020-08-28'),
            Date.parse('2020-09-11'),
            Date.parse('2020-09-25'),
            Date.parse('2020-10-09'),
            Date.parse('2020-10-23'),
            Date.parse('2020-11-06'),
            Date.parse('2020-11-20'),
            Date.parse('2020-12-04'),
            Date.parse('2020-12-18'),
            Date.parse('2021-01-01'),
            Date.parse('2021-01-15'),
            Date.parse('2021-01-29'),
            Date.parse('2021-02-12'),
            Date.parse('2021-02-26'),
            Date.parse('2021-03-12'),
            Date.parse('2021-03-26'),
            Date.parse('2021-04-09'),
            Date.parse('2021-04-23'),
            Date.parse('2021-05-07'),
            Date.parse('2021-05-21'),
            Date.parse('2021-06-04')
          ]
          expect(subject.list).to eq expected
        end
      end

      it 'maintains the expected schedule when looking at the list a week later' do
        expected = [
          Date.parse('2020-07-03'),
          Date.parse('2020-07-17'),
          Date.parse('2020-07-31'),
          Date.parse('2020-08-14'),
          Date.parse('2020-08-28'),
          Date.parse('2020-09-11'),
          Date.parse('2020-09-25'),
          Date.parse('2020-10-09'),
          Date.parse('2020-10-23'),
          Date.parse('2020-11-06'),
          Date.parse('2020-11-20'),
          Date.parse('2020-12-04'),
          Date.parse('2020-12-18'),
          Date.parse('2021-01-01'),
          Date.parse('2021-01-15'),
          Date.parse('2021-01-29'),
          Date.parse('2021-02-12'),
          Date.parse('2021-02-26'),
          Date.parse('2021-03-12'),
          Date.parse('2021-03-26'),
          Date.parse('2021-04-09'),
          Date.parse('2021-04-23'),
          Date.parse('2021-05-07'),
          Date.parse('2021-05-21'),
          Date.parse('2021-06-04'),
          Date.parse('2021-06-18')
        ]
        Timecop.freeze(Date.parse('2020-06-22')) do
          expect(subject.list).to eq expected
        end
      end
    end

    context "semi_monthly created in february for last day of the month (Lev's example)" do
      let(:xfer) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'semi_monthly',
          day_one: 15,
          day_two: 31,
          starts_at: Date.parse('2022-02-26').beginning_of_day
        )
      end

      it 'should have the expected schedule' do
        Timecop.freeze(Date.parse('2022-02-26')) do
          expect(subject.list(limit: xfer.starts_at + 6.months)).to eq [
               Date.parse('2022-02-28'),
               Date.parse('2022-03-15'),
               Date.parse('2022-03-31'),
               Date.parse('2022-04-15'),
               Date.parse('2022-04-30'),
               Date.parse('2022-05-15'),
               Date.parse('2022-05-31'),
               Date.parse('2022-06-15'),
               Date.parse('2022-06-30'),
               Date.parse('2022-07-15'),
               Date.parse('2022-07-31'),
               Date.parse('2022-08-15')
             ]
        end
      end
    end

    context "monthly created in february for last day of the month (Lev's example)" do
      let(:xfer) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'monthly',
          day_one: 31,
          starts_at: Date.parse('2022-02-26').beginning_of_day
        )
      end

      it 'should have the expected schedule' do
        Timecop.freeze(Date.parse('2022-02-26')) do
          expect(subject.list(limit: xfer.starts_at + 13.months)).to eq [
               Date.parse('2022-02-28'),
               Date.parse('2022-03-31'),
               Date.parse('2022-04-30'),
               Date.parse('2022-05-31'),
               Date.parse('2022-06-30'),
               Date.parse('2022-07-31'),
               Date.parse('2022-08-31'),
               Date.parse('2022-09-30'),
               Date.parse('2022-10-31'),
               Date.parse('2022-11-30'),
               Date.parse('2022-12-31'),
               Date.parse('2023-01-31'),
               Date.parse('2023-02-28')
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
          month_one: 6,
          starts_at: Date.parse('2020-04-01')
        )
      end

      it 'returns the expected dates' do
        Timecop.freeze(Date.parse('2020-06-01')) do
          expected = [
            Date.parse('2020-06-06'),
            Date.parse('2020-07-06'),
            Date.parse('2020-08-06'),
            Date.parse('2020-09-06'),
            Date.parse('2020-10-06'),
            Date.parse('2020-11-06'),
            Date.parse('2020-12-06'),
            Date.parse('2021-01-06'),
            Date.parse('2021-02-06'),
            Date.parse('2021-03-06'),
            Date.parse('2021-04-06'),
            Date.parse('2021-05-06')
          ]
          expect(subject.list).to eq expected
        end
      end
    end

    context 'every_other_month' do
      let(:bill) do
        create(
          :bill,
          account: account,
          creator: user,
          frequency: 'every_other_month',
          day_one: 6,
          month_one: 7,
          starts_on: Date.parse('2020-06-01')
        )
      end

      let(:subject) { described_class.new(obj: bill) }

      it 'returns the expected dates' do
        Timecop.freeze(Date.parse('2020-06-01')) do
          expected = [
            Date.parse('2020-07-06'),
            Date.parse('2020-09-06'),
            Date.parse('2020-11-06'),
            Date.parse('2021-01-06'),
            Date.parse('2021-03-06'),
            Date.parse('2021-05-06')
          ]
          expect(subject.list).to eq expected
        end
      end

      it 'returns the expected dates when looking at the list later in the bye month' do
        Timecop.freeze(Date.parse('2020-07-10')) do
          expected = [
            Date.parse('2020-09-06'),
            Date.parse('2020-11-06'),
            Date.parse('2021-01-06'),
            Date.parse('2021-03-06'),
            Date.parse('2021-05-06'),
            Date.parse('2021-07-06')
          ]
          expect(subject.list).to eq expected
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
          day_two: 18,
          starts_at: Date.parse('2020-06-02')
        )
      end

      it 'returns the expected dates' do
        Timecop.freeze(Date.parse('2020-06-01')) do
          expected = [
            Date.parse('2020-06-18'),
            Date.parse('2020-07-01'),
            Date.parse('2020-07-18'),
            Date.parse('2020-08-01'),
            Date.parse('2020-08-18'),
            Date.parse('2020-09-01'),
            Date.parse('2020-09-18'),
            Date.parse('2020-10-01'),
            Date.parse('2020-10-18'),
            Date.parse('2020-11-01'),
            Date.parse('2020-11-18'),
            Date.parse('2020-12-01'),
            Date.parse('2020-12-18'),
            Date.parse('2021-01-01'),
            Date.parse('2021-01-18'),
            Date.parse('2021-02-01'),
            Date.parse('2021-02-18'),
            Date.parse('2021-03-01'),
            Date.parse('2021-03-18'),
            Date.parse('2021-04-01'),
            Date.parse('2021-04-18'),
            Date.parse('2021-05-01'),
            Date.parse('2021-05-18'),
            Date.parse('2021-06-01')
          ]
          expect(subject.list).to eq expected
        end
      end
    end

    context 'quarterly' do
      let(:bill) do
        create(
          :bill,
          account: account,
          creator: user,
          frequency: 'quarterly',
          day_one: 1,
          month_one: 3,
          starts_on: Date.parse('2020-07-01')
        )
      end
      let(:subject) { described_class.new(obj: bill) }

      it 'returns the expected dates' do
        Timecop.freeze(Date.parse('2020-07-01')) do
          expected = [
            Date.parse('2020-09-01'),
            Date.parse('2020-12-01'),
            Date.parse('2021-03-01'),
            Date.parse('2021-06-01')
          ]
          expect(subject.list).to eq expected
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
          day_two: 1,
          month_one: 9,
          month_two: 3,
          starts_at: starts_at
        )
      end

      context 'when starts_at is before any scheduled dates this year' do
        let(:starts_at) { Date.parse('2020-06-01') }

        it 'returns the expected dates' do
          Timecop.freeze(Date.parse('2020-06-01')) do
            expect(subject.list).to eq [
                 Date.parse('2020-09-01'),
                 Date.parse('2021-03-01'),
                 Date.parse('2021-09-01')
               ]
          end
        end
      end

      context 'starts_at is after one of the specified dates in this year' do
        let(:starts_at) { Date.parse('2020-10-01') }

        it 'returns the expected dates' do
          Timecop.freeze(Date.parse('2020-06-01')) do
            expect(subject.list).to eq [
                 Date.parse('2020-09-01'),
                 Date.parse('2021-03-01'),
                 Date.parse('2021-09-01')
               ]
          end
        end
      end
    end

    context 'yearly' do
      let(:xfer) do
        create(
          :recurring_transfer,
          from: counterparty,
          to: account,
          creator: user,
          frequency: 'yearly',
          day_one: 1,
          month_one: 3,
          starts_at: Date.parse('2020-03-01')
        )
      end

      it 'returns the expected dates' do
        Timecop.freeze(Date.parse('2020-03-01')) do
          expect(subject.list).to eq [
               Date.parse('2020-03-01'),
               Date.parse('2021-03-01'),
               Date.parse('2022-03-01'),
               Date.parse('2023-03-01'),
               Date.parse('2024-03-01'),
               Date.parse('2025-03-01'),
               Date.parse('2026-03-01'),
               Date.parse('2027-03-01'),
               Date.parse('2028-03-01'),
               Date.parse('2029-03-01'),
               Date.parse('2030-03-01')
             ]
        end
      end
    end
  end

  describe '#next_date' do
    let(:xfer) do
      create(
        :recurring_transfer,
        from: counterparty,
        to: account,
        creator: user,
        frequency: 'monthly',
        day_one: 1,
        month_one: 3,
        starts_at: Date.parse('2020-06-01')
      )
    end
    it 'returns the expected date for a monthly' do
      Timecop.freeze(Date.parse('2020-06-02')) do
        expect(subject.next_date).to eq Date.parse('2020-07-01')
      end
    end
  end

  describe '#date_after' do
    let(:xfer) do
      create(
        :recurring_transfer,
        from: counterparty,
        to: account,
        creator: user,
        frequency: 'monthly',
        day_one: 1,
        month_one: 3,
        starts_at: Date.parse('2020-06-01')
      )
    end
    before { Timecop.freeze(Date.parse('2020-06-02')) }
    after { Timecop.return }

    it 'defaults to the next date from today' do
      expect(subject.date_after).to eq Date.parse('2020-07-01')
    end

    it 'can calculate the next date after a specified date' do
      after = Date.parse('2020-08-01')
      expect(subject.date_after(date: after)).to eq Date.parse('2020-09-01')
    end
  end
end
