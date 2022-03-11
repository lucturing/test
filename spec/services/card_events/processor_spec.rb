require 'rails_helper'

RSpec.describe CardEvents::Processor do
  let(:account) { create :account }
  let(:card) { create :card, account: account }
  let!(:tx_1) do
    create :tran,
           account: account,
           amount_in_cents: -30_00,
           external_trace_id: '123abc'
  end
  let!(:tx_2) do
    create :tran,
           account: account,
           amount_in_cents: 23_00,
           external_trace_id: '456xyz'
  end
  let!(:tran_event_1) do
    create :tran_event,
           :hold,
           tran: tx_1,
           amount_in_cents: -30_00,
           trace_id: '123abc'
  end
  let!(:tran_event_2) do
    create :tran_event,
           :release,
           tran: tx_1,
           amount_in_cents: 30_00,
           trace_id: '123abc'
  end
  let!(:tran_event_3) do
    create :tran_event,
           :withdrawal,
           tran: tx_1,
           amount_in_cents: -30_00,
           trace_id: '123abc'
  end

  subject { described_class.new(account: account, card_events: card_events) }

  describe '#process' do
    let!(:card_events) do
      [
        create(
          :card_event,
          :balance_inquiry,
          card: card,
          trace_id: 'balance-inquiry'
        ),
        create(
          :card_event,
          :auth_request,
          card: card,
          amount_in_cents: -30_00,
          trace_id: '123abc',
          merchant: create(:merchant)
        ),
        create(
          :card_event,
          :auth_capture,
          card: card,
          amount_in_cents: -30_00,
          trace_id: '123abc'
        ),
        create(
          :card_event,
          :auth_clear,
          card: card,
          amount_in_cents: 23_00,
          trace_id: '456xyz'
        )
      ]
    end

    it 'assigns transactions to all card events if possible' do
      expect { subject.process }.to change { card_events.map(&:tran) }
        .from([nil, nil, nil, nil])
        .to([nil, tx_1, tx_1, tx_2])
    end

    it 'assigns tran_events to all card events if possible' do
      expect { subject.process }.to change { card_events.map(&:tran_event) }
        .from([nil, nil, nil, nil])
        .to([nil, tran_event_1, tran_event_3, nil])
    end

    it 'updates the matched transactions location' do
      expect { subject.process }.to change { tx_1.reload.merchant_location }
    end

    context 'when a tx cannot be found for a card event' do
      include ActiveJob::TestHelper
      let!(:tx_2) { nil }

      it 'enqueues an async processing job' do
        expect { subject.process }.to have_enqueued_job(
          CardEvents::ProcessorJob
        ).with(account_id: account.id, card_event_id: card_events.last.id)
      end

      after do
        clear_enqueued_jobs
        clear_performed_jobs
      end
    end
  end
end
