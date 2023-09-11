require 'rails_helper'

RSpec.describe Cards::CardOnItsWayJob do
  include ActiveJob::TestHelper

  subject { described_class.new(card_issue_record_id: card_issue_record_id) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to enqueue_job(described_class)
      .on_queue(:low)
  end

  context 'card issue record ID blank' do
    let(:card_issue_record_id) { nil }
    let!(:cards) do
      create_list(:card_issue_record, 3, :with_card, created_at: 1.day.ago)
    end

    it 'enqueues a job for each card issue record' do
      expect { described_class.new.perform }.to change { enqueued_jobs.size }
        .by(3)
    end
  end

  context 'card issue record ID passed' do
    let(:card_product) { create(:card_product) }
    let(:cir) do
      create(:card_issue_record, :with_card, card_product: card_product)
    end
    let!(:card_issue_record_id) { cir.id }

    it 'finds the card issue record and creates the activity event' do
      expect(ActivityEvent).to receive(:create).with(
        user: cir.user,
        event: Activity::Accounts::CardOnItsWay::EVENT,
        meta: {
          id: cir.account_id,
          card_id: cir.card_id
        }
      )

      subject.perform_now
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
