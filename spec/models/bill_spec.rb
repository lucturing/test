# == Schema Information
#
# Table name: bills
#
#  id                              :bigint           not null, primary key
#  amount_basis                    :string
#  amount_in_cents                 :integer          not null
#  autopay                         :boolean          default(FALSE)
#  autopay_enabled_at              :datetime
#  cached_schedule                 :jsonb
#  category                        :string
#  day_one                         :integer          not null
#  day_two                         :integer
#  deleted_at                      :datetime
#  emoji                           :string           default("🦄"), not null
#  frequency                       :string           default("monthly"), not null
#  from_type                       :string
#  month_one                       :integer
#  month_two                       :integer
#  name                            :string           not null
#  notes                           :text
#  reserve_mode                    :string           default("smart"), not null
#  source_type                     :string
#  split_data                      :jsonb            not null
#  starts_on                       :date             not null
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  account_id                      :integer          not null
#  counterparty_id                 :bigint
#  creator_id                      :integer          not null
#  deleter_id                      :integer
#  deprecated_bill_counterparty_id :integer
#  from_id                         :bigint
#  original_bill_id                :integer
#  source_id                       :integer
#
# Indexes
#
#  index_bills_on_account_id                 (account_id)
#  index_bills_on_autopay_enabled_at         (autopay_enabled_at)
#  index_bills_on_cached_schedule            (cached_schedule) USING gin
#  index_bills_on_counterparty_id            (counterparty_id)
#  index_bills_on_deleted_at                 (deleted_at)
#  index_bills_on_from                       (from_type,from_id)
#  index_bills_on_source_id                  (source_id)
#  index_bills_on_source_type_and_source_id  (source_type,source_id)
#
require 'rails_helper'

