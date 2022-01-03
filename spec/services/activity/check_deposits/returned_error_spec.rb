require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::CheckDeposits::ReturnedError do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:check_deposit) do
    create(
      :check_deposit,
      to: account,
      creator: user,
      amount_in_cents: 1234,
      memo: 'hi',
      submitted_at: Time.now.utc,
      tp_error: 'Unable to read MICR',
      tp_status: 'returned',
      account: account
    )
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'check_deposit_returned',
      meta: {
        id: check_deposit.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    context 'for the deposit owner' do
      before { allow(ActivityEvent).to receive(:create) }

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Check deposit issue' }
        let(:body) do
          'Your $12.34 check was returned by the issuing bank. Tap for more details.'
        end
        let(:meta) { event.meta.merge(grouping: 'check_deposit') }
        let(:source) { check_deposit }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Check deposit issue' }
        let(:body) { 'Tap for more details' }
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'check_deposit',
            team_id: user_team.id
          )
        end
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end

      it 'sends an email' do
        mailer =
          CheckDepositMailer.error(check_deposit: check_deposit, user: user)
        expect(mailer).to receive(:deliver)
        expect(CheckDepositMailer).to receive(:error).with(
          check_deposit: check_deposit,
          user: user
        ).and_return mailer

        subject.process
      end
    end

    context 'for the partner' do
      it 'creates an ActivityEvent for the partner' do
        expect { subject.process }.to change {
          Alert.where(
            user: partner,
            event: Activity::CheckDeposits::PartnerDepositReturned::EVENT
          ).count
        }
      end
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
