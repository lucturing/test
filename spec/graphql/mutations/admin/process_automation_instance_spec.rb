require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::ProcessAutomationInstance do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:goal) { create(:goal, account: account, creator: account.users.first) }
  let!(:automation_instance) do
    create(
      :automation_instance,
      process_on: 1.week.from_now,
      automation_rule:
        create(
          :automation_rule,
          :skip_payday_generation,
          automation:
            create(:automation, account: account, creator: account.users.first)
        ).tap do |pr|
          pr.automation_disbursements.create(target: goal, amount_in_cents: 1)
        end
    )
  end
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:mutate) { subject.resolve(id: automation_instance.id) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(mutate).to eq OpenStruct.new(
             automation_instance: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be logged in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      it 'returns an error response if the automation_instance cannot be found' do
        expect(subject.resolve(id: 123)).to eq OpenStruct.new(
             automation_instance: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'returns an error response if the transfer is not processble' do
        automation_instance.update(status: 'sent')
        expect(mutate).to eq OpenStruct.new(
             automation_instance: nil,
             errors: [
               {
                 path: %w[attributes id],
                 message: 'Is not in a processable state.'
               }
             ]
           )
      end

      it 'logs an admin event' do
        expect { mutate }.to change(AdminLog, :count).by(1)
      end

      it 'processes the transfer' do
        expect_any_instance_of(AutomationInstances::Processor).to receive(
          :process
        ).and_call_original
        expect(mutate).to eq OpenStruct.new(
             automation_instance: automation_instance.reload,
             errors: []
           )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminProcessAutomationInstance($input: AdminProcessAutomationInstanceInput!) {
          adminProcessAutomationInstance(input: $input) {
            automationInstance {
              id
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'success' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              id: automation_instance.id
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        puts response.errors unless response.errors.blank?
        allow_any_instance_of(Transfers::Processor).to receive(
          :process
        ).and_return true
        expect(response.data['adminProcessAutomationInstance']).to eq(
          {
            'automationInstance' => {
              'id' => automation_instance.id.to_s
            },
            'errors' => []
          }
        )
      end
    end
  end
end
