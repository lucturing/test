require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::PaySomeone::Returned do
  let!(:user_team) { create(:team, name: 'zone lord') }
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
      let(:bill_payment) do
        create :bill_payment,
               amount_in_cents: 2500,
               account: account,
               context: PaySomeone::Query::BILL_CONTEXT,
               bill:
                 create(
                   :bill,
                   :autopay,
                   :skip_payment_creation,
                   name: 'Shrimp Shoppe',
                   creator: user,
                   account: account
                 )
      end
      let(:event_meta) { { id: bill_payment.id, source_type: 'bill_payment' } }
      let(:joint_body) do
        "The check you sent from Team zone lord's account to Shrimp Shoppe was returned."
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Your check payment was returned' }
        let(:body) { joint_body }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { bill_payment }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Your check payment was returned' }
        let(:body) { joint_body }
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

      context 'with an individual account' do
        before { account.update(account_type: 'individual') }

        it 'has the correct push notif body' do
          expect(subject.body).to eq(
            'The check you sent from your personal account was returned.'
          )
        end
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
      let(:joint_body) do
        "The ACH you sent from Team zone lord's account to Fish Store was returned."
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Your ACH payment was returned' }
        let(:body) { joint_body }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Your ACH payment was returned' }
        let(:body) { joint_body }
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
      context 'with an individual account' do
        before { account.update(account_type: 'individual') }

        it 'has the correct push notif body' do
          expect(subject.body).to eq(
            'The ACH you sent from your personal account was returned.'
          )
        end
      end
    end
  end
end
