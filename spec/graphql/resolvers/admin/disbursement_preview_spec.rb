require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::DisbursementPreview do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe 'resolve' do
    context 'without an authenticated admin' do
      it 'returns nuthin' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(automation_instance_id: 1)
        ).to eq nil
      end
    end

    context 'with an authenticated admin' do
      it 'returns nil if instance could not be found' do
        expect(subject.resolve(automation_instance_id: 1337)).to eq nil
      end

      context 'with a valid instance' do
        let(:automation_instance) do
          create(:automation_instance, :with_automation)
        end

        it 'returns the simulation' do
          expect(
            subject.resolve(
              automation_instance_id: automation_instance.id,
              trigger_amount_in_cents: 5_00
            ).results
          ).to contain_exactly(
            a_hash_including(
              disbursement: automation_instance.automation_disbursements[0],
              requested_amount: 10_00,
              recommended_amount: 5_00
            )
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:automation_instance) { create(:automation_instance, :with_automation) }

    let(:query_string) { <<-GRAPHQL }
        query adminDisbursementPreview($automationInstanceId: ID!, $triggerAmountInCents: Int) {
          adminDisbursementPreview(
            automationInstanceId: $automationInstanceId
            triggerAmountInCents: $triggerAmountInCents
          ) {
            results {
              disbursement {
                id
                priority
              }
              requestedAmount
              recommendedAmount
              nextDueDate
              priority
            }
            remainingAmount
            fallbackAmount
            availableToSpendAmount
          }
        }
    GRAPHQL

    let(:response) do
      query(
        query_string,
        variables: {
          automationInstanceId: automation_instance.id,
          triggerAmountInCents: 5_00
        },
        context: ctx
      )
    end

    it 'returns a simulation' do
      puts response.inspect if response.data.blank?

      expect(response.data['adminDisbursementPreview']).to eq(
        {
          'results' => [
            {
              'disbursement' => {
                'id' => automation_instance.automation_disbursements[0].id.to_s,
                'priority' => 0
              },
              'requestedAmount' => 10_00,
              'recommendedAmount' => 5_00,
              'nextDueDate' => nil,
              'priority' => 0
            }
          ],
          'remainingAmount' => 0,
          'fallbackAmount' => 0,
          'availableToSpendAmount' => account.balances.available_checking_balance
        }
      )
    end
  end
end
