require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeleteBillCounterparty do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:bcp) { create(:bill_counterparty, creator: user, account: account) }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve(id: bcp.id)).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  context 'with valid arguments' do
    it 'marks the bill counterparty as deleted' do
      expect(bcp.active?).to eq true
      expect { subject.resolve(id: bcp.id) }.to_not change(
                      BillCounterparty,
                      :count
                    )
      expect(bcp.reload.active?).to eq false
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        mutation deleteBillCounterparty($input: DeleteBillCounterpartyInput!) {
          deleteBillCounterparty(input: $input) {
            ok
            errors {
              path
              message
            }
          }
        }
      GRAPHQL
    end

    context 'transaction type' do
      let(:response) do
        mutation(
          query_string,
          variables: { input: { id: bcp.id } }, context: { current_user: user }
        )
      end

      it 'should return the expected response' do
        expect(response.data['errors']).to eq nil
        expect(response.data['deleteBillCounterparty']['ok']).to eq true
      end
    end
  end
end
