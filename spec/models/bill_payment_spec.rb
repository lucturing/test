# == Schema Information
#
# Table name: bill_payments
#
<<<<<<< HEAD
#  id                   :bigint           not null, primary key
#  amount_in_cents      :integer          not null
#  bill_idempotency_key :string
#  canceled_at          :datetime
#  canceler_type        :string
#  cashed_on            :date
#  deliver_by_date      :date
#  due_date             :date             not null
#  memo                 :string
#  processed_at         :datetime
#  send_date            :date             not null
#  tp_error             :string
#  tp_status            :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :integer          not null
#  bill_counterparty_id :integer
#  bill_id              :integer
#  canceler_id          :integer
#  creator_id           :integer          not null
#  tp_id                :string
=======
#  id                     :bigint           not null, primary key
#  amount_in_cents        :integer          not null
#  bill_idempotency_key   :string
#  canceled_at            :datetime
#  canceler_type          :string
#  cashed_on              :date
#  context                :string           default("billpay"), not null
#  deliver_by_date        :date
#  due_date               :date             not null
#  memo                   :string
#  original_send_date     :date
#  processed_at           :datetime
#  remediation_expired_at :datetime
#  send_date              :date             not null
#  tp_error               :string
#  tp_status              :string
#  will_deliver           :boolean          default(TRUE), not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  account_id             :integer          not null
#  bill_counterparty_id   :integer
#  bill_id                :integer
#  canceler_id            :integer
#  creator_id             :integer          not null
#  tp_id                  :string
>>>>>>> 588170cc95b05a967c2ef3515e5c2db55d32f09d
#
# Indexes
#
#  index_bill_payments_on_account_id                  (account_id)
#  index_bill_payments_on_bill_counterparty_id        (bill_counterparty_id)
#  index_bill_payments_on_bill_id                     (bill_id)
#  index_bill_payments_on_bill_idempotency_key        (bill_idempotency_key) UNIQUE
#  index_bill_payments_on_canceled_at                 (canceled_at)
#  index_bill_payments_on_cashed_on                   (cashed_on)
<<<<<<< HEAD
=======
#  index_bill_payments_on_context                     (context)
>>>>>>> 588170cc95b05a967c2ef3515e5c2db55d32f09d
#  index_bill_payments_on_deliver_by_date             (deliver_by_date)
#  index_bill_payments_on_send_date_and_processed_at  (send_date,processed_at)
#  index_bill_payments_on_tp_id                       (tp_id)
#  index_bill_payments_on_tp_status                   (tp_status)
#  index_bill_payments_on_will_deliver                (will_deliver)
#
require 'rails_helper'

RSpec.describe BillPayment, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:bcp) do
    create(
      :bill_counterparty,
      account: account,
      creator: user,
      payment_method: 'check',
      street_address_1: '10 Something St',
      tp_id: 'bcp_123'
    )
  end
  let(:bill) do
    create(
      :bill,
      frequency: 'monthly',
      starts_on: Date.today,
      day_one: 10.days.from_now.day,
      account: account,
      bill_counterparty: bcp,
      creator: user
    )
  end
  let!(:bp) { bill.bill_payments.first }

  describe '.enqueue_eligible_for_processing' do
    let!(:bp2) do
      create(
        :bill_payment,
        send_date: 2.days.from_now,
        account: account,
        creator: user,
        due_date: 10.days.from_now
      )
    end

    it 'enqueues a job for eligible bill payments' do
      expect(BillPayments::ProcessorJob).to receive(:perform_later).with(
        id: bp.id
      )
      described_class.enqueue_eligible_for_processing
    end
  end

  describe '#enroll_in_tp' do
    let(:reg) { BillPayments::Registerer.new(payment: bp) }

    before { bp.update(tp_status: nil) }

    it 'does nothing if the payment is already enrolled' do
      bp.update(tp_id: 'bp_123')
      expect(BillPayments::Registerer).to_not receive(:new)
      expect(bp.enroll_in_tp).to eq false
    end

    context 'for a payment with no bill' do
      before { bp.update(bill_id: nil) }

      it 'registers the payment if valid' do
        expect(reg).to receive(:process).with(
          retry_date_errors: true
        ).and_return true
        expect(BillPayments::Registerer).to receive(:new).with(
          payment: bp
        ).and_return reg
        bp.enroll_in_tp
      end
    end

    context 'for a payment with a bill' do
      it 'does nothing if the bill is deleted' do
        bill.update(deleted_at: Time.now.utc)
        expect(BillPayments::Registerer).to_not receive(:new)
        expect(bp.enroll_in_tp).to eq false
      end

      it 'does nothing if the counterparty is tracked only' do
        bcp.update(payment_method: 'tracked', street_address_1: nil)
        expect(BillPayments::Registerer).to_not receive(:new)
        expect(bp.enroll_in_tp).to eq false
      end

      it 'calls the registerer if everything is valid' do
        expect(reg).to receive(:process).with(
          retry_date_errors: true
        ).and_return true
        expect(BillPayments::Registerer).to receive(:new).with(
          payment: bp
        ).and_return reg
        bp.enroll_in_tp
      end
    end
  end
end
