require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PaydayInstance do
  let(:user) { create :user }
  let!(:account) { create :account, owners: [user] }
  let(:other_account) { create :account, owners: [user, create(:user)] }
  let!(:paycheck) do
    create :paycheck,
           account: account,
           creator: user,
           amount_in_cents: 1000_00,
           starts_on: Date.current,
           frequency: 'monthly',
           day_one: 1,
           name: 'lol'
  end
  let!(:paycheck_rule) do
    create(
      :paycheck_rule,
      :skip_payday_generation,
      paycheck: paycheck,
      paycheck_cycle: 'a'
    ).tap do |pr|
      pr.automation_disbursements.create(
        target: other_account,
        amount_in_cents: 100_00
      )
    end
  end
  let!(:payday) do
    create :payday_instance,
           paycheck: paycheck,
           paycheck_rule: paycheck_rule,
           process_on: Date.current + 1
  end

  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      expect(subject.resolve(id: payday.id)).to eq payday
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
      query(query_string, variables: { id: payday.id }, context: ctx)
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?

      expect(response.data['paydayInstance']).to(
        eq(
          {
            'id' => payday.id.to_s,
            'amountInCents' => 100_00,
            'manuallyProcessed' => false,
            'paycheckId' => paycheck.id.to_s,
            'paycheckRuleId' => paycheck_rule.id.to_s,
            'paycheckName' => paycheck.name,
            'paycheckRule' => {
              'id' => paycheck_rule.id.to_s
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
              'id' => paycheck.id.to_s,
              'amountInCents' => 1000_00,
              'paycheckRules' => [{ 'id' => paycheck_rule.id.to_s }]
            }
          }
        )
      )
    end

    context 'for a processed payday instance' do
      before { PaydayInstances::Processor.new(payday_instance: payday).process }

      it 'should return the expected response' do
        puts response.errors unless response.errors.blank?

        expect(response.data['paydayInstance']).to(
          eq(
            {
              'id' => payday.id.to_s,
              'amountInCents' => 100_00,
              'manuallyProcessed' => false,
              'paycheckId' => paycheck.id.to_s,
              'paycheckRuleId' => paycheck_rule.id.to_s,
              'paycheckName' => paycheck.name,
              'paycheckRule' => {
                'id' => paycheck_rule.id.to_s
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
                'id' => paycheck.id.to_s,
                'amountInCents' => 1000_00,
                'paycheckRules' => [{ 'id' => paycheck_rule.id.to_s }]
              }
            }
          )
        )
      end
    end
  end
end
