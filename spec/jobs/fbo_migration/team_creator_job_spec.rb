require 'rails_helper'

RSpec.describe FboMigration::TeamCreatorJob, type: :job do
  include ActiveJob::TestHelper
  let!(:miser_account) { create :account, :miser }
  let!(:application) { create(:account_application, :fbo) }
  let(:old_team) { miser_account.team }

  before { miser_account.users.each { |u| u.update!(team_name: 'Awesome') } }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to enqueue_job(described_class)
  end

  it 'raises a safe retry if the application has no account yet' do
    expect {
      described_class.new(account_application_id: application.id).perform_now
    }.to raise_error SafeJobRetryError
  end

  it 'does not set the old team to feature limited' do
    expect {
      described_class.new(account_application_id: application.id).perform_now
    }.to raise_error SafeJobRetryError
    expect(old_team).to have_attributes(feature_limited: false)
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
      expect {
        described_class.new(account_application_id: application.id).perform_now
      }.to_not change { [account.team, Team.count] }
    end
  end

  context 'account exists for application' do
    let!(:application) { account.account_application }
    let!(:account) { create :account, :fbo, owners: miser_account.users }
    let(:new_team) { account.team }

    it 'creates a team for the account' do
      expect {
        described_class.new(account_application_id: application.id).perform_now
      }.to change { account.users.flat_map { |u| u.teams.count } }

      expect(new_team).to have_attributes(
        name: 'Awesome',
        members: account.users,
        accounts: [account],
        creator: account.users.first,
        feature_limited: false
      )
    end

    it 'sets the old team to feature limited' do
      described_class.new(account_application_id: application.id).perform_now
      expect(old_team).to have_attributes(feature_limited: true)
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
