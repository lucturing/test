require 'rails_helper'

RSpec.describe TranEvents::Processors::Clearance do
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
      'type' => 'withdrawal',
      'incoming_wire' => nil,
      'summary' => 'my name',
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

  let!(:tx) do
    create(
      :tran,
      account: account,
      pending: true,
      external_trace_id: data['trace_id'],
      archived_at: Time.current,
      archived_reason: 'hold release'
    )
  end

  let!(:tran_event) do
    create(
      :tran_event,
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
      tran: tx
    )
  end
  let(:subject) { described_class.new(data: data, tran_event: tran_event) }

  describe '#process' do
    it 'gets the existing transaction and marks it as not pending' do
      expect(subject.process.id).to eq tx.id
      expect(tran_event.reload.processed_at).to_not eq nil
      expect(tran_event.tran.id).to eq tx.id
      expect(tran_event.tran.pending).to eq false
      expect(tran_event.tran.name).to eq 'my name'
      expect(tran_event.tran.archived_at).to eq nil
      expect(tran_event.tran.archived_reason).to eq nil
    end

    it 'sets charged_at correctly' do
      expect(subject.process).to have_attributes(
        class: Tran,
        id: tx.id,
        posted_at: tran_event.extended_timestamp,
        charged_at: tran_event.extended_timestamp
      )
    end

    context 'prior tran events exist for trace ID' do
      let!(:prior_te) do
        create :tran_event,
               :hold,
               trace_id: data['trace_id'],
               extended_timestamp: '2021-08-29T14:52:18Z'
      end

      let!(:prior_clearance_te) do
        create :tran_event,
               :withdrawal,
               trace_id: data['trace_id'],
               extended_timestamp: '2021-08-30T14:52:18Z'
      end

      it 'sets posted_at and charged_at correctly' do
        expect(subject.process).to have_attributes(
          class: Tran,
          id: tx.id,
          posted_at: prior_clearance_te.extended_timestamp,
          charged_at: prior_te.extended_timestamp
        )
      end
    end
  end
end
