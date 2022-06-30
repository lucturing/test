require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::PaySomeone::Sent do
  let(:user_team) { create(:team) }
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

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { 'Your payment was sent' }
        let(:body) { 'Your check payment to Shrimp Shoppe was sent.' }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { bill_payment }
        let(:team) { user_team }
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

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { 'Your payment was sent' }
        let(:body) do
          'Your check payment to Fisherie Inc was sent and funds were auto-deducted.'
        end
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { transfer }
        let(:team) { user_team }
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

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { 'Your payment was sent' }
        let(:body) { 'Your ACH payment to Fish Store was sent.' }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { transfer }
        let(:team) { user_team }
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

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { 'Your payment was sent' }
        let(:body) { 'Your wire payment to Fish Store LLC was sent.' }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { transfer }
        let(:team) { user_team }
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
