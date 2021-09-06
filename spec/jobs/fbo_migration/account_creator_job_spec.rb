require 'rails_helper'

RSpec.describe FboMigration::AccountCreatorJob, type: :job do
  include ActiveJob::TestHelper

  let!(:not_opted_in) do
    create :account,
           :miser,
           fbo_pending_migrations: build_list(:fbo_pending_migration, 2)
  end

  let!(:already_has_migrated_account) do
    create :account,
           :miser,
           fbo_pending_migrations:
             build_list(:fbo_pending_migration, 2, :opted_in)
  end
  let(:migrated_account) { create :account, :miser }

  let!(:migratable_account) do
    create :account,
           :miser,
           fbo_pending_migrations:
             build_list(:fbo_pending_migration, 2, :opted_in)
  end

  let!(:miser_team) do
    create(
      :team,
      accounts: [not_opted_in, already_has_migrated_account, migratable_account]
    )
  end

  before do
    already_has_migrated_account.complete_migration_to!(to: migrated_account)
  end

  it 'enqueues the job' do
    expect { described_class.perform_later }.to enqueue_job(described_class)
      .on_queue(:low)
  end

  context 'when not provided an account ID' do
    it 'enqueues jobs for accounts that need migration' do
      expect { described_class.perform_now }.to enqueue_job(described_class)
        .with(account_id: migratable_account.id)
    end

    it 'does not enqueue jobs for accounts that dont need migration' do
      expect { described_class.perform_now }.to_not(
        enqueue_job(described_class).with(
          account_id: already_has_migrated_account.id
        )
      )

      expect { described_class.perform_now }.to_not(
        enqueue_job(described_class).with(account_id: not_opted_in.id)
      )
    end
  end

  context 'with an account ID' do
    it 'calls the creator class' do
      expect(FboMigration::Accounts::Creator).to receive(:new)
        .with(miser_account: migratable_account)
        .and_call_original
      described_class.perform_now(account_id: migratable_account.id)
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
