require 'rails_helper'

RSpec.describe Accounts::SmarterAlertsBillReminderJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) { create(:account) }
  let(:perform) { described_class.new.perform(id: account.id) }
  let!(:feature) { create(:team_feature, name: TeamFeature::SMARTER_ALERTS) }
  before { account.team.enable_feature(TeamFeature::SMARTER_ALERTS) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue('low')
  end

  it 'runs the notifier when provided an ID' do
    expect_any_instance_of(Accounts::SmarterAlertsBillNotifier).to receive(
      :notify
    )
    perform
  end

  it 'triggers the enqueuer if no account id is specified' do
    expect { described_class.new.perform }.to have_enqueued_job(
      Accounts::SmarterAlertsBillReminderJob
    )
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
