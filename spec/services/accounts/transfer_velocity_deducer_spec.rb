require 'rails_helper'

RSpec.describe Accounts::TransferVelocityDeducer do
  let!(:account) { create(:account) }
  let(:date) { Date.current.strftime('%Y-%m-%d') }

  let(:subject) { described_class.new(account: account) }

  describe '#new' do
    it 'requires an account argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end

    it 'initializes the construct for load dates' do
      expect(subject.load_dates).to eq(
        {
          check_issue: {},
          ach_credit: {},
          ach_debit: {},
          wire: {},
          astra_ach_credit: {},
          astra_ach_debit: {}
        }
      )
    end
  end

  describe '#transfers' do
    pending
  end

  describe '#recurring_transfers' do
    pending
  end

  describe '#schedule' do
    let!(:wire) do
      create :transfer,
             :wire,
             from: account,
             amount_in_cents: 100,
             process_on: Date.current
    end
    let!(:ach_debit) do
      create :transfer,
             :ach_debit,
             to: account,
             amount_in_cents: 200,
             process_on: Date.current
    end
    let!(:ach_credit) do
      create :transfer,
             :ach_credit,
             from: account,
             amount_in_cents: 300,
             process_on: Date.current
    end
    let!(:check) do
      create :transfer,
             :check,
             from: account,
             amount_in_cents: 400,
             process_on: Date.current
    end
    let!(:recurring_debit) do
      create :recurring_transfer,
             to: account,
             from: create(:counterparty, :ach, creator: account.users.first),
             amount_in_cents: 500,
             starts_at: Time.current,
             month_one: Date.current.month,
             day_one: Date.current.day
    end

    # this one should be excluded
    let!(:book) do
      create :transfer,
             :internal_book,
             account: account,
             from: account,
             amount_in_cents: 600,
             process_on: Date.current
    end

    it 'returns the schedule with the correct amounts' do
      expect(subject.schedule(range_end: 1.week.from_now)).to eq (
           {
             wire: {
               date => wire.amount_in_cents
             },
             ach_debit: {
               date =>
                 ach_debit.amount_in_cents + recurring_debit.amount_in_cents,
               (Date.parse(date) + 1.month).strftime('%Y-%m-%d') =>
                 recurring_debit.amount_in_cents,
               (Date.parse(date) + 2.month).strftime('%Y-%m-%d') =>
                 recurring_debit.amount_in_cents,
               (Date.parse(date) + 3.month).strftime('%Y-%m-%d') =>
                 recurring_debit.amount_in_cents,
               (Date.parse(date) + 4.month).strftime('%Y-%m-%d') =>
                 recurring_debit.amount_in_cents,
               (Date.parse(date) + 5.month).strftime('%Y-%m-%d') =>
                 recurring_debit.amount_in_cents,
               (Date.parse(date) + 6.month).strftime('%Y-%m-%d') =>
                 recurring_debit.amount_in_cents,
               (Date.parse(date) + 7.month).strftime('%Y-%m-%d') =>
                 recurring_debit.amount_in_cents,
               (Date.parse(date) + 8.month).strftime('%Y-%m-%d') =>
                 recurring_debit.amount_in_cents,
               (Date.parse(date) + 9.month).strftime('%Y-%m-%d') =>
                 recurring_debit.amount_in_cents,
               (Date.parse(date) + 10.month).strftime('%Y-%m-%d') =>
                 recurring_debit.amount_in_cents,
               (Date.parse(date) + 11.month).strftime('%Y-%m-%d') =>
                 recurring_debit.amount_in_cents,
               (Date.parse(date) + 12.month).strftime('%Y-%m-%d') =>
                 recurring_debit.amount_in_cents
             },
             ach_credit: {
               date => ach_credit.amount_in_cents
             },
             check_issue: {
               date => check.amount_in_cents
             },
             astra_ach_credit: {},
             astra_ach_debit: {}
           }
         )
    end
  end
end
