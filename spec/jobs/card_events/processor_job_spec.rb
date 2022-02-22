require 'rails_helper'

RSpec.describe CardEvents::ProcessorJob, type: :job do
  include ActiveJob::TestHelper

  let(:account) { create :account }
  let!(:card) { create :card, account: account }

  it 'enqueues the job' do
    expect {
      described_class.perform_later(account_id: 1, card_event_id: 2)
    }.to have_enqueued_job(described_class).on_queue('low')
  end

  describe '#perform' do
    let(:card_event) { create(:card_event, trace_id: '123abc') }

    subject do
      described_class.new(account_id: account.id, card_event_id: card_event.id)
    end

    context 'with a matching tx' do
      let!(:tx) { create :tran, external_trace_id: '123abc', account: account }

      it 'matches up the card event w/a tx' do
        expect { subject.perform_now }.to(
          change { card_event.reload.tran }.from(nil).to(tx)
        )
      end
    end

    context 'with no matching tx' do
      it 'tries again in 10 minutes' do
        Timecop.freeze(Time.current.beginning_of_minute) do
          expect { subject.perform_now }.to have_enqueued_job(described_class)
            .at(10.minutes.from_now)
            .with(account_id: account.id, card_event_id: card_event.id)
        end
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
