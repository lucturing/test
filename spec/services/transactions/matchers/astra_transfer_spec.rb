require 'rails_helper'

RSpec.describe Transactions::Matchers::AstraTransfer do
  let!(:card) do
    create(:card, :with_astra_counterparty, tp_id: 'a_tp_id_for_a_card')
  end
  let(:data) do
    {
      check_id: nil,
      type_source: 'card',
      category: nil,
      amount: '10.0',
      issued_check_id: nil,
      date: '2024-05-10',
      wire_id: nil,
      desc:
        'Astra*Zeta Joi 000000000CRR015 - ORIGINAL CREDIT TRANSACTION AUTHORIZATION AND CLEARING REQUEST',
      wire: nil,
      book_id: nil,
      account_id: 'acct_an_id_here',
      type: 'deposit',
      incoming_wire: nil,
      human_readable_description:
        'Astra*Zeta Joi 000000000CRR015 - ORIGINAL CREDIT TRANSACTION AUTHORIZATION AND CLEARING REQUEST',
      summary: nil,
      balance: '100.00',
      network_transfer_id: nil,
      billpay_payment_id: nil,
      id: 'ttx_an_id_here',
      card_id: card.tp_id,
      trace_id: SecureRandom.uuid,
      incoming_wire_id: nil,
      incoming_ach_id: nil,
      extended_timestamp_precise: '2024-05-10T19:24:36.606Z',
      extended_timestamp: '2024-05-10T19:24:36Z',
      ach_id: nil,
      fingerprint: 'ttx_an_id_here',
      check_number: nil,
      related_transfer_ids: ['book_an_id_here'],
      userdata: nil
    }
  end

  describe '.match?' do
    context 'for an Astra deposit transaction' do
      it 'returns true' do
        expect(described_class.match?(data)).to eq(true)
      end
    end

    context 'for a non-Astra deposit transaction' do
      let(:data) do
        {
          check_id: nil,
          type_source: 'card',
          category: nil,
          amount: '10.0',
          issued_check_id: nil,
          date: '2024-05-10',
          wire_id: nil,
          desc: 'E-Z*PASSNY REBILL 391782000322938 - AUTHORIZATION REQUEST',
          wire: nil,
          book_id: nil,
          account_id: 'acct_an_id_here',
          type: 'withdrawal',
          incoming_wire: nil,
          human_readable_description:
            'E-Z*PASSNY REBILL 391782000322938 - AUTHORIZATION REQUEST',
          summary: nil,
          balance: '100.00',
          network_transfer_id: nil,
          billpay_payment_id: nil,
          id: 'ttx_an_id_here',
          card_id: card.tp_id,
          trace_id: SecureRandom.uuid,
          incoming_wire_id: nil,
          incoming_ach_id: nil,
          extended_timestamp_precise: '2024-05-10T19:24:36.606Z',
          extended_timestamp: '2024-05-10T19:24:36Z',
          ach_id: nil,
          fingerprint: 'ttx_an_id_here',
          check_number: nil,
          related_transfer_ids: ['book_an_id_here'],
          userdata: nil
        }
      end
      it 'returns false' do
        expect(described_class.match?(data)).to eq(false)
      end
    end
  end

  describe '#transfer' do
    let!(:astra_cp) { create(:counterparty, :astra, creator: card.user) }
    subject { described_class.new(data: data, account: card.account) }

    context 'when no Astra transfers match this transaction' do
      it 'returns nil' do
        expect(subject.transfer).to eq(nil)
      end
    end

    context 'when an Astra transfer matches this transaction' do
      let!(:transfer) do
        create(
          :transfer,
          :astra_deposit,
          processed_at: 10.seconds.ago,
          account: card.account,
          creator: card.user,
          process_on: Date.parse(data[:date]),
          from: astra_cp,
          to: card.account,
          amount_in_cents: 1000
        )
      end

      it 'returns the transfer' do
        expect(subject.transfer).to eq(transfer)
      end
    end

    context 'when an Astra transfer matches this transaction but has already been matched' do
      let!(:transfer) do
        create(
          :transfer,
          :astra_deposit,
          processed_at: 10.seconds.ago,
          account: card.account,
          creator: card.user,
          process_on: Date.parse(data[:date]),
          from: astra_cp,
          to: card.account,
          amount_in_cents: 1000,
          transaction_appeared_at: 10.seconds.ago
        )
      end

      it 'returns nil' do
        expect(subject.transfer).to eq(nil)
      end
    end

    context 'when multiple Astra transfers match this transaction' do
      let!(:transfer1) do
        create(
          :transfer,
          :astra_deposit,
          created_at: 30.seconds.ago,
          processed_at: 10.seconds.ago,
          account: card.account,
          creator: card.user,
          process_on: Date.parse(data[:date]),
          from: astra_cp,
          to: card.account,
          amount_in_cents: 1000
        )
      end
      let!(:transfer2) do
        create(
          :transfer,
          :astra_deposit,
          created_at: 20.seconds.ago,
          processed_at: 10.seconds.ago,
          account: card.account,
          creator: card.user,
          process_on: Date.parse(data[:date]),
          from: astra_cp,
          to: card.account,
          amount_in_cents: 1000
        )
      end

      it 'returns the first transfer' do
        expect(subject.transfer).to eq(transfer1)
      end
    end
  end
end
