require 'rails_helper'

describe Mutations::Admin::AdminEditAccount do
  include GraphQL::TestHelpers

  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(id: account.id)).to eq OpenStruct.new(
             account: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be logged in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      closure_reason = 'Old Android'
      it 'returns an error response if the account cannot be found' do
        expect(subject.resolve(id: nil)).to eq OpenStruct.new(
             account: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'with valid args updates closure reason on the account' do
        response =
          subject.resolve(id: account.id, closure_reason: closure_reason)
        expect(response.account.closure_reason).to eq closure_reason
      end

      it 'does not update with nil values' do
        account.update(closure_reason: closure_reason)
        response = subject.resolve(id: account.id, closure_reason: nil)
        expect(response.account).to eq account
      end

      context 'recording losses' do
        let(:loss_record_params) do
          [
            { loss_in_cents: 200_00, category: 'ach' },
            { loss_in_cents: 150_00, category: 'mrdc' }
          ]
        end

        let(:response) do
          subject.resolve(
            id: account.id,
            closure_reason: closure_reason,
            losses: loss_record_params
          )
        end

        it 'creates loss records' do
          expect { response }.to change { account.loss_records.count }.by(2)
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation adminEditAccount($input: AdminEditAccountInput!) {
        adminEditAccount(input: $input) {
          account {
            id
            closureReason
            losses {
              category
              lossInCents
            }
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            id: account.id,
            closure_reason: 'What a jerk',
            losses: [
              { loss_in_cents: 40_00, category: 'debit_card' },
              { loss_in_cents: 0_01, category: 'other' }
            ]
          }
        },
        context: {
          current_admin: admin
        }
      )
    end

    it 'should return the expected response' do
      expect(response.data).to eq(
        {
          'adminEditAccount' => {
            'account' => {
              'closureReason' => 'What a jerk',
              'id' => account.id.to_s,
              'losses' => [
                { 'category' => 'debit_card', 'lossInCents' => 4000 },
                { 'category' => 'other', 'lossInCents' => 1 }
              ]
            }
          }
        }
      )
    end
  end
end
