require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::MarkAccountClosed, :include_vault_client do
  let!(:sys_admin) { create(:system_account_admin) }
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) { { id: account.id } }

  context 'admin is not signed in' do
    let(:ctx) { { current_admin: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(args)).to eq OpenStruct.new(
           account: nil,
           errors: [
             { path: %w[attributes admin], message: 'must be signed in' }
           ]
         )
    end
  end

  context 'with a valid admin' do
    it 'returns an error response if the account cant be found' do
      expect(subject.resolve(id: 1234)).to eq OpenStruct.new(
           account: nil,
           errors: [{ path: %w[attributes id], message: 'could not be found' }]
         )
    end

    it 'closes the account successfully' do
      expect(subject.resolve(args)).to eq OpenStruct.new(
           account: account.reload,
           errors: []
         )
      expect(account.closed?).to eq true
    end
  end

  describe 'integration', :include_vault_client do
    let(:query_string) { <<-GRAPHQL }
        mutation adminMarkAccountClosed($input: MarkAccountClosedInput!) {
          adminMarkAccountClosed(input: $input) {
            account {
              id
              closeRequestedAt
              possibleCloseDate
              closedAt
              closureReason
              closer {
                id
              }
              closeRequester {
                id
              }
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
            input: args
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        allow(account).to receive(:account_number).and_return '1234'
        allow(account).to receive(:routing_number).and_return '1234'
        expect_any_instance_of(CxEmail).to receive(:deliver).and_return true
        Timecop.freeze do
          Accounts::Closer
            .new(account: account, by: account.users.first)
            .mark_pending_closure(
              closure_reason: 'because',
              initiated_by: 'fraud',
              possible_close_date: 5.days.from_now
            )
          expect(response.data['adminMarkAccountClosed']['errors']).to eq []
          a =
            OpenStruct.new(
              response.data.dig('adminMarkAccountClosed', 'account')
            )
          expect(a.id).to eq account.id.to_s
          expect(a.closeRequestedAt).to eq Time.now.utc.iso8601
          expect(a.closureReason).to eq 'because'
          expect(a.possibleCloseDate).to eq 5.days.from_now.to_date.to_s
          expect(a.closedAt).to eq Time.now.utc.iso8601
          expect(a.closer['id']).to eq admin.id.to_s
          expect(a.closeRequester['id']).to eq account.users.first.id.to_s
        end
      end
    end
  end
end
