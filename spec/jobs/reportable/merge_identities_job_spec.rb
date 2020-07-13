require 'rails_helper'

RSpec.describe Reportable::MergeIdentitiesJob, type: :job do
  include ActiveJob::TestHelper
  let(:user) { create(:user) }
  let(:new_identity) { PfmIdentity.create }

  let(:perform) do
    described_class.new.perform(user_id: user.id, to_merge_id: new_identity.id)
  end

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'proxies a call to the identity merger' do
    merger =
      Reportable::IdentityMerger.new(
        user: user, identity_to_merge: new_identity
      )
    expect(merger).to receive(:process)
    expect(Reportable::IdentityMerger).to receive(:new).with(
      user: user, identity_to_merge: new_identity
    ).and_return merger
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
