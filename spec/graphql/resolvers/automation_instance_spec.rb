require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::AutomationInstance do
  let(:user) { create :user }
  let!(:account) do
    create :account,
           available_balance: 2000_00,
           current_balance: 2000_00,
           owners: [user]
  end
  let!(:goal) { create :goal, creator: user, account: account }
  let!(:bill) do
    create :bill,
           :manual,
           amount_in_cents: 10_00,
           creator: user,
           account: account
  end
  let!(:reserve) do
    bill.bill_reserve.tap { |r| r.update(balance_in_cents: 20_00) }
  end
  let(:other_account) { create :account, owners: [user, create(:user)] }
  let!(:zeta_pay_account) do
    create :account, :zeta_pay_eligible, owners: [user]
  end
  let!(:tag) { create :zeta_tag, user: user, name: 'lol' }
  let!(:automation) do
    create :automation,
           account: account,
           creator: user,
           amount_in_cents: 1000_00,
           starts_on: Date.current,
           frequency: 'monthly',
           day_one: 1,
           name: 'lol'
  end
  let!(:automation_rule) do
    create(
      :automation_rule,
      :skip_payday_generation,
      automation: automation,
      automation_cycle: 'a'
    ).tap do |pr|
      pr.automation_disbursements.create(target: goal, amount_in_cents: 10_00)
      pr.automation_disbursements.create(
        target: bill.bill_reserve,
        amount_in_cents: 20_00
      )
      pr.automation_disbursements.create(
        target: other_account,
        amount_in_cents: 100_00
      )
      pr.automation_disbursements.create(
        target: zeta_pay_account,
        amount_in_cents: 100_00,
        transfer_context: 'zeta_pay',
        zeta_payee_id: user.id
      )
    end
  end
  let!(:automation_instance) do
    create :automation_instance,
           automation: automation,
           automation_rule: automation_rule,
           process_on: Date.current + 1
  end

  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      expect(
        subject.resolve(id: automation_instance.id)
      ).to eq automation_instance
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query paydayInstance($id: ID!) {
        paydayInstance(id: $id) {
          id
          amountInCents
          manuallyProcessed
          paycheckId
          paycheckRuleId
          paycheckName
          paycheckRule {
            id
          }
          disbursements {
            amountInCents
            toId
            toType
            transfer {
              id
              status
            }
          }
          results {
            amountInCents
            realizedAmountInCents
            fulfillmentStatus
            name
            toId
            toType
            transfer {
              id
              status
            }
          }
          paycheck {
            id
            amountInCents
            paycheckRules {
              id
            }
          }
        }
      }
    GRAPHQL

    let(:response) do
      query(
        query_string,
        variables: {
          id: automation_instance.id
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?

      expect(response.data['paydayInstance']).to(
        eq(
          {
            'id' => automation_instance.id.to_s,
            'amountInCents' => 230_00,
            'manuallyProcessed' => false,
            'paycheckId' => automation.id.to_s,
            'paycheckRuleId' => automation_rule.id.to_s,
            'paycheckName' => automation.name,
            'paycheckRule' => {
              'id' => automation_rule.id.to_s
            },
            'disbursements' => [
              {
                'amountInCents' => 10_00,
                'toId' => goal.id.to_s,
                'toType' => 'Goal',
                'transfer' => nil
              },
              {
                'amountInCents' => 20_00,
                'toId' => bill.bill_reserve.id.to_s,
                'toType' => 'BillReserve',
                'transfer' => nil
              },
              {
                'amountInCents' => 100_00,
                'toId' => other_account.id.to_s,
                'toType' => 'Account',
                'transfer' => nil
              },
              {
                'amountInCents' => 100_00,
                'toId' => zeta_pay_account.id.to_s,
                'toType' => 'Account',
                'transfer' => nil
              }
            ],
            'results' => [],
            'paycheck' => {
              'id' => automation.id.to_s,
              'amountInCents' => 1000_00,
              'paycheckRules' => [{ 'id' => automation_rule.id.to_s }]
            }
          }
        )
      )
    end

    context 'for a processed payday instance' do
      before do
        AutomationInstances::Processor.new(
          automation_instance: automation_instance
        ).process
      end

      it 'should return the expected response' do
        puts response.errors unless response.errors.blank?

        expect(response.data['paydayInstance']).to(
          eq(
            {
              'id' => automation_instance.id.to_s,
              'amountInCents' => 230_00,
              'manuallyProcessed' => false,
              'paycheckId' => automation.id.to_s,
              'paycheckRuleId' => automation_rule.id.to_s,
              'paycheckName' => automation.name,
              'paycheckRule' => {
                'id' => automation_rule.id.to_s
              },
              'disbursements' => [
                {
                  'amountInCents' => 10_00,
                  'toId' => goal.id.to_s,
                  'toType' => 'Goal',
                  'transfer' => nil
                },
                {
                  'amountInCents' => 20_00,
                  'toId' => bill.bill_reserve.id.to_s,
                  'toType' => 'BillReserve',
                  'transfer' => nil
                },
                {
                  'amountInCents' => 100_00,
                  'toId' => other_account.id.to_s,
                  'toType' => 'Account',
                  'transfer' => nil
                },
                {
                  'amountInCents' => 100_00,
                  'toId' => zeta_pay_account.id.to_s,
                  'toType' => 'Account',
                  'transfer' => nil
                }
              ],
              'results' => [
                {
                  'amountInCents' => 10_00,
                  'realizedAmountInCents' => 10_00,
                  'fulfillmentStatus' => 'fulfilled',
                  'name' => goal.nickname,
                  'toId' => goal.id.to_s,
                  'toType' => 'Goal',
                  'transfer' => {
                    'id' => Transfer.zeta_book.last.id.to_s,
                    'status' => 'sent'
                  }
                },
                {
                  'amountInCents' => 20_00,
                  'realizedAmountInCents' => 20_00,
                  'fulfillmentStatus' => 'fulfilled',
                  'name' => bill.bill_reserve.nickname,
                  'toId' => bill.bill_reserve.id.to_s,
                  'toType' => 'BillReserve',
                  'transfer' => {
                    'id' => Transfer.zeta_book.last.id.to_s,
                    'status' => 'sent'
                  }
                },
                {
                  'amountInCents' => 10_000,
                  'realizedAmountInCents' => 10_000,
                  'fulfillmentStatus' => 'fulfilled',
                  'name' =>
                    "#{other_account.owner_first_names.possessive} Zeta account",
                  'toId' => other_account.id.to_s,
                  'toType' => 'Account',
                  'transfer' => {
                    'id' => Transfer.where(to: other_account).last.id.to_s,
                    'status' => 'hold'
                  }
                },
                {
                  'amountInCents' => 10_000,
                  'realizedAmountInCents' => 10_000,
                  'fulfillmentStatus' => 'fulfilled',
                  'name' => "$#{tag.name}",
                  'toId' => zeta_pay_account.id.to_s,
                  'toType' => 'Account',
                  'transfer' => {
                    'id' => Transfer.where(to: zeta_pay_account).last.id.to_s,
                    'status' => 'hold'
                  }
                }
              ],
              'paycheck' => {
                'id' => automation.id.to_s,
                'amountInCents' => 1000_00,
                'paycheckRules' => [{ 'id' => automation_rule.id.to_s }]
              }
            }
          )
        )
      end
    end

    context 'unprocessed lunchlady instance' do
      let!(:automation) do
        create :automation,
               account: account,
               disbursement_strategy: Automation::LUNCH_LADY,
               creator: user,
               amount_in_cents: 1000_00,
               starts_on: Date.current,
               frequency: 'monthly',
               day_one: 1,
               name: 'lol'
      end

      it 'returns expected amounts for disbursements' do
        puts response.errors unless response.errors.blank?

        expect(response.data['paydayInstance']).to(
          eq(
            {
              'id' => automation_instance.id.to_s,
              'amountInCents' => 210_00,
              'manuallyProcessed' => false,
              'paycheckId' => automation.id.to_s,
              'paycheckRuleId' => automation_rule.id.to_s,
              'paycheckName' => automation.name,
              'paycheckRule' => {
                'id' => automation_rule.id.to_s
              },
              'disbursements' => [
                {
                  'amountInCents' => 10_00,
                  'toId' => goal.id.to_s,
                  'toType' => 'Goal',
                  'transfer' => nil
                },
                {
                  'amountInCents' => 0, # no funds needed to meet reqs
                  'toId' => bill.bill_reserve.id.to_s,
                  'toType' => 'BillReserve',
                  'transfer' => nil
                },
                {
                  'amountInCents' => 100_00,
                  'toId' => other_account.id.to_s,
                  'toType' => 'Account',
                  'transfer' => nil
                },
                {
                  'amountInCents' => 100_00,
                  'toId' => zeta_pay_account.id.to_s,
                  'toType' => 'Account',
                  'transfer' => nil
                }
              ],
              'results' => [],
              'paycheck' => {
                'id' => automation.id.to_s,
                'amountInCents' => 1000_00,
                'paycheckRules' => [{ 'id' => automation_rule.id.to_s }]
              }
            }
          )
        )
      end
    end
  end
end
