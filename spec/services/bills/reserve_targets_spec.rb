require 'rails_helper'

RSpec.describe Bills::ReserveTargets do
  let_it_be(:reserve_window_days) { 30 }
  let_it_be(:account) do
    create(:account, bill_reserve_window_days: reserve_window_days)
  end
  let_it_be(:user) { account.users.first }
  let_it_be(:partner) { account.users.last }
  let_it_be(:cp) { create :counterparty, :ach, creator: user }

  let_it_be(:smart_monthly) do
    create(
      :bill,
      :skip_payment_creation,
      account: account,
      creator: user,
      starts_on: Date.current,
      day_one: 1.day.from_now.day,
      amount_in_cents: 100_00,
      frequency: 'monthly',
      reserve_mode: 'smart'
    )
  end

  let_it_be(:smart_weekly) do
    create(
      :bill,
      :skip_payment_creation,
      account: account,
      creator: user,
      starts_on: Date.current,
      day_one: 1.day.from_now.wday,
      amount_in_cents: 25_00,
      frequency: 'weekly',
      reserve_mode: 'smart'
    )
  end

  let_it_be(:manual_monthly) do
    create(
      :bill,
      :skip_payment_creation,
      account: account,
      creator: user,
      starts_on: Date.current,
      day_one: 1.day.from_now.day,
      amount_in_cents: 100_00,
      frequency: 'monthly',
      reserve_mode: 'manual'
    )
  end

  let_it_be(:manual_later_quarterly) do
    create(
      :bill,
      :skip_payment_creation,
      account: account,
      creator: user,
      starts_on: 3.months.from_now,
      day_one: 1.day.from_now.day,
      amount_in_cents: 1000_00,
      frequency: 'monthly',
      reserve_mode: 'manual'
    )
  end

  let_it_be(:monthly_br) do
    manual_monthly.bill_reserve.tap do |br|
      create(
        :ledger_item,
        credit_amount_in_cents: 100_00,
        ending_balance_in_cents: 100_00,
        subaccount: br,
        source: create(:tran)
      )
    end
  end
  let_it_be(:quarterly_br) do
    manual_later_quarterly.bill_reserve.tap do |br|
      create(
        :ledger_item,
        credit_amount_in_cents: 200_00,
        ending_balance_in_cents: 200_00,
        subaccount: br,
        source: create(:tran)
      )
    end
  end

  # manually creating these bill payments because this spec flaps based on what month it is and it's annoying
  let_it_be(:bill_payments) do
    [
      create(
        :bill_payment,
        amount_in_cents: smart_monthly.amount_in_cents,
        due_date: 1.day.from_now,
        bill: smart_monthly,
        account: account
      ),
      create(
        :bill_payment,
        amount_in_cents: smart_weekly.amount_in_cents,
        due_date: 2.days.from_now,
        bill: smart_weekly,
        account: account
      ),
      create(
        :bill_payment,
        amount_in_cents: smart_weekly.amount_in_cents,
        due_date: 1.week.from_now,
        bill: smart_weekly,
        account: account
      ),
      create(
        :bill_payment,
        amount_in_cents: smart_weekly.amount_in_cents,
        due_date: 2.weeks.from_now,
        bill: smart_weekly,
        account: account
      ),
      create(
        :bill_payment,
        amount_in_cents: smart_weekly.amount_in_cents,
        due_date: 3.weeks.from_now,
        bill: smart_weekly,
        account: account
      ),
      create(
        :bill_payment,
        amount_in_cents: manual_monthly.amount_in_cents,
        due_date: 3.weeks.from_now,
        bill: manual_monthly,
        account: account
      ),
      create(
        :bill_payment,
        amount_in_cents: manual_later_quarterly.amount_in_cents,
        due_date: 3.months.from_now,
        bill: manual_later_quarterly,
        account: account
      )
    ]
  end

  let(:subject) { described_class.new(account: account) }

  describe '#total_bill_reserve_target' do
    it 'should include both manual and smart totals' do
      #   100_00
      # +  25_00
      # +  25_00
      # +  25_00
      # +  25_00
      # + 100_00
      expect(subject.total_bill_reserve_target).to eq 300_00
    end
  end

  describe '#smart_reserve_target' do
    it 'should include only smart totals' do
      #   100_00
      # +  25_00
      # +  25_00
      # +  25_00
      # +  25_00
      expect(subject.smart_reserve_target).to eq 200_00
    end
  end

  describe '#manual_reserve_target' do
    it 'should include only smart totals' do
      #   100_00
      expect(subject.manual_reserve_target).to eq 100_00
    end
  end
end
