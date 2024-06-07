require 'rails_helper'

RSpec.describe Transfers::Updater do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:counterparty) do
    create(:counterparty, creator: user, name: 'Bank of Kev')
  end
  let(:transfer) do
    create(
      :transfer,
      creator: user,
      from: counterparty,
      to: account,
      amount_in_cents: 50_000,
      tp_id: 'ach_123'
    )
  end

  let(:subject) { described_class.new(transfer: transfer) }

  describe '#initialize' do
    it 'requires an argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#upstream_data' do
    context 'for an astra deposit' do
      let(:counterparty) { create(:counterparty, :astra, creator: user) }
      let(:transfer) do
        create(
          :transfer,
          :astra_deposit,
          creator: user,
          to: account,
          amount_in_cents: 50_000
        )
      end
      let!(:astra_transfer) do
        create(
          :astra_transfer,
          astra_routine: transfer.astra_routine,
          astra_id: 'astra_123'
        )
      end

      it 'asks the astra api for data and returns it' do
        expect(transfer.astra_routine.astra_transfer).to receive(:upstream_data)
          .and_return(
          OpenStruct.new(
            updated: 3.days.ago.to_date.iso8601,
            status: 'processed'
          )
        )
        expect(subject.upstream_data).to eq OpenStruct.new(
             updated: 3.days.ago.to_date.iso8601,
             status: 'processed'
           )
      end
    end

    context 'for an ach' do
      it 'asks the ach api for data and returns it' do
        expect(transfer.vault_client.ach_api).to receive(:get)
          .with(id: transfer.tp_id)
          .and_return(
            OpenStruct.new(
              data:
                OpenStruct.new(
                  id: transfer.tp_id,
                  effective_date: 3.days.from_now.to_date.iso8601,
                  status: 'sent',
                  error: nil
                )
            )
          )
        expect(subject.upstream_data).to eq OpenStruct.new(
             id: transfer.tp_id,
             effective_date: 3.days.from_now.to_date.iso8601,
             status: 'sent',
             error: nil
           )
      end
    end

    context 'for a wire' do
      let(:wire_cp) do
        create(:counterparty, :wire, creator: account.users.first)
      end
      let(:transfer) do
        create(
          :transfer,
          creator: user,
          from: account,
          to: wire_cp,
          amount_in_cents: 50_000,
          tp_id: 'wire_123'
        )
      end

      it 'asks the wire api for data and returns it' do
        expect(transfer.vault_client.wire_api).to receive(:get)
          .with(id: transfer.tp_id)
          .and_return(
            OpenStruct.new(
              data:
                OpenStruct.new(id: transfer.tp_id, status: 'sent', error: nil)
            )
          )
        expect(subject.upstream_data).to eq OpenStruct.new(
             id: transfer.tp_id,
             status: 'sent',
             error: nil
           )
      end
    end

    context 'for a check' do
      let(:check_cp) do
        create(:counterparty, :check, creator: account.users.first)
      end
      let(:transfer) do
        create(
          :transfer,
          creator: user,
          from: account,
          to: check_cp,
          amount_in_cents: 50_000,
          tp_id: 'check_123'
        )
      end

      it 'asks the check api for data and returns it' do
        expect(transfer.vault_client.check_api).to receive(:get)
          .with(id: transfer.tp_id)
          .and_return(
            OpenStruct.new(
              data:
                OpenStruct.new(id: transfer.tp_id, status: 'sent', error: nil)
            )
          )
        expect(subject.upstream_data).to eq OpenStruct.new(
             id: transfer.tp_id,
             status: 'sent',
             error: nil
           )
      end
    end

    context 'for an external book' do
      let(:account2) { create(:account) }
      let(:transfer) do
        create(
          :transfer,
          creator: user,
          from: account2,
          to: account,
          amount_in_cents: 50_000,
          tp_id: 'ach_123'
        )
      end

      it 'asks the book api for data and returns it' do
        expect(transfer.vault_client.book_api).to receive(:get)
          .with(id: transfer.tp_id)
          .and_return(
            OpenStruct.new(
              data:
                OpenStruct.new(
                  id: transfer.tp_id,
                  effective_date: 3.days.from_now.to_date.iso8601,
                  status: 'sent',
                  error: nil
                )
            )
          )
        expect(subject.upstream_data).to eq OpenStruct.new(
             id: transfer.tp_id,
             effective_date: 3.days.from_now.to_date.iso8601,
             status: 'sent',
             error: nil
           )
      end
    end
  end

  describe '#process' do
    let(:success_response) do
      OpenStruct.new(
        id: transfer.tp_id,
        effective_date: 1.day.from_now.to_date.iso8601,
        status: 'sent',
        error: nil
      )
    end

    context 'when vault doesnt return a response' do
      before do
        allow(subject).to receive(:upstream_data).and_return OpenStruct.new
      end

      it 'doesnt update a transfer and doesnt error' do
        expect { subject.process }.to_not change(transfer, :status)
      end
    end

    context 'when vault returns a response' do
      context 'for an ach' do
        before do
          allow(subject).to receive(:upstream_data).and_return success_response
        end

        it 'updates the appropriate fields' do
          expect(transfer.effective_date).to eq nil
          expect(transfer.status).to eq 'hold'
          expect(transfer.tp_error).to eq nil
          subject.process
          expect(transfer.effective_date).to eq 1.day.from_now.to_date
          expect(transfer.status).to eq 'sent'
          expect(transfer.tp_error).to eq nil
        end
      end

      context 'for an external book' do
        before do
          allow(subject).to receive(:upstream_data).and_return success_response
        end
        let(:account2) { create(:account) }
        let(:transfer) do
          create(
            :transfer,
            creator: user,
            from: account2,
            to: account,
            amount_in_cents: 50_000,
            tp_id: 'ach_123'
          )
        end

        it 'updates the appropriate fields' do
          expect(transfer.effective_date).to eq nil
          expect(transfer.status).to eq 'hold'
          expect(transfer.tp_error).to eq nil
          subject.process
          expect(transfer.effective_date).to eq transfer.created_at.to_date
          expect(transfer.status).to eq 'sent'
          expect(transfer.tp_error).to eq nil
        end
      end
    end

    context 'for everything' do
      it 'processes any fee adjustments if they exist' do
        allow(subject).to receive(:upstream_data).and_return success_response
        ia =
          create(
            :internal_adjustment,
            from: transfer.account,
            to: create(:account),
            amount_in_cents: 2000,
            idempotency_key: SecureRandom.hex
          )
        expect(ia).to receive(:process)
        transfer.fee_adjustments << ia
        expect(transfer).to receive_message_chain(
          :fee_adjustments,
          :processable
        ).and_return [ia]
        subject.process
      end

      it 'triggers an account trust update' do
        allow(subject).to receive(:upstream_data).and_return success_response
        expect(transfer.account).to receive(:update_trust_level)
          .and_call_original
        subject.process
      end

      it 'triggers the error responder when moving from sent to error' do
        transfer.update(status: 'sent')
        allow(subject).to receive(:upstream_data).and_return OpenStruct.new(
                                             status: 'error',
                                             error: 'R1'
                                           )
        responder = Transfers::Responders::Errored.new(xfer: transfer)
        expect(responder).to receive(:process)
        expect(Transfers::Responders::Errored).to receive(:new).with(
          xfer: transfer
        ).and_return responder
        subject.process
        expect(transfer.reload.status).to eq 'error'
        expect(transfer.tp_error).to eq 'R1'
      end

      it 'doesnt triggers the error responder when reupdating an error' do
        transfer.update(status: 'error')
        allow(subject).to receive(:upstream_data).and_return OpenStruct.new(
                                             status: 'error',
                                             error: 'R1'
                                           )
        expect(Transfers::Responders::Errored).to_not receive(:new)
        subject.process
        expect(transfer.reload.status).to eq 'error'
        expect(transfer.tp_error).to eq 'R1'
      end

      it 'triggers the returned responder when moving from sent to returned' do
        transfer.update(status: 'sent')
        allow(subject).to receive(:upstream_data).and_return OpenStruct.new(
                                             status: 'returned',
                                             error: 'R10'
                                           )
        responder = Transfers::Responders::Returned.new(xfer: transfer)
        expect(responder).to receive(:process)
        expect(Transfers::Responders::Returned).to receive(:new).with(
          xfer: transfer
        ).and_return responder

        subject.process
        expect(transfer.reload.status).to eq 'returned'
        expect(transfer.tp_error).to eq 'R10'
      end

      it 'doesnt trigger the returned responder when reupdating an return' do
        transfer.update(status: 'returned')
        allow(subject).to receive(:upstream_data).and_return OpenStruct.new(
                                             status: 'returned',
                                             error: 'R10'
                                           )
        expect(Transfers::Responders::Returned).to_not receive(:new)

        subject.process
        expect(transfer.reload.status).to eq 'returned'
        expect(transfer.tp_error).to eq 'R10'
      end

      context 'when the transfer is related to a recurring transfer' do
        let(:recurring_transfer) do
          create(:recurring_transfer, account: transfer.account)
        end
        let!(:automation) do
          create(
            :automation,
            :with_rules,
            account: transfer.account,
            source: recurring_transfer
          )
        end
        let!(:automation_instance) do
          create(
            :automation_instance,
            automation: automation,
            automation_rule: automation.automation_rules.first,
            process_on: transfer.process_on - 1.day
          )
        end

        before do
          allow(subject).to receive(:upstream_data).and_return(
            OpenStruct.new(status: 'returned', error: 'R02')
          )
          responder = Transfers::Responders::Returned.new(xfer: transfer)
          expect(responder).to receive(:process)
          expect(Transfers::Responders::Returned).to receive(:new).with(
            xfer: transfer
          ).and_return responder
        end

        it 'errors-out the related automation instances when the transfer is errored' do
          transfer.update!(
            status: 'sent',
            recurring_transfer: recurring_transfer
          )
          subject.process
          expect(automation_instance.reload).to have_attributes(
            status: 'errored',
            processed_at: nil,
            error_message:
              'Your automation was returned because your linked account is closed. Select a different account and try again.'
          )
        end
      end
    end
  end
end
