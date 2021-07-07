# require 'rails_helper'

# RSpec.describe Bills::Schedule do
#   let(:account) { create(:account) }
#   let!(:user) { account.users.first }

#   let(:bill) do
#     create(
#       :bill,
#       account: account,
#       creator: user,
#       frequency: 'onetime',
#       day_one: 5,
#       month_one: 6,
#       starts_on: Date.today
#     )
#   end

#   let(:subject) { described_class.new(bill: bill) }

#   describe '#new' do
#     it 'expects an argument' do
#       expect { described_class.new }.to raise_error ArgumentError
#       expect { described_class.new(bill: bill) }.to_not raise_error
#     end
#   end

#   describe '#date_one' do
#     context 'weekly frequency' do
#       let(:date) { Date.parse('2020-06-18') }
#       let(:bill) do
#         create(
#           :bill,
#           #friday
#           account: account,
#           creator: user,
#           frequency: 'weekly',
#           day_one: 6,
#           starts_on: date
#         )
#       end
#       it 'doesnt care about the month_one value' do
#         bill.month_one = nil
#         expect(subject.date_one).to_not eq nil
#       end

#       it 'returns the expected date' do
#         expected = date + 1.day #2020-06-19
#         Timecop.freeze(date) { expect(subject.date_one).to eq expected }
#       end
#     end

#     context 'every other week frequency' do
#       let(:bill) do
#         create(
#           :bill,
#           #wednesdays
#           account: account,
#           creator: user,
#           frequency: 'every_other_week',
#           day_one: 4,
#           starts_on: Date.today
#         )
#       end
#       it 'doesnt care about the month_one value' do
#         bill.month_one = nil
#         expect(subject.date_one).to_not eq nil
#       end

#       it 'returns the expected date if today is the same wday as selected' do
#         d = Date.parse('2020-06-17') # Wednesday
#         expected = Date.parse('2020-07-01') # Wednesday 2 weeks later
#         Timecop.freeze(d.to_time) { expect(subject.date_one).to eq expected }
#       end

#       it 'returns the closest date if today is after the wday selected' do
#         d = Date.parse('2020-06-18') # Wednesday
#         expected = Date.parse('2020-06-24') # Wednesday 2 weeks later
#         Timecop.freeze(d.to_time) { expect(subject.date_one).to eq expected }
#       end
#     end

#     %w[
#       onetime
#       monthly
#       every_other_month
#       quarterly
#       yearly
#       semi_monthly
#       semi_yearly
#     ].map do |freq|
#       context "with a #{freq} frequency" do
#         it 'returns nil if month_one isnt set' do
#           bill.month_one = nil
#           expect(subject.date_one).to eq nil
#         end

#         it 'returns nil if day_one isnt set' do
#           bill.day_one = nil
#           expect(subject.date_one).to eq nil
#         end

#         it 'returns the expected date' do
#           expect(subject.date_one).to eq Date.parse(
#                "#{Time.now.utc.year}-06-05"
#              )
#         end
#       end
#     end
#   end

#   describe '#date_two' do
#     %w[
#       onetime
#       weekly
#       every_other_week
#       monthly
#       every_other_month
#       yearly
#     ].map do |freq|
#       context "#{freq} frequency" do
#         let(:bill) do
#           create(
#             :bill,
#             #wednesdays
#             account: account,
#             creator: user,
#             frequency: freq,
#             day_one: 4,
#             month_one: 6,
#             starts_on: Date.today
#           )
#         end
#         it 'returns nil' do
#           expect(subject.date_two).to eq nil
#         end
#       end
#     end

#     %w[semi_yearly semi_monthly].map do |freq|
#       context "#{freq} frequency" do
#         let(:bill) do
#           create(
#             :bill,
#             #wednesdays
#             account: account,
#             creator: user,
#             frequency: freq,
#             day_one: 4,
#             month_one: 6,
#             day_two: 8,
#             month_two: 8,
#             starts_on: Date.today
#           )
#         end
#         it 'returns nil if theres no day_two' do
#           bill.day_two = nil
#           expect(subject.date_two).to eq nil
#         end

#         it 'returns the expected date' do
#           Timecop.freeze(Date.parse('2020-08-01')) do
#             expect(subject.date_two).to eq Date.parse(
#                  "#{Time.now.utc.year}-08-08"
#                )
#           end
#         end
#       end
#     end
#   end

