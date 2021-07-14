require 'rails_helper'

RSpec.describe FboMigration::AccountApplicationUpdaterJob, type: :job do
  include ActiveJob::TestHelper
  let!(:miser_account) { create :account, :miser }
  let!(:application) { create(:account_application, :fbo) }
  let(:old_team) { miser_account.team }

  before { miser_account.users.each { |u| u.update!(team_name: 'Awesome') } }

  subject do
    described_class.new(
      account_application_id: application.id, team_id: old_team.id
    )
  end

  it 'enqueues the job' do
    expect {
      described_class.perform_later(
        account_application_id: application.id, team_id: old_team.id
      )
    }.to enqueue_job(described_class)
  end

  it 'raises a safe retry if the application has no account yet' do
    expect { subject.perform_now }.to raise_error SafeJobRetryError
  end

  context 'migration already occurred' do
    let!(:application) { account.account_application }
    let!(:account) do
      create :account,
             :fbo,
             owners: miser_account.users, migrated_from: miser_account
    end
    let(:new_team) { account.team.update!(migrated_from: old_team) }

    it 'does not create a new team' do
      expect { subject.perform_now }.to_not(
        change { [account.team, Team.count] }
      )
    end
  end

  context 'account exists for application' do
    let!(:application) { account.account_application }
    let!(:account) { create :account, :fbo, owners: miser_account.users }
    let(:new_team) { account.team }

    it 'does not retry the job' do
      expect { subject.perform_now }.to_not raise_error
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
