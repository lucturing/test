require 'rails_helper'

RSpec.describe Limits::UpdateVirtualCardLimitJob, type: :job do
  include ActiveJob::TestHelper
  let(:user) { create :user, :with_partner }
  let(:partner) { user.onboarding_partner }
  let(:account) { create :account, owners: [user, partner] }
  let!(:physical_card) { create :card, :physical, :activated, account: account }
  let!(:virtual_card) do
    create :card, :activated, :virtual, account: account, user: user
  end
  let!(:partner_virtual_card) do
    create :card, :virtual, :activated, account: account, user: partner
  end
  let!(:canceled_virtual_card) do
    create :card,
           :virtual,
           :activated,
           status: :terminated,
           account: account,
           user: user,
           terminated_at: Time.current
  end

  describe '#perform' do
    subject { described_class.new }

    it 'enqueues limit updater jobs for all eligible virtual cards' do
      expect { subject.perform(account_id: account.id) }.to have_enqueued_job(
          Limits::UpdaterJob
        )
        .with(obj_id: virtual_card.id, obj_class: 'Card')
        .with(obj_id: partner_virtual_card.id, obj_class: 'Card')
        .once
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
