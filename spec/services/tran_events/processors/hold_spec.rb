require 'rails_helper'

RSpec.describe TranEvents::Processors::Hold do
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
  let(:tran_event) do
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
      summary: data['summary']
    )
  end
  let(:subject) { described_class.new(data: data, tran_event: tran_event) }

  describe '#process' do
    it 'creates a transaction by proxying the data to the upserter' do
      creator =
        Transactions::Handlers::Creator.new(account: account, data: data)
      expect(creator).to receive(:process).and_call_original
      expect(Transactions::Handlers::Creator).to receive(:new).with(
        account: account,
        data: OpenStruct.new(data)
      ).and_return creator

      expect(subject.process).to have_attributes(
        class: Tran,
        posted_at: nil,
        charged_at: tran_event.extended_timestamp
      )
      expect(tran_event.reload.processed_at).to_not eq nil
      expect(tran_event.tran).to_not eq nil
      expect(tran_event.tran.pending).to eq true
    end
  end
end
