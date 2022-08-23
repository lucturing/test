require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::PaySomeone::CheckIssue::Dishonored do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let(:user_team) do
    create(:team, members: [user, partner], accounts: [account])
  end
  let(:event) do
    build :activity_event,
          user: user,
          meta: event_meta,
          event: described_class::EVENT
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    let(:counterparty) do
      create :counterparty, :check, creator: user, name: 'Fisherie Inc'
    end
    let!(:transfer) do
      create :transfer,
             skip_notifications: true,
             creator: user,
             amount_in_cents: 2000,
             context: PaySomeone::Query::CONTEXT,
             from: account,
             to: counterparty
    end
    let(:event_meta) { { id: transfer.id, source_type: 'transfer' } }

    context 'payment sent via check_issue' do
      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️  Alert: check was canceled' }
        let(:body) do
          'The check you sent Fisherie Inc was canceled; funds have been deposited back into your account.'
        end
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️  Alert: check was canceled' }
        let(:body) do
          'The check you sent Fisherie Inc was canceled; funds have been deposited back into your account.'
        end
        let(:meta) do
          event.meta.merge(
            grouping: 'move_money',
            alert_id: alert.id,
            team_id: team.id
          )
        end
        let(:source) { transfer }
        let(:team) { user_team }
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end
    end

    it 'sends an email' do
      mailer_double = double('TransferMailer', deliver: true)
      expect(TransferMailer).to receive(:refunded)
        .with(transfer: transfer, user: user)
        .and_return(mailer_double)
      expect(mailer_double).to receive(:deliver)
      subject.process
    end
  end
end
