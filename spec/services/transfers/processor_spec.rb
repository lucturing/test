require 'rails_helper'

RSpec.describe Transfers::Processor do
  let_it_be(:account) { create(:account, :with_limits, bank_client: 'fbo') }
  let_it_be(:account_2) { create(:account, bank_client: 'fbo') }
  let_it_be(:user) { account.users.first }
  let_it_be(:partner) { account.users.last }
  let_it_be(:goal) do
    create(
      :goal,
      creator: user,
      account: account,
      autosave_after_completed: true
    )
  end
  let_it_be(:goal_2) do
    create(
      :goal,
      creator: user,
      account: account,
      autosave_after_completed: true
    )
  end
  let_it_be(:cp) do
    create(:counterparty, creator: user, name: 'My Counterparty')
  end
  let_it_be(:wire_cp) { create(:counterparty, :wire, creator: user) }
  let_it_be(:astra_cp) { create(:counterparty, :astra, creator: user) }
  let_it_be(:xfer, reload: true) do
    create(
      :transfer,
      account: account,
      from: goal,
      to: account,
      creator: user,
      amount_in_cents: 10_000
    )
  end

  let(:subject) { described_class.new(transfer: xfer) }

  before do
    allow_any_instance_of(Account).to receive(:available_balance).and_return(
      1234_56
    )
  end
  describe '.next_standard_time' do
    it 'returns a time object 2 hours behind the Treasury window' do
      expect(described_class.next_standard_time).to eq Treasury::Utils
           .next_standard_time - 2.hours
    end
  end

  describe '#new' do
    it 'expects a transfer argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#validate_metadata' do
    it 'doesnt raise any errors if the transfer is valid' do
      expect { subject.validate_metadata }.to_not raise_error
    end

    it 'raises if the from is not a valid object' do
      xfer.from = create(:user)
      expect { subject.validate_metadata }.to raise_error(
        Transfers::ProcessingError,
        "'from' must be an Subaccount, Goal, Counterparty, Account, InternalAccount, BillReserve"
      )
      expect(xfer.reload.error_message).to eq 'invalid from_type'
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
    end

    it 'raises if the to is not a valid object' do
      xfer.to = create(:user)
      expect { subject.validate_metadata }.to raise_error(
        Transfers::ProcessingError,
        "'to' must be an Subaccount, Goal, Counterparty, Account, InternalAccount, BillReserve"
      )
      expect(xfer.reload.error_message).to eq 'invalid to_type'
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
    end
  end

  describe '#handler' do
    it 'returns the correct handler for a goal to goal transfer' do
      expect(
        described_class.new(
          transfer:
            create(
              :transfer,
              from: goal,
              to: goal_2,
              creator: user,
              amount_in_cents: 10_000
            )
        ).handler
      ).to eq Transfers::Handlers::InternalBook
    end

    it 'returns the correct handler for a goal to account transfer' do
      expect(subject.handler).to eq Transfers::Handlers::InternalBook
    end

    it 'returns the correct handler for an account to a goal transfer' do
      expect(
        described_class.new(
          transfer:
            create(
              :transfer,
              from: account,
              to: goal,
              creator: user,
              amount_in_cents: 10_000
            )
        ).handler
      ).to eq Transfers::Handlers::InternalBook
    end

    it 'returns the correct handler for an account to account transfer' do
      xfer =
        create(
          :transfer,
          from: account,
          to: account_2,
          creator: user,
          amount_in_cents: 10_000
        )
      expect(
        described_class.new(transfer: xfer).handler
      ).to eq Transfers::Handlers::ExternalBook
    end

    it 'returns the correct handler for an account to partner account transfer' do
      partner_account = create(:account, :individual, owners: [partner])
      xfer =
        create(
          :transfer,
          from: account,
          to: partner_account,
          creator: user,
          amount_in_cents: 10_000
        )
      expect(
        described_class.new(transfer: xfer).handler
      ).to eq Transfers::Handlers::ExternalBook
    end

    it 'returns the correct handler for a check transfer' do
      xfer =
        create(
          :transfer,
          from: account,
          to: create(:counterparty, :check, creator: user),
          creator: user,
          amount_in_cents: 10_000
        )
      expect(
        described_class.new(transfer: xfer).handler
      ).to eq Transfers::Handlers::Check
    end

    it 'returns the correct handler for an account to a counterparty transfer' do
      expect(
        described_class.new(
          transfer:
            create(
              :transfer,
              from: account,
              to: cp,
              creator: user,
              amount_in_cents: 10_000
            )
        ).handler
      ).to eq Transfers::Handlers::Ach
    end

    it 'returns the correct handler for an ACH counterparty to an account transfer' do
      expect(
        described_class.new(
          transfer:
            create(
              :transfer,
              from: cp,
              to: account,
              creator: user,
              amount_in_cents: 10_000
            )
        ).handler
      ).to eq Transfers::Handlers::Ach
    end

    it 'returns the correct handler for an ACH counterparty to a goal transfer' do
      expect(
        described_class.new(
          transfer:
            create(
              :transfer,
              from: cp,
              to: goal,
              creator: user,
              amount_in_cents: 10_000
            )
        ).handler
      ).to eq Transfers::Handlers::Ach
    end

    it 'returns the correct handler for a goal to an ACH counterparty transfer' do
      expect(
        described_class.new(
          transfer:
            create(
              :transfer,
              from: goal,
              to: cp,
              creator: user,
              amount_in_cents: 10_000
            )
        ).handler
      ).to eq Transfers::Handlers::Ach
    end

    it 'returns the correct handler for a wire transfer' do
      expect(
        described_class.new(
          transfer:
            create(
              :transfer,
              from: account,
              to: wire_cp,
              creator: user,
              amount_in_cents: 10_000
            )
        ).handler
      ).to eq Transfers::Handlers::Wire
    end

    it 'returns the correct handler for an Astra deposit transfer' do
      expect(
        described_class.new(
          transfer:
            create(
              :transfer,
              account: account,
              to: account,
              from: astra_cp,
              creator: user,
              amount_in_cents: 10_000
            )
        ).handler
      ).to eq Transfers::Handlers::AstraCardToCard
    end
  end

  describe '#process' do
    before_all do
      if xfer.reload.from.present?
        LedgerItem.create!(
          goal: xfer.from,
          credit_amount_in_cents: 500_000,
          ending_balance_in_cents: 500_000,
          source: create(:tran, account: account)
        )
      end
    end

    it 'raises if the transfer has already been processed' do
      xfer.update(processed_at: Time.now.utc)

      expect { subject.process(raise_errors: true) }.to raise_error(
        Transfers::AlreadyProcessedError,
        "#{xfer.id} has already been processed"
      )
      expect(xfer.reload.error_message).to eq nil
    end

    it 'stops if the involved account has been locked' do
      account.update(tp_locked: true)

      expect(subject.handler).to_not receive(:new)
      expect { subject.process }.to_not raise_error
      expect(xfer.status).to eq 'canceled'
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
      expect(xfer.error_message).to eq 'account is locked'
      expect(
        xfer
          .creator
          .activity_events
          .where(event: Activity::Transfers::Canceled::EVENT)
          .count
      ).to eq 1
    end

    it 'overrides the account locked check' do
      xfer.update(bypass_account_locked: true)
      account.update(tp_locked: true)
      expect(xfer.processed_at).to eq nil
      subject.process
      expect(xfer.reload.processed_at).to_not eq nil
    end

    it 'stops if the involved account has been closed' do
      account.update(closed_at: Time.now.utc)
      expect(subject.handler).to_not receive(:new)
      expect { subject.process }.to_not raise_error
      expect(xfer.status).to eq 'canceled'
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
      expect(xfer.error_message).to eq 'account is closed'
    end

    it 'validates the transfer meta' do
      expect(subject).to receive(:validate_metadata)
      subject.process
    end

    it 'asks the correct handler to process the transfer' do
      expect(subject.handler).to receive(:new)
        .with(transfer: xfer)
        .and_call_original
      expect_any_instance_of(subject.handler).to receive(:process)
        .and_call_original
      subject.process
    end

    it 'updates the processed_at timestamp of the transfer' do
      expect(xfer.processed_at).to eq nil
      subject.process
      expect(xfer.reload.processed_at).to_not eq nil
    end

    it 'immediately enqueues the status update job for external books' do
      book =
        create(
          :transfer,
          from: account,
          to: create(:account),
          creator: user,
          amount_in_cents: 10_000
        )
      expect(Transfers::UpdaterJob).to receive(:perform_later)
        .with(transfer_id: book.id)
        .and_call_original
      described_class.new(transfer: book).process
    end

    it 'instructs the recurring transfer to generate the next sequence if present' do
      rt =
        create(
          :recurring_transfer,
          from: goal,
          to: account,
          amount_in_cents: 10_000,
          frequency: 'monthly',
          day_one: Date.current.day
        )
      xfer.update(recurring_transfer: rt)
      expect(rt).to receive(:create_next_transfer)
      subject.process
    end

    context 'for a bill payment' do
      let(:bill) do
        create(
          :bill,
          autopay: true,
          counterparty:
            create(:counterparty, creator: user, context: 'paysomeone'),
          from: goal,
          creator: user
        )
      end
      let!(:bp) { bill.bill_payments.first }

      let(:xfer) { bp.reload.transfer }

      context 'error' do
        it 'sets the bill payment to error' do
          account.update(tp_locked: true)
          expect(bp.status).to_not eq 'error'
          subject.process
          expect(bp.reload.status).to eq 'error'
        end
      end
    end

    context 'recurring xfer' do
      let(:rt) do
        create(
          :recurring_transfer,
          from: goal,
          to: account,
          amount_in_cents: 10_000,
          frequency: 'monthly',
          day_one: Date.current.day
        )
      end

      let(:xfer) { rt.transfers.first }

      it 'enqueues the ensure fact checker for the recurring' do
        expect(Canary::Feeder).to receive(:trigger)
          .with(
            'recurring_transfers.next_instance_checker',
            { id: rt.id, async: true }
          )
          .and_call_original
        subject.process
      end
    end

    it 'doesnt generate the next transfer if the recurring transfer is deleted' do
      rt =
        create(
          :recurring_transfer,
          from: goal,
          to: account,
          amount_in_cents: 10_000,
          frequency: 'monthly',
          day_one: Date.current.day,
          deleted_at: Time.current
        )
      xfer.update(recurring_transfer: rt)
      expect(Canary::Feeder).to_not receive(:trigger)
      subject.process
    end

    it 'calls the digest assigner' do
      ass = Transfers::DigestAssigner.new(transfer: xfer)
      expect(ass).to receive(:process)
      expect(Transfers::DigestAssigner).to receive(:new).with(
        transfer: xfer
      ).and_return ass
      subject.process
    end

    it 'doesnt notify the recipient if its not paysomeone' do
      expect(xfer.context).to_not eq PaySomeone::Query::CONTEXT
      expect(PaySomeone::NotifyRecipientsJob).to_not receive(:perform_later)
      subject.process
    end

    it 'notifies the recipient if sent for paysomeone' do
      xfer.update(context: PaySomeone::Query::CONTEXT)
      expect(PaySomeone::NotifyRecipientsJob).to receive(:perform_later).with(
        obj_type: 'Transfer',
        obj_id: xfer.id
      )
      subject.process
    end

    it 'doesnt post process and enqueues retry if will retry is raised' do
      expect(subject.will_retry).to eq false
      expect_any_instance_of(subject.handler).to receive(
        :process
      ).and_raise Transfers::WillRetryProcessingError
      expect(Transfers::SubmittalJob).to receive_message_chain(
        :set,
        :perform_later
      ).with(transfer_id: xfer.id)
      subject.process
      expect(subject.will_retry).to eq true
      expect(xfer.reload.processed_at).to eq nil
      expect(xfer.status).to eq 'hold'
    end
  end

  context 'first deposit' do
    let(:nowish) { Time.current.beginning_of_minute }
    let_it_be(:counterparty) { create :counterparty, creator: user }
    let_it_be(:xfer, reload: true) do
      create(
        :transfer,
        from: counterparty,
        to: account,
        creator: user,
        amount_in_cents: 10_000
      )
    end
    let(:tp_response) do
      double(
        'ACH response',
        success?: true,
        data:
          OpenStruct.new(
            status: 'pending',
            id: 'xfer-1234',
            scheduled_settlement: Time.now.iso8601
          )
      )
    end

    before do
      Timecop.freeze(nowish)
      allow(Vault::Client).to receive_message_chain(:new, :ach_api, :create)
        .and_return(tp_response)
    end
    after { Timecop.return }

    it 'updates the accounts first_ach_deposit_processed_at timestamp if needed' do
      expect(account.first_ach_deposit_processed_at).to eq nil
      subject.process
      expect(account.reload.first_ach_deposit_processed_at).to_not eq nil
    end

    it 'instruments an event' do
      expect { subject.process }.to(
        change do
            [
              user
                .activity_events
                .where(event: Activity::Transfers::FirstDepositProcessed::EVENT)
                .count,
              partner
                .activity_events
                .where(event: Activity::Transfers::FirstDepositProcessed::EVENT)
                .count
            ]
          end
          .from([0, 0])
          .to([1, 1])
      )
    end

    context 'timestamp already set' do
      before { account.update(first_ach_deposit_processed_at: 1.day.ago) }

      it 'does not reset the timestamp' do
        expect { subject.process }.to_not(
          change { account.reload.first_ach_deposit_processed_at }
        )
      end

      it 'sends no alerts' do
        expect { subject.process }.to_not(
          change do
            [
              user
                .activity_events
                .where(event: Activity::Transfers::FirstDepositProcessed::EVENT)
                .count,
              partner
                .activity_events
                .where(event: Activity::Transfers::FirstDepositProcessed::EVENT)
                .count
            ]
          end
        )
      end
    end

    context 'deposit amount too small' do
      before { xfer.update(amount_in_cents: 99) }

      it 'does not set the timestamp' do
        expect { subject.process }.to_not(
          change { account.reload.first_ach_deposit_processed_at }
        )
      end
    end

    context 'book transfer' do
      let(:xfer) do
        create(
          :transfer,
          from: goal,
          to: account,
          creator: user,
          amount_in_cents: 10_000
        )
      end

      it 'does not set the timestamp', :aggregate_failures do
        expect { subject.process }.to_not(
          change { account.reload.first_ach_deposit_processed_at }
        )
      end
    end
  end
end
