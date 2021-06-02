require 'rails_helper'

RSpec.describe Transfers::DepositNotifierJob, type: :job do
  include ActiveJob::TestHelper
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.last }
  let!(:counterparty) { create :counterparty, creator: user }

  let(:perform) { described_class.new.perform }

  it 'enqueues the job correctly' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue(:low)
  end

  context 'when transfers are estimated to be completed tomorrow' do
    let!(:transfer1) do
      create :transfer,
             creator: user,
             status: 'sent',
             transaction_appeared_at: Date.current,
             from: counterparty,
             to: account,
             amount_in_cents: 100_000
    end

    let!(:transfer2) do
      create :transfer,
             status: 'sent',
             transaction_appeared_at: Date.current,
             creator: user,
             from: counterparty,
             to: account,
             amount_in_cents: 300_000
    end

    let!(:transfer3) do
      create :transfer,
             status: 'sent',
             transaction_appeared_at: Date.current,
             creator: user,
             from: counterparty,
             to: account,
             amount_in_cents: 500_000
    end

    before do
      account.users << user.partner
      Timecop.freeze(transfer1.completion_estimate - 1.day)
    end
    after { Timecop.return }

    it 'creates an activity event for each user on involved accounts' do
      expect { described_class.perform_now }.to change {
        ActivityEvent.where(
          user: [user, user.partner],
          event: Activity::Transfers::FirstDepositFundsAvailable::EVENT,
          meta: { id: transfer1.id }
        ).count
      }.by(2)
    end

    context 'account has already been recorded first_ach_deposit_available_at' do
      before { account.mark_first_ach_deposit_funds_available }

      it 'does not create an activity event for the users of that account' do
        expect { described_class.perform_now }.to_not(
          change do
            ActivityEvent.where(
              user: [user, user.partner],
              event: Activity::Transfers::FirstDepositFundsAvailable::EVENT
            ).count
          end
        )
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
