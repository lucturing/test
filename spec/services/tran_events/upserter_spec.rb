require 'rails_helper'

RSpec.describe TranEvents::Upserter do
  let(:account) { create(:account) }
  let(:data) do
    {
      'check_id' => nil,
      'type_source' => nil,
      'amount' => '-28.21',
      'date' => '2021-09-01',
      'wire_id' => nil,
      'desc' => 'SPRI NG 000445264804995 - AUTHORIZATION REQUEST',
      'wire' => nil,
      'book_id' => nil,
      'type' => TranEvent::HOLD_KEY,
      'incoming_wire' => nil,
      'summary' => nil,
      'balance' => '250.00',
      'billpay_payment_id' => nil,
      'id' => 'ttx_11gjz4x2d4gcj2',
      'trace_id' => '6a059092-77dd-4bc4-8aef-b83aa3734326',
      'extended_timestamp' => '2021-09-01T14:52:18Z',
      'ach_id' => nil,
      'fingerprint' => 'ttx_11gjz4x2d4gcj2',
      'check_number' => nil,
      'related_transfer_ids' => []
    }
  end

  let(:subject) { described_class.new(data: data, account: account) }

  describe 'process' do
    it 'creates a TranEvent with the expected info' do
      expect { subject.process }.to change(TranEvent, :count).by(1)
      te = subject.tran_event
      expect(te.persisted?).to eq true
      expect(te).to have_attributes(
        account: account,
        trace_id: data['trace_id'],
        account_balance_in_cents: 25_000,
        amount_in_cents: -2821,
        check_number: nil,
        date: Date.parse(data['date']),
        desc: data['desc'],
        extended_timestamp: Time.parse(data['extended_timestamp']),
        external_type: data['type'],
        fingerprint: data['fingerprint'],
        summary: data['summary'],
        ach_id: nil,
        billpay_payment_id: nil,
        book_id: nil,
        check_id: nil,
        wire_id: nil,
        type_source: nil,
        related_transfer_ids: []
      )
    end

    it 'returns an existing tranEvent transaction if theres already a tranEvent for the id' do
      tx = create(:tran, account: account)
      existing =
        create(:tran_event, external_id: data['id'], tran: tx, account: account)
      expect(subject.process).to eq tx
    end

    it 'schedules a Fraud::SubmitCardTransactionJob' do
      expect(Fraud::SubmitCardTransactionJob).to receive(:perform_later).with(
        tx_id: a_kind_of(Integer)
      )
      subject.process
    end

    context 'no trace ID' do
      let(:data) do
        {
          'check_id' => nil,
          'type_source' => nil,
          'amount' => '-28.21',
          'date' => '2021-09-01',
          'wire_id' => nil,
          'desc' => 'SPRI NG 000445264804995 - AUTHORIZATION REQUEST',
          'wire' => nil,
          'book_id' => nil,
          'type' => TranEvent::HOLD_KEY,
          'incoming_wire' => nil,
          'summary' => nil,
          'balance' => '250.00',
          'billpay_payment_id' => nil,
          'id' => 'ttx_11gjz4x2d4gcj2',
          'extended_timestamp' => '2021-09-01T14:52:18Z',
          'ach_id' => nil,
          'fingerprint' => 'ttx_11gjz4x2d4gcj2',
          'check_number' => nil,
          'related_transfer_ids' => []
        }
      end

      it 'does not schedule a Fraud::SubmitCardTransactionJob' do
        expect(Fraud::SubmitCardTransactionJob).to_not receive(:perform_later)
        subject.process
      end
    end

    context 'hold' do
      let(:te) { build(:tran_event, :hold) }

      it 'triggers the hold processor' do
        ph = TranEvents::Processors::Hold.new(tran_event: te, data: data)
        expect(ph).to receive(:process).and_call_original
        expect(TranEvents::Processors::Hold).to receive(:new).and_return ph
        expect(subject.process).to be_a(Tran)
      end

      # it 'sets Tran timestamps as expected' do
      #   expect(subject.process).to have_attributes(
      #     class: Tran,
      #     posted_at: nil,
      #     charged_at: Time.parse(data['extended_timestamp'])
      #   )
      # end
    end

    context 'after a hold has already run' do
      let(:subject) do
        described_class.new(data: updated_data, account: account)
      end

      before do
        @existing_tran =
          described_class.new(
            data: data.merge({ 'id' => 'abcHOLD' }),
            account: account
          ).process
      end

      context 'hold_release' do
        let(:updated_data) do
          {
            'check_id' => nil,
            'type_source' => nil,
            'amount' => '-28.21',
            'date' => '2021-09-01',
            'wire_id' => nil,
            'desc' => 'SPRI NG 000445264804995 - AUTHORIZATION REQUEST',
            'wire' => nil,
            'book_id' => nil,
            'type' => TranEvent::RELEASE_KEY,
            'incoming_wire' => nil,
            'summary' => nil,
            'balance' => '250.00',
            'billpay_payment_id' => nil,
            'id' => 'ttx_11gjz4x2d4gcj2',
            'trace_id' => '6a059092-77dd-4bc4-8aef-b83aa3734326',
            'extended_timestamp' => '2021-09-01T14:52:18Z',
            'ach_id' => nil,
            'fingerprint' => 'ttx_11gjz4x2d4gcj2',
            'check_number' => nil,
            'related_transfer_ids' => []
          }
        end

        it 'triggers the hold release processor' do
          expect(@existing_tran.pending).to eq true
          expect_any_instance_of(
            TranEvents::Processors::HoldRelease
          ).to receive(:process).and_call_original
          expect(subject.process).to eq @existing_tran
          expect(@existing_tran.reload.pending).to eq false
        end

        it 'schedules a Fraud::SubmitCardTransactionJob' do
          expect(Fraud::SubmitCardTransactionJob).to receive(:perform_later)
            .with(tx_id: @existing_tran.id)
          subject.process
        end

        it 'sets Tran timestamps as expected' do
          expect(subject.process).to have_attributes(
            class: Tran
            # posted_at: nil,
            # charged_at: Time.parse(data['extended_timestamp'])
          )
        end
      end

      context 'clearance' do
        let(:updated_data) do
          {
            'check_id' => nil,
            'type_source' => nil,
            'amount' => '-28.21',
            'date' => '2021-09-01',
            'wire_id' => nil,
            'desc' => 'SPRI NG 000445264804995 - AUTHORIZATION REQUEST',
            'wire' => nil,
            'book_id' => nil,
            'type' => 'withdrawal',
            'incoming_wire' => nil,
            'summary' => nil,
            'balance' => '250.00',
            'billpay_payment_id' => nil,
            'id' => 'ttx_11gjz4x2d4gcj2',
            'trace_id' => '6a059092-77dd-4bc4-8aef-b83aa3734326',
            'extended_timestamp' => '2021-09-01T14:52:18Z',
            'ach_id' => nil,
            'fingerprint' => 'ttx_11gjz4x2d4gcj2',
            'check_number' => nil,
            'related_transfer_ids' => []
          }
        end

        it 'triggers the hold release processor' do
          expect(@existing_tran.pending).to eq true
          expect_any_instance_of(TranEvents::Processors::Clearance).to receive(
            :process
          ).and_call_original
          expect(subject.process).to eq @existing_tran
          expect(@existing_tran.reload.pending).to eq false
        end
        it 'schedules a Fraud::SubmitCardTransactionJob' do
          expect(Fraud::SubmitCardTransactionJob).to receive(:perform_later)
            .with(tx_id: @existing_tran.id)
          subject.process
        end
      end
    end
  end
end
