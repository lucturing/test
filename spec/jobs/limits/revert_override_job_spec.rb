require 'rails_helper'

RSpec.describe Limits::RevertOverrideJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create :account }
  let!(:physical_card) { create :card, :physical, :activated, account: account }
  let(:lr) { physical_card.limit_restrictions.first }

  before { lr.update(admin_overrider: create(:admin), revert_on: Date.today) }

  describe '#perform' do
    subject { described_class.new }

    it 'processes a limit upserting operation' do
      lu =
        Limits::Upserter.new(
          limited_object: physical_card,
          context: LimitRestriction::RISK_UPDATED_CONTEXT
        )
      expect(lu).to receive(:process)
      expect(Limits::Upserter).to receive(:new).with(
        limited_object: physical_card,
        context: LimitRestriction::RISK_UPDATED_CONTEXT
      ).and_return lu
      subject.perform(limit_restriction_id: lr.id)
    end

    it 'enqueues a job for limit restrictions due for reverting if no id is specified' do
      expect(Limits::RevertOverrideJob).to receive(:perform_later).with(
        limit_restriction_id: lr.id
      )
      expect(subject.perform)
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
