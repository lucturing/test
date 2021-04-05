require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateManualCounterparty do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:an) { '5756847' }
  let(:rn) { '10010001' }

  let(:params) { { name: 'Bojangles', routing_number: rn, account_number: an } }

  let(:treasury_success) do
    allow_any_instance_of(Treasury::Counterparty).to receive(
      :create
    ).and_return OpenStruct.new(id: 'cp_123')
  end

  describe '#resolve' do
    it 'requires arguments' do
      expect { subject.resolve }.to raise_error ArgumentError
      treasury_success
      expect { subject.resolve(params) }.to_not raise_error
    end

    it 'returns an error response if the user isnt signed in' do
      response =
        described_class.new(object: nil, field: nil, context: {}).resolve(
          params
        )
      expect(response.counterparty).to eq nil
      expect(response.errors).to eq [
           { path: %w[attributes user], message: 'must be signed in' }
         ]
    end

    context 'with a valid response from Treasury' do
      before { treasury_success }

      it 'returns the counterparties with expected attributes' do
        response = subject.resolve(params)
        expect(response.errors).to eq []
        c = response.counterparty
        expect(c.persisted?).to be true
        expect(c.mask).to eq an.last(4)
        expect(c.tp_id).to eq 'cp_123'
        expect(c.name).to eq params[:name]
        expect(c.context).to eq 'paysomeone'
        expect(c.account_type).to eq 'checking'
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation createManualCounterparty($input: CreateManualCounterpartyInput!) {
        createManualCounterparty(input: $input) {
          counterparty {
            id
            accountType
            context
            creator {
              id
            }
            email
            mask
            name
            usable
          }
        }
      }
      GRAPHQL
    end

    let(:response) do
      mutation(mutation_string, variables: { input: params }, context: ctx)
    end

    before { treasury_success }

    it 'should return the expected response' do
      cp = response.data.dig('createManualCounterparty', 'counterparty')
      expect(cp['id']).to_not eq nil
      expect(cp['name']).to eq 'Bojangles'
      expect(cp['accountType']).to eq 'checking'
      expect(cp['mask']).to eq an.last(4)
      expect(cp['creator']['id']).to eq user.id.to_s
      expect(cp['usable']).to eq true
    end
  end
end
