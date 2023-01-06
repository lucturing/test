# == Schema Information
#
# Table name: bill_payments
#
#  id                                :bigint           not null, primary key
#  amount_in_cents                   :integer          not null
#  bill_idempotency_key              :string
#  canceled_at                       :datetime
#  canceler_type                     :string
#  context                           :string           default("billpay"), not null
#  counterparty_notified_at          :datetime
#  deprecated_deliver_by_date        :date
#  deprecated_from_type              :string
#  deprecated_original_send_date     :date
#  deprecated_remediation_expired_at :datetime
#  deprecated_send_date              :date
#  deprecated_tp_error               :string
#  deprecated_tp_status              :string
#  deprecated_will_deliver           :boolean          default(TRUE)
#  due_date                          :date             not null
#  error_message                     :string
#  memo                              :string
#  payable                           :boolean          default(FALSE)
#  processed_at                      :datetime
#  source_synced_at                  :datetime
#  status                            :string           default("pending")
#  transaction_appeared_at           :date
#  user_edited_amount                :boolean          default(FALSE)
#  user_skipped_at                   :datetime
#  created_at                        :datetime         not null
#  updated_at                        :datetime         not null
#  account_id                        :integer          not null
#  bill_id                           :integer
#  canceler_id                       :integer
#  deprecated_bill_counterparty_id   :integer
#  deprecated_creator_id             :integer
#  deprecated_from_id                :integer
#  deprecated_tp_id                  :string
#  skipped_by_id                     :bigint
#
# Indexes
#
#  index_bill_payments_on_account_id                (account_id)
#  index_bill_payments_on_bill_id                   (bill_id)
#  index_bill_payments_on_bill_idempotency_key      (bill_idempotency_key) UNIQUE
#  index_bill_payments_on_bills_with_info_fields    (canceled_at,status,transaction_appeared_at,due_date)
#  index_bill_payments_on_canceled_at               (canceled_at)
#  index_bill_payments_on_context                   (context)
#  index_bill_payments_on_counterparty_notified_at  (counterparty_notified_at)
#  index_bill_payments_on_due_date                  (due_date)
#  index_bill_payments_on_payable                   (payable)
#  index_bill_payments_on_skipped_by_id             (skipped_by_id)
#  index_bill_payments_on_status                    (status)
#  index_bill_payments_on_transaction_appeared_at   (transaction_appeared_at)
#
require 'rails_helper'

