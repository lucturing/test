require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::PaySomeone::PartnerSent do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:event) do
    create :activity_event,
           user: user,
           meta: event_meta,
           event: described_class::EVENT
  end
  let(:subject) { described_class.new(activity_event: event) }

  before { user.pfm_user.update(first_name: 'Ducky') }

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
        let(:title) { 'Ducky sent a payment' }
        let(:body) { 'A check payment to Shrimp Shoppe was sent.' }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { bill_payment }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { 'Ducky sent a payment' }
        let(:body) { 'A check payment to Shrimp Shoppe was sent.' }
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'pay_someone',
            team_id: user_team.id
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

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { 'Ducky sent a payment' }
        let(:body) { 'An ACH payment to Fish Store was sent.' }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { 'Ducky sent a payment' }
        let(:body) { 'An ACH payment to Fish Store was sent.' }
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'pay_someone',
            team_id: user_team.id
          )
        end
      end
    end

    context 'payment sent via wire' do
      let(:counterparty) do
        create :counterparty, :wire, creator: user, name: 'Fish Store'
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
        let(:title) { 'Ducky sent a payment' }
        let(:body) { 'A wire payment to Fish Store was sent.' }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { 'Ducky sent a payment' }
        let(:body) { 'A wire payment to Fish Store was sent.' }
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'pay_someone',
            team_id: user_team.id
          )
        end
      end
    end
  end

  context 'payment sent via check issue' do
    let(:counterparty) do
      create :counterparty, :check, creator: user, name: 'Fish Store'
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
      let(:title) { 'Ducky sent a payment' }
      let(:body) { 'A check payment to Fish Store was sent.' }
      let(:meta) { event.meta.merge(grouping: 'move_money') }
      let(:source) { transfer }
      let(:team) { user_team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Ducky sent a payment' }
      let(:body) { 'A check payment to Fish Store was sent.' }
      let(:meta) do
        event.meta.merge(
          alert_id: alert.id,
          grouping: 'pay_someone',
          team_id: user_team.id
        )
      end
    end
  end
end
