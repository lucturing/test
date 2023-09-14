require 'rails_helper'

RSpec.describe CardEvents::Processor, :include_vault_client do
  include ActiveJob::TestHelper

  let(:account) { create :account }
  let(:card) { create :card, account: account, user: account.users.last }
  let!(:tx_1) do
    create :tran,
           account: account,
           amount_in_cents: -30_00,
           external_trace_id: '123abc'
  end
  let(:subject) do
    described_class.new(account: account, card_event: card_event)
  end

  describe '#process' do
    context 'for a balance inquiry event' do
      let(:card_event) do
        create(:card_event, :balance_inquiry, card: card, trace_id: '123abc')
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
      let(:card_event) do
        create(
          :card_event,
          :auth_request,
          card: card,
          amount_in_cents: -30_00,
          trace_id: '123abc',
          merchant: create(:merchant)
        )
      end

      it 'matches the transaction to the card event' do
        expect { subject.process }.to change(card_event, :tran)
        expect(card_event.tran).to eq tx_1
      end
    end

    context 'for a capture' do
      let(:card_event) do
        create(
          :card_event,
          :auth_capture,
          card: card,
          amount_in_cents: -30_00,
          trace_id: '123abc'
        )
      end

      it 'matches the transaction to the card event' do
        expect { subject.process }.to change(card_event, :tran)
        expect(card_event.tran).to eq tx_1
      end
    end

    context 'for a decline' do
      let(:card_event) do
        create(
          :card_event,
          :decline,
          card: card,
          amount_in_cents: -30_00,
          trace_id: '123abc',
          decline_reason: 'Invalid CVV'
        )
      end

      it 'triggers the decline activity' do
        expect(ActivityEvent).to receive(:create)
          .with(
            user: account.users.last,
            event: 'card_declined',
            meta: {
              id: card_event.id
            }
          )
          .and_call_original
        expect { subject.process }.to change(ActivityEvent, :count).by(1)
      end
    end

    context 'for a single-use card' do
      let(:card) do
        create :card, :single_use, account: account, user: account.users.last
      end

      context 'for an approved auth request' do
        let(:card_event) do
          create(
            :card_event,
            :auth_request,
            card: card,
            amount_in_cents: -30_00,
            trace_id: '123abc',
            merchant: create(:merchant)
          )
        end

        it 'terminates the card' do
          expect { subject.process }.to change { card.reload.status }.to(
            Card::TERMINATED
          )
        end
      end

      context 'for an ignored event' do
        let(:card_event) do
          create(:card_event, :balance_inquiry, card: card, trace_id: '123abc')
        end

        it 'doesnt terminate the card' do
          expect { subject.process }.to_not(change { card.reload.status })
        end
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
