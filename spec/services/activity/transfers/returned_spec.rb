require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Transfers::Returned do
  let(:user_team) { create(:team) }
  let(:account) { create(:account) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let(:counterparty) { create(:counterparty, creator: user) }

  let(:transfer) do
    create(
      :transfer,
      from: counterparty,
      to: account,
      amount_in_cents: 12_345,
      creator: user
    )
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'transfer_returned',
      meta: {
        id: transfer.id
      }
    )
  end

  let(:joint_body) do
    "Your one-time $123.45 transfer from Team #{user_team.name.possessive} account was returned."
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    context 'for the user' do
      before { allow(ActivityEvent).to receive(:create) }

      it 'sends the user an email' do
        mailer = TransferMailer.error(transfer: transfer, user: user)
        expect(mailer).to receive(:deliver)
        expect(TransferMailer).to receive(:error).with(
          transfer: transfer,
          user: user
        ).and_return mailer

        subject.process
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️  Alert: Transfer returned' }
        let(:body) { joint_body }
        let(:meta) { event.meta.merge(grouping: 'transfers') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️  Alert: Transfer returned' }
        let(:body) { joint_body }
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'transfers',
            team_id: user_team.id
          )
        end
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end
    end

    context 'with an individual account' do
      before { account.update(account_type: 'individual') }

      it 'has the correct push and alert title' do
        expect(subject.title).to eq(
          '⚠️ Alert: Transfer returned to your personal account'
        )
      end
      it 'has the correct push and alert body' do
        expect(subject.body).to eq(
          'Your one-time $123.45 transfer from your personal account was returned.'
        )
      end
    end

    context 'for the partner' do
      it 'creates an ActivityEvent for the partner' do
        expect { subject.process }.to change {
          Alert.where(
            user: partner,
            event: Activity::Transfers::PartnerReturned::EVENT
          ).count
        }
      end
    end

    it_behaves_like 'it creates a todo alert' do
      let(:cta) { 'View transfer' }
    end
  end
end