RSpec.describe Bill, :include_vault_client, type: :model do
  context 'counterparty validation' do
    it 'does not validate when autopay is false' do
      expect(build(:bill, autopay: false)).to_not(
        validate_presence_of(:counterparty)
      )
    end

    it 'does validate when autopay is true' do
      expect(build(:bill, autopay: true)).to validate_presence_of(:counterparty)
    end
  end

  let_it_be(:account) { create(:account) }
  let_it_be(:user) { account.users.first }

  describe '.enqueue_future_payment_creation' do
    include ActiveJob::TestHelper

    let!(:bill) do
      create(
        :bill,
        :skip_payment_creation,
        creator: user,
        account: account,
        frequency: 'yearly',
        amount_in_cents: 12_345,
        starts_on: 1.day.from_now,
        month_one: 1.day.from_now.month,
        day_one: 1.day.from_now.day
      )
    end
    let!(:archived_bill) do
      create :bill,
             :skip_payment_creation,
             creator: user,
             account: account,
             frequency: 'yearly',
             amount_in_cents: 12_345,
             starts_on: 1.day.from_now,
             month_one: 1.day.from_now.month,
             day_one: 1.day.from_now.day,
             deleted_at: Time.current
    end
    let!(:bps) do
      [bill, archived_bill].map do |b|
        create :bill_payment, bill: b, due_date: Date.current
      end
    end

    it 'enqueues payment creation jobs' do
      expect { described_class.enqueue_future_payment_creation }.to enqueue_job(
        Bills::EnsureUpcomingPaymentsJob
      ).with(bill_id: bill.id)
    end

    it 'does not enqueue payment creation jobs for deleted bills' do
      expect { described_class.enqueue_future_payment_creation }.to_not(
        enqueue_job(Bills::EnsureUpcomingPaymentsJob).with(
          bill_id: archived_bill.id
        )
      )
    end

    after do
      clear_enqueued_jobs
      clear_performed_jobs
    end
  end

  describe 'model callbacks' do
    let(:new_account) { create :account }
    let(:new_bill) { build(:bill, creator: user, account: new_account) }

    describe 'after_create' do
      it 'sets "has_has_bill" to true on parent account' do
        expect { expect(new_bill.save).to be true }.to change {
            new_account.reload.has_had_bill?
          }
          .from(false)
          .to(true)
      end
    end
  end

  describe '#associatable_bill_payments' do
    let_it_be(:bill) do
      create(
        :bill,
        :skip_payment_creation,
        creator: user,
        account: account,
        frequency: 'yearly',
        amount_in_cents: 12_345,
        starts_on: 1.day.from_now,
        month_one: 1.day.from_now.month,
        day_one: 1.day.from_now.day
      )
    end

    let_it_be(:two_weeks_past_due) do
      create :bill_payment, due_date: 2.weeks.ago, bill: bill
    end
    let_it_be(:paid_in_past) do
      create :bill_payment, :paid, due_date: 1.day.ago, bill: bill
    end
    let_it_be(:paid) do
      create :bill_payment, :paid, due_date: Date.current, bill: bill
    end
    let_it_be(:due_in_seven_months) do
      create :bill_payment, due_date: 7.months.from_now, bill: bill
    end
    let_it_be(:canceled) do
      create :bill_payment, :canceled, due_date: 1.day.from_now, bill: bill
    end
    let_it_be(:skipped) do
      create :bill_payment, :skipped, due_date: 2.days.from_now, bill: bill
    end
    let_it_be(:errored) do
      create :bill_payment, :errored, due_date: 3.days.from_now, bill: bill
    end

    it 'only returns bill payments less than six months away' do
      expect(bill.associatable_bill_payments).to contain_exactly(
        two_weeks_past_due
      )
    end

    context 'gelly bills' do
      it 'returns bill payments less than six months away, or unpaid past-due' do
        expect(
          bill.associatable_bill_payments(include_paid: true).pluck(:id)
        ).to contain_exactly(*[two_weeks_past_due, paid].map(&:id))
      end
    end
  end

  describe '#mark_fte_seen' do
    it 'marks the proper FTE seen for a smart bill' do
      expect do
        create(:bill, creator: user, account: account, reserve_mode: :smart)
      end.to(
        change { user.reload.seen_ftes }
          .from([])
          .to([Bill::SMART_RESERVE_SETUP_FTE])
      )
    end

    it 'marks the proper FTE seen for a flex bill' do
      expect do
        create(:bill, creator: user, account: account, reserve_mode: :manual)
      end.to(
        change { user.reload.seen_ftes }
          .from([])
          .to([Bill::FLEX_RESERVE_SETUP_FTE])
      )
    end
  end

  describe 'complex scopes' do
    let_it_be(:bill) do
      create(
        :bill,
        :skip_payment_creation,
        creator: user,
        account: account,
        frequency: 'monthly',
        day_one: 5,
        amount_in_cents: 12_345,
        starts_on: Date.current
      )
    end
    let_it_be(:outstanding) do
      create :bill_payment, due_date: Date.today, bill: bill
    end
    let_it_be(:non_outstanding_bill) do
      create(
        :bill,
        :skip_payment_creation,
        name: 'Non outstanding',
        creator: user,
        account: account,
        frequency: 'monthly',
        day_one: 5,
        amount_in_cents: 12_345,
        starts_on: Date.current
      )
    end
    let_it_be(:non_outstanding_bp) do
      create :bill_payment,
             :skipped,
             due_date: Date.tomorrow,
             bill: non_outstanding_bill
    end

    describe '#with_next_outstanding_payment' do
      it 'returns bills that have a next outstanding payment' do
        expect(
          described_class.with_next_outstanding_bill_payment
        ).to contain_exactly(bill)
      end

      context 'when optional is true' do
        it 'returns all bills' do
          expect(
            described_class.with_next_outstanding_bill_payment(optional: true)
          ).to contain_exactly(bill, non_outstanding_bill)
        end

        context 'ordering by bill_payment due date' do
          let_it_be(:new_bill) do
            create(
              :bill,
              :skip_payment_creation,
              creator: user,
              account: account,
              name: 'New bill',
              frequency: 'monthly',
              day_one: 5,
              amount_in_cents: 12_345,
              starts_on: Date.current
            )
          end

          let_it_be(:past_paid) do
            create :bill_payment, :paid, due_date: 2.weeks.ago, bill: bill
          end
          let_it_be(:past_due) do
            create :bill_payment, due_date: 1.week.ago, bill: bill
          end

          let_it_be(:long_past_skipped) do
            create :bill_payment,
                   :skipped,
                   due_date: 2.months.ago,
                   bill: non_outstanding_bill
          end
          let_it_be(:past_skipped) do
            create :bill_payment,
                   :skipped,
                   due_date: 1.month.ago,
                   bill: non_outstanding_bill
          end

          let_it_be(:future_unpaid) do
            create :bill_payment, due_date: 3.weeks.from_now, bill: new_bill
          end

          it 'orders by outstanding ASC (earliest); if no outstanding, then completed DESC (latest)' do
            expect(
              described_class
                .with_next_outstanding_bill_payment(optional: true)
                .pluck(:id)
            ).to eq([bill.id, non_outstanding_bill.id, new_bill.id])
          end
        end
      end
    end
  end

  describe '#create_upcoming_payments' do
    let(:bill) do
      build(
        :bill,
        creator: user,
        account: account,
        frequency: 'monthly',
        day_one: 5,
        amount_in_cents: 12_345,
        starts_on: Date.current
      )
    end

    before do
      # support Bill#schedule delegating to PaymentCreator for schedule
      allow(Bills::PaymentCreator).to receive(:new)
        .with(bill: bill)
        .and_call_original
    end

    it 'is called on create' do
      expect(bill).to receive(:create_upcoming_payments)
      bill.save
    end

    it 'triggers the payment creator' do
      creator = Bills::PaymentCreator.new(bill: bill)
      expect(creator).to receive(:process)
      expect(Bills::PaymentCreator).to receive(:new).with(
        bill: bill
      ).and_return creator
      bill.save
    end

    it 'regenerates a cached schedule on the bill' do
      Timecop.freeze(Date.current.change(day: 4)) do
        expected = bill.schedule.map(&:to_s)

        expect { bill.save }.to(
          change { bill.cached_schedule }.from([]).to(expected)
        )
      end
    end
  end

  describe '#historical_and_upcoming_schedule' do
    let(:bill) do
      create(
        :bill,
        :skip_payment_creation,
        creator: user,
        account: account,
        frequency: 'monthly',
        day_one: today.day,
        amount_in_cents: 12_345,
        starts_on: today
      )
    end
    let(:today) { Date.parse('2022-08-08') }
    let!(:next_bp) { create :bill_payment, bill: bill, due_date: today }

    before { Timecop.freeze(today) }
    after { Timecop.return }

    context 'no past payments' do
      it 'returns all schedule dates up to a year in the future' do
        expect(bill.historical_and_upcoming_schedule).to eq(
          [
            today,
            today + 1.month,
            today + 2.months,
            today + 3.months,
            today + 4.months,
            today + 5.months,
            today + 6.months,
            today + 7.months,
            today + 8.months,
            today + 9.months,
            today + 10.months,
            today + 11.months,
            today + 12.months
          ]
        )
      end
    end

    context 'past-due pending payments' do
      let!(:old_skipped_bp) do
        create :bill_payment, :skipped, bill: bill, due_date: today - 3.days
      end
      let!(:old_paid_bp) do
        create :bill_payment, :paid, bill: bill, due_date: today - 4.days
      end
      let!(:very_old_unpaid_bp) do
        create :bill_payment, bill: bill, due_date: today - 32.days
      end

      it 'returns past-due and paid payments from the past 30 days + all scheduled dates up to a year in the future' do
        expect(bill.historical_and_upcoming_schedule).to eq(
          [
            old_paid_bp.due_date,
            old_skipped_bp.due_date,
            today,
            today + 1.month,
            today + 2.months,
            today + 3.months,
            today + 4.months,
            today + 5.months,
            today + 6.months,
            today + 7.months,
            today + 8.months,
            today + 9.months,
            today + 10.months,
            today + 11.months,
            today + 12.months
          ]
        )
      end
    end

    context 'one-off rescheduled payments' do
      let!(:old_skipped_bp) do
        create :bill_payment, :skipped, bill: bill, due_date: today - 3.days
      end
      let!(:old_paid_bp) do
        create :bill_payment, :paid, bill: bill, due_date: today - 4.days
      end
      let!(:next_bp) do
        create :bill_payment,
               bill: bill,
               original_due_date: today,
               due_date: today + 3.days
      end
      let!(:next_next_bp) do
        create :bill_payment,
               bill: bill,
               original_due_date: today + 2.months,
               due_date: today + 2.months - 3.days
      end

      it 'returns existing payments from the past 30 days + all scheduled dates up to a year in the future' do
        expect(bill.historical_and_upcoming_schedule).to eq(
          [
            old_paid_bp.due_date,
            old_skipped_bp.due_date,
            next_bp.due_date,
            today + 1.month,
            next_next_bp.due_date,
            today + 3.months,
            today + 4.months,
            today + 5.months,
            today + 6.months,
            today + 7.months,
            today + 8.months,
            today + 9.months,
            today + 10.months,
            today + 11.months,
            today + 12.months
          ]
        )
      end
    end
  end

  describe '#next_unpaid_due_date' do
    let!(:bill) do
      create(
        :bill,
        creator: user,
        account: account,
        frequency: 'monthly',
        day_one: 1.day.from_now.day,
        amount_in_cents: 12_345,
        starts_on: Date.current
      )
    end

    let(:bill_payment) { bill.bill_payments.first }

    context 'bill payment is unpaid' do
      it 'returns the next unpaid bill payments date' do
        expect(bill.next_unpaid_due_date).to eq(bill_payment.due_date)
      end
    end

    context 'bill payment is skipped' do
      before { bill_payment.mark_skipped(skipped_by: user) }

      it 'returns the next date after the skipped bill' do
        expect(bill.next_unpaid_due_date).to eq(bill_payment.due_date + 1.month)
      end
    end

    context 'bill payment has been marked paid' do
      before { bill_payment.update(transaction_appeared_at: Time.current) }

      it 'returns the next date after the paid bill' do
        expect(bill.next_unpaid_due_date).to eq(bill_payment.due_date + 1.month)
      end
    end

    context 'no unpaid or skipped bill payments exist' do
      before do
        bill.bill_payments.map { |bp| bp.mark_skipped(skipped_by: user) }
      end

      it 'returns the next date after the paid bill' do
        expect(bill.next_unpaid_due_date).to eq(bill_payment.due_date + 1.month)
      end
    end
  end

  describe '#generate_bill_reserve' do
    let(:bill) do
      build(
        :bill,
        :skip_payment_creation,
        reserve_mode: reserve_mode,
        creator: user,
        account: account,
        frequency: 'monthly',
        day_one: 1.day.from_now.day,
        amount_in_cents: 12_345,
        starts_on: Date.current
      )
    end

    context 'smart reserve' do
      let(:reserve_mode) { 'smart' }

      it 'is called on save' do
        expect(bill).to receive(:generate_bill_reserve).and_call_original
        expect { bill.save }.to_not(
          change do
            bill.persisted? ? bill.reload.bill_reserve : bill.bill_reserve
          end.from(nil)
        )
      end
    end

    context 'manual reserve' do
      let(:reserve_mode) { 'manual' }
      it 'is called on save' do
        expect(bill).to receive(:generate_bill_reserve).and_call_original
        expect { bill.save }.to change {
            bill.persisted? ? bill.reload.bill_reserve : bill.bill_reserve
          }
          .from(nil)
          .to(a_kind_of(BillReserve))
      end
    end
  end

  describe '#underfunded?' do
    let!(:bill) do
      create(
        :bill,
        :skip_payment_creation,
        reserve_mode: reserve_mode,
        creator: user,
        account: account,
        frequency: 'weekly',
        day_one: Date.current.wday,
        amount_in_cents: 123_45,
        starts_on: Date.yesterday
      )
    end

    let!(:upcoming_bp) do
      create :bill_payment,
             bill: bill,
             account: account,
             amount_in_cents: 100,
             due_date: Date.tomorrow
    end

    context 'smart reserve' do
      let(:reserve_mode) { 'smart' }

      context 'account has insufficient funds for this bills reserved payments' do
        it 'is true' do
          expect(bill.underfunded?).to be true
        end
      end

      context 'account has sufficient funds for this bill with no other bills' do
        it 'is false' do
          bill.account.update(last_available_balance: 200_00)
          expect(bill.underfunded?).to be false
        end
      end

      context 'account has sufficient funds for this bill but has other obligations' do
        let!(:other_bill) do
          create(
            :bill,
            :skip_payment_creation,
            reserve_mode: reserve_mode,
            creator: user,
            account: account,
            frequency: 'weekly',
            day_one: Date.current.wday,
            amount_in_cents: 199_99,
            starts_on: Date.yesterday
          )
        end

        let!(:other_upcoming_bp) do
          create :bill_payment,
                 bill: other_bill,
                 account: account,
                 amount_in_cents: 199_99,
                 due_date: Date.current
        end

        it 'is true' do
          bill.account.update(last_available_balance: 200_00)
          expect(bill.underfunded?).to be true
        end
      end

      context 'only one bill payment is underfunded' do
        let!(:upcoming_bp) do
          3.times.map do |n|
            create :bill_payment,
                   bill: bill,
                   account: account,
                   amount_in_cents: 5_00,
                   due_date: Date.tomorrow + (n).days
          end
        end

        it 'is true' do
          bill.account.update(last_available_balance: 10_00)
          expect(upcoming_bp.first.underfunded?).to be false
          expect(upcoming_bp.second.underfunded?).to be false
          expect(upcoming_bp.third.underfunded?).to be true
          expect(bill.underfunded?).to be true
        end
      end
    end

    context 'flex reserve' do
      let(:reserve_mode) { 'manual' }
      let(:bill_reserve) { bill.bill_reserve }

      context 'account has insufficient funds for this bills reserved payments' do
        let(:tp_account_balance) { 0 }

        it 'is true' do
          expect(bill.underfunded?).to be true
        end
      end

      context 'account has sufficient funds for this bill with no other bills, but nothing is reserved' do
        let(:tp_account_balance) { '200.00' }

        it 'is true' do
          expect(bill.underfunded?).to be true
        end
      end

      context 'BR subaccount has sufficient funds for this bill with no other bills' do
        let(:tp_account_balance) { '200.00' }
        before { bill_reserve.update!(balance_in_cents: 123_45) }

        it 'is false' do
          expect(bill.underfunded?).to be false
        end
      end

      context 'subaccount has sufficient funds for this bill but has other obligations' do
        let(:tp_account_balance) { '200.00' }

        let!(:other_bill) do
          create(
            :bill,
            :skip_payment_creation,
            reserve_mode: 'smart',
            creator: user,
            account: account,
            frequency: 'weekly',
            day_one: Date.current.wday,
            amount_in_cents: 199_99,
            starts_on: Date.yesterday
          )
        end

        let!(:other_upcoming_bp) do
          create :bill_payment,
                 bill: other_bill,
                 account: account,
                 amount_in_cents: 199_99,
                 due_date: Date.current
        end

        before { bill_reserve.update!(balance_in_cents: 123_45) }

        it 'is false' do
          expect(bill.underfunded?).to be false
        end
      end

      context 'only one bill payment is underfunded' do
        let(:tp_account_balance) { '10.00' }
        before { bill_reserve.update!(balance_in_cents: 10_00) }

        let!(:upcoming_bp) do
          3.times.map do |n|
            create :bill_payment,
                   bill: bill,
                   account: account,
                   amount_in_cents: 5_00,
                   due_date: Date.tomorrow + (n).days
          end
        end

        it 'is true' do
          expect(upcoming_bp.first.underfunded?).to be false
          expect(upcoming_bp.second.underfunded?).to be false
          expect(upcoming_bp.third.underfunded?).to be true
          expect(bill.underfunded?).to be true
        end
      end
    end
  end

  describe '#reserve_target_in_cents' do
    let!(:bill) do
      create(
        :bill,
        :skip_payment_creation,
        creator: user,
        account: account,
        frequency: 'weekly',
        day_one: Date.current.wday,
        amount_in_cents: 123_45,
        starts_on: Date.yesterday
      )
    end
    let!(:paid_bp) do
      create :bill_payment,
             :paid,
             amount_in_cents: 29_99,
             bill: bill,
             due_date: 2.weeks.ago
    end

    let!(:skipped_bp) do
      create :bill_payment,
             :skipped,
             amount_in_cents: 29_99,
             bill: bill,
             due_date: 3.weeks.ago
    end

    context 'when bill has no outstanding payments in window' do
      let!(:bp) do
        create :bill_payment,
               amount_in_cents: 99_99,
               bill: bill,
               due_date: account.bill_reserve_window_end + 1.day
      end

      it 'returns the bills amount in cents' do
        expect(bill.reserve_target_in_cents).to eq 123_45
      end
    end

    context 'when bill has one payment in window' do
      let!(:bp) do
        create :bill_payment,
               amount_in_cents: 99_99,
               bill: bill,
               due_date: account.bill_reserve_window_end - 1.day
      end

      it 'returns the outstanding payments amount in cents' do
        expect(bill.reserve_target_in_cents).to eq 99_99
      end
    end

    context 'when bill has multiple payments outstanding or in window' do
      let!(:past_due_bp) do
        create :bill_payment,
               amount_in_cents: 25_00,
               bill: bill,
               due_date: 1.week.ago
      end
      let!(:upcoming_bp) do
        create :bill_payment,
               amount_in_cents: 25_00,
               bill: bill,
               due_date: account.bill_reserve_window_end - 1.day
      end

      it 'returns the sum of all outstanding payments amount in cents' do
        expect(bill.reserve_target_in_cents).to eq 50_00
      end
    end
  end

  describe '#update_prediction_data' do
    let(:bill) do
      create :bill,
             :skip_payment_creation,
             creator: user,
             account: account,
             name: 'bob'
    end
    let(:bill_payment) { create :bill_payment, bill: bill, account: account }

    context 'when a bill name is updated' do
      let(:new_name) { 'ole greg ' }
      it 'updates the possible_tran name on prediction items associated with bill payments' do
        bill.update(name: new_name)

        bill_payment.prediction_items.each do |prediction_item|
          prediction_item.possible_trans.each do |possible_tran|
            expect(possible_tran.name).to eq new_name
          end
        end
      end

      it 'updates prediction items belonging to the bill payments when the bill name is updated' do
        expect(bill).to receive(:update_prediction_data)
        bill.update(name: new_name)
      end
    end
  end
end
