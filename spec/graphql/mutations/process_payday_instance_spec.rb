require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::ProcessPaydayInstance do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:paycheck) { create(:paycheck, account: account) }
  let(:goal) { create(:goal, account: account) }
  let!(:paycheck_rule) { create(:paycheck_rule, paycheck: paycheck) }
  let!(:payday_instance) { paycheck.payday_instances.first.tap(&:expired!) }
  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns an error if there is no current user' do
      expect(
        described_class
          .new(object: nil, context: {}, field: nil)
          .resolve(id: payday_instance.id)
      ).to eq OpenStruct.new(
           payday_instance: nil,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end

    it 'returns an error if the payday instance doesnt exist' do
      expect(subject.resolve(id: 123)).to eq OpenStruct.new(
           payday_instance: nil,
           errors: [
             {
               path: %w[attributes id],
               message: 'This instance of your automation could not be found.'
             }
           ]
         )
    end

    it 'returns an error if the payday instance isnt for your account' do
      user.account_ownerships.destroy_all
      expect(subject.resolve(id: payday_instance.id)).to eq OpenStruct.new(
           payday_instance: nil,
           errors: [
             {
               path: %w[attributes id],
               message: 'This instance of your automation could not be found.'
             }
           ]
         )
    end

    it 'returns an error if the payday instance is already processed' do
      payday_instance.update(processed_at: Time.current)
      expect(subject.resolve(id: payday_instance.id)).to eq OpenStruct.new(
           payday_instance: payday_instance,
           errors: [
             {
               path: %w[attributes processedAt],
               message:
                 'This instance of your automation has already been processed.'
             }
           ]
         )
    end

    it 'calls the processor while skipping notifications' do
      expect_any_instance_of(PaydayInstances::Processor).to receive(:process)
        .and_call_original
      expect(PaydayInstances::Processor).to receive(:new)
        .with(
          payday_instance: payday_instance,
          skip_notifications: true,
          manual_processor: user,
          idempotency_key:
            "payday_reprocessing_#{payday_instance.id}_#{Time.current.strftime('%Y%m%d%H%M')}"
        )
        .and_call_original
      expect(subject.resolve(id: payday_instance.id)).to eq OpenStruct.new(
           payday_instance: payday_instance.reload,
           errors: []
         )
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      mutation processPaydayInstance($input: ProcessPaydayInstanceInput!) {
        processPaydayInstance(input: $input) {
          paydayInstance {
            id
          }
          errors {
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(
        query_string,
        variables: {
          input: {
            id: payday_instance.id
          }
        },
        context: ctx
      )
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?
      expect(
        response.data['processPaydayInstance']['paydayInstance']['id']
      ).to eq payday_instance.id.to_s
      expect(response.data['processPaydayInstance']['errors']).to be_empty
    end
  end
end
