require 'rails_helper'
require 'support/shared_examples/an_activity'
include ApplicationHelper

RSpec.describe Activity::Transfers::Errored do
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
      creator: user,
      process_on: Date.current
    )
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'transfer_errored',
      meta: {
        id: transfer.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    let(:joint_body) do
      "Your one-time $#{cents_to_dollars transfer.amount_in_cents} transfer from Team #{user_team.name.possessive} account was canceled."
    end
    it 'sends the user an email' do
      mailer = TransferMailer.error(transfer: transfer, user: user)
      expect(mailer).to receive(:deliver)
      expect(TransferMailer).to receive(:error).with(
        transfer: transfer,
        user: user
      ).and_return mailer

      subject.process
    end

    context 'for a non recurring transfer' do
      before { allow(ActivityEvent).to receive(:create) }

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Transfer canceled' }
        let(:body) { joint_body }
        let(:meta) { event.meta.merge(grouping: 'transfers') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Transfer canceled' }
        let(:body) { joint_body }
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'transfers',
            team_id: account.team.id
          )
        end
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end
    end

    context 'for the partner' do
      it 'creates an ActivityEvent for the partner' do
        expect { subject.process }.to change {
          Alert.where(
            user: partner,
            event: Activity::Transfers::PartnerErrored::EVENT
          ).count
        }
      end
    end

    it_behaves_like 'it creates a todo alert' do
      let(:cta) { 'View transfer' }
    end
  end
end
