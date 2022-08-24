require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::PaySomeone::Sent do
  let!(:user_team) { create(:team, name: 'Banana') }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:event) do
    build :activity_event,
          user: user,
          meta: event_meta,
          event: described_class::EVENT
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    before { allow(ActivityEvent).to receive(:create) }

    context 'payment was sent via check' do
      let(:bill_payment) do
        create :bill_payment,
               bill:
                 create(
                   :bill,
                   :skip_payment_creation,
                   from: account,
                   creator: user,
                   counterparty: create(:counterparty),
                   name: 'Shrimp Shoppe'
                 ),
               amount_in_cents: 2500,
               account: account,
               context: PaySomeone::Query::BILL_CONTEXT
      end
      let(:event_meta) { { id: bill_payment.id, source_type: 'bill_payment' } }

      let(:joint_body) do
        "Your check payment to Shrimp Shoppe was sent from Team Banana's account."
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '🏦 Your payment was sent' }
        let(:body) { joint_body }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { bill_payment }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '🏦 Your payment was sent' }
        let(:body) { joint_body }
        let(:meta) do
          event.meta.merge(
            grouping: 'pay_someone',
            alert_id: alert.id,
            team_id: team.id
          )
        end
        let(:source) { bill_payment }
        let(:team) { user_team }
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end

      context 'individual account' do
        before { account.update(account_type: 'individual') }
        it 'returns the correct push body for individual accounts' do
          expect(subject.body).to eq(
            'Your check payment to Shrimp Shoppe was sent from your personal account.'
          )
        end
      end
    end

    context 'payment sent via check_issue' do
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
      let(:joint_body) do
        "Your check payment to Fisherie Inc was sent from Team Banana's account."
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '🏦 Your payment was sent' }
        let(:body) { joint_body }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '🏦 Your payment was sent' }
        let(:body) { joint_body }
        let(:meta) do
          event.meta.merge(
            grouping: 'pay_someone',
            alert_id: alert.id,
            team_id: team.id
          )
        end
        let(:source) { bill_payment }
        let(:team) { user_team }
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end

      context 'individual account' do
        before { account.update(account_type: 'individual') }
        it 'returns the correct push body for individual accounts' do
          expect(subject.body).to eq(
            'Your check payment to Fisherie Inc was sent from your personal account.'
          )
        end
      end

      context 'for the partner' do
        before { allow(ActivityEvent).to receive(:create).and_call_original }

        it 'creates an ActivityEvent for the partner' do
          expect { subject.process }.to change {
            Alert.where(
              user: partner,
              event: Activity::PaySomeone::PartnerSent::EVENT
            ).count
          }.by(1)
        end
      end
    end

    context 'payment sent via ACH' do
      let(:counterparty) do
        create :counterparty, creator: user, name: 'Fish Store'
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
      let(:joint_body) do
        "Your ACH payment to Fish Store was sent from Team Banana's account."
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '🏦 Your payment was sent' }
        let(:body) { joint_body }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '🏦 Your payment was sent' }
        let(:body) { joint_body }
        let(:meta) do
          event.meta.merge(
            grouping: 'pay_someone',
            alert_id: alert.id,
            team_id: team.id
          )
        end
        let(:source) { bill_payment }
        let(:team) { user_team }
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end

      context 'individual account' do
        before { account.update(account_type: 'individual') }
        it 'returns the correct push body for individual accounts' do
          expect(subject.body).to eq(
            'Your ACH payment to Fish Store was sent from your personal account.'
          )
        end
      end

      context 'for the partner' do
        before { allow(ActivityEvent).to receive(:create).and_call_original }

        it 'creates an ActivityEvent for the partner' do
          expect { subject.process }.to change {
            Alert.where(
              user: partner,
              event: Activity::PaySomeone::PartnerSent::EVENT
            ).count
          }.by(1)
        end
      end
    end

    context 'payment sent via wire' do
      let(:counterparty) do
        create :counterparty, :wire, creator: user, name: 'Fish Store LLC'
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
      let(:joint_body) do
        "Your wire payment to Fish Store LLC was sent from Team Banana's account."
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '🏦 Your payment was sent' }
        let(:body) { joint_body }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '🏦 Your payment was sent' }
        let(:body) { joint_body }
        let(:meta) do
          event.meta.merge(
            grouping: 'pay_someone',
            alert_id: alert.id,
            team_id: team.id
          )
        end
        let(:source) { bill_payment }
        let(:team) { user_team }
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end

      context 'individual account' do
        before { account.update(account_type: 'individual') }
        it 'returns the correct push body for individual accounts' do
          expect(subject.body).to eq(
            'Your wire payment to Fish Store LLC was sent from your personal account.'
          )
        end
      end

      context 'for the partner' do
        before { allow(ActivityEvent).to receive(:create).and_call_original }

        it 'creates an ActivityEvent for the partner' do
          expect { subject.process }.to change {
            Alert.where(
              user: partner,
              event: Activity::PaySomeone::PartnerSent::EVENT
            ).count
          }.by(1)
        end
      end
    end
  end
end
