require 'rails_helper'

RSpec.describe InternalAdjustments::ProcessorJob, type: :job do
  include ActiveJob::TestHelper

  let(:ia) do
    create :internal_adjustment,
           from: create(:account),
           to: create(:internal_account),
           amount_in_cents: 250
  end

  it 'enqueues the job' do
    expect { described_class.perform_later(id: ia.id) }.to have_enqueued_job(
      described_class
    ).on_queue('low')
  end

  describe '#perform' do
    subject { described_class.new(id: ia.id) }

    context 'without a found adjustment' do
      it 'raises the retry error' do
        expect {
          described_class.new(id: 123).perform_now
        }.to raise_error SafeJobRetryError
      end
    end

    context 'with a found adjustment' do
      it 'triggers the processor' do
        processor = InternalAdjustments::Processor.new(ia: ia)
        expect(processor).to receive(:process)
        expect(InternalAdjustments::Processor).to receive(:new).with(
          ia: ia
        ).and_return processor
        subject.perform_now
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
