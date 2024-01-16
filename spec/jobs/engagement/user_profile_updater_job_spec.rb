require 'rails_helper'

RSpec.describe Engagement::UserProfileUpdaterJob,
               :include_vault_client,
               type: :job do
  include ActiveJob::TestHelper

  let!(:user) { create :user, :with_partner, :with_account }
  let(:account_for) { ->(u) { u.accounts.first } }
  let(:account) { account_for[user] }
  let!(:other_users) { create_list :user, 3, :with_account }

  it 'enqueues the job' do
    expect { described_class.perform_later(user_id: 1) }.to have_enqueued_job(
      described_class
    ).on_queue('ultralow')
  end

  describe '#perform' do
    context 'without user ID' do
      let!(:closed_account) { create :account, status: 'closed' }
      let!(:not_recently_updated_account) do
        create :account, updated_at: 3.days.ago
      end

      subject { described_class.new }

      it 'enqueues a job for every user in the system with a recently updated open account' do
        # User, their partner, 3 other users w/solo accounts
        expect(described_class).to receive(:perform_later).exactly(5).times

        subject.perform_now
      end

      context 'nobody needs an update' do
        before { Account.update_all(updated_at: 10.hours.ago) }

        it 'doesnt enqueue any more jorbs' do
          expect(described_class).to_not receive(:perform_later)

          subject.perform_now
        end
      end
    end

    context 'with user ID' do
      subject { described_class.new(user_id: user.id) }

      it 'calls the engagement updater' do
        upd = Engagement::UserEngagementUpdater.new(user: user)
        expect(upd).to receive(:process)
        expect(Engagement::UserEngagementUpdater).to receive(:new).with(
          user: user
        ).and_return upd
        subject.perform_now
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
