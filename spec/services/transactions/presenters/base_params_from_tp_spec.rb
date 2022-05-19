require 'rails_helper'

RSpec.describe Transactions::Presenters::BaseParamsFromTp do
  let(:account) { create(:account) }
  let(:data) do
    {
      ach_id: 'ach_1234567',
      amount: '1975.00',
      balance: '256147.27',
      check_id: 'ck-123',
      check_number: '123',
      date: '2017-11-27',
      desc: 'EXT-XFER Sq. Nbr.: 123456',
      fingerprint: '2k7vxetham4i1v3ceb5vs6',
      id: 'mtx_113333abcd',
      issued_check_id: 'chk-123',
      summary: 'ACME CORP VENDOR PMT',
      type: 'charge',
      wire: 'standard',
      wire_id: 'wr-123',
      card_id: 'cd-123',
      billpay_payment_id: 'bp-123',
      type_source: 'ach'
    }
  end

  let(:subject) { described_class.new }

  describe '#format' do
    it 'returns the expected params hash' do
      expect(
        subject.format(data: data, bank_client: account.bank_client)
      ).to eq(
        {
          account_balance_in_cents: 25_614_727,
          amount_in_cents: 197_500,
          check_number: '123',
          description: 'EXT-XFER Sq. Nbr.: 123456',
          fingerprint: '2k7vxetham4i1v3ceb5vs6',
          original_name: 'ACME CORP VENDOR PMT',
          original_description: 'EXT-XFER Sq. Nbr.: 123456',
          name: 'ACME CORP VENDOR PMT',
          occurred_at: DateTime.parse('2017-11-27'),
          pending: false,
          tp_type: 'charge',
          wire: 'standard',
          tp_ach_id: 'ach_1234567',
          tp_card_id: 'cd-123',
          tp_check_id: 'ck-123',
          tp_issued_check_id: 'chk-123',
          tp_wire_id: 'wr-123',
          tp_id: 'mtx_113333abcd',
          tp_billpay_payment_id: 'bp-123',
          type_source: 'ach',
          tp_book_id: nil,
          extended_timestamp: nil,
          bank_timestamp: nil,
          external_trace_id: nil,
          related_transfer_ids: []
        }
      )
    end
  end
end
