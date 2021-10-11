require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::PaySomeone::Returned do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let!(:rel) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let(:event) do
    create :activity_event,
           user: user,
           meta: event_meta,
           event: described_class::EVENT
  end
  let(:subject) { described_class.new(activity_event: event) }

  before { user.pfm_user.update(first_name: 'Markov') }

  describe '#process' do
    context 'payment was sent via check' do
      let(:bill_counterparty) do
        create :bill_counterparty,
               account: account,
               creator: user,
               name: 'Shrimp Shoppe'
      end

      let(:bill_payment) do
        create :bill_payment,
               creator: user,
               amount_in_cents: 2500,
               account: account,
               from: account,
               context: PaySomeone::Query::BILL_CONTEXT,
               bill_counterparty: bill_counterparty
      end
      let(:event_meta) { { id: bill_payment.id, source_type: 'bill_payment' } }

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Your check payment was returned' }
        let(:body) { 'The payment you sent was returned.' }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { bill_payment }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Your check payment was returned' }
        let(:body) { 'Tap for more details' }
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'pay_someone',
            team_id: user_team.id
          )
        end
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end
    end

    context 'payment sent via ACH' do
      let(:counterparty) do
        create :counterparty, creator: user, name: 'Fish Store'
      end
      let(:transfer) do
        create :transfer,
               creator: user,
               amount_in_cents: 2000,
               context: PaySomeone::Query::CONTEXT,
               from: account,
               to: counterparty
      end
      let(:event_meta) { { id: transfer.id, source_type: 'transfer' } }

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Your ACH payment was returned' }
        let(:body) { 'The payment you sent was returned.' }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Your ACH payment was returned' }
        let(:body) { 'Tap for more details' }
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'pay_someone',
            team_id: user_team.id
          )
        end
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end
    end
  end
end