#   describe '#modifier' do
#     it 'returns nil for onetime' do
#       bill.frequency = 'onetime'
#       expect(subject.modifier).to eq 0.days
#     end
#     it 'returns the correct modifier for weekly' do
#       bill.frequency = 'weekly'
#       expect(subject.modifier).to eq 1.week
#     end

#     it 'returns the correct modifier for every_other_week' do
#       bill.frequency = 'every_other_week'
#       expect(subject.modifier).to eq 2.weeks
#     end

#     it 'returns the correct modifier for monthly' do
#       bill.frequency = 'monthly'
#       expect(subject.modifier).to eq 1.month
#     end

#     it 'returns the correct modifier for semi_monthly' do
#       bill.frequency = 'semi_monthly'
#       expect(subject.modifier).to eq 1.month
#     end

#     it 'returns the correct modifier for every_other_month' do
#       bill.frequency = 'every_other_month'
#       expect(subject.modifier).to eq 2.months
#     end

#     it 'returns the correct modifier for quarterly' do
#       bill.frequency = 'quarterly'
#       expect(subject.modifier).to eq 3.months
#     end

#     it 'returns the correct modifier for yearly' do
#       bill.frequency = 'yearly'
#       expect(subject.modifier).to eq 1.year
#     end

#     it 'returns the correct modifier for semi_yearly' do
#       bill.frequency = 'semi_yearly'
#       expect(subject.modifier).to eq 1.year
#     end
#   end

#   describe '#list' do
#     let(:start_date) { Date.parse('2020-06-18') }

#     context 'onetime' do
#       let(:bill) do
#         create(
#           :bill,
#           #wednesdays
#           account: account,
#           creator: user,
#           frequency: 'onetime',
#           day_one: 4,
#           month_one: 6,
#           starts_on: Date.today
#         )
#       end

#       it 'returns the expected dates' do
#         Timecop.freeze(start_date) do
#           expect(subject.list).to eq [Date.parse('2020-06-04')]
#         end
#       end
#     end

#     context 'weekly' do
#       let(:bill) do
#         create(
#           :bill,
#           account: account,
#           creator: user,
#           frequency: 'weekly',
#           day_one: 6,
#           starts_on: Date.today
#         )
#       end

#       it 'returns the expected dates' do
#         Timecop.freeze(start_date.to_time) do
#           expect(subject.list).to eq [
#                Date.parse('2020-06-19'),
#                Date.parse('2020-06-26'),
#                Date.parse('2020-07-03'),
#                Date.parse('2020-07-10'),
#                Date.parse('2020-07-17'),
#                Date.parse('2020-07-24'),
#                Date.parse('2020-07-31'),
#                Date.parse('2020-08-07'),
#                Date.parse('2020-08-14'),
#                Date.parse('2020-08-21'),
#                Date.parse('2020-08-28'),
#                Date.parse('2020-09-04'),
#                Date.parse('2020-09-11'),
#                Date.parse('2020-09-18'),
#                Date.parse('2020-09-25'),
#                Date.parse('2020-10-02'),
#                Date.parse('2020-10-09'),
#                Date.parse('2020-10-16'),
#                Date.parse('2020-10-23'),
#                Date.parse('2020-10-30'),
#                Date.parse('2020-11-06'),
#                Date.parse('2020-11-13'),
#                Date.parse('2020-11-20'),
#                Date.parse('2020-11-27'),
#                Date.parse('2020-12-04'),
#                Date.parse('2020-12-11'),
#                Date.parse('2020-12-18'),
#                Date.parse('2020-12-25'),
#                Date.parse('2021-01-01'),
#                Date.parse('2021-01-08'),
#                Date.parse('2021-01-15'),
#                Date.parse('2021-01-22'),
#                Date.parse('2021-01-29'),
#                Date.parse('2021-02-05'),
#                Date.parse('2021-02-12'),
#                Date.parse('2021-02-19'),
#                Date.parse('2021-02-26'),
#                Date.parse('2021-03-05'),
#                Date.parse('2021-03-12'),
#                Date.parse('2021-03-19'),
#                Date.parse('2021-03-26'),
#                Date.parse('2021-04-02'),
#                Date.parse('2021-04-09'),
#                Date.parse('2021-04-16'),
#                Date.parse('2021-04-23'),
#                Date.parse('2021-04-30'),
#                Date.parse('2021-05-07'),
#                Date.parse('2021-05-14'),
#                Date.parse('2021-05-21'),
#                Date.parse('2021-05-28'),
#                Date.parse('2021-06-04'),
#                Date.parse('2021-06-11'),
#                Date.parse('2021-06-18')
#              ]
#         end
#       end
#     end