RSpec.describe BillPayment, :include_vault_client, type: :model do
  let(:account) { create(:account, :with_limits, bill_reserve_window_days: 14) }
  let(:user) { account.users.first }
  let(:bill) do
    create(
      :bill,
      creator: user,
      frequency: 'monthly',
      day_one: 10.days.from_now.day,
      account: account
    )
  end
  let!(:bp) { bill.bill_payments.first }

  describe '.enqueue_eligible_for_processing' do
    before { bp.update(status: 'pending', payable: true, due_date: Date.today) }

    it 'enqueues a job for eligible bill payments' do
      expect(BillPayments::ProcessorJob).to receive(:perform_later).with(
        id: bp.id
      )
      described_class.enqueue_eligible_for_processing
    end
  end

  describe '#in_reserve_window?' do
    context 'payment in account reserve window' do
      let(:bp) do
        create :bill_payment,
               account: account,
               due_date: Date.current,
               bill: bill
      end

      it 'is true' do
        expect(bp.in_reserve_window?).to be true
      end
    end

    context 'payment prior to account reserve window' do
      let(:bp) do
        create :bill_payment,
               account: account,
               due_date: 31.days.ago,
               bill: bill
      end

      it 'is false' do
        expect(bp.in_reserve_window?).to be false
      end
    end

    context 'payment beyond end of account reserve window' do
      let(:bp) do
        create :bill_payment,
               account: account,
               due_date: 15.days.from_now,
               bill: bill
      end

      it 'is false' do
        expect(bp.in_reserve_window?).to be false
      end
    end
  end

  describe '#reserved_in_cents' do
    before do
      allow(Accounts::BalancePresenter).to receive(:new) do
        instance_double(
          'Accounts::BalancePresenter',
          present: OpenStruct.new(checking_balance: checking_balance)
        )
      end
    end

    let(:bill) do
      create(
        :bill,
        :autopay,
        reserve_mode: reserve_mode,
        creator: user,
        frequency: 'monthly',
        day_one: 10.days.from_now.mday,
        account: account,
        amount_in_cents: amount_in_cents
      )
    end
    let!(:bp) { bill.bill_payments.first }
    let(:checking_balance) { 1000 }
    let(:amount_in_cents) { 100 }

    context 'smart bill' do
      let(:reserve_mode) { :smart }

      context 'payment in reserve window' do
        let!(:preceding_payment) do
          create :bill_payment,
                 account: account,
                 due_date: Date.current,
                 amount_in_cents: 200,
                 bill: create(:bill, :skip_payment_creation)
        end

        context 'account balance - preceding bill payment amounts is sufficient' do
          it 'returns the bill payments amount in cents' do
            expect(bp.reserved_in_cents).to eq(100)
          end
        end

        context 'account balance - preceding bill payment amounts is too low for even one bill' do
          let(:checking_balance) { 5 }

          it 'returns the remainder of checking balance' do
            expect(preceding_payment.reserved_in_cents).to eq(5)
            expect(bp.reserved_in_cents).to eq(0)
          end
        end

        context 'account balance - preceding bill payment amounts is insufficient' do
          let(:checking_balance) { 225 }

          it 'returns the remainder of checking balance' do
            expect(bp.reserved_in_cents).to eq(25)
          end

          context 'due on the same day' do
            let!(:preceding_payment) do
              create :bill_payment,
                     account: account,
                     due_date: 10.days.from_now,
                     amount_in_cents: 200,
                     created_at: 1.day.ago,
                     bill: create(:bill, :skip_payment_creation)
            end

            it 'allocates $ to earliest created bill first for due date conflicts' do
              expect(preceding_payment.due_date).to eq(bp.due_date)
              expect(preceding_payment.reserved_in_cents).to eq 200
              expect(bp.reserved_in_cents).to eq 25
            end
          end
        end
      end

      context 'payment outside of reserve window' do
        before { bp.update!(due_date: 15.days.from_now) }

        it 'returns 0' do
          expect(bp.reserved_in_cents).to eq(0)
        end
      end
    end

    context 'flex bill' do
      let(:reserve_mode) { :manual }
      let(:reserve) { bill.bill_reserve }

      before { reserve.update(balance_in_cents: checking_balance) }

      context 'payment in reserve window' do
        let!(:preceding_payment) do
          create :bill_payment,
                 account: account,
                 due_date: Date.current,
                 amount_in_cents: 200,
                 bill: bill
        end

        context 'subaccount balance - preceding bill payment amounts is sufficient' do
          let(:checking_balance) { 1000 }

          it 'returns the bill payments amounts in cents, less preceding' do
            expect(preceding_payment.reserved_in_cents).to eq(200)
            expect(bp.reserved_in_cents).to eq(100)
          end
        end

        context 'subaccount balance - preceding bill payment amounts is too low for even one bill' do
          let(:checking_balance) { 5 }

          it 'returns the remainder of subaccount balance' do
            expect(preceding_payment.reserved_in_cents).to eq(5)
            expect(bp.reserved_in_cents).to eq(0)
          end
        end

        context 'subaccount balance - preceding bill payment amounts is insufficient' do
          let(:checking_balance) { 225 }

          it 'returns the remainder of subaccount balance' do
            expect(preceding_payment.reserved_in_cents).to eq(200)
            expect(bp.reserved_in_cents).to eq(25)
          end
        end
      end

      context 'payment outside of reserve window' do
        before { bp.update!(due_date: 15.days.from_now) }

        it 'returns amount in cents if balance permits' do
          expect(bp.reserved_in_cents).to eq(100)
        end
      end
    end
  end

  describe 'complex scopes' do
    let(:bill) do
      -> do
        create(
          :bill,
          :skip_payment_creation,
          creator: user,
          frequency: 'monthly',
          day_one: 10.days.from_now.day,
          account: account
        )
      end
    end
    let!(:bp) {}
    let!(:unpaid_in_window) do
      create :bill_payment,
             due_date: 1.day.from_now,
             account: account,
             bill: bill.()
    end
    let!(:unpaid_out_of_window) do
      create :bill_payment,
             due_date: 40.days.from_now,
             account: account,
             bill: bill.()
    end
    let!(:paid_in_window) do
      create :bill_payment,
             :paid,
             due_date: 2.days.from_now,
             account: account,
             bill: bill.()
    end
    let!(:skipped_in_window) do
      create :bill_payment,
             :skipped,
             due_date: 2.days.from_now,
             account: account,
             bill: bill.()
    end
    let!(:canceled_in_window) do
      create :bill_payment,
             :canceled,
             due_date: 1.day.from_now,
             account: account,
             bill: bill.()
    end

    let!(:errored_in_window) do
      create :bill_payment,
             :errored,
             due_date: 2.days.ago,
             account: account,
             bill: bill.()
    end

    describe '.for_reserve_target' do
      it 'doesnt return paid, canceled, skipped, or due outside the reserve window bill payments' do
        expect(described_class.for_reserve_target).to contain_exactly(
          unpaid_in_window
        )
      end
    end

    describe '.for_reserve_list' do
      it 'doesnt return paid, canceled, or due outside the reserve window bill payments' do
        expect(described_class.for_reserve_list).to contain_exactly(
          unpaid_in_window,
          skipped_in_window
        )
      end

      context 'skipped is excluded' do
        it 'doesnt return skipped, paid, canceled, or due outside the reserve window bill payments' do
          expect(
            described_class.for_reserve_list(include_skipped: false)
          ).to contain_exactly(unpaid_in_window)
        end
      end
    end

    describe '#earliest' do
      let!(:bill_1) { bill.() }
      let!(:bill_2) { bill.() }
      let!(:in_past) do
        create :bill_payment, :paid, bill: bill_1, due_date: Date.yesterday
      end
      let!(:today_1) do
        create :bill_payment, :skipped, bill: bill_1, due_date: Date.current
      end
      let!(:much_later) do
        create :bill_payment, bill: bill_1, due_date: 6.months.from_now
      end
      let!(:just_one_bp) do
        create :bill_payment, :paid, bill: bill_2, due_date: Date.yesterday
      end

      it 'returns the earliest due incomplete bill payment for a given bill' do
        expect(bill_1.bill_payments.earliest).to contain_exactly(much_later)
      end

      context 'when additional scope is passed in' do
        it 'returns the earliest due bill payment for a given bill in that scope' do
          expect(
            bill_1.bill_payments.earliest(scope: ::BillPayment.outstanding)
          ).to contain_exactly(much_later)
          expect(
            bill_1.bill_payments.earliest(scope: ::BillPayment.skipped)
          ).to contain_exactly(today_1)

          expect(
            bill_1.bill_payments.earliest(
              scope: ::BillPayment.skipped.or(::BillPayment.outstanding)
            )
          ).to contain_exactly(much_later)
        end
      end
    end
  end

  describe '#editable?' do
    context 'tracked bill payment' do
      it 'is true' do
        expect(bp).to be_editable
      end

      context 'canceled' do
        before { bp.canceled! }

        it 'is false' do
          expect(bp).to_not be_editable
        end
      end

      context 'error' do
        before { bp.error! }

        it 'is false' do
          expect(bp).to_not be_editable
        end
      end
    end

    context 'payable bill payment' do
      let(:bill) do
        create(
          :bill,
          :autopay,
          creator: user,
          frequency: 'monthly',
          day_one: 10.days.from_now.day,
          account: account
        )
      end

      it 'is true if the transfer has not yet been processed and will be processed in the future' do
        expect(bp).to be_editable
      end

      context 'the transfer will be processed today' do
        before { bp.transfer.update!(process_on: Date.current) }

        it 'is false' do
          expect(bp).to_not be_editable
        end
      end

      context do
        before { bp.transfer.update!(tp_id: '123_howdy_there') }

        it 'is false if the transfer has been processed' do
          expect(bp).to_not be_editable
        end
      end
    end
  end

  describe '#payment_status' do
    context 'tracked bill' do
      it 'returns the correct text' do
        expect(bp.payment_status).to eq(
          "You can edit this tracked payment's note."
        )
      end
    end

    context 'autopay bill' do
      let(:bill) do
        create(
          :bill,
          :autopay,
          payment_method: payment_method,
          name: 'Kittens',
          creator: user,
          frequency: 'monthly',
          day_one: 10.days.from_now.day,
          account: account
        )
      end
      let(:payment_method) { :ach }
      let(:estimator) { bp.completion_estimator }

      context 'transfer has not yet been processed' do
        it 'returns the correct text' do
          expect(bp.payment_status).to eq(
            "You can edit this ACH payment's note."
          )
        end
      end

      context 'ACH transfer is on the way' do
        before { bp.transfer.update(processed_at: Time.current) }

        it 'returns the correct text' do
          expect(bp.payment_status).to eq(
            "This ACH payment is on its way.\nIt's estimated to arrive on #{estimator.from.strftime('%b %-d, %Y')}."
          )
        end
      end

      context 'check transfer is on the way' do
        let(:payment_method) { :check }
        before { bp.transfer.update(processed_at: Time.current) }

        it 'returns the correct text' do
          expect(bp.payment_status).to eq(
            "This check payment is on its way.\nIt's estimated to arrive between #{estimator.from.strftime('%b %-d, %Y')} and #{estimator.to.strftime('%b %-d, %Y')}."
          )
        end
      end

      context 'check transfer cleared' do
        let(:payment_method) { :check }
        before do
          bp.transfer.update(
            processed_at: Time.current,
            cleared_at: Time.current,
            status: Transfer::CLEARED_STATUS
          )
        end

        it 'returns the correct text' do
          expect(bp.payment_status).to eq(
            "This check was cashed on #{bp.transfer.cleared_at.to_s(:month_day_and_year)}."
          )
        end
      end

      context 'check transfer failed' do
        let(:payment_method) { :check }
        before do
          bp.transfer.update(
            processed_at: Time.current,
            cleared_at: Time.current,
            status: 'dishonored'
          )
        end

        it 'returns the correct text' do
          expect(bp.payment_status).to eq(
            'There was an error with your check payment.'
          )
        end
      end

      context 'check transfer sent' do
        let(:payment_method) { :check }
        before do
          bp.transfer.update(
            processed_at: Time.current,
            cleared_at: Time.current,
            status: 'sent'
          )
        end

        it 'returns the correct text' do
          expect(bp.payment_status).to eq(
            "This check payment is on its way.\nIt's estimated to arrive between #{estimator.from.strftime('%b %-d, %Y')} and #{estimator.to.strftime('%b %-d, %Y')}."
          )
        end
      end

      context 'transfer is canceled' do
        before { bp.transfer.cancel!(by_user: true) }

        it 'returns the correct text' do
          expect(bp.payment_status).to eq(
            'This ACH payment has been canceled. You will need to make this payment directly.'
          )
        end
      end

      context 'transfer is canceled for NSF' do
        before do
          bp.transfer.update(
            status: Transfer::CANCELED_STATUS,
            tp_error: 'non-sufficient funds'
          )
        end

        it 'returns the correct text' do
          expect(bp.payment_status).to eq(
            'Your balance was below the payment amount. Add funds to Zeta and try again.'
          )
        end
      end

      context 'transfer is errored for other reason' do
        before do
          bp.transfer.update(
            status: Transfer::ERRORED_STATUS,
            tp_error: 'cats dont dance'
          )
        end

        it 'returns the correct text' do
          expect(bp.payment_status).to eq(
            'There was an error with your ACH payment.'
          )
        end
      end
    end
  end

  describe '#mark_canceled' do
    pending
  end

  describe '#mark_skipped' do
    it 'expires possible trans' do
      Timecop.freeze(Time.current.beginning_of_minute) do
        expect { bp.mark_skipped(skipped_by: user) }.to change {
            bp
              .prediction_items
              .reload
              .flat_map(&:possible_trans)
              .pluck(:expired_at)
          }
          .from([nil])
          .to([Time.current])
      end
    end

    context 'has related transfer' do
      let!(:transfer) do
        create :transfer,
               :ach_credit,
               source: bp,
               creator: create(:user, :with_account)
      end

      it 'returns false if transfer could not be canceled' do
        transfer.update(status: Transfer::SENT_STATUS, tp_id: 'tp_1234')
        expect {
          expect(bp.mark_skipped(skipped_by: user)).to be false
        }.to_not change { transfer.reload.status }
      end

      it 'returns true if transfer could be canceled' do
        expect { expect(bp.mark_skipped(skipped_by: user)).to be true }.to(
          change { bp.reload.status }
            .from(described_class::PENDING_STATUS)
            .to(described_class::SKIPPED_STATUS)
        )
      end

      it 'returns true if bp was already errored' do
        bp.mark_errored(reason: 'I said so')
        expect { expect(bp.mark_skipped(skipped_by: user)).to be true }.to(
          change { bp.reload.status }
            .from(described_class::ERROR_STATUS)
            .to(described_class::SKIPPED_STATUS)
        )
      end
    end
  end

  describe '#mark_unskipped' do
    let(:skipped_at) { 1.minute.ago.beginning_of_minute }

    it 'un-expires possible trans' do
      Timecop.freeze(skipped_at) { bp.mark_skipped(skipped_by: user) }

      Timecop.freeze(Time.current.beginning_of_minute) do
        expect { bp.mark_unskipped }.to change {
            bp
              .reload
              .prediction_items
              .flat_map(&:possible_trans)
              .pluck(:expired_at)
          }
          .from([skipped_at])
          .to([nil])
      end
    end
  end

  describe '#update_payment_information' do
    # let(:account) do
    #   create(:account, :with_limits, bill_reserve_window_days: 30)
    # end
    # let(:bill) do
    #   create(
    #     :bill,
    #     frequency: 'weekly',
    #     day_one: 10.days.from_now.day,
    #     account: account
    #   )
    # end
    # let!(:completed) { bill.bill_payments.first.tap(&:completed!) }
    # let(:pending) { bill.bill_payments.pending }
    context 'amount changed' do
      it 'bill payments to the new amount' do
        expect do
          bp.update_payment_information(
            amount_in_cents: 9999_00,
            user_edited: true
          )
        end.to(
          change { bp.reload.values_at(:amount_in_cents, :user_edited_amount) }
            .to([9999_00, true])
        )
      end

      context 'autopay is enabled on parent bill' do
        let(:bill) do
          create(
            :bill,
            :autopay,
            creator: user,
            frequency: 'monthly',
            day_one: 10.days.from_now.day,
            account: account
          )
        end

        it 'updates the related transfer' do
          expect do
            bp.update_payment_information(
              amount_in_cents: 200_00,
              user_edited: true
            )
          end.to(change { bp.transfer.reload.amount_in_cents })
        end
      end
    end

    context 'autopay enabled on parent bill' do
      let(:counterparty) do
        create(:counterparty, :ach, account: account, creator: user)
      end
      before do
        bill.update(autopay: true, from: account, counterparty: counterparty)
      end

      it 'creates transfers for all upcoming bill payments' do
        expect do
          bp.update_payment_information(
            amount_in_cents: 200_00,
            user_edited: true
          )
        end.to(
          change { [bp.reload.payable, bp.reload.transfer.present?] }
            .from([false, false])
            .to([true, true])
        )
      end
    end

    context 'autopay disabled on parent bill' do
      let!(:bill) do
        create(
          :bill,
          :autopay,
          creator: user,
          frequency: 'monthly',
          day_one: 10.days.from_now.day,
          account: account
        )
      end
      before do
        bp
        bill.update(
          autopay: false,
          from: account,
          counterparty:
            create(:counterparty, :ach, creator: account.users.first)
        )
      end

      it 'cancels the transfers for all pending bill payments' do
        expect do
          bp.update_payment_information(
            amount_in_cents: 200_00,
            user_edited: true
          )
        end.to(
          change { [bp.reload.payable, bp.reload.transfer.status] }
            .from([true, 'hold'])
            .to([false, 'canceled'])
        )
      end
    end
  end

  describe '#run_predictions' do
    it 'is called on create' do
      bp =
        build(
          :bill_payment,
          account: account,
          creator: user,
          due_date: 10.days.from_now,
          bill: create(:bill, :skip_payment_creation)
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
        account: account,
        creator: user,
        payable: false,
        due_date: 10.days.from_now,
        bill: create(:bill, :skip_payment_creation)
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
                account: account,
                due_date: 10.days.from_now,
                bill: create(:bill, :skip_payment_creation)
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
