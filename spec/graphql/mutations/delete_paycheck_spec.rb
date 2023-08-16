require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeletePaycheck do
  let(:user) { create(:user, :with_partner, :with_account) }
  let(:ctx) { { current_user: user } }
  let(:automation) do
    create(
      :automation,
      account: user.accounts.first,
      creator: user,
      amount_in_cents: 1000_00,
      starts_on: Date.current,
      frequency: 'monthly',
      day_one: 1,
      name: 'Fancy Schmancy Paycheck'
    )
  end

  let!(:automation_rule) do
    create(:automation_rule, automation: automation, automation_cycle: 'a')
  end
  let(:params) { { id: automation.id } }

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(**params)).to have_attributes(
          ok: false,
          errors: [{ path: %w[attributes user], message: 'must be signed in' }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'returns the expected response if successful' do
        expect(subject.resolve(**params)).to have_attributes(
          ok: true,
          errors: []
        )
      end

      it 'deletes the paycheck and its rules' do
        expect { subject.resolve(**params) }.to(
          change do
            [automation.reload.deleted_at, automation_rule.reload.deleted_at]
          end.from([nil, nil])
        )
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
      mutation deletePaycheck($input: DeletePaycheckInput!) {
        deletePaycheck(input: $input) {
          ok
          errors {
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
      expect(response.data['deletePaycheck']).to match(
        'ok' => true,
        'errors' => []
      )
    end
  end
end
