require 'rails_helper'

RSpec.describe Limits::UpdaterJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create :account }
  let(:card) { create :card, account: account }

  it 'is enqueued on the right queue' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue(:low)
  end

  describe '#perform' do
    let(:perform) do
      described_class.new.perform(obj_id: obj.id, obj_class: obj.class.name)
    end

    context 'for an account' do
      let(:obj) { account }

      it 'upserts limit restrictions' do
        expect(Limits::Upserter).to receive(:new)
          .with(
            limited_object: account,
            context: LimitRestriction::RISK_UPDATED_CONTEXT
          )
          .and_call_original

        expect_any_instance_of(Limits::Upserter).to receive(:process)
          .and_call_original
        perform
      end
    end

    context 'for a card' do
      let(:obj) { card }

      it 'upserts limit restrictions' do
        expect(Limits::Upserter).to receive(:new)
          .with(
            limited_object: card,
            context: LimitRestriction::RISK_UPDATED_CONTEXT
          )
          .and_call_original

        expect_any_instance_of(Limits::Upserter).to receive(:process)
          .and_call_original
        perform
      end
    end

    context 'for nonexistent object' do
      let(:obj) { Account.new(id: (Account.maximum(:id) || 1) + 10) }

      it 'does not attempt to upsert limit restrictions' do
        expect(Limits::Upserter).to_not receive(:new)
        expect { perform }.to raise_error SafeJobRetryError
      end
    end

    context 'for ineligible object' do
      let(:obj) { create :user }

      it 'does not attempt to upsert limit restrictions' do
        expect(Limits::Upserter).to_not receive(:new)
        expect { perform }.to change { ErrorLog.count }.by(1)
      end
    end
  end
  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
