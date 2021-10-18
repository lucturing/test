# == Schema Information
#
# Table name: bill_payments
#
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  bill_idempotency_key     :string
#  canceled_at              :datetime
#  canceler_type            :string
#  context                  :string           default("billpay"), not null
#  counterparty_notified_at :datetime
#  deliver_by_date          :date
#  due_date                 :date             not null
#  from_type                :string           not null
#  memo                     :string
#  original_send_date       :date
#  processed_at             :datetime
#  remediation_expired_at   :datetime
#  send_date                :date             not null
#  source_synced_at         :datetime
#  tp_error                 :string
#  tp_status                :string
#  transaction_appeared_at  :date
#  user_edited_amount       :boolean          default(FALSE)
#  will_deliver             :boolean          default(TRUE), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer          not null
#  bill_counterparty_id     :integer
#  bill_id                  :integer
#  canceler_id              :integer
#  creator_id               :integer          not null
#  from_id                  :integer          not null
#  tp_id                    :string
#
# Indexes
#
#  index_bill_payments_on_account_id                  (account_id)
#  index_bill_payments_on_bill_counterparty_id        (bill_counterparty_id)
#  index_bill_payments_on_bill_id                     (bill_id)
#  index_bill_payments_on_bill_idempotency_key        (bill_idempotency_key) UNIQUE
#  index_bill_payments_on_canceled_at                 (canceled_at)
#  index_bill_payments_on_context                     (context)
#  index_bill_payments_on_counterparty_notified_at    (counterparty_notified_at)
#  index_bill_payments_on_deliver_by_date             (deliver_by_date)
#  index_bill_payments_on_from_id_and_from_type       (from_id,from_type)
#  index_bill_payments_on_send_date_and_processed_at  (send_date,processed_at)
#  index_bill_payments_on_tp_id                       (tp_id)
#  index_bill_payments_on_tp_status                   (tp_status)
#  index_bill_payments_on_transaction_appeared_at     (transaction_appeared_at)
#  index_bill_payments_on_will_deliver                (will_deliver)
#
require 'rails_helper'
require 'support/shared_examples/a_payment_digestable_model'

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
      starts_on: Date.current,
      day_one: 10.days.from_now.day,
      account: account,
      bill_counterparty: bcp,
      creator: user
    )
  end
  let!(:bp) { bill.bill_payments.first }

  it_behaves_like(
    'a payment_digestable model',
    paysomeone_context: PaySomeone::Query::BILL_CONTEXT
  )

  describe '.enqueue_eligible_for_processing' do
    let!(:bp2) do
      create(
        :bill_payment,
        send_date: 2.days.from_now,
        account: account,
        from: account,
        creator: user,
        due_date: 10.days.from_now,
        bill_counterparty: bcp
      )
    end

    it 'enqueues a job for eligible bill payments' do
      expect(BillPayments::ProcessorJob).to receive(:perform_later).with(
        id: bp.id
      )
      described_class.enqueue_eligible_for_processing
    end
  end

  describe '.enqueue_pay_someone_notifications' do
    let!(:sendable) do
      create(
        :bill_payment,
        send_date: Date.current,
        account: account,
        from: account,
        creator: user,
        due_date: 10.days.from_now,
        bill_counterparty: bcp,
        context: PaySomeone::Query::CONTEXT,
        tp_status: 'sent',
        tp_id: 'bp_123'
      )
    end
    let!(:bp2) do
      create(
        :bill_payment,
        send_date: 2.days.from_now,
        account: account,
        from: account,
        creator: user,
        due_date: 10.days.from_now,
        bill_counterparty: bcp,
        tp_id: 'bp_1234'
      )
    end

    it 'enqueues a job for an eligible payment' do
      expect(PaySomeone::NotifyRecipientsJob).to receive(:perform_later).with(
        obj_id: sendable.id,
        obj_type: 'BillPayment'
      )
      described_class.enqueue_pay_someone_notifications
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

  describe '#editable?' do
    pending
  end

  describe '#autopay?' do
    pending
  end

  describe '#eligible_for_remediation?' do
    pending
  end

  describe '#derived_send_date' do
    pending
  end

  describe '#set_send_date' do
    pending
  end

  describe '#set_bill_idempotency_key' do
    pending
  end

  describe '#mark_canceled' do
    pending
  end

  describe '#update_from_tp' do
    pending
  end

  describe '#canceled?' do
    pending
  end

  describe '#tp_params' do
    pending
  end

  describe '#update_from_tp_data' do
    pending
  end

  describe '#update_amount_and_reissue' do
    pending
  end

  describe '#run_predictions' do
    it 'is called on create' do
      bp =
        build(
          :bill_payment,
          send_date: 2.days.from_now,
          account: account,
          from: account,
          creator: user,
          due_date: 10.days.from_now,
          bill_counterparty: bcp
        )
      expect(bp).to receive(:run_predictions)
      bp.save
    end

    it 'creates the expected prediction item' do
      item = bp.prediction_items.first
      expect(item.amount_in_cents).to eq bp.amount_in_cents
      expect(item.amount_type).to eq 'debit'
      expect(item.code).to eq 'BillPayment'
      expect(item.status).to eq 'active'
      expect(item.confidence_score).to eq 100
      expect(item.account).to eq account
    end
  end

  describe '#update_prediction_data' do
    let!(:bp2) do
      create(
        :bill_payment,
        send_date: 2.days.from_now,
        account: account,
        from: account,
        creator: user,
        due_date: 10.days.from_now,
        bill_counterparty: bcp
      )
    end
    let(:pt) { bp2.reload.prediction_items.first.possible_trans.first }

    it 'returns true if there are no predictions' do
      bp2.prediction_items.destroy_all
      expect(bp2.update_prediction_data).to eq true
    end

    it 'is called when the amount updates' do
      expect(bp2).to receive(:update_prediction_data).and_call_original
      bp2.update(amount_in_cents: 10_001)
      expect(pt.reload.amount_in_cents).to eq -10_001
    end

    it 'expires the possible trans if the status becomes error' do
      expect(pt.expired_at).to eq nil
      expect(bp2).to receive(:update_prediction_data).and_call_original
      bp2.update(tp_status: 'error')
      expect(pt.reload.expired_at).to_not eq nil
    end

    it 'expires the possible trans if the status becomes returned' do
      expect(pt.expired_at).to eq nil
      expect(bp2).to receive(:update_prediction_data).and_call_original
      bp2.update(tp_status: 'returned')
      expect(pt.reload.expired_at).to_not eq nil
    end

    it 'expires the possible trans if the status becomes canceled' do
      expect(pt.expired_at).to eq nil
      expect(bp2).to receive(:update_prediction_data).and_call_original
      bp2.update(tp_status: 'canceled')
      expect(pt.reload.expired_at).to_not eq nil
    end

    it 'expires the possible trans if the transaction appeared at timestamp is set' do
      expect(pt.expired_at).to eq nil
      expect(bp2).to receive(:update_prediction_data).and_call_original
      bp2.update(transaction_appeared_at: Time.now.utc)
      expect(pt.reload.expired_at).to_not eq nil
    end
  end

  describe '#instrument_save' do
    it 'is called on update' do
      expect(bp).to receive(:instrument_save)
      bp.update!(memo: 'hi honeybee this is a bill payment')
    end

    describe 'balance information' do
      let(:partner) { account.users.last }
      let(:message_handler) { double(:message_handler, do_stuff_with: nil) }
      let!(:subscriber) do
        Notifications::Event.subscribe(
          Notifications::Event::BILL_PAYMENT_SAVED
        ) { |payload| message_handler.do_stuff_with(payload.to_h) }
      end
      after { Notifications::Event.unsubscribe(subscriber) }

      context 'on update' do
        it 'instruments an event for each account owner' do
          bp.update!(amount_in_cents: 8_675_309)

          expect(message_handler).to have_received(:do_stuff_with)
            .with(
              id: bp.id,
              user_id: user.id,
              account_id: account.id,
              affects_bill_reserve?: true
            )
            .once
          expect(message_handler).to have_received(:do_stuff_with)
            .with(
              id: bp.id,
              user_id: partner.id,
              account_id: account.id,
              affects_bill_reserve?: true
            )
            .once
        end
      end

      context 'on create' do
        let(:bp) do
          build :bill_payment,
                send_date: 2.days.from_now,
                account: account,
                from: account,
                creator: user,
                due_date: 10.days.from_now,
                bill_counterparty: bcp
        end

        it 'instruments an event for each account owner' do
          bp.save!

          expect(message_handler).to have_received(:do_stuff_with)
            .with(
              id: bp.id,
              user_id: user.id,
              account_id: account.id,
              affects_bill_reserve?: true
            )
            .once
          expect(message_handler).to have_received(:do_stuff_with)
            .with(
              id: bp.id,
              user_id: partner.id,
              account_id: account.id,
              affects_bill_reserve?: true
            )
            .once
        end
      end
    end
  end
end