#     context 'every_other_week' do
#       let(:bill) do
#         create(
#           :bill,
#           account: account,
#           creator: user,
#           frequency: 'every_other_week',
#           day_one: 6,
#           starts_on: start_date
#         )
#       end

#       it 'returns the expected dates' do
#         Timecop.freeze(start_date) do
#           expect(subject.list).to eq [
#                Date.parse('2020-06-19'),
#                Date.parse('2020-07-03'),
#                Date.parse('2020-07-17'),
#                Date.parse('2020-07-31'),
#                Date.parse('2020-08-14'),
#                Date.parse('2020-08-28'),
#                Date.parse('2020-09-11'),
#                Date.parse('2020-09-25'),
#                Date.parse('2020-10-09'),
#                Date.parse('2020-10-23'),
#                Date.parse('2020-11-06'),
#                Date.parse('2020-11-20'),
#                Date.parse('2020-12-04'),
#                Date.parse('2020-12-18'),
#                Date.parse('2021-01-01'),
#                Date.parse('2021-01-15'),
#                Date.parse('2021-01-29'),
#                Date.parse('2021-02-12'),
#                Date.parse('2021-02-26'),
#                Date.parse('2021-03-12'),
#                Date.parse('2021-03-26'),
#                Date.parse('2021-04-09'),
#                Date.parse('2021-04-23'),
#                Date.parse('2021-05-07'),
#                Date.parse('2021-05-21'),
#                Date.parse('2021-06-04'),
#                Date.parse('2021-06-18')
#              ]
#         end
#       end

#       it 'maintains the expected schedule when looking at the list a week later' do
#         Timecop.freeze(start_date + 1.week) do
#           expect(subject.list).to eq [
#                Date.parse('2020-07-03'),
#                Date.parse('2020-07-17'),
#                Date.parse('2020-07-31'),
#                Date.parse('2020-08-14'),
#                Date.parse('2020-08-28'),
#                Date.parse('2020-09-11'),
#                Date.parse('2020-09-25'),
#                Date.parse('2020-10-09'),
#                Date.parse('2020-10-23'),
#                Date.parse('2020-11-06'),
#                Date.parse('2020-11-20'),
#                Date.parse('2020-12-04'),
#                Date.parse('2020-12-18'),
#                Date.parse('2021-01-01'),
#                Date.parse('2021-01-15'),
#                Date.parse('2021-01-29'),
#                Date.parse('2021-02-12'),
#                Date.parse('2021-02-26'),
#                Date.parse('2021-03-12'),
#                Date.parse('2021-03-26'),
#                Date.parse('2021-04-09'),
#                Date.parse('2021-04-23'),
#                Date.parse('2021-05-07'),
#                Date.parse('2021-05-21'),
#                Date.parse('2021-06-04'),
#                Date.parse('2021-06-18')
#              ]
#         end
#       end
#     end

#     context 'monthly' do
#       let(:bill) do
#         create(
#           :bill,
#           account: account,
#           creator: user,
#           frequency: 'monthly',
#           day_one: 6,
#           starts_on: start_date
#         )
#       end

#       it 'returns the expected dates' do
#         Timecop.freeze(start_date) do
#           expect(subject.list).to eq [
#                Date.parse('2020-07-06'),
#                Date.parse('2020-08-06'),
#                Date.parse('2020-09-06'),
#                Date.parse('2020-10-06'),
#                Date.parse('2020-11-06'),
#                Date.parse('2020-12-06'),
#                Date.parse('2021-01-06'),
#                Date.parse('2021-02-06'),
#                Date.parse('2021-03-06'),
#                Date.parse('2021-04-06'),
#                Date.parse('2021-05-06'),
#                Date.parse('2021-06-06')
#              ]
#         end
#       end
#     end

#     context 'every_other_month' do
#       let(:bill) do
#         create(
#           :bill,
#           account: account,
#           creator: user,
#           frequency: 'every_other_month',
#           day_one: 6,
#           month_one: 7,
#           starts_on: Date.today
#         )
#       end

#       it 'returns the expected dates' do
#         Timecop.freeze(start_date) do
#           expect(subject.list).to eq [
#                Date.parse('2020-07-06'),
#                Date.parse('2020-09-06'),
#                Date.parse('2020-11-06'),
#                Date.parse('2021-01-06'),
#                Date.parse('2021-03-06'),
#                Date.parse('2021-05-06')
#              ]
#         end
#       end

