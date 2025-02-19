require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateAutomationWithRule do
  let(:user) { create(:user, :with_partner, :with_account) }
  let(:account) { user.accounts.first }
  let!(:goal) { create(:goal, account:, balance_in_cents: 101_00) }
  let(:tx) { create(:tran, account:) }
  let(:ctx) { { current_user: user } }
  let(:params) do
    {
      account_id: account.id,
      name: 'Cache Money',
      amount_in_cents: 100_000,
      starts_on: Date.current.iso8601,
      frequency: 'every_other_week',
      day_one: 1,
      source_id: tx.id,
      source_type: tx.class.name,
      automation_type: RecurringDeposit.name,
      disbursement_strategy: 'lunchlady',
      disbursements: [
        { to_id: goal.id, to_type: 'Goal', amount_in_cents: 10_00, priority: 1 }
      ]
    }
  end
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(**params)).to have_attributes(
          errors: [{ path: %w[attributes user], message: 'must be signed in' }]
        )
      end
    end

    context 'for a recurring deposit' do
      let(:params) do
        {
          account_id: account.id,
          name: 'Cache Money',
          amount_in_cents: 100_000,
          starts_on: Date.current,
          frequency: 'every_other_week',
          day_one: 1,
          source_id: tx.id,
          source_type: tx.class.name,
          automation_type: RecurringDeposit.name,
          disbursement_strategy: 'user_defined',
          disbursements: [
            {
              to_id: goal.id,
              to_type: 'Goal',
              amount_in_cents: 10_00,
              priority: 1
            }
          ]
        }
      end

      context 'with an authenticated user' do
        it 'returns the expected response if successful' do
          expect(subject.resolve(**params)).to have_attributes(errors: [])
        end
      end

      context 'sending a disbursement via Zeta Pay' do
        let(:payee_account) { create(:account, :zeta_pay_eligible) }
        let(:params) do
          {
            account_id: account.id,
            name: 'Cache Money',
            amount_in_cents: 100_000,
            starts_on: Date.current,
            frequency: 'every_other_week',
            day_one: 1,
            source_id: tx.id,
            source_type: tx.class.name,
            automation_type: RecurringDeposit.name,
            disbursement_strategy: 'lunchlady',
            disbursements: [
              {
                to_id: goal.id,
                to_type: 'Goal',
                amount_in_cents: 10_00,
                priority: 1
              },
              {
                to_id: payee_account.id,
                to_type: 'Account',
                amount_in_cents: 10_00,
                transfer_context: 'zeta_pay',
                priority: 2
              }
            ]
          }
        end

        it 'returns the expected response if successful' do
          expect(subject.resolve(**params)).to have_attributes(
            automation:
              an_object_having_attributes(
                automation_rules: [
                  an_object_having_attributes(
                    disbursements:
                      a_collection_containing_exactly(
                        an_object_having_attributes(
                          target_id: goal.id,
                          target_type: 'Goal',
                          amount_in_cents: 10_00,
                          transfer_context: 'transfer',
                          priority: 1
                        ),
                        an_object_having_attributes(
                          target_id: payee_account.id,
                          target_type: 'Account',
                          amount_in_cents: 10_00,
                          transfer_context: 'zeta_pay',
                          priority: 2
                        )
                      )
                  )
                ]
              ),
            errors: []
          )
        end
      end
    end

    context 'for a paycheck' do
      let(:params) do
        {
          account_id: account.id,
          name: 'Cache Money',
          amount_in_cents: 100_000,
          starts_on: Date.current,
          frequency: 'every_other_week',
          day_one: 1,
          recurring_stream_id: nil,
          disbursements: [
            { to_id: goal.id, to_type: 'Goal', amount_in_cents: 10_00 }
          ]
        }
      end

      context 'with an authenticated user' do
        it 'returns the expected response if successful' do
          expect(subject.resolve(**params)).to have_attributes(errors: [])
        end
      end

      context 'replacing an existing paycheck' do
        let!(:existing_paycheck) do
          create(:automation, account:, name: 'Old Paycheck')
        end

        it 'creates a new paycheck and deletes the old one' do
          expect do
            subject.resolve(
              **params,
              paycheck_id_to_replace: existing_paycheck.id
            )
          end.to change(Paycheck, :count).by(1)
          expect(Paycheck.last.name).to eq('Cache Money')
          expect(Paycheck.last.deleted_at).to be_nil
          expect(existing_paycheck.reload.deleted_at).not_to be_nil
        end
      end
    end

    describe 'date and time cases' do
      before { Timecop.freeze(today) }
      after { Timecop.return }
      # A thursday
      let(:today) { Time.parse('2024-08-15 00:00:00 UTC') }
      let!(:paycheck_stream) do
        create(
          :paycheck_stream,
          :with_incoming_ach_datum,
          account:,
          name: 'Smeagol Precious',
          company_desc: 'The One Ring Payroll',
          company_external_id: '1RING',
          frequency: 'every_other_week',
          day_one: 5, # a thursday
          first_occurrence_at: today - 2.weeks,
          last_occurrence_at:
        )
      end

      context 'when replacing an every-other-week automation on the day it runs' do
        let(:last_occurrence_at) { today - 1.week }
        let(:original_auto) do
          create(
            :automation,
            :with_paycheck_stream,
            :with_rules,
            amount_in_cents: 100_100,
            source: paycheck_stream,
            starts_on: today - 2.weeks,
            frequency: 'every_other_week',
            day_one: 5, # a thursday
            account:,
            creator: user
          )
        end
        let(:params) do
          {
            account_id: account.id,
            active: true,
            name: 'Smeagol Precious',
            amount_in_cents: 100_000,
            frequency: 'every_other_week',
            starts_on: today,
            day_one: 5,
            source_type: 'PaycheckStream',
            source_id: paycheck_stream.id,
            automation_id_to_replace: original_auto.id,
            disbursements: [
              { to_id: goal.id, to_type: 'Goal', amount_in_cents: 10_00,
                priority: 1 }
            ]
          }
        end
        context "when it hasn\'t run yet and it's before midnight UTC" do
          let(:today) { Time.parse('2024-08-15 23:59:00 UTC') }
          it 'sets the starts_on to today', :aggregate_failures do
            resp = subject.resolve(**params)
            expect(resp.errors).to be_empty
            expect(resp.automation.automation_instances.pending.map(&:process_on)).to(
              eq [
                today.to_date
              ]
            )
          end
        end

        context "when it has already run and it's before midnight UTC" do
          let(:today) { Time.parse('2024-08-15 23:59:00 UTC') }
          let!(:instance) do
            create(
              :automation_instance,
              :historical,
              automation_rule: original_auto.automation_rules.first,
              process_on: today,
              processed_at: today
            )
          end

          it 'sets the starts_on to two weeks from today',
             :aggregate_failures do
            resp = subject.resolve(**params)
            expect(resp.errors).to be_empty
            expect(resp.automation.automation_instances.pending.map(&:process_on)).to(
              eq [
                (today + 2.weeks).to_date
              ]
            )
          end
        end

        context "when it hasn't run yet and it's after midnight UTC, but before midnight user timezone" do
          let(:today) { Time.parse('2024-08-16 00:01:00 UTC') }

          it 'sets the starts_on to today in the users timezone',
             :aggregate_failures do
            resp = subject.resolve(**params)
            expect(resp.errors).to be_empty
            expect(resp.automation.automation_instances.pending.map(&:process_on)).to(
              eq [
                (today - 1.day).to_date
              ]
            )
          end
        end

        context "when it has already run and it's after midnight UTC, but before midnight user timezone" do
          let(:today) { Time.parse('2024-08-16 00:01:00 UTC') }
          let!(:instance) do
            create(
              :automation_instance,
              :historical,
              automation_rule: original_auto.automation_rules.first,
              process_on: today,
              processed_at: today
            )
          end

          it 'sets the starts_on to two weeks from today',
             :aggregate_failures do
            resp = subject.resolve(**params)
            expect(resp.errors).to be_empty
            expect(resp.automation.automation_instances.pending.map(&:process_on)).to(
              eq [
                (today - 1.day + 2.weeks).to_date
              ]
            )
          end
        end
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
      mutation createAutomationWithRule($input: CreateAutomationWithRuleInput!) {
        createAutomationWithRule(input: $input) {
          automation {
            id
            name
            startsOn
            amountInCents
            frequency
            dayOne
            dayTwo
            automationType
            disbursementStrategy
            automationRules {
              id
              paycheckCycle
              disbursements {
                toId
                toType
                amountInCents
                transferContext
                priority
              }
            }
          }
          errors {#{' '}
            path
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(gql_string, variables: { input: params }, context: ctx)
    end

    it 'should return the expected response' do
      expect(response.data['createAutomationWithRule']).to match(
        'automation' => {
          'id' => Automation.last.id.to_s,
          'name' => 'Cache Money',
          'startsOn' => Automation.last.next_predicted_date.iso8601,
          'amountInCents' => 100_000,
          'frequency' => 'every_other_week',
          'dayOne' => 1,
          'dayTwo' => nil,
          'automationType' => RecurringDeposit.name,
          'disbursementStrategy' => 'lunchlady',
          'automationRules' => [
            {
              'id' => AutomationRule.last.id.to_s,
              'paycheckCycle' => AutomationRule::DEFAULT_AUTOMATION_CYCLE,
              'disbursements' => [
                {
                  'toId' => goal.id.to_s,
                  'toType' => 'Goal',
                  'amountInCents' => 10_00,
                  'transferContext' => Transfer::DEFAULT_CONTEXT,
                  'priority' => 1
                }
              ]
            }
          ]
        },
        'errors' => []
      )
    end
  end
end
