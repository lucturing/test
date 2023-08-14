require 'rails_helper'

RSpec.describe Statements::GenerateJob, type: :job do
  include ActiveJob::TestHelper

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('urgent')
  end

  context 'team_id is present', :include_vault_client do
    before { allow_any_instance_of(Statements::Upserter).to receive(:process) }
    it 'triggers the upserter' do
      month = 1.month.ago.month
      year = 1.month.ago.year
      user = create(:user)
      account = create(:account, owners: [user])
      team = account.team
      team.team_memberships.where.not(user: user).destroy_all
      monthly_snapshot =
        account.monthly_account_snapshots.create(
          month: month,
          year: year,
          starting_current_balance_in_cents: 100_00
        )

      expect(Statements::Upserter).to receive(:new)
        .with(
          account: account,
          month: month,
          year: year,
          skip_notifications: false
        )
        .and_call_original

      account.users.each do |user|
        expect(AccountMailer).to receive(:monthly_statement)
          .with(user: user, date: 1.month.ago.beginning_of_month.to_date)
          .and_call_original
      end

      described_class.new.perform(
        team_id: team.id,
        month: month,
        year: year,
        skip_notifications: false
      )
    end
  end

  context 'team_id is not present' do
    it 'triggers the enqueue all account monthly statements' do
      month = 1.month.ago.month
      year = 1.year.ago.year
      team = create(:team)
      account = create(:account, team: team)
      monthly_snapshot =
        account.monthly_account_snapshots.create(
          month: month,
          year: year,
          starting_current_balance_in_cents: 100_00
        )

      expect(Statement).to receive(:enqueue_all_account_monthly_statements)
        .with(month: month, year: year, skip_notifications: false)
        .and_call_original
      described_class.new.perform(
        month: month,
        year: year,
        skip_notifications: false
      )
    end
  end
end
