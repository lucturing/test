require 'rails_helper'

RSpec.describe Users::IvrKeyExpiryJob, type: :job do
  include ActiveJob::TestHelper

  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  context 'past date' do
    it 'updates ivr_key_1 and ivr_key_2 to nil' do
      user = create(:user)
      user.rotate_ivr_keys_at = Time.now.utc - 1.minute
      user.update(ivr_key_1: '12345', ivr_key_2: '67890')
      perform
      expect(user.reload.ivr_key_1).to eq nil
      expect(user.reload.ivr_key_2).to eq nil
    end
  end

  context 'future date' do
    it 'does not update ivr_key_1 and ivr_key_2' do
      user = create(:user)
      user.rotate_ivr_keys_at = Time.now.utc + 1.minute
      user.update(ivr_key_1: '12345', ivr_key_2: '67890')
      perform
      expect(user.reload.ivr_key_1).to eq '12345'
      expect(user.reload.ivr_key_2).to eq '67890'
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
