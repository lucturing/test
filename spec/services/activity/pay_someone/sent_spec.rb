require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::PaySomeone::Sent do
  let(:user) { create :user, :with_account, :with_partner }
  let(:account) { user.accounts.first }
  let(:partner) { user.partner }
  let(:event) do
    build :activity_event,
          user: user,
          meta: event_meta,
          event: described_class::EVENT
  end
  let!(:partner_acc) do
    create :account_ownership, user: partner, account: account
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    before { allow(ActivityEvent).to receive(:create) }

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
        let(:title) { 'Your payment was sent' }
        let(:body) { 'Your check payment to Shrimp Shoppe was sent.' }
        let(:meta) { event.meta.merge(grouping: 'move_money') }
        let(:source) { bill_payment }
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
