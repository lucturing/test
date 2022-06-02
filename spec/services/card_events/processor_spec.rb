require 'rails_helper'

RSpec.describe CardEvents::Processor do
  include ActiveJob::TestHelper

  let(:account) { create :account }
  let(:card) { create :card, account: account }
  let!(:tx_1) do
    create :tran,
           account: account,
           amount_in_cents: -30_00,
           external_trace_id: '123abc'
  end

  describe '#process' do
    context 'for a balance inquiry event' do
      let(:card_event) do
        create(:card_event, :balance_inquiry, card: card, trace_id: '123abc')
      end

      let(:subject) do
        described_class.new(account: account, card_event: card_event)
      end

      it 'doesnt assign a matching transaction because it should be standalone' do
        expect(
          Tran.where(external_trace_id: card_event.trace_id).exists?
        ).to eq true
        expect { subject.process }.to_not change(card_event, :tran)
      end

      it 'doesnt enqueue a retry job' do
        expect { subject.process(retry_async: true) }.to_not have_enqueued_job(
                        CardEvents::ProcessorJob
                      )
      end
    end

    context 'for an approved auth request' do
      let(:auth) do
        create(
          :card_event,
          :auth_request,
          card: card,
          amount_in_cents: -30_00,
          trace_id: '123abc',
          merchant: create(:merchant)
        )
      end
    end

    context 'for a capture'
    let(:capture) do
      create(
        :card_event,
        :auth_capture,
        card: card,
        amount_in_cents: -30_00,
        trace_id: '123abc'
      )
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
