require 'rails_helper'

RSpec.describe Subscriptions::FeatureDisablementJob,
               :include_vault_client,
               type: :job do
  include ActiveJob::TestHelper

  let!(:account) { create :account, include_tp_owner_ids: true }
  let(:subscriber) { account.team.household }
  let(:subscription) do
    create :subscription, subscriber:, status: Subscription::CANCELED_KEY
  end
  let(:mock_disabler) do
    instance_double(Subscriptions::ZetaPlusFeatureManager, disable: true)
  end

  it 'is enqueued on the right queue' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue(:low)
  end

  it 'disables features for the subscription' do
    expect(Subscriptions::ZetaPlusFeatureManager).to receive(:new).with(
      subscription:
    ).and_return(mock_disabler)
    expect(mock_disabler).to receive(:disable)

    perform_enqueued_jobs { described_class.perform_later(id: subscription.id) }
  end

  context 'when the subscriber has other, active subscriptions' do
    before do
      allow_any_instance_of(Users::OwnerSync).to(
        receive(:process) do
          true
        end
      )
      allow_any_instance_of(Hive::Client).to receive(:upsert) { true }
    end

    let!(:active_subscription) do
      create :subscription,
             subscriber:,
             status: Subscription::ACTIVE_KEY
    end

    it 'does not disable features for the subscription' do
      expect(Subscriptions::ZetaPlusFeatureManager).not_to receive(:new)
      expect(mock_disabler).not_to receive(:disable)

      perform_enqueued_jobs do
        described_class.perform_later(id: subscription.id)
      end
    end
  end
end
