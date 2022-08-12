require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Transfers::PartnerErrored do
  let(:user_team) { create(:team) }
  let(:account) { create(:account) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:shelby) { account.users.first }
  let(:user) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: shelby)
  end

  let(:counterparty) { create(:counterparty, creator: user) }

  let(:transfer) do
    create(
      :transfer,
      from: counterparty,
      to: account,
      amount_in_cents: 12_345,
      creator: shelby,
      process_on: Date.current
    )
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'partner_transfer_errored',
      meta: {
        id: transfer.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  before { shelby.pfm_user.update!(first_name: 'Shelby') }

  describe '#process' do
    context 'for a non recurring transfer' do
      before { allow(ActivityEvent).to receive(:create) }

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { "⚠️ Alert: Shelby's transfer was canceled." }
        let(:body) { "Shelby's one-time $123.45 transfer was canceled." }
        let(:meta) { event.meta.merge(grouping: 'transfers') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { "⚠️ Alert: Shelby's transfer was canceled." }
        let(:body) { "Shelby's one-time $123.45 transfer was canceled." }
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

    context 'for a recurring transfer' do
      let(:recurring) do
        build(
          :recurring_transfer,
          creator: user,
          amount_in_cents: 12_345,
          from: counterparty,
          to: account,
          frequency: 'semi_monthly'
        )
      end

      before do
        allow(ActivityEvent).to receive(:create)
        expect(recurring).to receive(:create_next_transfer).and_return true
        recurring.save
        transfer.update(recurring_transfer_id: recurring.id)
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { "⚠️ Alert: Shelby's transfer was canceled." }
        let(:body) { "Shelby's semi monthly $123.45 transfer was canceled." }
        let(:meta) { event.meta.merge(grouping: 'transfers') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { "⚠️ Alert: Shelby's transfer was canceled." }
        let(:body) { "Shelby's semi monthly $123.45 transfer was canceled." }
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

    it_behaves_like 'it creates an fyi alert'
  end
end
