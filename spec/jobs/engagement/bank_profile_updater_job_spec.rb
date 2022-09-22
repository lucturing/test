require 'rails_helper'

RSpec.describe Engagement::BankProfileUpdaterJob,
               :include_vault_client,
               type: :job do
  include ActiveJob::TestHelper

  let!(:user) { create :user, :with_account }
  let(:account) { user.accounts.first }
  let(:bank) { account.bank }

  it 'enqueues the job' do
    expect { described_class.perform_later(bank_id: 1) }.to have_enqueued_job(
      described_class
    ).on_queue('low')
  end

  describe '#perform' do
    context 'without bank ID' do
      let(:bank_2) { create :bank, active: true }
      let(:bank_3) { create :bank, active: false }
      subject { described_class.new }

      it 'enqueues a job for every active bank in the system' do
        expect(described_class).to receive(:perform_later)
          .exactly(Bank.active.count)
          .times

        subject.perform_now
      end
    end

    context 'with bank ID' do
      subject { described_class.new(bank_id: bank.id) }
      let!(:new_tx) do
        create :tran,
               card: create(:card, user: user, account: account),
               account: account
      end
      it 'creates new engagement profiles' do
        expect { subject.perform_now }.to change {
            bank.reload.engagement_profile
          }
          .from(nil)
          .to(a_kind_of(EngagementProfile))
      end

      it 'updates existing engagement profiles' do
        Timecop.freeze(2.days.ago.beginning_of_day) do
          bank.create_engagement_profile
        end

        Timecop.freeze(Time.current.beginning_of_minute) do
          expect { subject.perform_now }.to(
            change { bank.engagement_profile.reload.updated_at }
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
            message: 'Could not update bank EngagementProfile',
            data: {
              bank_id: bank.id,
              engagement_profile_id: bank.engagement_profile&.id,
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
