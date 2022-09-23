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
    ).on_queue('low')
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
      let!(:new_tx) do
        create :tran,
               card: create(:card, user: user, account: account),
               account: account
      end
      it 'creates new engagement profiles' do
        expect { subject.perform_now }.to change {
            user.reload.engagement_profile
          }
          .from(nil)
          .to(a_kind_of(EngagementProfile))
      end

      it 'updates existing engagement profiles' do
        Timecop.freeze(2.days.ago.beginning_of_day) do
          user.create_engagement_profile
        end

        Timecop.freeze(Time.current.beginning_of_minute) do
          expect { subject.perform_now }.to(
            change { user.engagement_profile.reload.updated_at }
              .from(2.days.ago.beginning_of_day)
              .to(Time.current)
          )
        end
      end

      context 'error updating engagement profile' do
        before do
          allow_any_instance_of(EngagementProfile).to receive(:update) { false }
        end

        it 'creates an error log' do
          expect { subject.perform_now }.to(
            change { ErrorLog.count }.from(0).to(1)
          )
          expect(ErrorLog.last).to have_attributes(
            location: "#{described_class.name}#perform",
            message: 'Could not update user EngagementProfile',
            data: {
              user_id: user.id,
              engagement_profile_id: user.engagement_profile&.id,
              errors: []
            }.stringify_keys
          )
        end
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
