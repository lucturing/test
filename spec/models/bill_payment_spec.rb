# == Schema Information
#
# Table name: bill_payments
#
#  id                   :bigint           not null, primary key
#  amount_in_cents      :integer          not null
#  bill_idempotency_key :string
#  canceled_at          :datetime
#  canceler_type        :integer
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
#
# Indexes
#
#  index_bill_payments_on_account_id                  (account_id)
#  index_bill_payments_on_bill_counterparty_id        (bill_counterparty_id)
#  index_bill_payments_on_bill_id                     (bill_id)
#  index_bill_payments_on_bill_idempotency_key        (bill_idempotency_key) UNIQUE
#  index_bill_payments_on_canceled_at                 (canceled_at)
#  index_bill_payments_on_cashed_on                   (cashed_on)
#  index_bill_payments_on_deliver_by_date             (deliver_by_date)
#  index_bill_payments_on_send_date_and_processed_at  (send_date,processed_at)
#  index_bill_payments_on_tp_id                       (tp_id)
#  index_bill_payments_on_tp_status                   (tp_status)
#
require 'rails_helper'

RSpec.describe BillPayment, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  describe '.enqueue_eligible_for_processing' do
    let!(:bill_payment) do
      create(
        :bill_payment,
        account: account,
        creator: user,
        due_date: 10.days.from_now,
        send_date: Date.today
      )
    end
    let!(:bill_payment2) do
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
        id: bill_payment.id
      )
      described_class.enqueue_eligible_for_processing
    end
  end
end
