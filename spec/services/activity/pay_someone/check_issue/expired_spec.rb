require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::PaySomeone::CheckIssue::Expired do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:user_team) do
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
        let(:title) { '⚠️  Alert: check expired' }
        let(:body) do
          "The check you sent #{counterparty.name} expired; funds have been deposited back into your Team #{user_team.name} account."
        end
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️  Alert: check expired' }
        let(:body) do
          "The check you sent #{counterparty.name} expired; funds have been deposited back into your Team #{user_team.name} account."
        end
        let(:meta) do
          event.meta.merge(
            grouping: 'transfers',
            alert_id: alert.id,
            team_id: team.id
          )
        end
        let(:source) { transfer }
        let(:team) { user_team }
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end

      it 'sends an email' do
        mailer_double = double('TransferMailer', deliver: true)
        expect(TransferMailer).to receive(:refunded)
          .with(transfer: transfer, user: user)
          .and_return(mailer_double)
        expect(mailer_double).to receive(:deliver)
        subject.process
      end

      context 'with an individual account' do
        before { account.update(account_type: 'individual') }
        it 'returns the correct body' do
          expect(subject.body).to eq(
            "The check you sent #{counterparty.name} expired; funds have been deposited back into your personal account."
          )
        end
      end

      context 'user has already been alerted' do
        let!(:alert) do
          create :alert,
                 user: user,
                 event: described_class::EVENT,
                 meta: {
                   id: transfer.id
                 }
        end

        it 'only sends once' do
          expect(PushNotifications::Creator).to_not receive(:new)
          expect(TransferMailer).to_not receive(:refunded)
          expect { subject.process }.to_not change { Alert.count }
        end
      end
    end
  end
end
