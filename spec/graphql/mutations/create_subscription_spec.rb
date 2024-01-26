require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateSubscription do
  let(:account) { create(:account) }
  let!(:household) { account.team.household }
  let(:plan) { create(:subscription_plan) }
  let!(:user) { account.users.first }
  let!(:feature) do
    create(:team_feature, name: TeamFeature::PAYCHECK_AUTOMATION)
  end
  let!(:cards_feature) { create(:team_feature, name: TeamFeature::CARDS_PLUS) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) do
    {
      billing_account_id: account.id,
      subscription_plan_id: plan.id,
      household_id: household.id
    }
  end

  describe '#resolve' do
    context 'user is not signed in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(**args)).to eq OpenStruct.new(
             subscription: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'creates a subscription for the household to the plan' do
        expect(household.subscriptions).to be_empty
        expect { subject.resolve(**args) }.to change { Subscription.count }.by(
          1
        )
        expect(household.reload.subscriptions).to_not be_empty
        expect(household.subscriptions.last.subscription_plan).to eq plan
        expect(household.subscriptions.last.subscriber).to eq household
        expect(household.subscriptions.last.billing_account).to eq account
      end

      it 'wont double subscribe' do
        subject.resolve(**args)
        expect(household.subscriptions).to_not be_empty
        expect { subject.resolve(**args) }.to change { Subscription.count }.by(
          0
        )
      end

      context 'for a household who is resubscribing' do
        let!(:internal_account) { create(:internal_account) }
        let!(:plan) do
          create(
            :subscription_plan,
            free_trial_quantity: 0,
            frequency: 'monthly'
          )
        end

        context 'and the billing account has enough funds' do
          it 'attempts to subscribe the household and bill the first payment' do
            account.update(last_available_balance: 10_000)
            expect_any_instance_of(InternalAdjustments::Processor).to receive(
              :process
            ).and_return true
            expect { subject.resolve(**args) }.to change { Subscription.count }
              .by(1)
            expect(household.reload.subscriptions).to_not be_empty
            expect(household.subscriptions.last.subscription_plan).to eq plan
            expect(household.subscriptions.last.subscriber).to eq household
            expect(household.subscriptions.last.billing_account).to eq account
            expect(
              household.subscriptions.last.subscription_invoices.first.status
            ).to eq 'completed'
            expect(
              household
                .subscriptions
                .last
                .subscription_invoices
                .first
                .billing_completed_at
            ).to_not eq nil
            expect(
              household.subscriptions.last.subscription_invoices.last.status
            ).to eq 'pending'
            expect(
              household
                .subscriptions
                .last
                .subscription_invoices
                .last
                .date_of_billing
            ).to eq 1.month.from_now.to_date
          end
        end
        context 'and the billing account does not have enough funds' do
          it 'attempts to subscribe the household and bill the first payment' do
            account.update(last_available_balance: 0)
            expect_any_instance_of(InternalAdjustment).to_not receive(:process)
            expect { subject.resolve(**args) }.to change { Subscription.count }
              .by(1)
            expect(household.reload.subscriptions).to_not be_empty
            expect(household.subscriptions.last.subscription_plan).to eq plan
            expect(household.subscriptions.last.subscriber).to eq household
            expect(household.subscriptions.last.billing_account).to eq account
            expect(
              household
                .subscriptions
                .last
                .subscription_invoices
                .first
                .date_of_billing
            ).to eq Date.today
            expect(
              household.subscriptions.last.subscription_invoices.first.status
            ).to eq 'billing_error'

            expect(
              household
                .subscriptions
                .last
                .subscription_invoices
                .first
                .billing_completed_at
            ).to eq nil
          end
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createSubscription($input: CreateSubscriptionInput!) {
        createSubscription(input: $input) {
          subscription {
            id
          }
          errors {
            path
            message
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(mutation_string, variables: { input: args }, context: ctx)
    end

    it 'should return the expected response' do
      subscription = response.data.dig('createSubscription', 'subscription')
      expect(subscription['id']).to_not eq nil
    end
  end
end