#       it 'returns the expected dates when looking at the list later' do
#         Timecop.freeze(start_date + 1.month) do
#           expect(subject.list).to eq [
#                Date.parse('2020-09-06'),
#                Date.parse('2020-11-06'),
#                Date.parse('2021-01-06'),
#                Date.parse('2021-03-06'),
#                Date.parse('2021-05-06'),
#                Date.parse('2021-07-06')
#              ]
#         end
#       end
#     end

#     context 'semi_monthly' do
#       let(:bill) do
#         create(
#           :bill,
#           account: account,
#           creator: user,
#           frequency: 'semi_monthly',
#           day_one: 1,
#           day_two: 18,
#           starts_on: start_date
#         )
#       end

#       it 'returns the expected dates' do
#         Timecop.freeze(start_date) do
#           expect(subject.list).to eq [
#                Date.parse('2020-06-18'),
#                Date.parse('2020-07-01'),
#                Date.parse('2020-07-18'),
#                Date.parse('2020-08-01'),
#                Date.parse('2020-08-18'),
#                Date.parse('2020-09-01'),
#                Date.parse('2020-09-18'),
#                Date.parse('2020-10-01'),
#                Date.parse('2020-10-18'),
#                Date.parse('2020-11-01'),
#                Date.parse('2020-11-18'),
#                Date.parse('2020-12-01'),
#                Date.parse('2020-12-18'),
#                Date.parse('2021-01-01'),
#                Date.parse('2021-01-18'),
#                Date.parse('2021-02-01'),
#                Date.parse('2021-02-18'),
#                Date.parse('2021-03-01'),
#                Date.parse('2021-03-18'),
#                Date.parse('2021-04-01'),
#                Date.parse('2021-04-18'),
#                Date.parse('2021-05-01'),
#                Date.parse('2021-05-18'),
#                Date.parse('2021-06-01')
#              ]
#         end
#       end
#     end

#     context 'quarterly' do
#       let(:bill) do
#         create(
#           :bill,
#           account: account,
#           creator: user,
#           frequency: 'quarterly',
#           day_one: 1,
#           month_one: 3,
#           starts_on: start_date
#         )
#       end

#       it 'returns the expected dates' do
#         Timecop.freeze(start_date) do
#           expect(subject.list).to eq [
#                Date.parse('2020-06-01'),
#                Date.parse('2020-09-01'),
#                Date.parse('2020-12-01'),
#                Date.parse('2021-03-01'),
#                Date.parse('2021-06-01')
#              ]
#         end
#       end
#     end

#     context 'semi_yearly' do
#       let(:bill) do
#         create(
#           :bill,
#           account: account,
#           creator: user,
#           frequency: 'semi_yearly',
#           day_one: 1,
#           month_one: 3,
#           day_two: 1,
#           month_two: 9,
#           starts_on: Date.today
#         )
#       end

#       it 'returns the expected dates' do
#         Timecop.freeze(start_date) do
#           expect(subject.list).to eq [
#                Date.parse('2020-09-01'),
#                Date.parse('2021-03-01'),
#                Date.parse('2021-09-01'),
#                Date.parse('2022-03-01')
#              ]
#         end
#       end
#     end

#     context 'yearly' do
#       let(:start_date) { Date.parse('2020-03-01') }
#       let(:bill) do
#         create(
#           :bill,
#           account: account,
#           creator: user,
#           frequency: 'yearly',
#           day_one: 1,
#           month_one: 3,
#           starts_on: start_date
#         )
#       end

#       it 'returns the expected dates' do
#         Timecop.freeze(start_date) do
#           expect(subject.list).to eq [
#                Date.parse('2020-03-01'),
#                Date.parse('2021-03-01'),
#                Date.parse('2022-03-01'),
#                Date.parse('2023-03-01'),
#                Date.parse('2024-03-01'),
#                Date.parse('2025-03-01'),
#                Date.parse('2026-03-01'),
#                Date.parse('2027-03-01'),
#                Date.parse('2028-03-01'),
#                Date.parse('2029-03-01'),
#                Date.parse('2030-03-01')
#              ]
#         end
#       end
#     end
#   end

#   describe '#next_date' do
#     let(:start_date) { Date.parse('2020-06-18') }

#     let(:bill) do
#       create(
#         :bill,
#         account: account,
#         creator: user,
#         frequency: 'onetime',
#         day_one: 6,
#         starts_on: Date.today
#       )
#     end
#     it 'returns the expected date for a onetime if its in the future' do
#       Timecop.freeze(start_date) {}
#     end
#   end
# end
