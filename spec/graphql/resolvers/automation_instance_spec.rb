require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::AutomationInstance do
  let(:user) { create :user }
  let!(:account) { create :account, owners: [user] }
  let(:other_account) { create :account, owners: [user, create(:user)] }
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
      pr.automation_disbursements.create(
        target: other_account,
        amount_in_cents: 100_00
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
            'amountInCents' => 100_00,
            'manuallyProcessed' => false,
            'paycheckId' => automation.id.to_s,
            'paycheckRuleId' => automation_rule.id.to_s,
            'paycheckName' => automation.name,
            'paycheckRule' => {
              'id' => automation_rule.id.to_s
            },
            'disbursements' => [
              {
                'amountInCents' => 100_00,
                'toId' => other_account.id.to_s,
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
              'amountInCents' => 100_00,
              'manuallyProcessed' => false,
              'paycheckId' => automation.id.to_s,
              'paycheckRuleId' => automation_rule.id.to_s,
              'paycheckName' => automation.name,
              'paycheckRule' => {
                'id' => automation_rule.id.to_s
              },
              'disbursements' => [
                {
                  'amountInCents' => 100_00,
                  'toId' => other_account.id.to_s,
                  'toType' => 'Account',
                  'transfer' => nil
                }
              ],
              'results' => [
                {
                  'amountInCents' => 10_000,
                  'toId' => other_account.id.to_s,
                  'toType' => 'Account',
                  'transfer' => {
                    'id' => Transfer.last.id.to_s,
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
  end
end
