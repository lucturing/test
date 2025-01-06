require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditSubscription do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:monthly_plan) do
    create :subscription_plan, frequency: 'monthly', amount_in_cents: 2_00
  end
  let(:yearly_plan) do
    create :subscription_plan, frequency: 'yearly', amount_in_cents: 20_00
  end
  let!(:subscription) do
    create :subscription,
           status: Subscription::ACTIVE_KEY,
           subscriber: account.team.household,
           subscription_plan: yearly_plan
  end

  let!(:features) do
    TeamFeature.names.keys.map do |f|
      create :team_feature, name: f
    end
  end

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { { current_admin: nil } }

      it 'returns an error response' do
        ctx.update(current_admin: nil)
        expect(
          subject.resolve(
            id: subscription.id,
            plan_id: monthly_plan.id
          )
        ).to eq OpenStruct
          .new(
            subscription: nil,
            errors: [
              path: %w[attributes admin],
              message: 'must be signed in'
            ]
          )
      end
    end

    context 'with an authenticated admin' do
      it 'returns an error response if the plan id is invalid' do
        expect(
          subject.resolve(
            plan_id: 1234,
            id: subscription
          )
        ).to eq OpenStruct
          .new(
            subscription: nil,
            errors: [
              path: %w[attributes planId], message: 'could not be found'
            ]
          )
      end

      context 'when editing subscription plan from yearly to monthly' do
        let!(:subscription) do
          create :subscription,
                 status: Subscription::ACTIVE_KEY,
                 subscriber: account.team.household,
                 subscription_plan: yearly_plan
        end

        it 'cancels the existing subscription' do
          expect do
            subject.resolve(
              id: subscription.id,
              plan_id: monthly_plan.id
            )
          end.to change { subscription.reload.active? }.from(true).to(false)
        end

        it 'generates a new active subscription, billed in the future' do
          expect do
            subject.resolve(
              id: subscription.id,
              plan_id: monthly_plan.id
            )
          end.to change { Subscription.count }.by(1)

          expect(Subscription.last).to have_attributes(
            status: Subscription::ACTIVE_KEY,
            subscriber: account.team.household,
            subscription_plan: monthly_plan,
            first_billing_date: subscription.next_invoice.date_of_billing
          )
        end
      end
    end
  end
end
