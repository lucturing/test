require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateTxReport do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:params) do
    OpenStruct.new(
      name: 'user_tx_download',
      from: Date.current.beginning_of_month.to_date.iso8601,
      to: Date.today.iso8601,
      account_id: account.id
    )
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(
          subject.resolve(
            name: params.name,
            from_date: params.from,
            to_date: params.to,
            account_id: account.id
          )
        ).to eq OpenStruct.new(
             ok: false,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the account doesnt belong to the user' do
        expect(
          subject.resolve(
            name: params.name,
            from_date: params.from,
            to_date: params.to,
            account_id: 1234
          )
        ).to eq OpenStruct.new(
             ok: false,
             errors: [
               {
                 path: %w[attributes accountId],
                 message:
                   'That account could not be located. Please contact your concierge for help.'
               }
             ]
           )
      end

      it 'creates a report with expected information' do
        expect {
          subject.resolve(
            name: params.name,
            from_date: params.from,
            to_date: params.to,
            account_id: params.account_id
          )
        }.to change(Report, :count).by(1)
        r = Report.last
        expect(r.name).to eq params.name
        expect(r.start_date).to eq Date.parse(params.from)
        expect(r.end_date).to eq Date.parse(params.to)
        expect(r.params).to eq({ 'account_id' => params.account_id })
        expect(r.notify_requester).to eq true
        expect(r.requester).to eq user
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createTxReport($input: CreateTxReportInput!) {
        createTxReport(input: $input) {
          ok

          errors {
            path
            message
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            name: params.name,
            from_date: params.from,
            to_date: params.to,
            account_id: params.account_id
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      puts response.inspect
      c = response.data.dig('createTxReport')
      expect(c['ok']).to eq true
      expect(c['errors']).to eq []
    end
  end
end
