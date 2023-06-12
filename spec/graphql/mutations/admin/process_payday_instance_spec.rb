require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::ProcessPaydayInstance do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:goal) { create(:goal, account: account, creator: account.users.first) }
  let!(:payday_instance) do
    create(
      :payday_instance,
      process_on: 1.week.from_now,
      paycheck_rule:
        create(
          :paycheck_rule,
          :skip_payday_generation,
          paycheck:
            create(:paycheck, account: account, creator: account.users.first),
          disbursements: [
            { amount_in_cents: 1, to_id: goal.id, to_type: 'Goal' }
          ]
        )
    )
  end
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:mutate) { subject.resolve(id: payday_instance.id) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(mutate).to eq OpenStruct.new(
             payday_instance: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be logged in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      it 'returns an error response if the payday_instance cannot be found' do
        expect(subject.resolve(id: 123)).to eq OpenStruct.new(
             payday_instance: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'returns an error response if the transfer is not processble' do
        payday_instance.update(status: 'sent')
        expect(mutate).to eq OpenStruct.new(
             payday_instance: nil,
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
        expect_any_instance_of(PaydayInstances::Processor).to receive(:process)
          .and_call_original
        expect(mutate).to eq OpenStruct.new(
             payday_instance: payday_instance.reload,
             errors: []
           )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminProcessPaydayInstance($input: AdminProcessPaydayInstanceInput!) {
          adminProcessPaydayInstance(input: $input) {
            paydayInstance {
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
              id: payday_instance.id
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
        expect(response.data['adminProcessPaydayInstance']).to eq(
          {
            'paydayInstance' => {
              'id' => payday_instance.id.to_s
            },
            'errors' => []
          }
        )
      end
    end
  end
end
